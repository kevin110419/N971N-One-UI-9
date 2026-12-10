# KnoxPatch - One UI 9 포팅본 (salvogiangri/UN1CA sixteen 기반)
#
# 목적: 잠금 해제 기기를 "루팅/비정상"으로 판정해 기능을 막는 Knox 무결성 검사를 우회.
#       대상은 보안 폴더 생성 화면과 향상된 데이터 보호 메뉴 진입.
#
# 원리: 판정 근거는 TEE가 서명한 키 증명 인증서의 Integrity Status/RootOfTrust라
#       prop 스푸핑(rezetprop)으로는 못 바꿈. 그래서 판정 메서드의 반환값을 정상으로 고정.
#
# 제외: KmxService(Knox Matrix) smali 패치는 넣지 않음(2026-12-10 실기기 확인).
#       - apk를 디코드/재빌드하면 AOSP 테스트 키로 재서명되어 Samsung 플랫폼 서명을 잃고,
#         hidden API가 app 도메인으로 막혀 부팅 시 크래시(KmxServiceReceiver NPE) 발생
#       - Samsung Cloud E2EE는 서버가 fabric key를 요구하고(rcode 40305002), fabric key는
#         vendor fkeymaster HAL과 TEE 앱("FbCkmR")이 필요한데 Note10에는 없음. 패치로 해결 불가
#       - KmxService 자체는 deknox가 유지(Samsung Cloud KmxSdk의 SAK UID 대체 경로에 사용)
#
# 범위: Samsung Pass, Wallet용 패치와 키스토어 ICD 증명 재작성(services.jar 7-파일 git 패치)은 제외.
#       보안 폴더 진입 차단(services.jar DarManagerService/StorageManagerService)은 포함.
#       향상된 데이터 보호 메뉴(SCPM)의 루팅 판정 우회는 appspoof의 CrewSpoof가 담당
#       (platform/exynos9825/patches/appspoof/port_appspoof.py, SCPM 프로세스에만 ro.build.type=eng).
#       모든 패치는 메서드 시그니처로 매칭하는 SMALI_PATCH라 버전 변화에 비교적 견고함.
#
# 참고: 클래스가 들어가는 dex(smali/ vs smali_classesN/)는 apk 버전마다 다름. 경로를
#       하드코딩하지 않고 디코드 후 실제 디렉터리를 찾아서 넘김.

# 디코드된 apk/jar 안에서 클래스의 실제 smali 경로를 찾음 (예: smali_classes2/com/.../X.smali)
KP_FIND() {
    # $1 = 디코드 루트, $2 = com/ 아래 클래스 경로(확장자 제외)
    (cd "$1" && ls smali*/"$2".smali 2> /dev/null | head -1)
}

# 키스토어 증명 파라미터가 무결성 검증 가능으로 보고
KSU_JAR="system/framework/samsungkeystoreutils.jar"
DECODE_APK "system" "$KSU_JAR"
KSU_DIR="$APKTOOL_DIR/system/framework/samsungkeystoreutils.jar"
APS="$(KP_FIND "$KSU_DIR" "com/samsung/android/security/keystore/AttestParameterSpec")"
if [ -n "$APS" ]; then
    SMALI_PATCH "system" "$KSU_JAR" "$APS" "return" 'isVerifiableIntegrity()Z' 'true'
fi

# 보안 폴더: 생성 화면(WelcomeViewModel.isCompromisedDevice)이 DarManagerService의
# isKnoxKeyInstallable(→ checkDeviceIntegrity)과 isDeviceRootKeyInstalled를 확인함.
# checkDeviceIntegrity는 TEE가 서명한 증명 인증서의 Integrity Status(TrustBoot, Warranty)를
# 읽으므로 잠금 해제 기기에서는 항상 false. 판정 메서드의 반환값을 정상으로 고정.
# StorageManagerService.isRootedDevice는 flash.locked 값과 su 파일 존재로 루팅 여부를 판정.
SVC_JAR="system/framework/services.jar"
DECODE_APK "system" "$SVC_JAR"
SVC_DIR="$APKTOOL_DIR/system/framework/services.jar"
S="$(KP_FIND "$SVC_DIR" "com/android/server/knox/dar/DarManagerService")"
if [ -n "$S" ]; then
    SMALI_PATCH "system" "$SVC_JAR" "$S" "return" 'checkDeviceIntegrity([Ljava/security/cert/Certificate;)Z' 'true'
    SMALI_PATCH "system" "$SVC_JAR" "$S" "return" 'isDeviceRootKeyInstalled()Z' 'true'
else
    LOGW "DarManagerService not found in services.jar, Secure Folder patch skipped"
fi
S="$(KP_FIND "$SVC_DIR" "com/android/server/StorageManagerService")"
if [ -n "$S" ]; then
    SMALI_PATCH "system" "$SVC_JAR" "$S" "return" 'isRootedDevice()Z' 'false'
else
    LOGW "StorageManagerService not found in services.jar, isRootedDevice patch skipped"
fi

unset -f KP_FIND
unset KSU_JAR KSU_DIR APS SVC_JAR SVC_DIR S
