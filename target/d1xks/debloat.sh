#
# d1xks 전용 debloat 목록
# - unica/patches/debloat/customize.sh가 unica, platform 목록 다음에 source
# - 파티션 이름과 앞쪽 슬래시 없이 기록 (unica/debloat.sh 규칙과 같음)
#

# Samsung FOTA (com.wssyncmldm): OTA 기능 불필요 (사용자 결정 2026-12-12)
# - 제거 시 unica/patches/fota는 FotaAgent.apk가 없어 건너뜀, s10-app-overrides/FotaAgent.apk도 생성 안 됨
# - 설정 '소프트웨어 업데이트' 항목은 패키지가 없으면 숨김 (TopLevelSoftwareUpdatePreferenceController)
# - privapp-permissions-com.wssyncmldm.xml은 unica/debloat.sh에서 이미 제거
# - OneROM 업데이트 확인 앱(io.onerom.tracker)은 mods 단계에서 추가되어 여기서 못 지움: unica/mods/tracker/disable로 제외
SYSTEM_DEBLOAT+="
system/etc/sysconfig/preinstalled-packages-com.wssyncmldm.xml
system/priv-app/FotaAgent
"

# Samsung 보증 및 케어 (com.samsung.android.warrantycare): 사용자 결정 2026-12-12
# - 설정 '보증 및 케어' 항목은 패키지가 없으면 숨김 (TopLevelWarrantyAndCarePreferenceController, hasPackage)
# - 휴대전화 정보 > 법률 정보 > 표준 제한 보증은 SafetyInformation 담당이라 영향 없음
SYSTEM_DEBLOAT+="
system/etc/default-permissions/default-permissions-com.samsung.android.warrantycare.xml
system/etc/permissions/privapp-permissions-com.samsung.android.warrantycare.xml
system/etc/sysconfig/preinstalled-packages-com.samsung.android.warrantycare.xml
system/etc/sysconfig/warrantycare_app_link.xml
system/priv-app/WarrantyCare
"
