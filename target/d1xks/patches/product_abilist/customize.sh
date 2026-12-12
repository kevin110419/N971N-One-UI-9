# eux
SET_PROP "vendor" "ro.zygote" "zygote64"

# Display Density & Scaling (lock across all partitions to prevent reboot shrinking)
for part in system vendor product odm; do
    SET_PROP "$part" "ro.sf.lcd_density" "$TARGET_LCD_DENSITY"
    SET_PROP "$part" "ro.sf.init.lcd_density" "$TARGET_LCD_DENSITY"
done

# 기기 정보: 롬 전체(설정, Google Play, 앱)에 Galaxy S24 FE 한국판(SM-S721N)으로 표시
# Note10은 공식 One UI 4.1까지만 지원되어 One UI 9와 모순이므로 donor 계열 한국 모델 사용 (사용자 결정 2026-12-11)
# 값 출처: SM-S721N/KOO S721NKSUFEZJB 펌웨어 AP의 meta-data/fota.zip (SYSTEM/build.prop, VENDOR/build.prop)
# 실기기 S721N의 ro.build.fingerprint = samsung/r12sksx/r12s:17/CP2A.260605.016/S721NKSUFEZJB:user/release-keys
# (init이 ro.product.brand/name/device와 build id, incremental로 조합)
DISPLAY_MODEL="SM-S721N"
DISPLAY_NAME="r12sksx"
DISPLAY_DEVICE="r12s"
DISPLAY_SYSTEM_DEVICE="essi"
DISPLAY_PDA="S721NKSUFEZJB"
DISPLAY_BUILD_ID="CP2A.260605.016"
DISPLAY_VENDOR_FINGERPRINT="samsung/r12sksx/r12s:14/UP1A.231005.007/S721NKSUFEZJB:user/release-keys"

# donor(SOURCE_FIRMWARE)의 build id가 S721N 펌웨어와 다르면 실제로 존재하지 않는 지문 조합이 되므로 중단
SOURCE_BUILD_ID_CHECK="$(GET_PROP "system" "ro.build.id")"
if [[ "$SOURCE_BUILD_ID_CHECK" != "$DISPLAY_BUILD_ID" ]]; then
    LOGE "donor build id ($SOURCE_BUILD_ID_CHECK) != $DISPLAY_MODEL build id ($DISPLAY_BUILD_ID): update DISPLAY_* values from the matching $DISPLAY_MODEL firmware"
    exit 1
fi
DISPLAY_RELEASE="$(GET_PROP "system" "ro.build.version.release")"
DISPLAY_SYSTEM_FINGERPRINT="samsung/$DISPLAY_NAME/$DISPLAY_SYSTEM_DEVICE:$DISPLAY_RELEASE/$DISPLAY_BUILD_ID/$DISPLAY_PDA:user/release-keys"
DISPLAY_DESCRIPTION="$DISPLAY_NAME-user $DISPLAY_RELEASE $DISPLAY_BUILD_ID $DISPLAY_PDA release-keys"

# 순정 vendor가 보던 값 (아래 vendor prop 우회용). 순정 펌웨어 build.prop에서 읽음
STOCK_FW_DIR="$FW_DIR/$(cut -d "/" -f 1 <<< "$TARGET_FIRMWARE")_$(cut -d "/" -f 2 <<< "$TARGET_FIRMWARE")"
STOCK_MODEL="$(GET_PROP "$STOCK_FW_DIR/vendor/build.prop" "ro.product.vendor.model")"
STOCK_NAME="$(GET_PROP "$STOCK_FW_DIR/vendor/build.prop" "ro.product.vendor.name")"
STOCK_DEVICE="$(GET_PROP "$STOCK_FW_DIR/vendor/build.prop" "ro.product.vendor.device")"
STOCK_VENDOR_FINGERPRINT="$(GET_PROP "$STOCK_FW_DIR/vendor/build.prop" "ro.vendor.build.fingerprint")"
STOCK_FLAVOR="$(GET_PROP "$STOCK_FW_DIR/system/system/build.prop" "ro.build.flavor")"
STOCK_BUILD_PRODUCT="$(GET_PROP "$STOCK_FW_DIR/system/system/build.prop" "ro.build.product")"
for v in STOCK_MODEL STOCK_NAME STOCK_DEVICE STOCK_VENDOR_FINGERPRINT STOCK_FLAVOR STOCK_BUILD_PRODUCT; do
    if [[ -z "${!v}" ]]; then
        LOGE "$v is empty: stock build.prop not found in $STOCK_FW_DIR"
        exit 1
    fi
done

