# v1.3.0 변경 기록

## 요약

- 버전: v1.3.0 (18차 빌드, 2026-12-12 13:42 시작, 성공, 분류 기능)
- 고부하, 충전 중 CPU/GPU 제한 시작 온도가 38 °C에서 41 °C로 늦춰짐
- 온도 앱에서 기기 온도 센서 읽기 가능 (실기기 확인 전)
- KernelSU-Next 모듈 동작 커널이 롬 설치 파일에 처음 포함 (관리자 앱 v3.4.2 필요)
- 기기 정보 Galaxy S24 FE 값이 모든 파티션에서 같음
- 설치 파일 `OneROM_Delta_9.0.1.1_20261212_d1xks-sign.zip`. 소스: 커밋 `6985939`, 태그 `v1.3.0`

## 변경 사항

- [enhance] siop_model AP LRP temp 350:410:460:500
- [enhance] 첫 제한 단계 CPU 1,820, GPU 572 MHz
- [enhance] 시나리오 37 °C 이상 LRP 단계 +3 °C
- [enhance] sepolicy: 앱 sysfs_thermal 읽기 허용
- [bugfix] system_ext build.prop 기기 정보 S721N
- [bugfix] vendor_dlkm build.prop 기기 정보 S721N
- [update] 롬 zip에 v1.2.2 커널(KSU 33314) 반영
- [info] siop_hotter_46C 모듈은 롬에 미포함

## 추후 계획

- [info] 18차 실기기 설치, 온도 앱 표시 확인
- [info] 41 °C 이상 지속 부하에서 SIOP 단계와 해제 재확인
- [enhance] 모듈 siop_hotter_46C Release 배포 (실기기 `ro.boot.em.model` 확인, 커밋 허락 대기)
- [enhance] GOS 롬 제거(debloat) 여부 결정
- [bugfix] 슈퍼 슬로우 저장 중 표시 고정 (Issue #4, 현 상태 유지)
- [bugfix] libImageTagger 순정 파일 유지 여부 (Issue #5)
- [bugfix] faceservice, kmxservice FabricCrypto, 설정 자녀 보호 메뉴 크래시 원인
- [bugfix] data 유지 설치 서명 기록 문제 재발 방지 검토
- [info] SensorService ENOSYS, top-app schedtune.boost 0 확인
- [info] README 상태 줄, 준비물 zip 이름과 SHA-256 갱신
