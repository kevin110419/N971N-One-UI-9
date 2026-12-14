# v1.4.0 변경 기록

## 요약

- 버전: v1.4.0 (19차 빌드, 2026-12-12 14:47 시작, 성공, 분류 기능)
- 설정에서 '소프트웨어 업데이트' 항목 사라짐. 삼성·OneROM OTA 확인과 알림 없음
- 설정에서 '보증 및 케어' 항목 사라짐
- 휴대전화 정보 > 법률 정보 > 표준 제한 보증은 그대로 열림
- 설치 파일 `OneROM_Delta_9.0.1.1_20261212-1_d1xks-sign.zip` (18차 대비 약 14.9 MB 감소). 소스: 커밋 `620096e`, 태그 `v1.4.0`

## 변경 사항

- [function] target/d1xks/debloat.sh 신규 (기기 전용 목록)
- [function] FotaAgent(com.wssyncmldm) 제거
- [function] OneROMTracker 모듈 disable로 제외
- [function] WarrantyCare와 관련 xml 4개 제거
- [info] FOTA 패치·FotaAgent 앱 코드 오버라이드 생략
- [info] Issue #8 등록, 실기기 확인 후 완료

## 추후 계획

- [info] data 유지 설치 시 스토어 업데이트본 앱 잔존 가능
- [improve] 나머지 debloat 후보 선택 (점검 결과 기준)
- [improve] GOS 롬 제거(debloat) 여부 결정
- [bugfix] 슈퍼 슬로우 저장 중 표시 고정 (Issue #4, 현 상태 유지)
- [bugfix] libImageTagger 순정 파일 유지 여부 (Issue #5)
- [bugfix] faceservice, kmxservice FabricCrypto, 설정 자녀 보호 메뉴 크래시 원인
- [bugfix] data 유지 설치 서명 기록 문제 재발 방지 검토
- [info] SensorService ENOSYS, top-app schedtune.boost 0 확인
- [info] README 상태 줄, 준비물 zip 이름과 SHA-256 갱신