# system, product: 실기기 S721N과 같이 device는 essi
for part in system product; do
    SET_PROP "$part" "ro.product.${part}.model" "$DISPLAY_MODEL"
    SET_PROP "$part" "ro.product.${part}.name" "$DISPLAY_NAME"
    SET_PROP "$part" "ro.product.${part}.device" "$DISPLAY_SYSTEM_DEVICE"
    SET_PROP "$part" "ro.build.PDA" "$DISPLAY_PDA"
    SET_PROP "$part" "ro.build.version.incremental" "$DISPLAY_PDA"
    SET_PROP "$part" "ro.build.description" "$DISPLAY_DESCRIPTION"
done
SET_PROP "system" "ro.system.build.fingerprint" "$DISPLAY_SYSTEM_FINGERPRINT"
SET_PROP "system" "ro.system.build.version.incremental" "$DISPLAY_PDA"
SET_PROP "product" "ro.product.build.fingerprint" "$DISPLAY_SYSTEM_FINGERPRINT"
SET_PROP "product" "ro.product.build.version.incremental" "$DISPLAY_PDA"

# system_ext: system/system/system_ext/etc/build.prop의 donor(S721B) 식별값을 S721N 값으로 교체
SET_PROP "system_ext" "ro.product.system_ext.model" "$DISPLAY_MODEL"
SET_PROP "system_ext" "ro.product.system_ext.name" "$DISPLAY_NAME"
SET_PROP "system_ext" "ro.product.system_ext.device" "$DISPLAY_SYSTEM_DEVICE"
SET_PROP "system_ext" "ro.system_ext.build.fingerprint" "$DISPLAY_SYSTEM_FINGERPRINT"
SET_PROP "system_ext" "ro.system_ext.build.version.incremental" "$DISPLAY_PDA"

# vendor, odm, vendor_dlkm: 실기기 S721N과 같이 device는 r12s
# vendor의 build id, Android 버전, sdk 값은 실제 vendor(Android 12) 동작에 쓰이므로 그대로 둠
# vendor_dlkm은 vendor/vendor_dlkm/etc/build.prop. vendor 바이너리 중 vendor_dlkm prop을 읽는 파일 없음(17차 work_dir 검사)
for part in vendor odm vendor_dlkm; do
    SET_PROP "$part" "ro.product.${part}.model" "$DISPLAY_MODEL"
    SET_PROP "$part" "ro.product.${part}.name" "$DISPLAY_NAME"
    SET_PROP "$part" "ro.product.${part}.device" "$DISPLAY_DEVICE"
    SET_PROP "$part" "ro.${part}.build.fingerprint" "$DISPLAY_VENDOR_FINGERPRINT"
    SET_PROP "$part" "ro.${part}.build.version.incremental" "$DISPLAY_PDA"
done

# Build.MODEL, Build.PRODUCT, Build.DEVICE (Google Play는 Device + Model로 기기 이름 결정: r12s + SM-S721N = Galaxy S24 FE)
SET_PROP "system" "ro.product.model" "$DISPLAY_MODEL"
SET_PROP "system" "ro.product.name" "$DISPLAY_NAME"
SET_PROP "system" "ro.product.device" "$DISPLAY_DEVICE"
SET_PROP "system" "ro.build.product" "$DISPLAY_DEVICE"
# unica/patches/miscs가 system에 넣은 순정 flavor(인물 사진 모드용)는 아래 우회 prop으로 옮김
# product build.prop의 flavor가 system 값을 덮어쓰므로(init은 product를 나중에 읽음) 두 곳 모두 지정
for part in system product; do
    SET_PROP "$part" "ro.build.flavor" "$DISPLAY_NAME-user"
done

# vendor prop 우회: 순정 vendor 바이너리가 읽는 prop 이름을 같은 길이의 ro.d1xks.* 로 바꾸고 순정 값을 넣음
# 카메라 알고리즘, RIL, 지문 인증, GPS, Widevine 등이 이전과 같은 값(Note10)을 읽게 하는 용도
# 제외: EXIF 기록(libexynoscamera3, libjpegencoder_sw.unifunc)과 Wi-Fi Direct/WPS 기기 정보(wpa_supplicant)는 S721N 표시
SET_PROP "system" "ro.d1xks.p.model" "$STOCK_MODEL"
SET_PROP "system" "ro.d1xks.p.name" "$STOCK_NAME"
SET_PROP "system" "ro.d1xks.p.device" "$STOCK_DEVICE"
SET_PROP "system" "ro.d1xks.flavor" "$STOCK_FLAVOR"
SET_PROP "system" "ro.d1xks.product" "$STOCK_BUILD_PRODUCT"
SET_PROP "system" "ro.d1xks.p.vendor.model" "$STOCK_MODEL"
SET_PROP "system" "ro.d1xks.p.vendor.name" "$STOCK_NAME"
SET_PROP "system" "ro.d1xks.p.vendor.device" "$STOCK_DEVICE"
SET_PROP "system" "ro.d1xks.vendor.fingerprint" "$STOCK_VENDOR_FINGERPRINT"
if ! grep -q "^ro\.d1xks\. " "$WORK_DIR/system/system/etc/selinux/plat_property_contexts"; then
    echo -e "\nro.d1xks. u:object_r:build_prop:s0" >> "$WORK_DIR/system/system/etc/selinux/plat_property_contexts"
