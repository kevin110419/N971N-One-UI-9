# SET_CSC_FEATURE_CONFIG "<config>" "<value>"
# Sets the supplied config to the desidered value.
# "-d" or "--delete" can be passed as value to delete the config.
SET_CSC_FEATURE_CONFIG()
{
    local CONFIG="$1"
    local VALUE="$2"

    if grep -q "$CONFIG" "$FILE"; then
        if [[ "$VALUE" == "-d" ]] || [[ "$VALUE" == "--delete" ]]; then
            sed -i "/$CONFIG/d" "$FILE"
        else
            sed -i "/$CONFIG/c\    <$CONFIG>$VALUE<\/$CONFIG>" "$FILE"
        fi
    elif [[ "$VALUE" != "-d" ]] && [[ "$VALUE" != "--delete" ]]; then
        if ! grep -q "Added by " "$FILE"; then
            sed -i "/<\/FeatureSet>/i \    <!-- Added by unica/mods/csc/customize.sh -->" "$FILE"
        fi
        sed -i "/<\/FeatureSet>/i \    <$CONFIG>$VALUE</$CONFIG>" "$FILE"
    fi

    return 0
}

# 기기 설정 TARGET_CSC_FIRMWARE(<모델>/<CSC>)가 있으면 이 모듈의 S938B OXM 데이터 대신 그 펌웨어의 prism, optics 사용
# prism은 이 모듈과 같은 범위(설정 데이터)만 사용하고 통신사 앱 폴더(app, priv-app, preload)는 제외
CSC_SOURCE_MODEL="SM-S938B"
if [ -n "$TARGET_CSC_FIRMWARE" ]; then
    CSC_SOURCE_MODEL="$(cut -d "/" -f 1 -s <<< "$TARGET_CSC_FIRMWARE")"
    CSC_FW_DIR="$FW_DIR/${CSC_SOURCE_MODEL}_$(cut -d "/" -f 2 -s <<< "$TARGET_CSC_FIRMWARE")"
    LOG_STEP_IN "- Replacing /prism and /optics with ${CSC_FW_DIR//$SRC_DIR\//}"
    for p in prism optics; do
        if [ ! -d "$CSC_FW_DIR/$p" ] || [ ! -f "$CSC_FW_DIR/fs_config-$p" ] || [ ! -f "$CSC_FW_DIR/file_context-$p" ]; then
            LOGE "/$p not extracted from $TARGET_CSC_FIRMWARE (run extract_fw)"
            exit 1
        fi
    done
    EVAL "rsync -a --delete --exclude=/app --exclude=/priv-app --exclude=/preload \"$CSC_FW_DIR/prism/\" \"$WORK_DIR/prism/\"" || exit 1
    EVAL "rsync -a --delete \"$CSC_FW_DIR/optics/\" \"$WORK_DIR/optics/\"" || exit 1
    grep -v -E "^prism/(app|priv-app|preload)( |/)" "$CSC_FW_DIR/fs_config-prism" > "$WORK_DIR/configs/fs_config-prism"
    grep -v -E "^/prism/(app|priv-app|preload)( |/|$)" "$CSC_FW_DIR/file_context-prism" > "$WORK_DIR/configs/file_context-prism"
    cp -f "$CSC_FW_DIR/fs_config-optics" "$WORK_DIR/configs/fs_config-optics"
    cp -f "$CSC_FW_DIR/file_context-optics" "$WORK_DIR/configs/file_context-optics"
    LOG_STEP_OUT
fi

LOG "- Patching CSC model"
SOURCE_MODEL=$(echo -n "$SOURCE_FIRMWARE" | cut -d "/" -f 1)
TARGET_MODEL=$(echo -n "$TARGET_FIRMWARE" | cut -d "/" -f 1)
# 기기 패치가 표시 모델(ro.product.system.model)을 donor와 다른 값으로 바꾼 경우 CSC 모델명도 그 값으로 맞춤 (d1xks: SM-S721N)
DISPLAY_MODEL="$(GET_PROP "system" "ro.product.system.model")"
[ -n "$DISPLAY_MODEL" ] && [ "$DISPLAY_MODEL" != "$SOURCE_MODEL" ] && TARGET_MODEL="$DISPLAY_MODEL"
find "$WORK_DIR/optics" -type f -exec sed -i "s/SAOMC_${CSC_SOURCE_MODEL}/SAOMC_${TARGET_MODEL}/g" {} +

