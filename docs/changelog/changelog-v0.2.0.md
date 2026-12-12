# v0.2.0 변경 기록

## 요약

- 버전: v0.2.0 (8차 빌드, 2026-12-09 23:55 시작, 성공, 분류 기능)
- 한국 CSC(KOO) 적용: SKC, KTC, LUC 통신사 설정 포함, 통화 녹음 허용
- 첫 부팅 루프(오디오, 이모지 폰트) 해결이 설치 파일에 반영
- 파티션이 작으면 설치가 중단되어 잘못된 설치 방지

## 변경 사항

- [enhance] csc: TARGET_CSC_FIRMWARE로 prism/optics 교체
- [enhance] gen_config_file.sh: TARGET_CSC_FIRMWARE 기록
- [enhance] config.sh: SM-S721N/KOO 추가 펌웨어
- [bugfix] audio HAL 6.0 모듈, vendor manifest 4줄
- [bugfix] emoji_95: fonts_95 하드링크 해제 후 복사
- [bugfix] updater-script: 용량 검사 `$` 이스케이프 수정
- [bugfix] prepare-policies.py: siop_default DEX 줄 삭제

## 추후 계획

- [bugfix] 해상도 메뉴 오류(QHD+ 표시, 재부팅 후 560 dpi) 수정