fi
# vendor 바이너리 치환은 이 파일 맨 끝에서 실행 (s10-runtime32 등 vendor 파일을 모두 추가한 뒤)

ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/bin/prepare_param.sh"

DECODE_APK "system" "system/framework/framework.jar"
bash "$MODPATH/app-overrides/stage-helper.sh" "$MODPATH/app-overrides" "$APKTOOL_DIR/system/framework/framework.jar" || exit 1
DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"
python3 "$MODPATH/settings-native/prepare.py" "$MODPATH/settings-native" "$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk" || exit 1
python3 "$MODPATH/settings-native/patch_bixby.py" "$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk/smali_classes5" || exit 1
python3 "$MODPATH/patch_nfc.py" "$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk" || exit 1
SOURCE_BUILD_ID="$(GET_PROP "$WORK_DIR/system/system/build.prop" "ro.build.version.incremental")"
[[ -z "$SOURCE_BUILD_ID" ]] && SOURCE_BUILD_ID="S721BXXSFEZJ1"
BUILD_DISPLAY_ID="OneROM Delta $ROM_VERSION ($TARGET_CODENAME) ($SOURCE_BUILD_ID) $(date +%Y%m%d)"
SET_PROP "system" "ro.onerom.official" "$ROM_IS_OFFICIAL"
SET_PROP "system" "ro.onerom.version" "$ROM_VERSION"
SET_PROP "system" "ro.onerom.build" "$BUILD_DISPLAY_ID"
SET_PROP "system" "ro.onerom.codename" "Delta"
SET_PROP "system" "ro.onerom.device" "$TARGET_CODENAME"
SET_PROP "system" "ro.onerom.build_date" "$(date +%Y-%m-%d)"
SET_PROP "system" "ro.onerom.build.date" "$(date +%Y-%m-%d)"
SET_PROP "system" "ro.build.display.id" "$BUILD_DISPLAY_ID"
SET_PROP "product" "ro.build.display.id" "$BUILD_DISPLAY_ID"
for part in system vendor product odm; do
    SET_PROP "$part" "ro.vendor.nfc.info.antpos" "1"
done
SET_PROP "system" "fw.max_users" "4"
SET_PROP "system" "fw.show_multiuserui" "1"

# USB Debugging & ADB Configuration based on build mode (--debug vs default/--release)
if [[ "${DEBUG:-false}" == "true" ]]; then
    echo "  -> Configuring early ADB and USB debugging for debug build"
    SET_PROP "system" "ro.debuggable" "1"
    SET_PROP "system" "ro.adb.secure" "0"
    SET_PROP "system" "persist.service.adb.enable" "1"
    SET_PROP "system" "persist.service.debuggable" "1"
    SET_PROP "system" "persist.sys.usb.config" "mtp,adb"
    SET_PROP "vendor" "ro.debuggable" "1"
    SET_PROP "product" "ro.debuggable" "1"
    cp -a "$MODPATH/init.s10-debug.rc" "$WORK_DIR/system/system/etc/init/init.s10-debug.rc"
    SET_METADATA "system" "system/etc/init/init.s10-debug.rc" 0 0 644 "u:object_r:system_file:s0"
else
    echo "  -> Configuring release build (USB debugging disabled by default)"
    SET_PROP "system" "ro.debuggable" "0"
    SET_PROP "system" "ro.adb.secure" "1"
    SET_PROP "system" "persist.service.adb.enable" "0"
    SET_PROP "system" "persist.service.debuggable" "0"
    SET_PROP "system" "persist.sys.usb.config" "mtp"
    SET_PROP "vendor" "ro.debuggable" "0"
    SET_PROP "product" "ro.debuggable" "0"
    DELETE_FROM_WORK_DIR "system" "system/etc/init/init.s10-debug.rc"
fi

for keylayout in Generic Generic_internal Vendor_0075_Product_0100 Vendor_04e8; do
    keylayout_path="$WORK_DIR/system/system/usr/keylayout/$keylayout.kl"
    [[ -f "$keylayout_path" ]] || continue
    if grep -qE '^[[:space:]]*key[[:space:]]+703[[:space:]]' "$keylayout_path"; then
        sed -Ei 's/^[[:space:]]*key[[:space:]]+703[[:space:]]+.*/key 703   USER   WAKE/' "$keylayout_path"
    else
        printf '\nkey 703   USER   WAKE\n' >> "$keylayout_path"
    fi
done

