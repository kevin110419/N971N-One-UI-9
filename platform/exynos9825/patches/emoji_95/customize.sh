LOG_STEP_IN "- Installing One UI 9.5 optional emoji font (/system/fonts_95)"
rm -rf "$WORK_DIR/system/system/fonts_95"
mkdir -p "$WORK_DIR/system/system/fonts_95"
cp -al "$WORK_DIR/system/system/fonts/." "$WORK_DIR/system/system/fonts_95/"
# cp -al의 하드링크 위에 cp -f로 덮어쓰면 fonts/SamsungColorEmoji.ttf까지 바뀌므로 링크를 먼저 끊음
rm -f "$WORK_DIR/system/system/fonts_95/SamsungColorEmoji.ttf"
cp "$MODPATH/files/SamsungColorEmoji_95.ttf" "$WORK_DIR/system/system/fonts_95/SamsungColorEmoji.ttf"
SET_METADATA "system" "system/fonts_95" 0 0 755 "u:object_r:system_file:s0"
while IFS= read -r f; do
    rel="${f#$WORK_DIR/system/}"
    SET_METADATA "system" "$rel" 0 0 644 "u:object_r:system_file:s0"
# cp -al로 복사된 심볼릭 링크(DroidSans*.ttf -> Roboto-Regular.ttf)도 레이블이 없으면 e2fsdroid 실패
done < <(find "$WORK_DIR/system/system/fonts_95" \( -type f -o -type l \))
LOG_STEP_OUT
