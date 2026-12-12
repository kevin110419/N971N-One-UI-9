# v1.2.2 변경 기록

## 요약

- 버전: v1.2.2 (롬 빌드 없음, 커널 빌드 2026-12-12 01:04 시작, 성공, 분류 수정)
- KernelSU-Next 모듈 동작 (부팅 단계 실행), 관리자 앱 v3.4.2 필요
- 롬 설치 파일 미반영 (boot.img만 실기기 확인)
- 소스: 커밋 `49b7ffc`, 태그 `v1.2.2`. Issue #7 닫음

## 변경 사항

- [update] KernelSU-Next legacy 465490a2 (33314)
- [info] KernelSU-Next UAPI 5 (관리자 v3.4.2)
- [bugfix] fs/stat.c newfstat에 ksu 훅 추가
- [bugfix] kernel/ boot.img, SHA256SUMS 갱신
- [info] d1xks-ksu-newfstat-hook.patch 추가
- [info] 커널 소스: 9820_kernel 로컬 커밋 c8986484

## 추후 계획

- [bugfix] 다음 롬 빌드에 v1.2.2 커널 반영
- [enhance] SIOP 35/41/46/50 °C 반영 (Issue #6, 커밋 `dc2dc88`, 빌드 전)
- [bugfix] system_ext, vendor_dlkm 기기 정보 (소스 반영, 미커밋)
- [enhance] 온도 앱 sysfs_thermal 읽기 규칙 (소스 반영, 미커밋)
- [enhance] 모듈 siop_hotter_46C Release 배포 (실기기 `ro.boot.em.model` 확인, 커밋 허락 대기)
- [enhance] GOS 롬 제거(debloat) 여부 결정
- [bugfix] 슈퍼 슬로우 저장 중 표시 고정 (Issue #4, 현 상태 유지)
- [bugfix] libImageTagger 순정 파일 유지 여부 (Issue #5)
- [bugfix] faceservice, kmxservice FabricCrypto, 설정 자녀 보호 메뉴 크래시 원인
- [bugfix] data 유지 설치 서명 기록 문제 재발 방지 검토
- [info] SensorService ENOSYS, top-app schedtune.boost 0 확인
- [info] README 상태 줄, 준비물 zip 이름과 SHA-256 갱신
