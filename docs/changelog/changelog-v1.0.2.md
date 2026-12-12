# v1.0.2 변경 기록

## 요약

- 버전: v1.0.2 (14차 빌드, 2026-12-11 01:36 시작, 성공, 분류 수정)
- 후면 4K 60fps 동영상 프레임 손실 해결
- 배율 버튼 0.5x, 1x, 2x로 정리, 없는 5x 렌즈 버튼 삭제
- 먼 피사체에서 2배 줌 시 망원 렌즈 전환 (가까운 피사체는 광각 유지, 순정과 같은 동작)
- Issue #3 닫음. 소스: 커밋 `d4412c4`, 태그 `v1.0.2`

## 변경 사항

- [bugfix] 4K 60fps vdis false (순정 값)
- [bugfix] BACK_TELE_CAMERA_ZOOM_LEVEL 3.0 → 2.0
- [bugfix] 두 번째 망원 키 3개 삭제

## 추후 계획

- [bugfix] 슈퍼 슬로우 모션: 앱 240fps 요청을 60fps로 (#4)
- [enhance] 카메라 촬영음 켜기/끄기 (사용자 요청)
- [bugfix] libImageTagger 순정 파일 유지 여부 (#5)
- [bugfix] faceservice 크래시(libImageCropper) 원인 확인
