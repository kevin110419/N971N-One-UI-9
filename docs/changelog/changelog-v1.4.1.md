# v1.4.1 변경 기록

## 요약

- 버전: v1.4.1 (20차 빌드, 2026-12-13 11:14 시작, 성공, 분류 수정)
- Quick Share 보내기 화면에 주변 기기 표시. '퀵 셰어 연결' 사용 설정 안내 문구 사라짐
- 설치 파일 `OneROM_Delta_9.0.1.1_20261213_d1xks-sign.zip` (19차 대비 약 5.1 MB 증가). 소스: 커밋 `398e2c3`, 태그 `v1.4.1`
- 시험용 KernelSU 모듈 `d1xks AllShareAware test`는 이 버전 설치 후 삭제

## 변경 사항

- [bugfix] AllShareAware(aware.service) debloat 제외
- [info] 9820 목록 복사본 항목(업스트림 383c548)
- [info] 원인: aware.service 없음, ShareAgentNotEnabled
- [info] KernelSU 모듈로 /system/app 재현 시험 통과
- [info] Issue #9 등록, 실기기 확인 후 완료

## 추후 계획

- [info] 20차 설치 후 Quick Share 송수신 재확인
- [info] 설치 후 시험용 모듈 d1xks_aware_test 삭제
- [info] 9820 복사 debloat 목록의 다른 순정 기능 앱 점검
- [info] data 유지 설치 시 스토어 업데이트본 앱 잔존 가능
- [enhance] 나머지 debloat 후보 선택 (점검 결과 기준)
- [enhance] GOS 롬 제거(debloat) 여부 결정
- [bugfix] 슈퍼 슬로우 저장 중 표시 고정 (Issue #4, 현 상태 유지)
- [bugfix] libImageTagger 순정 파일 유지 여부 (Issue #5)
- [bugfix] faceservice, kmxservice, 자녀 보호 메뉴 크래시 원인
- [bugfix] data 유지 설치 서명 기록 문제 재발 방지 검토
- [info] SensorService ENOSYS, top-app boost 0 확인
- [info] README 상태 줄, 준비물 zip 이름과 SHA-256 갱신
