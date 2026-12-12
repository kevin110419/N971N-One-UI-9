# v0.1.6 변경 기록

## 요약

- 버전: v0.1.6 (7차 빌드, 2026-12-09 15:02 시작, 성공, 분류 수정)
- 발열 제어 기본 정책이 순정 기준 (온도 기준만 Galaxy S24 FE 값)
- 실기기 설치 결과: 부팅 루프 2회, 기기에서 직접 고친 뒤 첫 부팅 성공

## 변경 사항

- [info] merge_default_temps.py: 순정 + donor temp
- [info] siop_default: temp 10개 donor 값으로 교체
- [info] ssrm_default: 교체 0개 (순정과 같음)
- [info] prepare-policies.py: dvfs/ 기본 정책 우선

## 추후 계획

- [bugfix] audio HAL 5.0 선언으로 인한 부팅 루프 수정
- [bugfix] 이모지 폰트 하드링크로 인한 부팅 루프 수정
- [bugfix] updater-script system 용량 검사 구문 오류 수정
- [bugfix] SDHMS DEX 항목 크래시 수정
- [enhance] 한국 CSC 적용 (사용자 요청)
