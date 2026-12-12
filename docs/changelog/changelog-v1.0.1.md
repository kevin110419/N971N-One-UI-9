# v1.0.1 변경 기록

## 요약

- 버전: v1.0.1 (13차 빌드, 2026-12-10 17:23 시작, 성공, 분류 수정)
- KmxService 반복 크래시 해결
- 이전 빌드 위에 data를 유지해 설치하면 크래시가 남아 data 초기화 필요
- 소스: 커밋 `c68a988`, 태그 `v1.0.1` (소스는 v1.0.0과 같음)

## 변경 사항

- [bugfix] knoxpatch: KmxService SMALI_PATCH 11개 삭제
- [bugfix] KmxService.apk: donor 원본, 재서명 없음
- [info] 확인: data 유지 시 PMS 서명 기록 재사용

## 추후 계획

- [bugfix] camera-feature.xml 불일치 (Issue #3)
- [bugfix] 슈퍼 슬로우 모션 크래시 (Issue #4)
- [bugfix] snap-service 크래시 (Issue #5)
- [bugfix] data 유지 설치 서명 기록 문제 재발 방지 검토
- [info] TWRP `twrp sideload` 설치 결과 미표시 현상
