# v0.1.5 변경 기록

## 요약

- 버전: v0.1.5 (6차 빌드, 2026-12-09 14:01 시작, 성공, 분류 수정)
- 첫 설치 가능 빌드: `OneROM_Delta_9.0.1.1_20261209_d1xks-sign.zip`
- CPU, GPU 클럭과 전압이 순정과 같음 (오버클럭, 언더볼트 없음)
- 충전, 발열 제어가 순정 Note10 5G 방식으로 동작

## 변경 사항

- [bugfix] emoji_95: 심볼릭 링크도 file_context 추가
- [info] siop_model: 순정 siop_davinci1x_exynos9820
- [info] prepare-policies.py: siop_model 원본 바이트 사용
- [info] 커널: 오버클럭/언더볼트 커밋 12개 역적용
- [info] 커널 build.sh: forOC GPU 테이블 적용 해제
- [info] dtbo.img: 순정 파일 그대로
- [info] d2s thermal/power/health HAL 24개 제거

## 추후 계획

- [info] siop_default, ssrm_default의 순정/donor 선택
- [info] 실기기 설치와 첫 부팅 확인
