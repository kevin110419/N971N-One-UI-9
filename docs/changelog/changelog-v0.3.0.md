# v0.3.0 변경 기록

## 요약

- 버전: v0.3.0 (11차 빌드, 2026-12-10 14:59 시작, 성공, 분류 기능)
- Samsung Cloud 동기화 차단 해제 (knoxpatch One UI 9 포팅)
- Knox Matrix 구성 요소 유지

## 변경 사항

- [enhance] deknox: Knox Matrix 삭제 10줄 주석 처리
- [enhance] knoxpatch: disable, 구 smali 패치 삭제
- [enhance] knoxpatch: SMALI_PATCH 12개 (메서드 매칭)
- [enhance] isVerifiableIntegrity → true
- [enhance] KmxService RootOfTrust 판정 패치 11개
- [enhance] ro.config.iccc_version 삭제
- [enhance] wlan.wfd.hdcp=disable

## 추후 계획

- [enhance] 보안 폴더, 향상된 데이터 보호 "루팅된 기기" 차단 해결
- [bugfix] KmxService 재서명 크래시 처리 방향 결정
- [info] top-app schedtune.boost 0 원인 확인
