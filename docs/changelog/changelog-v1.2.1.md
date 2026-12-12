# v1.2.1 변경 기록

## 요약

- 버전: v1.2.1 (17차 빌드, 2026-12-11 12:35 시작, 성공, 분류 수정)
- 기기 정보 Galaxy S24 FE 표시 (v1.2.0 기능, 실기기 확인)
- 카메라, 통신, 지문, GPS, Widevine은 순정 Note10 5G 값으로 동작
- 소스: 커밋 `479f9ec`, 태그 `v1.2.1`

## 변경 사항

- [bugfix] vendor prop 치환 호출을 맨 끝으로 이동
- [info] vendor prop 치환 51곳 (s10-runtime32 8곳)

## 추후 계획

- [bugfix] system_ext, vendor_dlkm 기기 정보 누락 수정
- [enhance] SIOP 임계 온도 상향 (Issue #6)
- [enhance] 온도 앱 sysfs_thermal 읽기 규칙
- [bugfix] KernelSU-Next 모듈 미동작 (Issue #7)
