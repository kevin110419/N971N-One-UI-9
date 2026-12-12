# v1.2.0 변경 기록

## 요약

- 버전: v1.2.0 (16차 빌드, 2026-12-11 11:43 시작, 성공, 분류 기능)
- 기기 정보 Galaxy S24 FE(SM-S721N) 표시, Play 스토어 기기 이름 Galaxy S24 FE
- 설치 파일 사용 안 함 (32비트 vendor 라이브러리 8곳 처리 누락), 소스 커밋과 태그 없음

## 변경 사항

- [enhance] build.prop 기기 식별값 SM-S721N, r12s
- [enhance] 파티션별 fingerprint, PDA S721NKSUFEZJB
- [enhance] redirect_vendor_props.py: ro.d1xks.* 치환
- [enhance] plat_property_contexts에 ro.d1xks. 추가
- [enhance] sff.sh: BRAND_NAME 변경, FCC_ID 삭제
- [enhance] csc: SAOMC 치환을 표시 모델 기준으로
- [info] 누락: s10-runtime32 치환 8곳

## 추후 계획

- [bugfix] vendor prop 치환을 customize.sh 맨 끝으로 이동