patchelf --set-rpath /system/lib64 "$WORK_DIR/system/system/lib64/libvkmanager.so" || exit 1

IFS=/ read -r legacy_model legacy_region legacy_build <<< "$TARGET_FIRMWARE"
legacy_source="$FW_DIR/${legacy_model}_${legacy_region}"
legacy_output="$(mktemp -d)"
bash "$MODPATH/legacy32/stage-runtime.sh" "$legacy_source/system/system" "$legacy_source/vendor" "$legacy_output" || exit 1
mkdir -p "$legacy_output/vendor/lib" "$legacy_output/vendor/bin/hw"
mv "$legacy_output/lib" "$legacy_output/vendor/lib/s10-runtime32"
mv "$legacy_output/bin/s10-linker32" "$legacy_output/vendor/bin/s10-linker32"
mv "$legacy_output/bin/android.hardware.audio.service" "$legacy_output/vendor/bin/hw/android.hardware.audio.service"
mv "$legacy_output/bin/s10-soundtrigger32" "$legacy_output/vendor/bin/hw/s10-soundtrigger32"
mv "$legacy_output/bin/s10-bluetooth-audio64" "$legacy_output/vendor/bin/hw/s10-bluetooth-audio64"
mv "$legacy_output/bin/android.hardware.media.omx@1.0-service" "$legacy_output/vendor/bin/hw/android.hardware.media.omx@1.0-service"
mv "$legacy_output/bin/vendor.samsung.hardware.camera.provider@4.0-service" "$legacy_output/vendor/bin/hw/vendor.samsung.hardware.camera.provider@4.0-service"
ADD_TO_WORK_DIR "$legacy_output" "vendor" "lib/s10-runtime32" 0 0 755 "u:object_r:vendor_file:s0"
for legacy_library in "$WORK_DIR/vendor/lib/s10-runtime32/"*; do
    SET_METADATA "vendor" "lib/s10-runtime32/${legacy_library##*/}" 0 0 644 "u:object_r:vendor_file:s0"
done
if [[ -f "$WORK_DIR/vendor/lib/s10-runtime32/libcodecsolutionhelper_vendor.so" ]]; then
    HEX_PATCH "$WORK_DIR/vendor/lib/s10-runtime32/libcodecsolutionhelper_vendor.so" "9df81000312819d1" "9df81000312819e0"
fi
if [[ -f "$WORK_DIR/vendor/lib/libcodecsolutionhelper_vendor.so" ]]; then
    # /vendor/lib는 platform/exynos9825의 d2s vendor 파일이라 bne 분기 거리가 0x1a. S10 패치와 같은 bne -> b 변경
    HEX_PATCH "$WORK_DIR/vendor/lib/libcodecsolutionhelper_vendor.so" "9df8100031281ad1" "9df8100031281ae0"
fi
cp "$legacy_source/system/system/lib/libGLESv1_CM.so" "$WORK_DIR/vendor/lib/libGLESv1_CM.so" || exit 1
SET_METADATA "vendor" "lib/libGLESv1_CM.so" 0 0 644 "u:object_r:vendor_file:s0"
ADD_TO_WORK_DIR "$legacy_output" "vendor" "bin/s10-linker32" 0 2000 755 "u:object_r:system_linker_exec:s0"
ADD_TO_WORK_DIR "$legacy_output" "vendor" "bin/hw/android.hardware.audio.service" 0 2000 755 "u:object_r:hal_audio_default_exec:s0"
ADD_TO_WORK_DIR "$legacy_output" "vendor" "bin/hw/s10-soundtrigger32" 0 2000 755 "u:object_r:hal_audio_default_exec:s0"
ADD_TO_WORK_DIR "$legacy_output" "vendor" "bin/hw/s10-bluetooth-audio64" 0 2000 755 "u:object_r:hal_audio_default_exec:s0"
ADD_TO_WORK_DIR "$legacy_output" "vendor" "bin/hw/android.hardware.media.omx@1.0-service" 0 2000 755 "u:object_r:mediacodec_exec:s0"
ADD_TO_WORK_DIR "$legacy_output" "vendor" "bin/hw/vendor.samsung.hardware.camera.provider@4.0-service" 0 2000 755 "u:object_r:hal_camera_default_exec:s0"
ADD_TO_WORK_DIR "$MODPATH" "vendor" "etc/init/android.hardware.media.omx@1.0-service.rc" 0 0 644 "u:object_r:vendor_configs_file:s0"
# 나머지 32비트 vendor 실행 파일: 원래 vendor 경로와 SELinux 라벨(vendor_file_contexts) 그대로 교체
ADD_TO_WORK_DIR "$legacy_output/extra" "vendor" "bin/hw/android.hardware.drm@1.3-service.widevine" 0 2000 755 "u:object_r:hal_drm_default_exec:s0"
ADD_TO_WORK_DIR "$legacy_output/extra" "vendor" "bin/hw/vendor.samsung_slsi.hardware.iva@1.0-service" 0 2000 755 "u:object_r:hal_camera_default_exec:s0"
ADD_TO_WORK_DIR "$legacy_output/extra" "vendor" "bin/hw/android.hardware.cas@1.2-service-lazy" 0 2000 755 "u:object_r:hal_cas_default_exec:s0"
ADD_TO_WORK_DIR "$legacy_output/extra" "vendor" "bin/wvkprov" 0 2000 755 "u:object_r:wvkprov_exec:s0"
if [[ -f "$WORK_DIR/vendor/etc/init/android.hardware.audio.service.rc" ]]; then
    if ! grep -q 'setenv LD_LIBRARY_PATH' "$WORK_DIR/vendor/etc/init/android.hardware.audio.service.rc"; then
        sed -i '/service vendor.audio-hal/a\    setenv LD_LIBRARY_PATH /vendor/lib/s10-runtime32:/vendor/lib:/vendor/lib/hw' \
            "$WORK_DIR/vendor/etc/init/android.hardware.audio.service.rc"
    fi