LOG_STEP_IN "- Patching CSC Features"
while read -r FILE; do
    (
        LOG "- Decoding $FILE"
        ! grep -q 'CscFeature' "$FILE" && EVAL "$TOOLS_DIR/bin/cscdecoder --decode --in-place \"$FILE\""

        LOG_STEP_IN "- Applying CSC Tweaks"
        if $SOURCE_IS_ESIM_SUPPORTED && ! $TARGET_IS_ESIM_SUPPORTED; then
            SET_CSC_FEATURE_CONFIG "CscFeature_RIL_SupportEsim" "FALSE"
            SET_CSC_FEATURE_CONFIG "CscFeature_SetupWizard_SupportEsimAsPrimary" --delete
        fi

        SET_CSC_FEATURE_CONFIG "CscFeature_VoiceCall_ConfigRecording" "RecordingAllowed"
        SET_CSC_FEATURE_CONFIG "CscFeature_Setting_SupportRealTimeNetworkSpeed" "TRUE"
        SET_CSC_FEATURE_CONFIG "CscFeature_Setting_EnableHwVersionDisplay" "TRUE"
        SET_CSC_FEATURE_CONFIG "CscFeature_Setting_SupportMenuSmartTutor" "FALSE"
        SET_CSC_FEATURE_CONFIG "CscFeature_Setting_ConfigLongPressType" 1
        SET_CSC_FEATURE_CONFIG "CscFeature_Common_DisableBixby" --delete
        LOG_STEP_OUT

        LOG "- Encoding $FILE"
        EVAL "$TOOLS_DIR/bin/cscdecoder --encode --in-place \"$FILE\""
    ) &
done <<< "$(find "$WORK_DIR/optics" -type f -name "cscfeature.xml")"

# shellcheck disable=SC2046
wait $(jobs -p) || exit 1
LOG_STEP_OUT

LOG_STEP_IN "- Patching APKs for network speed monitoring"

DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"
DECODE_APK "system_ext" "priv-app/SystemUI/SystemUI.apk"

FTP="
system/priv-app/SecSettings/SecSettings.apk/smali_classes4/com/samsung/android/settings/eternal/provider/items/NotificationsItem.smali
system/priv-app/SecSettings/SecSettings.apk/smali_classes3/com/samsung/android/settings/notification/ConfigureNotificationMoreSettings\$1.smali
system/priv-app/SecSettings/SecSettings.apk/smali_classes3/com/samsung/android/settings/notification/StatusBarNetworkSpeedController.smali
system_ext/priv-app/SystemUI/SystemUI.apk/smali/com/android/systemui/Rune.smali
system_ext/priv-app/SystemUI/SystemUI.apk/smali/com/android/systemui/QpRune.smali
"
for f in $FTP; do
    if [ -f "$APKTOOL_DIR/$f" ]; then
        sed -i "s/CscFeature_Common_SupportZProjectFunctionInGlobal/CscFeature_Setting_SupportRealTimeNetworkSpeed/g" "$APKTOOL_DIR/$f"
    else
        _pkg_path="${f%%/smali*}"
        _target_file="$(find "$APKTOOL_DIR/$_pkg_path" -name "$(basename "$f")" 2>/dev/null | head -n 1)"
        if [ -n "$_target_file" ] && [ -f "$_target_file" ]; then
            sed -i "s/CscFeature_Common_SupportZProjectFunctionInGlobal/CscFeature_Setting_SupportRealTimeNetworkSpeed/g" "$_target_file"
        fi
    fi
done
LOG_STEP_OUT
