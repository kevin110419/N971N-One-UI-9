# siop_hotter_46C 설치 스크립트 (KernelSU install_module이 압축 해제 뒤 실행)

# 대상 확인: OneROM One UI 9 d1xks(SM-N971N) 전용
# - ro.boot.em.model: 부트로더가 넘겨주는 실제 기기 모델. 롬이 바꾸는 ro.product.* 값과 달리 원래 모델이 남음
# - /system/etc/s10-sdhms/siop_model: 이 롬이 SDHMS 정책을 읽는 위치. 정책은 SM-N971N SIOP 모델 이름으로 암호화돼 다른 기기에서는 쓸 수 없음
if [ "$(getprop ro.boot.em.model)" != "SM-N971N" ]; then
    abort "! SM-N971N 전용 모듈 (이 기기: $(getprop ro.boot.em.model))"
fi
if [ ! -f /system/etc/s10-sdhms/siop_model ]; then
    abort "! OneROM One UI 9 d1xks 롬 전용 모듈 (/system/etc/s10-sdhms/siop_model 없음)"
fi

# 덮어쓸 파일 권한과 SELinux 레이블을 원래 파일과 같게 지정
set_perm_recursive "$MODPATH/system" 0 0 0755 0644 u:object_r:system_file:s0

# GOS(Game Optimizing Service) 제거 선택
# - 볼륨 위: 제거, 볼륨 아래: 유지, 10초 동안 입력이 없으면 유지
# - 제거는 KernelSU의 REMOVE 목록으로 처리: 설치 스크립트가 customize.sh 실행 뒤
#   $MODPATH/system/priv-app/GameOptimizingService 자리에 화이트아웃(문자 장치 0:0)을 만들고,
#   overlayfs가 이 화이트아웃으로 원래 /system/priv-app/GameOptimizingService 폴더를 가림
# - 모듈을 지우거나 끄면 GOS가 다시 보임
GOS_DIR=/system/priv-app/GameOptimizingService

# getevent -lq: 키 입력을 이름(KEY_VOLUMEUP 등)으로 출력, 장치 정보는 생략
# timeout 10: 10초가 지나면 getevent를 끝내 grep 결과가 비게 됨
wait_volume_key() {
    timeout 10 /system/bin/getevent -lq 2>/dev/null | grep -m 1 -E 'KEY_VOLUME(UP|DOWN) +DOWN'
}

ui_print " "
ui_print "- GOS(Game Optimizing Service) 제거 여부"
ui_print "  볼륨 위: 제거 / 볼륨 아래: 유지"
ui_print "  10초 동안 입력이 없으면 유지"
KEY=$(wait_volume_key)
case "$KEY" in
    *KEY_VOLUMEUP*)
        ui_print "- 선택: GOS 제거 ($GOS_DIR)"
        REMOVE="$GOS_DIR"
        # 모듈 목록에서 GOS 제거 상태를 알 수 있도록 설명 끝에 표시
        sed -i 's/^description=.*/& [GOS removed]/' "$MODPATH/module.prop"
        ;;
    *KEY_VOLUMEDOWN*)
        ui_print "- 선택: GOS 유지"
        ;;
    *)
        ui_print "- 입력 없음: GOS 유지"
        ;;
esac
ui_print " "