fi
for codec_library in "$WORK_DIR"/vendor/lib/omx/*.so "$WORK_DIR/vendor/lib/libstagefright_softomx_plugin.so" "$WORK_DIR"/vendor/lib/hw/camera.*.so "$WORK_DIR"/vendor/lib/hw/gralloc.exynos98*.so "$WORK_DIR"/vendor/lib/hw/*audio*.so "$WORK_DIR"/vendor/lib/hw/audio.*.so; do
    [[ -f "$codec_library" ]] || continue
    patchelf --set-rpath /vendor/lib/s10-runtime32 "$codec_library" || exit 1
done
rm -rf "$legacy_output"


# S10 stock wallpapers are not shipped for d1xks (wallpaper-res omitted)
if [[ -f "$MODPATH/wallpaper-res/wallpaper-res.apk" ]]; then
    mkdir -p "$WORK_DIR/system/system/priv-app/wallpaper-res"
    cp -f "$MODPATH/wallpaper-res/wallpaper-res.apk" "$WORK_DIR/system/system/priv-app/wallpaper-res/wallpaper-res.apk"
    SET_METADATA "system" "system/priv-app/wallpaper-res/wallpaper-res.apk" 0 0 644 "u:object_r:system_file:s0"
fi

# S10 Lockscreen / Now Bar / Keyguard indication dimensions & Cutout Protection
for rro_bools in "$APKTOOL_DIR"/product/overlay/SystemUI__*auto_generated_rro_product.apk/res/values/bools.xml; do
    [[ -f "$rro_bools" ]] || continue
    sed -i '/config_enableDisplayCutoutProtection/d' "$rro_bools"
    sed -i '/<\/resources>/d' "$rro_bools"
    cat >> "$rro_bools" << 'EOF'
    <bool name="config_enableDisplayCutoutProtection">false</bool>
</resources>
EOF
done

for rro_dimens in "$APKTOOL_DIR"/product/overlay/SystemUI__*auto_generated_rro_product.apk/res/values/dimens.xml; do
    [[ -f "$rro_dimens" ]] || continue
    sed -i '/<\/resources>/d' "$rro_dimens"
    cat >> "$rro_dimens" << 'EOF'
    <dimen name="now_bar_bottom_margin">96.0dip</dimen>
    <dimen name="keyguard_indication_margin_bottom">152.0dip</dimen>
    <dimen name="keyguard_indication_margin_bottom_fingerprint_low_with_nowbar">152.0dip</dimen>
    <dimen name="keyguard_indication_margin_bottom_fingerprint_low">152.0dip</dimen>
    <dimen name="kg_pin_container_margin_bottom">40.0dip</dimen>
    <dimen name="kg_password_container_margin_bottom">40.0dip</dimen>
    <dimen name="kg_pattern_lock_pattern_view_margin_bottom">40.0dip</dimen>
    <dimen name="kg_pattern_eca_margin_bottom">40.0dip</dimen>
</resources>
EOF
done

# Ensure stale donor oat files for BiometricSetting are removed
DELETE_FROM_WORK_DIR "system" "system/priv-app/BiometricSetting/oat"

# Ensure OpenCL and GLES_mali vendor symlinks are valid and relative
for vlib in "$WORK_DIR/vendor/lib" "$WORK_DIR/vendor/lib64"; do
    [[ -d "$vlib" ]] || continue
    for link_name in libGLES_mali.so libOpenCL.so libOpenCL.so.1 libOpenCL.so.1.1; do
        target_path="$vlib/$link_name"
        if [[ -L "$target_path" ]]; then
            link_target="$(readlink "$target_path")"
            if [[ "$link_target" == *"/tmp/"* || ! -e "$target_path" ]]; then
                ln -sf "egl/libGLES_mali.so" "$target_path"
            fi
        fi
    done
done

for sysui_dimens in "$APKTOOL_DIR"/system_ext/priv-app/SystemUI/SystemUI.apk/res/values/dimens.xml "$APKTOOL_DIR"/system/system_ext/priv-app/SystemUI/SystemUI.apk/res/values/dimens.xml; do
    [[ -f "$sysui_dimens" ]] || continue
    sed -i 's|<dimen name="kg_pin_container_margin_bottom">.*</dimen>|<dimen name="kg_pin_container_margin_bottom">40.0dip</dimen>|g' "$sysui_dimens"
    sed -i 's|<dimen name="kg_password_container_margin_bottom">.*</dimen>|<dimen name="kg_password_container_margin_bottom">40.0dip</dimen>|g' "$sysui_dimens"
    sed -i 's|<dimen name="kg_pattern_lock_pattern_view_margin_bottom">.*</dimen>|<dimen name="kg_pattern_lock_pattern_view_margin_bottom">40.0dip</dimen>|g' "$sysui_dimens"
    sed -i 's|<dimen name="kg_pattern_eca_margin_bottom">.*</dimen>|<dimen name="kg_pattern_eca_margin_bottom">40.0dip</dimen>|g' "$sysui_dimens"
done

IFS=/ read -r sdhms_model sdhms_region sdhms_build <<< "$SOURCE_FIRMWARE"
sdhms_output="$(mktemp -d)"
python3 "$MODPATH/sdhms/prepare-policies.py" \
    "$WORK_DIR/system/system/priv-app/SamsungDeviceHealthManagerService/SamsungDeviceHealthManagerService.apk" \
    "$FW_DIR/${sdhms_model}_${sdhms_region}/system/system/etc/floating_feature.xml" \
    "$(GET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_SYSTEM_CONFIG_SIOP_POLICY_FILENAME")" \
    "$SRC_DIR/target/$TARGET_CODENAME/dvfs/siop_model.xml" \
    "$sdhms_output/system/system/etc/s10-sdhms" || exit 1
ADD_TO_WORK_DIR "$sdhms_output" "system" "system/etc/s10-sdhms" 0 0 755 "u:object_r:system_file:s0"
for sdhms_policy in "$WORK_DIR/system/system/etc/s10-sdhms/"*; do
    SET_METADATA "system" "system/etc/s10-sdhms/${sdhms_policy##*/}" 0 0 644 "u:object_r:system_file:s0"
