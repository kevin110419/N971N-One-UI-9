# v1.1.0 변경 기록

## 요약

- 버전: v1.1.0 (15차 빌드, 2026-12-11 10:02 시작, 성공, 분류 기능)
- 카메라 설정에서 촬영음 켜기/끄기 (한국 강제 촬영음 해제, 무음/진동 모드면 재생 안 함)
- 슈퍼 슬로우 모션 진입 가능 (녹화 버튼 후 중단 불가, 알려진 문제)
- 소스: 커밋 `325df26`, 태그 `v1.1.0`

## 변경 사항

- [enhance] SamsungCamera 0001 촬영음 smali 패치 추가
- [enhance] SUPPORT_SHUTTER_SOUND_MENU 모든 국가 true
- [enhance] 강제 촬영음 플래그 항상 false
- [bugfix] SUPER_SLOW_MOTION_RECORDING_FPS 60 추가

## 추후 계획

- [bugfix] 슈퍼 슬로우 저장 중 표시 고정 (현 상태 유지 결정)
- [enhance] 기기 정보를 SM-S721N으로 변경 (사용자 결정)
