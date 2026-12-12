# v1.0.0 변경 기록

## 요약

- 버전: v1.0.0 (12차 빌드, 2026-12-10 16:19 시작, 성공, 맨 앞 자리 사용자 지정)
- 보안 폴더 생성 가능
- 향상된 데이터 보호 메뉴의 "루팅된 기기" 안내 없음 (E2EE 자체는 Knox Matrix 응답 없음으로 불가)
- 소스: 커밋 `e7b5c5d`, 태그 `v1.0.0`. 12차 zip과 차이는 KmxService 패치 제외뿐

## 변경 사항

- [enhance] services.jar checkDeviceIntegrity → true
- [enhance] services.jar isDeviceRootKeyInstalled → true
- [enhance] services.jar isRootedDevice → false
- [enhance] CrewSpoof: SCPM에만 ro.build.type=eng
- [info] GitHub 비공개 저장소 d1xks-oneui9 발행

## 추후 계획

- [bugfix] KmxService 크래시 (12차 zip의 smali 패치)
- [bugfix] 후면 4K 60fps 프레임 손실 확인
- [info] SensorService ENOSYS 등록 중단 영향 확인