done
rm -rf "$sdhms_output"

# Android 17 libui dropped gralloc2; the S10 Mali vendor only provides mapper 2.1
ADD_TO_WORK_DIR "$MODPATH/gralloc2" "system" "system/lib64/libui.so" 0 0 644 "u:object_r:system_lib_file:s0"
ADD_TO_WORK_DIR "$MODPATH/gralloc2" "system" "system/lib64/libui_shim.so" 0 0 644 "u:object_r:system_lib_file:s0"

# Fix FORTIFY buffer overflow crash in ACodec::reconfigEncoder4OtherApps (fread 512 bytes into 255-byte buffer)
STAGEFRIGHT_PATH="$WORK_DIR/system/system/lib64/libstagefright.so"
if [[ -f "$STAGEFRIGHT_PATH" ]]; then
    stagefright_off="0x$(nm -D "$STAGEFRIGHT_PATH" | grep 'reconfigEncoder4OtherApps' | awk '{print $1}')"
    if [[ "$stagefright_off" != "0x" ]]; then
        python3 -c "import sys; f=open(sys.argv[1], 'r+b'); f.seek(int(sys.argv[2], 16)); f.write(bytes.fromhex('00008052c0035fd6'))" "$STAGEFRIGHT_PATH" "$stagefright_off" || exit 1
    fi
fi
# Shader-cache priming allocates a render target gralloc2 rejects, aborting SurfaceFlinger
SET_PROP "vendor" "service.sf.prime_shader_cache" "0"

if ! grep -qxF '/dev/ion u:object_r:ion_device:s0' "$WORK_DIR/system/system/etc/selinux/plat_file_contexts"; then
    printf '\n/dev/ion u:object_r:ion_device:s0\n' >> "$WORK_DIR/system/system/etc/selinux/plat_file_contexts"
fi

