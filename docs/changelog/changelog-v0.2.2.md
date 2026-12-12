# v0.2.2 변경 기록

## 요약

- 버전: v0.2.2 (10차 빌드, 2026-12-10 13:12 시작, 성공, 분류 수정)
- 일상 사용 중 프레임 드랍 개선
- Widevine DRM 등 32비트 vendor 서비스 동작
- 설정의 화면 해상도 항목 제거

## 변경 사항

- [enhance] task_profiles: 순정 schedtune + donor cpu
- [enhance] init.d1xks-schedtune.rc: stune 그룹 생성
- [bugfix] legacy32: widevine, iva, cas, wvkprov 추가
- [enhance] ro.hwui.use_vulkan false, 기본 skiagl
- [enhance] init.d1xks-hwui.rc: Vulkan 토글 부팅 반영
- [bugfix] SecSettings 0001 해상도 항목 부분 삭제
- [bugfix] SecSettings 0002 해상도 라벨 패치 제거

## 추후 계획

- [enhance] Samsung Cloud 동기화(E2EE) 차단 해결
