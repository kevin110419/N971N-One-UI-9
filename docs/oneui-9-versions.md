# One UI 9 (d1xks) 버전

> 빌드 차수별 버전 기록. 저장소: github.com/kevin110419/d1xks-oneui9 (비공개), 브랜치 `d1xks`
> - 기준 결정: 2026-12-10 (사용자)

## 규칙
- 형식 `vX.Y.Z`. 빌드 한 차수에 버전 하나
- `Y`(가운데): 기능 추가 시 올림, `Z` 0으로
- `Z`(맨 뒤): 버그 수정 시 올림
- `X`(맨 앞): 사용자가 직접 정함. 12차 빌드를 `v1.0.0`으로 지정
- 태그는 빌드한 소스 상태의 커밋에 붙임. 빌드 전 변경은 태그 없이 커밋하고 다음 빌드에서 태그
- 1~11차는 git 이력이 없어(2026-12-09 16:45 `OneROM/.git` 삭제) 태그 없이 이 표로만 기록

## 버전 표

| 버전 | 빌드 | 시각 (KST) | 결과 | 분류 | 변경 |
|---|---|---|---|---|---|
| v0.1.0 | 1차 | 2026-12-09 12:57 | 실패 (product_feature HW mDNIe 패치) | 기능 | d1xks 대상 첫 빌드: `platform/exynos9825`, `target/d1xks`, KernelSU 커널 |
| v0.1.1 | 2차 | 2026-12-09 13:04 | 실패 (Hotspot Enhanced Open 패치) | 수정 | HW mDNIe 설정을 OneROM S10 값으로 변경 |
| v0.1.2 | 3차 | 2026-12-09 13:12 | 실패 (호스트 `d8` 없음) | 수정 | Hotspot WPA3/Enhanced Open `true` |
| v0.1.3 | 4차 | 2026-12-09 13:27 | 실패 (codecsolution `HEX_PATCH`) | 수정 | 빌드 환경: Android build-tools(`d8`) 설치. 소스 변경 없음 |
| v0.1.4 | 5차 | 2026-12-09 13:48 | 실패 (`e2fsdroid`, fonts_95 레이블) | 수정 | codecsolution 패턴을 d2s vendor 파일 기준으로 변경 |
| v0.1.5 | 6차 | 2026-12-09 14:01 | 성공 | 수정 | fonts_95 심볼릭 링크 메타데이터, SIOP 모델 순정, 커널 오버클럭/언더볼트 제거, thermal/power/health HAL 순정 |
| v0.1.6 | 7차 | 2026-12-09 15:02 | 성공 | 수정 | SIOP/SSRM 기본 정책: 순정 + donor 온도 |
| v0.2.0 | 8차 | 2026-12-09 23:55 | 성공 | 기능 | 한국 CSC 교체 기능(`TARGET_CSC_FIRMWARE`). 수정: audio HAL 6.0, 이모지 폰트 하드링크, system 용량 검사, SDHMS DEX |
| v0.2.1 | 9차 | 2026-12-10 00:20 | 성공 | 수정 | S10 다중 해상도 패치 제거 |
| v0.2.2 | 10차 | 2026-12-10 13:12 | 성공 | 수정 | 프레임 드랍: schedtune 복원, 32비트 vendor 서비스(Widevine, IVA, CAS), HWUI Vulkan 강제 해제. SecSettings 해상도 항목 제거 |
| v0.3.0 | 11차 | 2026-12-10 14:59 | 성공 | 기능 | knoxpatch One UI 9 포팅 (Samsung Cloud 동기화) |
| v1.0.0 | 12차 | 2026-12-10 16:19 | 성공 | 사용자 지정 | 보안 폴더, 향상된 데이터 보호 메뉴의 루팅 판정 우회 (services.jar 3개, SCPM `ro.build.type`) |
| v1.0.1 | 13차 | 2026-12-10 17:23 | 성공 | 수정 | KmxService smali 패치 제외 (12차 KmxService 크래시) |
| v1.0.2 | 14차 | 2026-12-11 01:36 | 성공 | 수정 | 카메라 `camera-feature.xml`: 후면 4K 60fps vdis 순정 값, 망원 배율 2.0, 두 번째 망원 키 제거 (Issue #3) |
| v1.1.0 | 15차 | 2026-12-11 10:02 | 성공 | 기능 | 카메라 촬영음 켜기/끄기(설정 스위치 표시, 한국 강제 촬영음 해제). 수정: 슈퍼 슬로우 녹화 fps 60 (Issue #4) |
| v1.2.0 | 16차 | 2026-12-11 11:43 | 성공 (zip 미사용) | 기능 | 기기 정보를 SM-S721N(Galaxy S24 FE 한국판)으로 변경, 순정 vendor 바이너리는 `ro.d1xks.*`로 순정 값 유지. s10-runtime32 치환 8곳 누락 |
| v1.2.1 | 17차 | 2026-12-11 12:35 | 성공 | 수정 | vendor prop 치환 호출을 customize.sh 맨 끝으로 이동(s10-runtime32 포함 51곳) |
| v1.2.2 | 롬 빌드 없음 (커널 빌드) | 2026-12-12 01:04 | 성공 (boot.img 실기기 확인) | 수정 | 커널: KernelSU-Next legacy `465490a2`(33314, UAPI 5), newfstat 수동 훅으로 init.rc 덧붙이기 복구 (Issue #7) |
| v1.3.0 | 18차 | 2026-12-12 13:42 | 성공 | 기능 | SIOP 제한 시작 온도 35/41/46/50 °C, 시나리오 37 °C 이상 단계 +3 °C (Issue #6). 수정: system_ext·vendor_dlkm 기기 정보 S721N, 일반 앱 sysfs_thermal 읽기 허용. 롬 zip에 v1.2.2 커널 처음 반영 |

- 시각: 빌드 시작 시각 (`oneui-9-progress.log`)
- 10차는 `--debug` 빌드 후 같은 소스로 릴리스 빌드를 다시 실행. 릴리스 빌드 시작 시각 기준
- v1.2.2는 사용자 결정(2026-12-12)으로 롬 빌드 없이 커널 수정에 버전 지정. 시각은 커널 빌드 시작 시각. 롬 zip 반영은 다음 롬 빌드

## 태그와 소스 상태
- `v1.0.0`: 커밋 시점 소스(사용자 결정). 12차 빌드 소스와의 차이는 KmxService smali 패치 제외(`unica/mods/knoxpatch/customize.sh`, `module.prop`, `unica/mods/deknox/customize.sh` 주석)뿐
  - 12차 zip에는 KmxService 패치 포함. 제외분은 13차부터 반영
- `v1.0.1`: 13차 빌드 소스. 소스는 `v1.0.0`과 같고 커밋은 문서 사본(`docs/`) 갱신뿐
- `v1.0.2`: 14차 빌드 소스. `v1.0.1` 대비 `target/d1xks/patches/camera/system/cameradata/camera-feature.xml`만 변경. 저장소 `README.md`(기능 상태 절)는 갱신 여부 결정 전이라 이 커밋에 포함하지 않음
- `v1.1.0`: 15차 빌드 소스. `v1.0.2` 대비 `target/d1xks/patches/camera/smali/system/priv-app/SamsungCamera/SamsungCamera.apk/0001-Shutter-sound-menu-without-forced-sound.patch` 추가, `camera-feature.xml`에 `SUPER_SLOW_MOTION_RECORDING_FPS=60` 추가. 저장소 `README.md`는 계속 커밋 제외
- `v1.2.0`: 태그 없음. 16차 빌드 소스는 커밋하지 않음(17차와 차이는 `redirect_vendor_props.py` 호출 위치뿐)
- `v1.2.1`: 17차 빌드 소스. `v1.1.0` 대비 `target/d1xks/patches/product_abilist/customize.sh`, `redirect_vendor_props.py`(신규), `target/d1xks/sff.sh`, `unica/mods/csc/customize.sh` 변경. 저장소 `README.md`는 계속 커밋 제외
- `v1.2.2`: 커밋 `49b7ffc`에 태그. `v1.2.1` 대비 `target/d1xks/kernel/`(`boot.img`, `SHA256SUMS`, `README.md`, `d1xks-ksu-newfstat-hook.patch`) 변경(`da4fa78`)과 문서 사본 갱신. 커널 소스는 `kernel/9820_kernel` 로컬 커밋 `c8986484`. `target/d1xks/dvfs/siop_model.xml`(Issue #6), `product_abilist/customize.sh`(sysfs_thermal 규칙), 저장소 `README.md`는 커밋 제외
- `v1.3.0`: 18차 빌드 소스. `v1.2.2` 대비 `target/d1xks/dvfs/siop_model.xml`(`dc2dc88`), `target/d1xks/patches/product_abilist/customize.sh` 변경과 문서 사본 갱신. `target/d1xks/modules/`(siop_hotter_46C 모듈 소스), 저장소 `README.md`는 커밋 제외

## 저장소 구성
- 기반: DaDevMikey/OneROM `seventeen` `551a42e`(2026-12-02) 이력 위에 `d1xks` 브랜치
- 제외: `out/`, `external/` 빌드 도구 8개(`.gitignore`)
- `README.md`: 설치 가이드 `oneui-9/README.md`의 사본 (2026-12-10 17:36부터, upstream OneROM README 대체)
- `docs/`: `oneui-9/docs/` 문서의 사본
- 원본은 `~/d1xks/oneui-9/`, 태그할 때 사본 갱신