# 일반 앱(온도 측정 앱)의 /sys/class/thermal/thermal_zone*/temp 읽기 허용 (사용자 결정 2026-12-11)
# 순정 정책은 system_app, platform_app, thermal HAL만 sysfs_thermal 읽기 허용. 읽기만 추가하고 쓰기는 추가하지 않음
# /sys/class/thermal 경로 통과(domain sysfs dir search)와 심볼릭 링크 읽기(domain sysfs lnk_file read)는 기존 규칙으로 허용됨
# vendor와 system 정책 해시가 달라 부팅 때 cil로 정책을 컴파일하므로 plat_sepolicy.cil 추가분이 그대로 반영됨
if ! grep -qF '(allow untrusted_app_all sysfs_thermal (file' "$WORK_DIR/system/system/etc/selinux/plat_sepolicy.cil"; then
    # 파일이 줄바꿈 없이 끝나면 첫 규칙이 마지막 줄에 붙어 부팅 때 정책 컴파일이 실패하므로 줄바꿈 보장
    sed -i -e '$a\' "$WORK_DIR/system/system/etc/selinux/plat_sepolicy.cil"
    printf '%s\n' \
        '(allow untrusted_app_all sysfs_thermal (dir (ioctl read getattr lock open watch watch_reads search)))' \
        '(allow untrusted_app_all sysfs_thermal (file (ioctl read getattr lock map open watch watch_reads)))' \
        '(allow untrusted_app_all sysfs_thermal (lnk_file (read getattr)))' \
        >> "$WORK_DIR/system/system/etc/selinux/plat_sepolicy.cil"
fi

if ! grep -qF 'mount tmpfs tmpfs /metadata' "$WORK_DIR/system/system/etc/init/hw/init.rc"; then
    sed -i '/^on early-init$/a\    mkdir /metadata 0755 root root\n    mount tmpfs tmpfs /metadata mode=0755,uid=0,gid=0\n    restorecon_recursive /metadata' \
        "$WORK_DIR/system/system/etc/init/hw/init.rc"
fi

if ! grep -qxF 'import /vendor/ueventd.rc' "$WORK_DIR/system/system/etc/ueventd.rc"; then
	printf '\nimport /vendor/ueventd.rc\n' >> "$WORK_DIR/system/system/etc/ueventd.rc"
fi

sed -i '/^[[:space:]]*wait_for_prop bpf\.progs_loaded 1[[:space:]]*$/d' \
    "$WORK_DIR/system/system/etc/init/netbpfload.rc"

# Tethering netbpfload refuses the 5.4-reporting kernel (25Q4 needs 5.10); run a gate-patched copy from /system
NBL_TMP="$(mktemp -d)"
unzip -p "$WORK_DIR/system/system/apex/com.google.android.tethering_compressed.apex" original_apex > "$NBL_TMP/original.apex" || exit 1
unzip -p "$NBL_TMP/original.apex" apex_payload.img > "$NBL_TMP/payload.img" || exit 1
7z e -y "$NBL_TMP/payload.img" bin/netbpfload -o"$NBL_TMP" > /dev/null || exit 1
python3 - "$NBL_TMP/netbpfload" "$WORK_DIR/system/system/bin/netbpfload_s10" <<'EOF' || exit 1
import struct, sys
data = bytearray(open(sys.argv[1], "rb").read())
def words(*w): return struct.pack("<%dI" % len(w), *w)
patches = [
    # 25Q4 requires 5.10: tbz w10, #0 -> b past the error
    (words(0x3944914a, 0x360000ca, 0xb0ffffc1), words(0x3944914a, 0x14000006, 0xb0ffffc1)),
    # 26Q3 requires 5.15: tbz w8, #0 -> b past the error
    (words(0x3944a108, 0x36000128, 0xb0ffffc1), words(0x3944a108, 0x14000009, 0xb0ffffc1)),
    # BPF objects stay in the APEX; drop the object-vs-executable same-device check
    (words(0xeb05009f, 0x54002141, 0xf9401be1), words(0xeb05009f, 0xd503201f, 0xf9401be1)),
]
for old, new in patches:
    if data.count(old) != 1:
        sys.exit("netbpfload gate not found exactly once: " + old.hex())
    i = data.find(old)
    data[i:i + len(old)] = new
open(sys.argv[2], "wb").write(data)
EOF
7z x -y "$NBL_TMP/payload.img" 'javalib/*' -o"$NBL_TMP" > /dev/null || exit 1
baksmali d -a 34 --ac false --di false -l -j 4 -o "$NBL_TMP/smali" "$NBL_TMP/javalib/service-connectivity.jar" || exit 1
for connectivity_patch in "$MODPATH/connectivity/"*.patch; do
    git apply --unsafe-paths --directory="$NBL_TMP/smali" "$connectivity_patch" || exit 1
done
smali a -a 34 -j 4 -o "$NBL_TMP/classes.dex" "$NBL_TMP/smali" || exit 1
zip -q -j "$NBL_TMP/javalib/service-connectivity.jar" "$NBL_TMP/classes.dex" || exit 1
mkdir -p "$NBL_TMP/system/framework"
mv "$NBL_TMP/javalib" "$NBL_TMP/system/framework/s10-connectivity-javalib"
ADD_TO_WORK_DIR "$NBL_TMP" "system" "system/framework/s10-connectivity-javalib" 0 0 755 "u:object_r:system_file:s0"
for connectivity_file in "$WORK_DIR/system/system/framework/s10-connectivity-javalib/"*; do
    SET_METADATA "system" "system/framework/s10-connectivity-javalib/${connectivity_file##*/}" 0 0 644 "u:object_r:system_file:s0"
done
rm -rf "$NBL_TMP"
SET_METADATA "system" "system/bin/netbpfload_s10" 0 2000 750 "u:object_r:bpfloader_exec:s0"
if ! grep -q '^service bpfloader_s10 ' "$WORK_DIR/system/system/etc/init/netbpfload.rc"; then
    sed -i 's/^\([[:space:]]*\)exec_start bpfloader$/\1exec_start bpfloader_s10/' "$WORK_DIR/system/system/etc/init/netbpfload.rc"
    cat >> "$WORK_DIR/system/system/etc/init/netbpfload.rc" <<'EOF'

service bpfloader_s10 /system/bin/netbpfload_s10
    disabled
    capabilities CHOWN SYS_ADMIN NET_ADMIN SYSLOG
    group root graphics network_stack net_admin net_bw_acct net_bw_stats net_raw system
    user root
    file /dev/kmsg w
    rlimit memlock 1073741824 1073741824
    oneshot
EOF
fi

# 4.14 lacks Android 17 netd BPF support; skip libnetd_updatable_init and tolerate BandwidthController failure
python3 - "$WORK_DIR/system/system/bin/netd" <<'EOF' || exit 1
import struct, sys
path = sys.argv[1]
data = bytearray(open(path, "rb").read())
def words(*w): return struct.pack("<%dI" % len(w), *w)
NOP, MOV_W0_WZR, RET = 0xd503201f, 0x2a1f03e0, 0xd65f03c0
patches = [
    # main: bl libnetd_updatable_init; cbnz w0, fail
    (words(0x940193fa, 0x35000320), words(MOV_W0_WZR, 0x35000320)),
    # oneshot main: tail call libnetd_updatable_init(cgroup path) -> return 0
    (words(0x90fffbe0, 0x91133400, 0x910bc3ff, 0xa9434ff4, 0xf9400bfc, 0xa94257f6, 0xa8c47bfd, 0xd50323bf, 0x14019424),
     words(MOV_W0_WZR, NOP, 0x910bc3ff, 0xa9434ff4, 0xf9400bfc, 0xa94257f6, 0xa8c47bfd, 0xd50323bf, RET)),
    # Controllers::init: cbnz w0, "Failed to initialize BandwidthController" exit(2)
    (words(0x97ffc5c2, 0x35003aa0, 0x940130f2), words(0x97ffc5c2, NOP, 0x940130f2)),
]
for old, new in patches:
    if data.count(new) == 1 and data.count(old) == 0:
        continue
    if data.count(old) != 1:
        sys.exit("netd patch site not found exactly once: " + old.hex())
    i = data.find(old)
    data[i:i + len(old)] = new
open(path, "wb").write(data)
EOF

DELETE_FROM_WORK_DIR "system" "system/bin/fabric_crypto"
DELETE_FROM_WORK_DIR "system" "system/etc/init/fabric_crypto.rc"
DELETE_FROM_WORK_DIR "system" "system/etc/vintf/manifest/fabric_crypto_manifest.xml"
DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.security.fkeymaster-V1-cpp.so"
DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.security.fkeymaster-V1-ndk.so"

# vendor prop 우회 치환 (위 기기 정보 블록 참고)
# legacy32/stage-runtime.sh가 vendor/lib/s10-runtime32와 32비트 서비스를 추가한 뒤에 실행해야 그 파일들도 치환됨
python3 "$MODPATH/redirect_vendor_props.py" \
    --keep "bin/hw/wpa_supplicant" \
    --keep "lib/libexynoscamera3.so" \
    --keep "lib/s10-runtime32/libexynoscamera3.so" \
    --keep "lib/libjpegencoder_sw.unifunc.so" \
    "$WORK_DIR/vendor" \
    "ro.product.model=ro.d1xks.p.model" \
    "ro.product.name=ro.d1xks.p.name" \
    "ro.product.device=ro.d1xks.p.device" \
    "ro.build.flavor=ro.d1xks.flavor" \
    "ro.build.product=ro.d1xks.product" \
    "ro.product.vendor.model=ro.d1xks.p.vendor.model" \
    "ro.product.vendor.name=ro.d1xks.p.vendor.name" \
    "ro.product.vendor.device=ro.d1xks.p.vendor.device" \
    "ro.vendor.build.fingerprint=ro.d1xks.vendor.fingerprint" || exit 1
