# d1xks One UI 9 진행 기록

> 계획 문서 `oneui-9-port.md`에서 분리한 작업 기록. 결과, 수정 사항, 실패 원인, 세부 내역을 기록
> - 단순 작업 로그(시작, 완료, 지시 수신 등)는 `oneui-9-progress.log`
> - 시각: KST(UTC+9), 시간 순서. 각 절 제목의 시각은 해당 결과를 확인하거나 결정한 시각
> - 시각 근거: Claude 세션 기록의 명령 실행 시각, 백그라운드 작업 완료 알림, 파일 수정 시각, git 커밋 시각

## 2026-12-09 09:49 One UI 9 기반 선택
- 기반: DaDevMikey/OneROM `seventeen` (S24 FE donor). 선택 근거와 대안 조사는 `oneui-9-port.md`

## 2026-12-09 10:19 참고 저장소 확보
- 참고 저장소(부분 클론, `~/d1xks/refs/`): `ImpulseROM`(`feature/oneui9`), `EternityROM`, OneROM repartition/cleaner zip
- 가져오기 스크립트: `~/d1xks/scripts/import_samfw.sh` (10:24 작성)

## 2026-12-09 10:30 순정 펌웨어 확보
- Samfw `SM-N971N_KOO_N971NKSU2HXJ2` (AP/BL/CP/CSC/HOME_CSC, MD5 전부 통과)
  - 보관: `~/d1xks/firmware/SM-N971N_KOO/` (`.downloaded` = `N971NKSU2HXJ2/N971NOKR2HXJ2/N971NKOU2HWH3`)
  - OneROM에는 `out/odin/SM-N971N_KOO`로 연결 (12:47에 링크 방식 변경)

## 2026-12-09 10:30 순정 파티션 (PIT)
- PIT `D1X_KOR_SINGLE.pit`(4096바이트 블록): **system 6,480,199,680 B(6,180 MiB) → 7 GB 기준 미달, repartition 필수**
  - 순정에는 `odm`, `prism`, `optics` 파티션이 없음. vendor 1,270 MiB, product 200 MiB, cache 600 MiB

## 2026-12-09 10:32 repartition
- OneROM 릴리스의 `Exynos9820_Repartition.zip`이 `N971`을 공식 지원. TWRP에서 sgdisk/parted로 system 뒤 파티션을 지우고 다시 만듦
  - v9.0.1.0: system 7,000 MiB / v9.5.0.1-beta: 13,000 MiB. vendor 1,500, product 1,500, odm 4, prism 600, optics 30, cache 600
  - 이후 `Exynos9820_Cleaner.zip`으로 각 파티션 포맷, `/data` F2FS
  - d1xks 순정 파티션 순서(system 뒤 vendor, product, cache, omr, cp_debug, cp2_debug, spu, userdata)와 맞음. 스크립트 수정 불필요
- 순정 복구는 Odin에서 순정 PIT로 Re-Partition 필요할 수 있음

## 2026-12-09 10:34 순정에서 확인한 값
- 순정 fstab(`fstab.exynos9825`)의 `/data`는 이미 F2FS 전용
- API 31, first API 28, VNDK 31, `ro.sf.lcd_density=420`, `ro.product.device=d1x`, NFC antpos `1`
- floating_feature: SIOP `siop_davinci1x_exynos9820`, mDNIE 65303(HW), 자동 밝기 4, 펀치홀 `pos:0.5:0.024,size:0.1018:0.0482`
- SDHMS의 DVFS 정책 `dvfs_policy_makalu_xx` 존재
- 10:39 확인: 기기별 SIOP 모델 XML을 순정에서 찾지 못함 → S10 것 사용(검증 필요). 13:55에 순정 SDHMS `res/raw/`에서 발견

## 2026-12-09 10:37 OneROM 소스 준비
- OneROM `seventeen`에는 서브모듈 gitlink가 없음 → ExtremeROM `sixteen` 고정 커밋으로 `external/`에 직접 클론
  - `signapk`는 클론 실패 후 고정 커밋으로 강제 checkout
- One UI 9 대응 위치 파악: `unica/` 공통, `platform/exynos9820/patches/miscs`(BT APEX, sead, netd/dnsmasq), `target/beyond1lte/patches/product_abilist`(gralloc2 shim, 32비트 런타임, netbpfload, netd BPF)

## 2026-12-09 10:42 빌드 도구 1차 결과
- 빌드 완료: android-tools(`CPLUS_INCLUDE_PATH`로 boringssl 내장 gtest 헤더 지정), apktool
- 실패: erofs-utils (`lld` 없음). 이후 도구는 미빌드
- 호스트에 없는 것: `lld`, `patchelf` (product_abilist에서도 사용) → `sudo apt install lld patchelf` 필요

## 2026-12-09 10:44 d1xks 대상 구성
- `platform/exynos9825/`: OneROM `exynos9820` 복사 + vendor 모듈은 ImpulseROM 9825 것으로 교체
  - vendor manifest에서 A2DP 오프로드 HAL 제거, Shannon RIL 수정 추가 (OneROM 9820과 동일)
  - stock_blobs: SoundBooster 1050, GameDriver/DevGPUDriver `EX9825`, `LedBackCoverAppDavinci`, `clearsideviewcover`, S10 펀치홀 에셋 제거
  - 제외: `hrm`, `face_unlock`, `wallpaper_tilt`(S10 전용), `audio`(9825 vendor는 audio HAL 5.0 선언)
- `target/d1xks/`: config.sh(순정 값), sff.sh(Impulse d1xks + One UI 9 키), overlay·camera(Impulse), postinstall.edify
  - `product_abilist`: beyond1lte에서 가져와 `exynos98*` 파일명, d1x 기기명, NFC antpos 1로 수정, S10 배경화면 제외
  - `edge_lighting`, `screenshot_chord`, `search_indexing`, `user_defaults` 포함. `statusbar_cutout`(오른쪽 펀치홀) 제외
- 공용 스크립트 4곳의 `exynos9820` 조건에 `exynos9825` 추가, `build.sh` 허용 대상에 `d1xks` 추가
- `TARGET_FIRMWARE="SM-N971N/KOO/N971NKSU2HXJ2"`: 로컬 펌웨어가 있으면 세 번째 칸에 PDA 버전을 쓰므로 IMEI 불필요
- `buildenv.sh d1xks`로 설정 생성까지 확인

## 2026-12-09 10:57 KernelSU 포함 결정 (사용자)
- OneROM S10 커널(OneKernel+)은 `aaronthetechie1/9820_kernel` `onekernel-ksun-legacy`에서 빌드, KernelSU-Next `v3.4.0-legacy`. `DaDevMikey/OneKernel-9820`에는 KernelSU-Next 없음
- 빌드 계획은 `oneui-9-port.md` 3절 "커널"

## 2026-12-09 11:14 GitHub 비공개 저장소 등록
- 저장소: github.com/kevin110419/d1xks-oneui9 (PRIVATE), OneROM `d1xks` 브랜치만 push. remote 이름 `mine`, `origin`은 상위 OneROM 유지
- 작성자: 저장소 전용 설정, GitHub noreply 주소. 계획 문서는 `OneROM/docs/`에 복사본으로 포함
- 11:11 실패: 첫 커밋에서 바이너리 9개 손상 (폰트 1, vendor 실행 파일 7, CRLF vendor XML 1)
  - 원인: OneROM `.gitattributes`의 `* text eol=lf`. `binary` 예외 목록에 `exynos9820`만 있고 새 `exynos9825`가 없어 바이너리 안의 0x0D 0x0A에서 0x0D가 제거됨 (`wpa_supplicant` 103 B 감소)
  - 수정: `.gitattributes`에 `platform/exynos9825/patches/vendor/vendor/** binary`, `platform/exynos9825/patches/emoji_95/files/*.ttf binary` 추가, `git add --renormalize` 후 amend
  - 확인: 커밋 `696efd7e`의 559개 파일이 작업 폴더와 바이트 일치. push 전에 수정해 원격에는 손상본 없음
- push 경고: 50 MB 넘는 파일(S10 `boot.img`, `wallpaper-res.apk`, exynos2100 `.so`)은 모두 상위 OneROM 이력의 파일

## 2026-12-09 11:38 빌드 도구 완료
- `lld`, `patchelf` 설치(사용자) 후 `build_dependencies.sh` 재실행으로 전체 완료 (`out/tools/bin`, `out/tools/venv/bin/samloader`)

## 2026-12-09 11:49 커널 빌드 성공
- `~/d1xks/kernel/9820_kernel`(전체 클론, `dc48c7b`, KernelSU-Next `v3.4.0-legacy`). 11:39~11:49, 툴체인 다운로드 포함
- `4.14.356-openela-rc1-OneKernel-9.0+`, `CONFIG_KSU=y`, 수동 훅, ksuver 33294
- `target/d1xks/kernel/`에 `boot.img`, `dtb.img`, `dtbo.img`, `SHA256SUMS`, `README.md` 배치
- 빌드 로그 `~/d1xks/kernel/build-d1xks.log`

## 2026-12-09 11:59 donor 펌웨어 확보
- Samfw `SM-S721B_EUX_S721BXXSFEZJ1` 가져오기 완료, MD5 전부 통과. `out/odin/SM-S721B_EUX` 연결
- 11:48 실패: MD5 불일치
  - 원인: 해시 줄이 tar 끝 0 바이트 블록 바로 뒤에 붙은 파일에서 `tail -n 1`이 0 바이트까지 잡아 MD5가 틀리게 계산됨
  - 수정(`import_samfw.sh`): 끝 512 바이트에서 0 바이트를 지워 해시 줄만 추출

## 2026-12-09 12:47 out/odin 링크 방식 수정
- 원인: `out/odin/<모델>_<CSC>`를 폴더 심볼릭 링크로 만들면 `extract_fw.sh`의 `find`가 안을 찾지 않아 `No BL tar found`로 실패
- 수정(`import_samfw.sh`): 실제 폴더를 만들고 tar 파일과 `.downloaded`만 링크. 기존 두 펌웨어도 같은 방식으로 다시 연결

## 2026-12-09 12:56 펌웨어 추출 결과
- `run_cmd extract_fw` 완료 (`out/fw/`, 사용자 실행)
  - S721B: super에서 system 9.3G, vendor 2.2G, product 2.2G, odm, system_dlkm, vendor_dlkm + optics, prism
  - N971N: system 5.8G, vendor 1.1G, product 45M
  - 모든 파티션의 `file_context`에 SELinux 레이블 누락 없음, `run-as` capabilities 0xc0 적용 확인

## 2026-12-09 12:56 boot.img 헤더 비교 (`unpack_bootimg`)

| 항목 | 순정 d1xks | 빌드한 d1xks | OneROM S10 |
|---|---|---|---|
| 헤더 버전, page size | 1, 2048 | 1, 2048 | 1, 2048 |
| kernel / tags 주소 | 0x10008000 / 0x10000100 | 같음 | 같음 |
| board | SRPSD23A002KU | SRPSD23A002KU | SRPRI28B016KU |
| OS 버전, 패치 레벨 | 12.0.0, 2023-08 | 16.0.0, 2025-08 | 16.0.0, 2025-08 |
| cmdline | `androidboot.selinux=permissive` x2 + `loop.max_part=7` | `loop.max_part=7` | `loop.max_part=7` |

- 주소와 board는 순정과 일치. OS 버전과 cmdline은 S10에서 부팅 중인 OneROM 커널과 같은 구성
- 크기 53,317,632 B, 순정 boot 파티션 57,671,680 B 이내

## 2026-12-09 12:59 make_rom 1차 실패 (2분 36초, "Applying ROM patches")
- 위치: `unica/patches/product_feature/customize.sh`의 HW mDNIe 분기, `mdnie/hw/services.jar/0001-Enable-HW-mDNIe.patch`가 S24 FE One UI 9 `services.jar`에 적용 안 됨 (AccessibilityManagerService, EyeComfortSolutionService, MdnieScenarioControlService, SemMdnieManagerService 등)
- 조건: donor `SOURCE_HAS_HW_MDNIE=false` + d1xks `TARGET_HAS_HW_MDNIE=true`(순정 값)일 때만 실행
- OneROM S10은 `TARGET_HAS_HW_MDNIE=false`, `37905`, `0`(donor 값과 동일)으로 바꿔 이 분기를 타지 않음. ExtremeROM One UI 8 S10은 `true`, `65303`이었음 → One UI 9용 HW mDNIe 패치는 OneROM에서 갱신되지 않은 상태

## 2026-12-09 13:04 HW mDNIe 결정 (사용자)
- OneROM S10 값(`false`, `37905`, `0`)으로 변경

## 2026-12-09 13:06 make_rom 2차 실패 (2분 18초, 같은 `product_feature` 모듈)
- 위치: `wifi/SecSettings.apk/0003-Disable-Hotspot-Enhanced-Open.patch`. 대상 smali가 One UI 9에서 `smali_classes3` → `smali_classes4`로 옮겨졌고, 경로를 바꿔도 내용이 맞지 않음
- 조건: donor `SOURCE_SUPPORT_HOTSPOT_ENHANCED_OPEN=true` + d1xks `false`일 때만 실행. S10은 `true`라 실행 안 함
- d1xks의 `TARGET_SUPPORT_HOTSPOT_WPA3=false`, `..._ENHANCED_OPEN=false`는 ExtremeROM One UI 8 초안의 `TODO(stock)` 값(미검증). 순정 floating_feature에는 관련 키 없음. WPA3 비활성 패치(semwifi-service.jar)는 적용 성공
- S10과 남은 설정 차이 중 QHD(`false`)와 펀치홀(`center`)은 donor 값과 같아 추가 패치 분기 없음

## 2026-12-09 13:12 Hotspot 결정 (사용자)
- WPA3/Enhanced Open: S10과 같이 둘 다 `true`로 변경

## 2026-12-09 13:16 make_rom 3차 실패 (3분 37초, "Applying device patches")
- ROM 패치, platform(`exynos9825`) 패치 단계는 통과
- 위치: `target/d1xks/patches/product_abilist/app-overrides/stage-helper.sh`. `S10AppCodeOverrides.java`를 `javac` → `d8` → `baksmali`로 smali로 만들어 framework.jar에 넣는 과정에서 호스트에 `d8`이 없어 중단
- d8 탐색 순서: `$D8` 환경변수 → PATH의 `d8` → `apksigner`가 있는 폴더의 `d8`. S10(beyond1lte)도 같은 스크립트를 쓰므로 d1xks 고유 문제 아님
- OneROM README의 필수 도구 목록에 Android build-tools(`d8`) 포함. 호스트에는 `d8`, `apksigner`, `aapt2` 없음 (`aapt2`는 빌드 스크립트에서 쓰지 않음)

## 2026-12-09 13:27 d8 설치 (사용자)
- `google-android-build-tools-35.0.0-installer` 설치. `/usr/bin/d8`(D8 8.6.2, build-tools 35.0.0), `/usr/bin/apksigner` 생김

## 2026-12-09 13:31 make_rom 4차 실패 (4분 11초, "Applying device patches", `product_abilist/customize.sh:102`)
- d8 단계와 legacy32 스테이징(`s10-runtime32`)은 통과
- `HEX_PATCH`(OneROM 커밋 `7a230111` "skip CodecSolution AIDL wait")가 `/vendor/lib/libcodecsolutionhelper_vendor.so`에서 `9df81000312819d1`을 찾지 못함
- `s10-runtime32` 복사본(순정 d1xks vendor에서 스테이징)은 패치 성공
- work_dir의 `/vendor/lib` 파일은 순정이 아니라 `platform/exynos9825/patches/vendor`의 d2s vendor blob (ImpulseROM `b975b8c7` "add d2s vendor", 36,784 B). 순정 d1xks는 35,908 B
- 같은 명령 `ldrb.w r0,[sp,#16]; cmp r0,#0x31; bne` 이 d2s 파일에서는 분기 거리만 다른 `9df8100031281ad1`로 1곳 존재

## 2026-12-09 13:48 codecsolution 결정 (사용자)
- d1xks `product_abilist/customize.sh`의 `/vendor/lib` 패턴을 `9df8100031281ad1` → `9df8100031281ae0`으로 변경

## 2026-12-09 13:54 전기적 특성 점검
- 기준: 전역 규칙 9 (순정 값과 파일을 수정 없이 사용, 예외는 원본 기기로 여러 프로젝트에서 검증된 값)
- 방법: 순정 AP의 `dt.img`, `dtbo.img`와 빌드한 `dtb.img`, `dtbo.img`를 `dtc`로 풀어 비교, 커널 소스 이력 확인

### 커널 (`aaronthetechie1/9820_kernel` `dc48c7b`, 원작자 Creeeeger 커밋 포함)
| 항목 | 순정 d1xks | 빌드 결과 | 원인 |
|---|---|---|---|
| CPU 전압 | ECT/ASV 값 | 전 단계 -35,000 uV | `13e6b26` `exynos-acme.c` `cpu_undervolt = 35000` 기본 적용 |
| CPU 클러스터 최대/최소 (kHz) | LITTLE 1,950,000/442,000, MID 2,400,000/507,000, BIG DT 2,080,000 + boost | 2,106,000/130,000, 2,400,000/377,000, 3,016,000 | 같은 커밋 `arg_cpu_max/min_cl*` 기본값이 DT 값을 덮어씀 (실제 상한은 ECT 테이블에 따라 결정, 기기 미확인) |
| CPU thermal (ECT) | 순정 ECT | LITTLE 4단계, MID/BIG 2단계를 위 최대값으로 밀어 넣음 | 같은 커밋 `exynos_tmu.c` |
| LITTLE thermal zone cooling map | `<domain0 0 0>` | `THERMAL_NO_LIMIT` | `a15f94e` "kill Exynos982x CPU thermal cap" |
| GPU 전압 | ECT/ASV (칩별) | 고정 표 (754 MHz 768,750 uV ~ 100 MHz 537,500 uV) | `ecaccde` `fvmap.c`가 G3D 전 단계를 `g3d_dvfs_table.h`(forOC) 값으로 교체. 주석은 S10 전용이나 조건 없이 적용 |
| GPU 단계 (MHz) | 754, 650, 572, 433, 377, 325, 260, 200, 156 | 754, 702, 676, 650, 598, 572, 433, 377, 325, 260, 200, 156, 100 | forOC 공용 Mali 테이블 |
| GPU 최대 | 754 (dtbo) | 754 | 같음 |
| GPU 최소, vk boost 최대 | 156, 325 | 100, 754 | forOC 테이블 |
| GPU 온도 스로틀 단계 | 650, 572, 455, 325, 260, 156 | 650 | forOC 테이블 |
| 배터리/충전 (dtbo) | `chg_high_temp` 600, 무선 SIOP 제한 1000 mA, swelling 420/400, LRP 테이블 있음 등 | 460, 850 mA, 410/390, LRP 없음 등 | 커널 소스의 d1x dts가 순정 HXJ2와 다른 버전 |

- dtbo 5개(KOR SINGLE rev 18~23) 모두 같은 차이. dtb의 fstab 노드, `mm_debug` 노드 제거는 전기적 특성 아님
- 원본 기기(SM-N971N)에서 여러 프로젝트로 검증된 자료는 찾지 못함

### ROM
- `target/d1xks/dvfs/siop_model.xml`: S10(`beyond1lte`) 파일과 동일(md5 `3fa7d65c`). `product_abilist/sdhms/prepare-policies.py`가 donor SDHMS와 합쳐 SIOP 정책 재생성
- `platform/exynos9825/patches/vendor`의 thermal, power, miscpower HAL 바이너리가 d2s 빌드로 교체됨 (순정 d1xks와 md5 다름), health는 d2s의 AIDL `vendor.samsung.hardware.health-service` (순정은 `android.hardware.health@2.1-service-samsung`)
- `TARGET_DVFS_CONFIG_NAME="dvfs_policy_makalu_xx"`, SIOP 정책명 `siop_davinci1x_exynos9820`은 순정 값
- 13:55 확인: 순정 SDHMS(`res/raw/siop_davinci1x_exynos9820.xml`, 10,454 B)에 d1xks 원본 SIOP 모델 있음. S10 파일과 238줄 차이 (온도 기준값, LRP 항목, DEX 항목, 스키마)
  - 순정 파일은 One UI 4.1 스키마(`components (component?)`), S10 파일은 `default`/`complex` 구조. One UI 9 SDHMS에서 그대로 읽히는지 미확인

## 2026-12-09 13:54 make_rom 5차 실패 (5분 40초, "Creating zip")
- ROM mods, APK/JAR 재빌드까지 통과. system.img 생성 중 `e2fsdroid` 실패
- `set_selinux_xattr: No such file or directory searching for label "/system/fonts_95/DroidSans-Bold.ttf"`
- 원인: `platform/exynos9825/patches/emoji_95/customize.sh`가 `cp -al`로 fonts를 fonts_95에 복사한 뒤 `find -type f`로 일반 파일에만 메타데이터를 추가. 심볼릭 링크(`DroidSans.ttf`, `DroidSans-Bold.ttf` → `Roboto-Regular.ttf`)는 `file_context`에 빠짐
- OneROM `exynos9820` 모듈과 동일 내용 (OneROM 최신 커밋 `d6b6b712`). S10 빌드에도 같은 문제가 있을 것으로 추정
- 전기적 특성과 무관

## 2026-12-09 13:59 fonts_95 수정 (사용자 결정 13:57: 전부 진행)
- `platform/exynos9825/patches/emoji_95/customize.sh`: `find -type f` → `find \( -type f -o -type l \)`로 심볼릭 링크도 메타데이터 추가

## 2026-12-09 13:59 SIOP 모델 순정 복원
- `target/d1xks/dvfs/siop_model.xml`을 순정 SDHMS의 `res/raw/siop_davinci1x_exynos9820.xml`로 교체 (md5 `53576045`)
- `product_abilist/sdhms/prepare-policies.py`: `siop_model`은 XML 재직렬화와 DEX 항목 제거 없이 원본 바이트를 그대로 암호화하도록 변경
  - 확인: donor SDHMS로 실행 후 결과를 복호화해 순정 파일과 바이트 일치 (10,454 B)
- `siop_default`, `ssrm_default`는 여전히 donor(S24 FE) 것. 순정 SDHMS에도 `res/raw/siop_default.xml`, `ssrm_default.xml`이 있음 → 15:00에 결정

## 2026-12-09 14:00 커널 전기적 특성 복원
- `~/d1xks/kernel/9820_kernel` 작업 트리에 오버클럭 커밋 12개 역적용(`git apply -R`, 커밋/브랜치 없음, 충돌 없음)
  - 순서: `29222f8`, `f54321d`, `71ed5b1`, `ecaccde`, `484f936`, `2fb927e`, `203d520`, `f8d66d5`, `9577e2d`, `6b26f29`, `a15f94e`, `13e6b26`
  - 앞선 빌드가 써 넣은 `exynos9820-mali_tables.dtsi`, `g3d_dvfs_table.h`는 `git show HEAD:경로`로 원래 내용 복원 후 역적용
- `build.sh`: `DEFAULT_GPU_MAX_BEYOND`, `DEFAULT_GPU_MAX_D`를 비워 forOC GPU 테이블 적용 생략 (forOC 폴더도 역적용으로 제거됨)
- 빌드: `EXTRA_CONFIGS=onerom.config ./build.sh -m d1xks -k y`, 로그 `~/d1xks/kernel/build-d1xks-stockclk.log`
- 전체 차이 저장: `~/d1xks/kernel/d1xks-stock-electrical.patch` (64파일, KernelSU 빌드가 자동 수정한 `hooks.c` 포함)
- 새 dtb와 순정 `dt.img` 비교: 전기적 특성 값 동일. 차이는 fstab/vbmeta 노드, `mm_debug` 노드 제거뿐
- `target/d1xks/kernel/`: `boot.img`, `dtb.img`는 새 빌드, `dtbo.img`는 순정 HXJ2 파일 그대로(`cmp` 동일). `SHA256SUMS`, `README.md` 갱신

## 2026-12-09 14:01 HAL 순정 복원
- `platform/exynos9825/patches/vendor`에서 d2s의 thermal, power, miscpower, health(AIDL) 관련 파일 24개를 `~/d1xks/backup/exynos9825-vendor-d2s-hal/`로 이동 → 순정 d1xks 파일이 그대로 남음
  - 같은 모듈의 다른 바이너리가 이 라이브러리를 쓰지 않음을 `readelf`로 확인
  - `fs_config-vendor` 24줄, `file_context-vendor` 23줄 삭제 (`thermal@2.0.so`는 원래 항목 없음). 원본 메타데이터 파일과 `customize.sh`, `manifest.xml`은 백업 폴더에 보관
- `customize.sh`: 순정 HIDL health(`android.hardware.health@2.1-service-samsung`, rc, manifest 조각, `health@2.1.so`) 삭제 항목 5개 제거
- `vendor/etc/vintf/manifest.xml`(d2s)의 thermal `@2.0` 선언은 유지. 순정 thermal 서비스도 `V2_0::IThermal`을 구현함을 심볼로 확인
- 유지: `health.storage` 라이브러리(저장장치 HAL, 전기적 특성 아님)

## 2026-12-09 14:11 make_rom 6차 성공 (9분 40초)
- 결과: `out/OneROM_Delta_9.0.1.1_20261209_d1xks-sign.zip` (5,044,358,306 B)
- 결과물 확인
  - zip의 `dtb.img`, `dtbo.img` = `target/d1xks/kernel/` 이미지. `boot.img`는 앞 53,317,632 B 동일, 끝에 `unica/patches/proca`가 붙이는 `SEANDROIDENFORCE` 16 B 추가
  - work_dir vendor의 thermal, power, miscpower 서비스, `thermal.exynos9825.so`, HIDL health 서비스가 순정 파일과 동일. AIDL health 서비스 없음
  - `/system/etc/s10-sdhms/siop_model` 복호화 결과 = 순정 `siop_davinci1x_exynos9820.xml`
  - `file_context-system`에 `fonts_95/DroidSans*.ttf` 레이블 있음
- `*.transfer.list` 기준 기록 범위: system 7,196,053,504 B(6,863 MiB), vendor 1,219 MiB, product 1,309 MiB
  - OneROM `Exynos9820_Repartition.zip` v9.0.1.0(system 7,000 MiB, vendor 1,500, product 1,500) 안에 들어감. 순정 파티션(system 6,180, vendor 1,270, product 200 MiB)에는 안 들어감

## 2026-12-09 14:44 설치 가이드, 정리, 커밋
- 14:38 설치 가이드 `README.md` 작성 (작업 폴더 루트)
- 최종 ROM zip을 작업 폴더 루트 `~/d1xks/oneui-9/`로 이동 (SHA-256 `d673f4f9...8679`). GitHub release는 하지 않음 (사용자가 별도 클라우드 드라이브에 업로드 예정)
- 14:43 삭제 (사용자 선택: 이전 작업 자료, 빌드 중간 산출물)
  - `oneui-9/ExtremeROM` (One UI 8 작업 트리, 7.8G. 계획 문서의 "기존 `oneui-9/ExtremeROM/target/d1xks`" 참조는 더 이상 없음)
  - `oneui-9`의 `.onerom-clone.log`, `onerom-deps.log`, `onerom-submodules.log`, `make_rom-d1xks.console`
  - `OneROM/out/target` (작업 폴더, apktool 디코딩본, 11G), `~/d1xks/kernel/9820_kernel/out` (6.4G)
  - 유지: 펌웨어(`~/d1xks/firmware`, `OneROM/out/fw`, `out/odin`), 빌드 도구(`out/tools`), 커널 툴체인, `~/d1xks/refs`, `~/d1xks/work`, `~/d1xks/backup`
- 커널 소스 변경분 `d1xks-stock-electrical.patch`를 `target/d1xks/kernel/`에 추가 (GPL 소스 공개용)
- OneROM `d1xks` 브랜치에 커밋 `14f0752d` 후 `mine`(github.com/kevin110419/d1xks-oneui9, 비공개)에 push

## 2026-12-09 15:02 SIOP 기본 정책: 순정 + donor 온도 (사용자 결정 15:00)
- 결정: `siop_default`, `ssrm_default`는 온도(`temp` 속성)만 donor 값, 나머지는 순정. 전역 규칙 9의 "수정 없이 그대로 사용"에 대한 사용자 지정 예외
- `target/d1xks/dvfs/merge_default_temps.py`: 순정 SDHMS `res/raw/*_default.xml`을 기준으로, donor(복호화)와 같은 경로·식별자의 항목만 `temp` 값 교체
  - 순정 파일의 DOCTYPE, 주석, 줄 배치 유지. 해당 줄의 `temp="..."` 문자열만 교체
  - 다단계 temp는 donor와 단계 수가 같을 때만 교체 (`value` 단계와의 짝 유지)
  - 자체 확인: 요소 수, 태그, temp 외 속성이 순정과 같은지 assert
- 결과 (`target/d1xks/dvfs/siop_default.xml`, `ssrm_default.xml`)
  - siop_default: temp 항목 100개 중 donor와 짝 70개(값 같음 59), 교체 10개
    - CPUFreqMax, GPUFreqMax, Charging, Brightness 37.0 → 38.0 °C, AppInstallDelay 35.0:37.0 → 40.0:42.0 °C
    - WifiTput, WifiP2pTput, HotspotTput 43.0 → 45.0 °C, Charging(`-1:70`) 35.0 → 36.0 °C, DynamicFpsLevel 41.0 → 43.0 °C
    - 단계 수가 달라 순정 유지 1개: CameraOverheatLevel (순정 `350`, donor 7단계)
    - donor에 짝 없어 순정 유지 30개: 대부분 시나리오(순정 36개 + 그룹 2개, donor 21개로 구성 자체가 다름), DEX 과열 제어, AP+DISPLAY 컴포넌트
  - ssrm_default: temp 항목 77개 중 donor와 짝 55개 모두 값 같음 → 교체 0개 (순정 파일과 동일)
- `prepare-policies.py`: `dvfs/`에 `siop_default.xml`, `ssrm_default.xml`이 있으면 donor 대신 바이트 그대로 사용
  - 확인: 실행 결과 세 정책 모두 복호화하면 `dvfs/` 파일과 바이트 일치

## 2026-12-09 15:13 make_rom 7차 성공 (11분 10초), 커밋
- work_dir의 `/system/etc/s10-sdhms/` 세 정책을 복호화하면 `dvfs/` 파일과 바이트 일치
- 루트 zip 교체: 5,044,341,710 B, SHA-256 `735219f8...b379` (README 갱신). 이전 zip(`d673f4f9...8679`)은 덮어씀
- 커밋 `317d8e66` 후 `mine/d1xks`에 push (사용자 지시). 스테이징에 섞인 `__pycache__`는 제외

## 2026-12-09 15:26 문서 위치 통합
- 진행 기록 분리(15:18): 단순 로그는 `oneui-9-progress.log`, 결과와 세부 내역은 이 문서. 둘 다 KST 타임스탬프, 시간 순서
- 프로젝트 문서를 작업 폴더 루트에서 `~/d1xks/oneui-9/docs/`로 이동: `README.md`(설치 가이드), `d1xks-oneui-port-overview.md`, `oneui-9-port.md`, `oneui-9-progress.md`, `oneui-9-progress.log`
  - 이 문서의 14:44 절 등에 나오는 "작업 폴더 루트의 `README.md`"는 이동 전 위치. ROM zip은 루트에 그대로 둠
- 문서 안의 경로는 모두 절대 경로(`~/d1xks/...`)라 수정 없음
- OneROM 저장소의 `docs/` 복사본(`INSTALL-d1xks.md` = `README.md` 포함)은 아직 이전 판

## 2026-12-09 15:29 README.md 루트 복귀
- 사용자 지시: `README.md`(설치 가이드)는 항상 프로젝트 루트에 둠 → `~/d1xks/oneui-9/README.md`로 되돌림. 전역 CLAUDE.md 규칙 10으로 추가
- `docs/`에는 `d1xks-oneui-port-overview.md`, `oneui-9-port.md`, `oneui-9-progress.md`, `oneui-9-progress.log`만 남음
- 15:27 전역 CLAUDE.md 규칙 8을 `.log`/`.md` 분리 방식으로 수정, 커밋 `151c5ee1`로 OneROM `docs/` 동기화 후 push

## 2026-12-09 16:46 작업 폴더 구조 개편, git 저장소 삭제 (사용자 결정 16:41, 16:44)
- 목적: 앞으로 다른 ROM 포팅과 개발을 고려해 `~/d1xks`를 작업 루트로 두고, 기기 공통 자료는 공용 폴더, ROM별 자료는 ROM 폴더에 둠. 구조는 `~/d1xks/README.md`
- 이전에는 `firmware/`, `scripts/`, `refs/`, `work/`, `backup/`이 사용자 확인 없이 프로젝트 폴더(`oneui-9/`) 밖에 생성됨. 계획 문서에 근거가 있던 것은 `kernel/`뿐
- 경로 변경 (이 문서의 이전 절은 당시 경로 그대로 둠)

| 이전 | 이후 |
|---|---|
| `~/d1xks/work/pit/` | `~/d1xks/stock/pit/` |
| `~/d1xks/work/stock/*` | `~/d1xks/stock/*` |
| `~/d1xks/backup/exynos9825-vendor-d2s-hal/` | `~/d1xks/oneui-9/backup/exynos9825-vendor-d2s-hal/` |
| `~/d1xks/target/` (One UI 8 초안) | 삭제 |
| `docs/d1xks-oneui-port-overview.md` (One UI 8 개요) | 삭제 |

- 새로 만든 것
  - `~/d1xks/README.md`: 폴더 구조, 공용 폴더 내용, ROM 폴더 목록, 빌드 트리가 공용 폴더를 참조하는 곳
  - `~/d1xks/docs/d1xks-stock.md`: 순정 펌웨어, 추출본, 파티션, repartition, 설정 값, 전기적 특성 기준 (이 문서 10:30~10:34, 13:54 절의 순정 값을 기기 공통 문서로 정리)
  - `~/d1xks/.vscode/settings.json`: `firmware`, `stock`, `refs`, `kernel/9820_kernel`, `OneROM/out`, `OneROM/external`, `*.zip`을 파일 감시와 검색에서 제외
- `firmware/`는 위치 그대로라 `OneROM/out/odin` 링크 수정 없음
- 커널: `9820_kernel`에 로컬 브랜치 `d1xks-stock-electrical` 생성, 역적용 12개를 커밋 `4114e6f6`로 기록 (push 없음, 작성자는 커밋 단위 지정)
  - 확인: `git diff dc48c7b HEAD` = `d1xks-stock-electrical.patch` (바이트 일치), 작업 트리 깨끗함
- git 저장소 삭제
  - `OneROM/.git` 삭제 (3.2G). 이후 `OneROM/`은 git 저장소 아님
    - 빌드 영향 없음: 빌드 스크립트의 `git apply`는 저장소 밖에서도 동작, `git rev-parse`/`git clone`을 쓰는 `extremekrnl` 모듈은 exynos9825에서 `disable`
  - GitHub `kevin110419/d1xks-oneui9`: 보류. gh 토큰 권한(`gist`, `read:org`, `repo`, `workflow`)에 `delete_repo` 없음
- 16:50 `OneROM/docs/` 삭제 (저장소용 문서 사본 5개, 원본은 `oneui-9/docs/`와 `oneui-9/README.md`)
- `oneui-9-port.md` 수정: 3행 개요 문서 참조, 119행 순정 boot.img 경로, 192행 삭제된 One UI 8 `target/d1xks` 참조

## 2026-12-09 16:51 GitHub 저장소 삭제 확인
- 사용자가 GitHub 웹에서 `kevin110419/d1xks-oneui9` 삭제. `gh repo view`로 조회 불가 확인
- 남은 git 이력: 커널 `9820_kernel` 로컬 브랜치 `d1xks-stock-electrical`(`4114e6f6`)뿐. OneROM 작업분은 git 이력 없이 작업 트리에만 있음

## 2026-12-09 22:10 실기기 파티션 재구성 결과
- 실행: TWRP `3.7.1_12-ExtremeXT_v2`(`twrp_d1`)에서 `adb.exe sideload Exynos9820_Repartition.zip`(system 7000 MiB판, `~/d1xks/refs/onerom-repartition/`), 22:04 시작
  - 53%에서 `adb: failed to read command: No error`로 종료. 이후 리커버리 재시작으로 해당 회차 `/tmp/recovery.log`는 남지 않음
- 기기: `ro.boot.em.model=SM-N971N`, 부트로더 `N971NKSU2HWH5`
- 재구성 후 `sgdisk --print /dev/block/sda`

| 번호 | 이름 | 크기 | 파일시스템 magic |
|---|---|---|---|
| 26 | system | 9,000 MiB (2,304,000 섹터 x 4096 B = 9,437,184,000 B) | ext4 (기존 내용) |
| 27 | vendor | 1,500 MiB | EROFS (기존 내용) |
| 28 | product | 1,500 MiB | EROFS (기존 내용) |
| 29 | odm | 4 MiB | EROFS (기존 내용) |
| 30 | prism | 600 MiB | ext4 (기존 내용) |
| 31 | optics | 30 MiB | 없음 |
| 32 | cache | 600 MiB | 없음 |
| 33~36 | omr, cp_debug, cp2_debug, spu | 50, 5, 5, 50 MiB | 없음 (33만 확인) |
| 37 | userdata | 224.9 GiB | 없음 (TWRP `Can't probe device /dev/block/sda37`) |

- 해석
  - 기기는 순정 배치가 아니라 이전 커스텀 롬의 재구성 배치(system 9,000 MiB, vendor/product/odm EROFS)였음. system 9,437,184,000 B는 ImpulseROM d2s 재구성 값과 같음
  - `calculate`, `repart`는 실행됨: prism부터 OneROM 크기(600 MiB)로 다시 만들어져 optics 이후 위치가 바뀌고 파일시스템이 사라짐. vendor~prism은 시작 위치가 이전과 같아 옛 내용이 남음
  - `expand`(system을 7,000 MiB로 맞추는 `parted resizepart`)는 적용되지 않음. 이전 크기가 9,000 MiB라 축소가 되어야 했으나 그대로임. 원인은 해당 회차 로그가 없어 확인 불가
  - system 9,000 MiB는 ROM `updater-script`의 하한(7,000,000,000 B) 이상이라 설치 가능. README의 7,000 MiB와 다르고 userdata가 2,000 MiB 적음
- userdata가 새로 만들어져 내부 저장소 내용 삭제됨. efs(sda3), sec_efs(sda7)는 스크립트 대상(system 뒤쪽)이 아니라 변경 없음
  - (22:16 정정) EFS 백업은 재구성 전에 이미 PC에 있었음: `~/d1xks/oneui-9/twrp-bak/R3CN30BLPDJ/2026-12-09--07-00-02/`(22:01 복사). 당시 검색 조건(`*TWRP*BACKUPS*`)이 폴더 이름과 맞지 않아 찾지 못한 것

## 2026-12-09 22:13 실기기 Cleaner 포맷 결과
- 실행: `adb.exe sideload Exynos9820_Cleaner.zip`(`~/d1xks/refs/onerom-repartition/cleaner/`), 22:12:03 시작, 22:12:25 adb exit 1, 22:12:54 recovery 재연결
- 확인 (파티션 magic, TWRP mount)
  - sda26~sda36(system, vendor, product, odm, prism, optics, cache, omr, cp_debug, cp2_debug, spu): ext4 magic `53ef`
  - sda37 userdata: F2FS magic `1020f5f2`, `/data`와 `/sdcard`에 f2fs로 마운트, 225G 중 2.5G 사용
  - TWRP 표시: `/system_root` 8,794MB(사용 0MB), `/vendor` 1,444MB(사용 0MB)
- adb exit 1(`failed to read command`류)은 설치 스크립트가 zip을 다 읽기 전에 연결을 닫을 때의 종료로, 결과와 무관함을 두 번 확인

## 2026-12-09 22:16 EFS 백업 확인, ROM 무결성 확인
- 사용자 TWRP 백업 `~/d1xks/oneui-9/twrp-bak/R3CN30BLPDJ/2026-12-09--07-00-02/`: efs.ext4.win, sec_efs.ext4.win, boot.emmc.win 모두 TWRP md5와 일치
- ROM zip SHA-256 `735219f8...b379`, README 값과 일치

## 2026-12-09 22:28 실기기 ROM 설치 결과
- `adb.exe sideload OneROM_Delta_9.0.1.1_20261209_d1xks-sign.zip`: 22:16:50 시작, 22:25:45 adb exit 0(`Total xfer: 1.00x`). TWRP `Install took 534 second(s)`, `Updater process ended with RC=0`
- 기록: system, vendor, product, odm, prism, optics(block_image_update), dtb, dtbo, boot, up_param 모두 오류 없음
- 확장(resize2fs) 결과 (4k 블록)

| 파티션 | 이미지 | 확장 후 |
|---|---|---|
| system | 1,756,850 | 2,304,000 (9,000 MiB) |
| vendor | 312,078 | 384,000 |
| product | 334,990 | 384,000 |
| odm | 380 | 1,024 |
| prism | 16,958 | 153,600 |
| optics | 1,237 | 7,680 |

  - system, vendor의 e2fsck `FILE SYSTEM WAS MODIFIED`는 Pass 3A(디렉터리 최적화) 수정이며 오류 아님
- 설치된 system: `ro.build.display.id=OneROM Delta 9.0.1.1 (d1xks) (S721BXXSFEZJ1) 20261209`, `ro.build.version.oneui=90000`, `/system_root` 8.7G 중 6.6G 사용
- 결함: `updater-script`의 system 용량 검사가 실행되지 않음
  - 로그 `Checking system partition capacity.../sbin/sh: syntax error: unexpected '2> '`, `child exited with status 1`
  - `run_program` 결과를 검사하지 않아 설치는 계속 진행됨. 이번 기기는 system 9,000 MiB라 영향 없음. 순정 배치 기기에서는 검사 없이 system 기록 단계로 넘어감

## 2026-12-09 22:40 첫 부팅 루프 원인: audio HAL 5.0
- 증상 (사용자 22:33): 부트로고 -> 화면 밝기 감소 -> `Powered by Android` 부트 애니메이션 -> 재부팅 반복
- 재부팅 사유 `/data/log/power_off_reset_reason.txt`: `REASON: rescueparty_by_bootchecker R2 [84]`, `R5 [85]`
- `/data/tombstones` 17개 중 16개가 `/system/bin/audioserver` SIGSEGV, null pointer, `#00 android::AudioFlinger::onFirstRef()+704`, 약 5초 간격. 1개는 재부팅 중 `secure_storage_daemon`
- `prev_dump.log`의 커널 로그
  - `servicemanager: Could not find android.hardware.audio.core.IModule/default in the VINTF manifest` (AIDL HAL 없음)
  - `init: process with updatable components 'audioserver' exited 4 times before boot completed`
- 대조
  - 기기 vendor manifest: `android.hardware.audio` 5.0 `@5.0::IDevicesFactory`, `android.hardware.audio.effect` 5.0. `/vendor/lib64/hw`에 5.0, 2.0 impl만 있음
  - One UI 9 system `compatibility_matrix.7.xml`, `.8.xml`의 `android.hardware.audio`: 6.0, 7.0-1만 허용 -> audioserver가 쓸 HAL을 찾지 못함
- 원인: 빌드 구성(10:44) 때 `platform/exynos9825`에서 OneROM `audio` 모듈을 "9825 vendor는 audio HAL 5.0 선언"이라는 이유로 제외한 것
  - OneROM 9820은 `patches/audio`(5.0 impl 삭제, S10용 6.0 impl과 6.0 HIDL 라이브러리 32/64비트 추가)와 `patches/vendor`의 manifest(audio, audio.effect 6.0)로 5.0을 6.0으로 올림. 9825 manifest는 ImpulseROM 것이라 5.0 그대로
  - 9825 `legacy32/stage-runtime.sh`는 `lib/hw/android.hardware.audio@6.0-impl.so`를 스테이징 대상에 두고 있으나 파일이 없어 건너뜀
- `android.hardware.audio.service`는 32비트(`/vendor/bin/s10-linker32`), `LD_LIBRARY_PATH /vendor/lib/s10-runtime32:/vendor/lib:/vendor/lib/hw`
- 수집 파일: `/tmp/claude-1000/s/805013273931/scratchpad/boot1/` (임시 폴더)

## 2026-12-09 22:39 기기 vendor audio HAL 6.0 수정
- 원본 백업: `oneui-9/backup/vendor-audio-hal5-20261209/` (manifest.xml, audio 5.0/2.0 impl, common util 13개, 기기와 sha256 일치)
- OneROM `platform/exynos9820/patches/audio`의 24개 파일 push, 모듈 `customize.sh`와 같은 5.0 impl/util 6개 삭제
- `/vendor/etc/vintf/manifest.xml` 28, 33, 38, 43행만 5.0 -> 6.0 (`vendor_configs_file` 유지), 추가 파일은 `644 root:root`, `vendor_file`
- 결과(22:42 사용자 보고, 22:43 확인): audioserver tombstone 없어짐. 부팅 루프는 계속

## 2026-12-09 22:43 두 번째 부팅 루프 원인: 이모지 폰트 하드링크
- `prev_dump.log` 커널 로그: `zygote`가 약 5.5초 간격으로 SIGKILL, 직전 `system_server`에서
  - `FATAL EXCEPTION IN SYSTEM PROCESS: main`
  - `java.lang.IllegalArgumentException: Failed to create internal object. maybe invalid font data. filePath /system/fonts/SamsungColorEmoji.ttf`
- 기기 확인: `/system/fonts/SamsungColorEmoji.ttf`와 `/system/fonts_95/SamsungColorEmoji.ttf`가 같은 inode(2665, 링크 수 2), 내용은 모듈의 `SamsungColorEmoji_95.ttf`(`3aa57c90...`, 20,451,449 B)
- 원인: `platform/exynos9825/patches/emoji_95/customize.sh`(OneROM 9820도 같음)
  - `cp -al fonts/. fonts_95/`로 하드링크를 만든 뒤 `cp -f SamsungColorEmoji_95.ttf fonts_95/SamsungColorEmoji.ttf`
  - `cp -f`는 기존 대상 파일을 열어 내용을 덮어쓰므로 하드링크로 연결된 `fonts/SamsungColorEmoji.ttf`까지 9.5 폰트로 바뀜. One UI 9.0 system_server가 이 폰트를 읽지 못함
  - 다른 모듈에는 `cp -al`, `cp --link` 사용 없음
- 기기 수정: `fonts/SamsungColorEmoji.ttf` 삭제(하드링크 해제) 후 donor 원본 push (`OneROM/out/fw/SM-S721B_EUX/system/system/fonts/SamsungColorEmoji.ttf`, `a3c7b8db...`, 20,524,872 B), `644 root:root`, `system_file`. `fonts_95`의 9.5 폰트는 유지
- 22:44:01 재부팅 (2회차)

## 2026-12-09 23:02 첫 부팅 성공, 특이사항 원인
- 22:44 재부팅 후 부팅 완료, 초기 설정 진입 (사용자 23:00 보고, adb 연결 23:00:54)
- 무작위 종료
  - `/data/log/power_off_reset_reason.txt`: `REASON: RescueParty WARM_REBOOT by com.sec.android.sdhms` (22:55:23, 23:00:04)
  - SDHMS 반복 크래시로 RescueParty가 재부팅을 거는 것. 셧다운 로고가 나오는 정상 종료 경로
- SDHMS 중단 (logcat crash 버퍼)
  - `java.lang.IllegalArgumentException: No enum constant com.sec.android.sdhms.thermal.overheatcontrol.overheatcomplex.OverheatComplexType.DEX`
  - `SiopExpression.M` -> `settings.k.n` -> `MainApplication.e` (시작 시 정책 로드)
  - `target/d1xks/dvfs/siop_default.xml` 60행 `<overheatcontrol><complex><DEX formula="LRP" temp="470" /></complex>` (순정 파일 항목)
  - OneROM 원본 `prepare-policies.py`는 모든 정책의 `<complex>` 아래 `DEX`를 지움. 13:59, 15:02 변경으로 `dvfs/` 파일을 바이트 그대로 쓰면서 이 제거가 빠짐
  - `siop_model.xml` 133행 `<scenario name="Dex">`는 `complex` 항목이 아니라 크래시와 무관
- 지역 선택 유럽만
  - `ro.csc.sales_code=EUX`, `persist.sys.omc_path=/optics/configs/carriers/single/EUX/conf`, `ro.omc.build.version=S938BOXM5BYI3`, `ro.boot.carrierid=KOO`
  - `/optics/configs/carriers/single/`에 한국 CSC(KOO, SKC, KTC, LUC) 없음. donor S721B OXM 다중 CSC 구성
- 빠른 설정 배터리 표시 왼쪽 치우침
  - `product_abilist/customize.sh`가 SystemUI RRO에 `hover_system_icons_container_padding_end` 60.0dip(S10 오른쪽 펀치홀 값)을 넣음
  - donor `SystemUI__r12sxxx__auto_generated_rro_product.apk`에는 이 값 정의 없음 (apktool 디코딩 확인)
  - 수정: 해당 `sed`와 `<dimen>` 두 줄 삭제 (빌드 트리만, 기기 미적용)

## 2026-12-09 23:14 빌드 트리 수정: audio, 이모지, 용량 검사, SDHMS DEX, CSC 교체 기능 (사용자 지시 23:09)
- audio HAL 6.0 (기기 수정 22:39 내용을 빌드에 반영)
  - `platform/exynos9825/patches/audio`: OneROM `platform/exynos9820/patches/audio` 그대로 복사 (6.0 impl/HIDL 라이브러리 24개, 5.0 impl/util 6개 삭제하는 `customize.sh`)
  - `platform/exynos9825/patches/vendor/vendor/etc/vintf/manifest.xml` 28, 33, 38, 43행 5.0 -> 6.0. 기기 원본(`backup/vendor-audio-hal5-20261209`)과 diff 결과 이 4줄만 다름
- 이모지 폰트: `emoji_95/customize.sh`에서 `cp -al` 뒤 `fonts_95/SamsungColorEmoji.ttf`를 `rm -f`로 링크 해제한 다음 `cp`
- `updater-script` system 용량 검사
  - 원인: 생성 스크립트가 edify 문자열에 `\$`를 씀. edify 렉서는 `\$`를 이스케이프로 처리하지 않아 셸이 `SZ=\$(blockdev ...`를 받고 구문 오류. dash로 재현(`"(" unexpected`)
  - 수정: `$`를 그대로 쓰고 `run_program(...) == "0" || abort(...)`로 실패 시 설치 중단. 생성 셸 문자열 `dash -n` 통과, `/dev/null` 대상 실행 exit 0
- SDHMS `DEX` (사용자 지시 23:09로 처리)
  - `prepare-policies.py`에 `strip_complex_dex()` 추가: 기기 폴더 정책(`dvfs/*.xml`)을 바이트 그대로 쓰되 `<complex>` 안의 `<DEX .../>` 줄만 삭제. OneROM 원본이 donor 정책에서 하던 처리와 같은 범위
  - 결과: `siop_default.xml` 60행 `<DEX formula="LRP" temp="470" />` 한 줄만 빠짐 (10,566 -> 10,521 B). `ssrm_default`, `siop_model`은 변화 없음. 온도, 제한 값 변경 없음
- 한국 CSC 교체 기능
  - 현재 prism/optics 경로: `unica/patches/debloat`가 donor prism(app, etc, HWRDB, preload, priv-app, sipdb)과 optics `configs`를 모두 삭제 -> 마지막 단계 `unica/mods/csc`가 S938B OXM 데이터(`CSCVersion.txt` `S938BOXM5BYI3`, prism은 etc, HWRDB, sipdb만)를 넣음. 한국 CSC 없음
  - Samsung 펌웨어의 prism, optics 이미지는 CSC tar에 있음 (donor `CSC_OXM`에 `prism.img.lz4`, `optics.img.lz4`)
  - `config.sh`의 새 설정 `TARGET_CSC_FIRMWARE`(<모델>/<CSC>)가 있으면 `unica/mods/csc`가 `out/fw/<모델>_<CSC>`의 prism(app, priv-app, preload 제외)과 optics 전체로 교체하고 fs_config/file_context도 같은 범위로 다시 씀. 이후 CSC 기능 조정(통화 녹음 등)과 `SAOMC_<모델>` 치환은 기존대로 적용
  - `gen_config_file.sh`가 `TARGET_CSC_FIRMWARE`를 `out/config.sh`에 기록. 수정 전 `customize.sh` 사본: `backup/csc-mod-20261209/`
- `product_abilist`의 SystemUI RRO 여백 수정(23:02)은 이미 반영됨

## 2026-12-10 00:05 한국 CSC 적용, make_rom 8차 성공 (9분 28초)
- 펌웨어: 사용자 Samfw 다운로드 `SAMFW.COM_SM-S721N_KOO_S721NKSUFEZJB_fac.zip`(13,597,956,929 B) -> `import_samfw.sh`로 `~/d1xks/firmware/SM-S721N_KOO`, MD5 5개 통과
  - `.downloaded` `S721NKSUFEZJB/S721NOKRFEZJB/S721NKSSFEZIA`. CSC tar `CSC_OKR_S721NOKRFEZJB`에 `prism.img.lz4`(124 MB), `optics.img.lz4`, `R12S_KOR_OPENX.pit`
  - prism/optics 이미지는 sparse(ext4)라 `extract_fw`의 `sudo mount` 필요 -> 사용자 실행, 23:55 완료
- `config.sh`: `TARGET_EXTRA_FIRMWARES=("SM-S721N/KOO/S721NKSUFEZJB")`, `TARGET_CSC_FIRMWARE="SM-S721N/KOO"`
- 한국 OKR 구성
  - optics `configs/carriers/single`에는 `KOO`만, `configs/carriers/`에 `SKC`, `KTC`, `LUC`. prism `etc/sales_code.dat` = `KOO`
  - 기기 `ro.boot.carrierid=KOO`와 일치
- work_dir 확인
  - 빌드 로그 `Replacing /prism and /optics with out/fw/SM-S721N_KOO`, prism `HWRDB`, `etc`, `media`, `sipdb`(app, priv-app, preload 없음, fs_config에도 없음), `CSCVersion.txt` `S721NOKRFEZJB`
  - `SAOMC_SM-N971N` 4곳. KOO/SKC `cscfeature.xml` 디코딩 결과 `CscFeature_VoiceCall_ConfigRecording` = `RecordingAllowed`
  - `vendor/etc/vintf/manifest.xml`: 기기 원본 대비 audio 4줄만 6.0, `vendor/lib/hw`에 audio 6.0/2.0 impl만
  - `fonts/SamsungColorEmoji.ttf`(inode 100979)와 `fonts_95/`(594279) 분리, `fonts/` 쪽 SHA-256이 donor 원본(`a3c7b8db...`)과 일치
  - `s10-sdhms` 복호화: `siop_default` 10,521 B, DEX 없음. `ssrm_default`, `siop_model`은 `dvfs/` 파일과 바이트 일치
- zip: `OneROM_Delta_9.0.1.1_20261210_d1xks-sign.zip` 5,129,428,638 B, SHA-256 `d57afc1029b9b8dea0f8decf7414dd071484baccc0aff22c162b6a661497ccf3`, `oneui-9/`로 이동. 이전 zip(20261209)은 그대로 둠
  - `updater-script` 용량 검사 줄 끝 `== "0" || abort("System partition is smaller than 7 GB: ...")`
  - 이미지 크기(블록 수 기준, 20261209 대비): system 6,882 MiB(+20), vendor 1,222(+3), product 1,308, prism 123(+57, 한국 HWRDB, media 포함), optics 0.3

## 2026-12-10 00:09 사용하지 않는 파일 삭제 (사용자 지시)
- 삭제
  - `oneui-9/OneROM_Delta_9.0.1.1_20261209_d1xks-sign.zip` (4.7G, 20261210 빌드로 대체)
  - `OneROM/out/target` (11G, make_rom이 매번 work_dir를 새로 만듦)
  - `OneROM/out/fw/SM-S721N_KOO`의 system, vendor, product, odm, `*_dlkm`, kernel, avb와 그 fs_config/file_context, 메타데이터 (약 14G). 빌드는 prism, optics만 사용
  - `target/d1xks/patches/product_abilist/sdhms/__pycache__` (23:12 테스트 때 생성), 세션 임시 파일
- 유지
  - `out/fw/SM-S721N_KOO`: `prism`, `optics`, 두 파티션의 fs_config/file_context, `.extracted` (`extract_fw`가 다시 추출하지 않도록 유지). 전체 재추출이 필요하면 `run_cmd extract_fw --force`(sudo)
  - `~/d1xks/firmware/SM-S721N_KOO` tar: `extract_fw`가 BL, AP tar 존재를 검사하므로 유지
  - Windows Downloads의 Samfw zip은 삭제 시점에 이미 없음

## 2026-12-10 00:16 해상도 설정 오류 원인과 수정 (사용자 보고)
- 증상 (설치된 20261209 빌드)
  - 화면 해상도 메뉴에 QHD+, FHD+, HD+가 표시되고 각 픽셀 크기가 실제와 다름
  - 재부팅 후 FHD+로 바뀌고 DPI가 비정상. 해상도를 다시 선택하면 정상화
- 기기 상태 (adb)
  - 패널 모드 1개 `1080x2280`, `ro.sf.lcd_density=420`
  - `secure display_density_forced=560`, `wm size` 강제값 없음 → 1080x2280에 560dpi (화면 요소가 약 1.33배 커짐)
  - 부팅 로그: 23:36:27 `DisplayTopology ... new density: 560`. 저장된 강제 DPI만 복원되고 강제 크기(1440x3040)는 복원되지 않음
- 원인: `target/d1xks/patches/product_abilist`가 QHD 패널(1440x3040)인 S10(beyond1lte)의 다중 해상도 패치를 그대로 포함
  - `framework.jar/0003-Enable-S10-multi-resolution.patch`: `CoreRune` `FW_SUPPORT_MULTI_RESOLUTION`, `FW_DYNAMIC_RESOLUTION_CONTROL`, `FW_MULTI_RESOLUTION_POLICY`를 true로 고정
  - `app-overrides/patch-resolution.py`: SecSettings `SecDisplayUtils.setDisplayMode`를 QHD 1440x3040/560, FHD 1080x2280/420, HD 720x1520/280 고정값의 `setForcedDisplaySizeDensity`로 교체
  - `services.jar/0002-Fix-boot-scaling-jump-and-dpi-shrink.patch`: S10 다중 해상도용 부팅 시 강제 크기 처리 우회. donor `WindowManagerService.applyForcedPropertiesForDefaultDisplay`에서 두 곳 모두 `FW_MULTI_RESOLUTION_POLICY`, `FW_DYNAMIC_RESOLUTION_CONTROL`이 true일 때만 실행되는 분기
  - Note10 5G 패널은 FHD+(1080x2280). QHD+ 선택 시 1440x3040/560이 강제되고, 재부팅 후 크기만 해제되어 1080x2280/560 상태가 됨
- 순정 확인
  - 순정 `floating_feature.xml`에 `SEC_FLOATING_FEATURE_COMMON_CONFIG_DYN_RESOLUTION_CONTROL` 키 없음
  - 순정 framework `CoreRune`: `FW_DYNAMIC_RESOLUTION_CONTROL = "WQHD,FHD,HD".equals(위 키)` → false. 순정에는 해상도 메뉴 없음
  - donor S24 FE도 FHD+ 기기라 `SOURCE_HAS_QHD_DISPLAY=false`, d1xks `TARGET_HAS_QHD_DISPLAY=false` → unica 공용 다중 해상도 패치 분기는 원래 실행 안 됨
- 수정: 위 3개 파일을 `oneui-9/backup/s10-multi-resolution-20261210/`로 이동, `product_abilist/customize.sh`의 `patch-resolution.py` 호출 줄 삭제
  - 결과: 해상도 메뉴 없음, FHD+ 1080x2280/420 고정 (순정과 같음)
  - 다른 패치와 겹침 없음 (framework 0004는 `InputRune`, services 0001/0003은 `ActivityTaskManagerService`, `ProcessList`)
- 기기에 남은 값: 새 빌드를 초기화 없이 설치해도 `display_density_forced=560`은 `/data`에 남음. `adb shell wm density reset` 또는 초기화 필요

## 2026-12-10 00:29 make_rom 9차 성공 (8분 41초, 해상도 패치 제거 반영)
- 실행: 사용자, 00:20:23 시작(`out/target/d1xks/make_rom-20261210_002023.log`), 00:29:04 zip 생성
- 로그: 오류 없음. 8차 빌드 로그(`oneui-9/make_rom-d1xks.console`)와 적용 패치 목록 비교 시 빠진 항목은 아래 두 개뿐
  - `Enable S10 multi-resolution on Android 17` (framework.jar), `Fix boot scaling jump and dpi shrink` (services.jar)
- 결과물 역컴파일 확인 (work_dir)
  - framework.jar `CoreRune`: `FW_SUPPORT_MULTI_RESOLUTION`, `FW_DYNAMIC_RESOLUTION_CONTROL`, `FW_MULTI_RESOLUTION_POLICY` 모두 `v4`(= `const/4 v4, 0x0`) → false
  - services.jar `WindowManagerService`: 해상도 플래그 분기가 donor처럼 `if-eqz` 그대로, `goto` 우회 없음
  - SecSettings `SecDisplayUtils`: S10 `setDisplayMode`(`s10_resolution` 레이블) 없음. donor와의 차이는 `applyForcedDisplayDensity`의 `.line` 정보와 주사율 문자열(`120`→`60`, `60,120`→`60`, unica 주사율 패치)뿐이며 8차에도 있던 변경
  - `floating_feature.xml`에 `DYN_RESOLUTION_CONTROL` 키 없음
- zip: `OneROM/out/OneROM_Delta_9.0.1.1_20261210_d1xks-sign.zip` 5,129,335,228 B, SHA-256 `5c2b78fe7839133abdfe8c93f7590d97e086355c135dee7afda7740dbe108b9d`
  - `unzip -t` 오류 없음. 파일 목록은 8차 zip과 같음, 크기 차이는 `*.new.dat.br` 4개뿐
  - 이미지 크기: system 6,882 MiB, vendor 1,222, product 1,308, odm 1 (8차와 같음). updater-script의 모델 검사(`SM-N971N`)와 7 GB 용량 검사 유지
  - `oneui-9/`의 8차 zip과 이름이 같아 아직 옮기지 않음

## 2026-12-10 00:53 9차 빌드 설치와 첫 부팅 확인
- 설치: `OneROM/out/OneROM_Delta_9.0.1.1_20261210_d1xks-sign.zip`(SHA-256 `5c2b78fe...8b9d`) sideload, Updater RC=0, 569초. 용량 검사 문법 오류 없이 통과
- 사용자 TWRP Factory Reset 후 확인(00:45): `/data` F2FS, `/data/property`, `/data/system` 없음
- 첫 부팅(00:45:43 재부팅, 00:53 확인, uptime 7분)
  - `ro.csc.sales_code=KOO`, `ro.csc.countryiso_code=KR`, `persist.sys.omc_path=/optics/configs/carriers/single/KOO/conf`, `ro.omc.build.version=S721NOKRFEZJB`
  - `wm size` 1080x2280, `wm density` 420
  - SDHMS 실행 유지(pid 5366), `OverheatComplexType` 오류 없음, ISehThermal 연결 성공. `chg_type` 노드 없음(ENOENT) 오류만 반복
  - logcat crash 버퍼 비어 있음. RescueParty 로그는 `Factory reset disabled status: true` 1줄뿐, 재부팅 없음
  - 배터리: level 100, health 2(good), 온도 37.8~39.4 °C, USB 충전 상태
- 빠른 설정 배터리 표시 위치는 사용자 확인 필요

## 2026-12-10 00:56 9차 zip 루트 이동 (사용자 지시)
- `OneROM/out/OneROM_Delta_9.0.1.1_20261210_d1xks-sign.zip` -> `oneui-9/`, 8차 zip(같은 이름, SHA-256 `d57afc10...97ccf3`) 덮어씀
- `oneui-9/README.md`: 크기 5,129,335,228 B, SHA-256 `5c2b78fe...8b9d`, 상태 줄에 해상도 설정 반영 추가

## 2026-12-10 00:57 해상도 항목이 남은 원인과 수정 (사용자 보고: 9차에서 "화면 해상도" 항목은 있고 선택 옵션만 없음)
- 원인: `product_abilist/smali/system/priv-app/SecSettings/SecSettings.apk`에도 S10 해상도 패치가 있었음 (00:16 수정 때 놓침)
  - `0001-Fix-S10-display-preference-availability.patch`의 `ScreenResolutionPreferenceController.getAvailabilityStatus` 부분: donor `0x3`(UNSUPPORTED_ON_DEVICE)을 `0x0`(AVAILABLE)으로 바꿔 항목을 강제로 표시
  - `0002-Correct-S10-resolution-choice-labels.patch`: `ScreenResolutionFragment`의 `mScreenResolution`을 `2`(S10 라벨 기준)로 고정
- 확인: 9차 work_dir SecSettings는 `0x0`, donor S24 FE SecSettings는 `0x3`
- 수정
  - `0001`에서 `ScreenResolutionPreferenceController` 부분만 삭제. `HighRefreshRatePreferenceController` 숨김(60Hz 패널)은 유지
  - `0002`는 `oneui-9/backup/s10-multi-resolution-20261210/smali/system/priv-app/SecSettings/SecSettings.apk/`로 이동, 같은 곳에 수정 전 `0001` 사본 보관
- `target/d1xks` 전체 검색 결과 남은 해상도 관련 항목 없음 (`settings-native` strings.xml의 OneROM 변경 이력 문구, `ro.sf.lcd_density=420` 설정만 있음)
- 반영하려면 make_rom 10차 필요

## 2026-12-10 11:39 프레임 드랍 원인 정적 점검 (사용자 보고 11:34: 일상 사용 중 프레임 드랍, 투명 효과(블러) 켜면 심해짐)
- 기기 미연결(11:34, 11:37 `adb.exe devices` 결과 없음). 9차 `out/target/d1xks/work_dir`와 소스 트리로 점검
- GPU 사용자 공간 드라이버: `vendor/lib64/egl/libGLES_mali.so`는 순정 HXJ2와 같음(r32p1-01bet2). SurfaceFlinger가 GPU 없이 동작하는 경로가 없으므로 부팅과 화면 표시 자체가 GPU 가속 동작의 근거. 실제 렌더링 엔진 종류는 기기 확인 필요
- 순정과 다른 그래픽 관련 항목
  | 항목 | 순정 d1xks | 9차 빌드 | 출처 |
  |---|---|---|---|
  | HWUI 렌더러 | `ro.hwui.use_vulkan` 비어 있음(OpenGL) | `ro.hwui.use_vulkan=true`(Vulkan) | `platform/exynos9825/patches/miscs/customize.sh` 67행 (OneROM 9820 모듈) |
  | SF 셰이더 캐시 사전 컴파일 | 기본(켜짐) | `service.sf.prime_shader_cache=0` | `target/d1xks/patches/product_abilist/customize.sh` 212행, 주석: 사전 컴파일이 만드는 렌더 타깃을 gralloc2가 거부해 SF 중단 |
  | system `libui.so` | donor Android 17 | Android 16 gralloc2 지원 `libui.so` + `libui_shim.so` | 같은 파일 200~201행 (vendor mapper가 2.1뿐) |
  | 디스플레이 HAL | 순정 d1xks composer 2.2, allocator 2.0, gralloc, HWC, `libexynosdisplay`, `libacryl` | Note10+(d2s) vendor 빌드로 교체 | `platform/exynos9825/patches/vendor` (ImpulseROM `b975b8c7` "add d2s vendor", 커밋 메시지 "context might broken, needs to be checked later") |
  | `vulkan.mali.so` | 순정 | d2s 빌드 | 같은 곳 |
  | 커널 Mali 드라이버 | r32p1-01bet2 (순정 boot.img) | r38p1-01bet0 | `9820_kernel` `exynos9820_defconfig` `CONFIG_MALI_BIFROST_R38P1=y` (ExtremeXT `deef0c48`, M62 gpex 계층). 사용자 공간 r32p1과 버전 다름 |
  | SF 동기화 | `debug.sf.disable_backpressure=1`만 | `latch_unsignaled=1`, `enable_gl_backpressure=0` 등 | `miscs/customize.sh` 43~51, 239~245행 |
- 블러 관련
  - floating_feature `GRAPHICS_SUPPORT_CAPTURED_BLUR`, `PARTIAL_BLUR`, `3D_SURFACE_TRANSITION_FLAG`는 순정과 같음
  - SF 지원 블러 알고리즘: Gaussian, Kawase, Kawase dual-filtering V2. `debug.renderengine.blur_algorithm`은 `gaussian`, `kawase`만 직접 지정. 기본값은 기기 `dumpsys SurfaceFlinger`의 "Background Blurs Enabled (...)" 줄로 확인 필요
  - SF 렌더링 엔진 후보: GLES(Ganesh), Vulkan(Ganesh), Vulkan(Graphite). 선택 속성 `debug.renderengine.backend`, `debug.renderengine.vulkan`, `debug.renderengine.graphite`
- 전기적 특성(GPU 클럭 표, 전압, 거버너 DT 값)은 12-09 14:00 비교대로 순정과 같음. 이번 점검 범위에서 변경 대상 아님
- 다음 단계: 기기 연결 후 렌더링 엔진 종류, 블러 알고리즘, 프레임 통계(`dumpsys gfxinfo`, `dumpsys SurfaceFlinger`), GPU 클럭 동작, 로그 오류 확인

## 2026-12-10 12:36 프레임 드랍 실기기 측정 결과
- 기기: 9차 빌드, uptime 11시간 24분(12:23 기준). shell 권한만 사용(`su` 없음)
- 부하 평균 12~14: cgroup v1 freezer로 얼린 앱 7개(utilityapp, honeyplayplus, goodlock, thermalguardian, multistar, notes, gamehome)의 스레드가 D 상태로 집계된 값. 실제 CPU idle 788%/800%, CPU PSI some avg60 3.5%. 프레임 드랍 원인 아님
- GPU 가속
  - SurfaceFlinger: `RE GLES (Ganesh)`, `GLES: ARM, Mali-G76, OpenGL ES 3.2 v1.r32p1-01bet2`. 화면 합성 GPU 가속 정상
  - HWUI(앱): `Pipeline=Skia (Vulkan)`, `Pipeline Cache: inactive`(Vulkan 파이프라인 캐시 미사용)
  - GPU sysfs: governor Interactive, 주파수 표 156~754 MHz 9단계(순정과 같음), 모델 `Mali-G76 12 cores`
  - SF 누적: GPU 합성 5,730 프레임 중 677 프레임 마감 초과(11.8%), HWC 프레임 38,882
- 알림창 여닫기(`cmd statusbar`) SystemUI 측정
  | 조건 | 끊김 | 50/90/99 백분위(ms) | Slow UI thread | GPU 99 백분위(ms) | SF GPU 마감 초과/GPU 합성 |
  |---|---|---|---|---|---|
  | 투명도 줄이기 0 (1회) | 26.3% | 21/46/133 | 144 | 15 | 4/277 |
  | 투명도 줄이기 1 (1회) | 26.0% | 23/48/113 | 149 | 18 | 13/282 |
  | 투명도 줄이기 0 (2회) | 24.1% | 21/46/105 | 138 | 16 | 13/293 |
  | 투명도 줄이기 1 (2회) | 24.2% | 23/46/97 | 135 | 15 | 14/293 |
  - 측정 중 GPU: 260 MHz 고정, 평균 사용률 16% (0.1초 간격 120회)
- atrace(12초, 알림창 3회, SystemUI pid 2116 메인 스레드)
  - doFrame 318개 중 16.7 ms 초과 63개, 33 ms 초과 13개. p50 8.5, p90 21.6, p99 89.5, 최대 137.2 ms
  - doFrame 안 메인 스레드 상태: Running 83%, Sleeping 13%, Runnable 4%, D 0%
  - 실행 코어: CPU4~5(중간 코어) 65%, CPU6~7(큰 코어) 24%, CPU0~3 11%. CPU4/5는 2.4 GHz(최대)에서 실행
  - 느린 프레임 시간 사용: traversal 941 ms, animation 495 ms, draw-VRI[NotificationShade] 346 ms, Compose recompose 177 ms, measure 167 ms
  - 결론: 알림창 끊김은 SystemUI 메인 스레드의 CPU 작업량(One UI 9 알림창 레이아웃, 애니메이션) 때문이며 GPU나 블러 때문이 아님
- 설정 앱 스크롤(스와이프 16회) HWUI 비교, `debug.hwui.renderer` 임시 변경
  | 렌더러 | 끊김 | 50/90/99 백분위(ms) | GPU 50/90/99 백분위(ms) |
  |---|---|---|---|
  | Vulkan 1회 | 0.35% | 24/28/32 | 13/16/19 |
  | OpenGL 1회 | 0.70% | 19/25/38 | 6/11/13 |
  | Vulkan 2회 | 0.59% | 21/28/38 | 8/11/15 |
  | OpenGL 2회 | 0.47% | 19/25/32 | 6/11/12 |
  - 끊김 비율은 비슷하고, OpenGL이 프레임 시간과 GPU 시간 모두 짧음
- 최근 앱 화면(홈 ↔ 최근 앱 6회) 런처 측정: 투명도 줄이기 0은 끊김 10.3%/8.9%, 99 백분위 81/61 ms. 1은 8.8%/8.6%, 48/46 ms. 블러가 꼬리 지연(99 백분위)을 늘림
  - Vulkan 첫 측정에서 GPU 99 백분위 4950 ms(최대 구간) 기록. Vulkan 파이프라인 첫 생성 지연 또는 GPU 시간 측정 오류로 추정, 원인 미확인
- 반복 오류 (부팅 후 계속)
  - `vendor.drm-widevine-hal-1-3`: 32비트 바이너리, interpreter `/system/bin/linker`가 64비트 전용 system에 없어 실행 실패. `com.google.android.rkpdapp`이 1초마다 `IDrmFactory/widevine` 재요청 → init 실행 시도 → `sys.init.updatable_crashing=1` → `flags_health_check UPDATABLE_CRASHING`(서버 설정 플래그 초기화) 반복. 4분 30초 로그에서 각 276~323회
  - `slsi-iva-1-0`(`vendor.samsung_slsi.hardware.iva@1.0-service`, 카메라 IVA): 같은 원인으로 `restarting` 상태 유지
  - interpreter가 `/system/bin/linker`인 vendor 실행 파일: `bin/wvkprov`, `bin/boringssl_self_test32`, `bin/hw/android.hardware.drm@1.3-service.widevine`, `bin/hw/vendor.samsung_slsi.hardware.iva@1.0-service`, `bin/hw/android.hardware.cas@1.2-service-lazy`
  - `product_abilist/legacy32/stage-runtime.sh`는 audio, OMX, camera provider만 `s10-linker32`로 바꾸고 위 실행 파일은 대상에 없음. Widevine 의존 `libwvhidl.so`, `liboemcrypto.so`는 순정처럼 `vendor/lib`(32비트)에 있음
  - `libprocessgroup: Failed to write ... /dev/cpuset/cpus: Permission denied` 44회
- ART 상태: SystemUI `speed`(first-boot), 런처 `verify`(vdex), 설정 `verify`(first-boot). `pm.dexopt.first-boot=verify`(OneROM 설정), 백그라운드 최적화 미실행 상태

## 2026-12-10 12:49 CPU/GPU 클럭과 스케줄링 정책 점검 (사용자 허락 12:42 기록: 클럭, 스케줄링 정책 개선 방안 모색, 규칙 9 예외)
- CPU 주파수 표와 거버너: little 442~1,950 MHz, mid 507~2,400 MHz, big 520~2,730 MHz, 모두 schedutil(`up/down_rate_limit_us` 4000, freqvar 표). GPU 156~754 MHz Interactive. 순정 값 그대로
- **schedtune 미적용 (핵심)**
  - 커널: `CONFIG_SCHED_TUNE=y`, `CONFIG_SCHED_EMS=y`. `/proc/cgroups`에서 schedtune hierarchy 0(마운트 없음), `/dev/stune` 없음
  - 순정 Android 12 system: `/system/etc/task_profiles/cgroups_28.json`(schedtune을 `/dev/stune`에 마운트), `task_profiles_28.json`(`MaxPerformance` → schedtune `top-app` 등), `init.rc`가 `/dev/stune/{foreground,background,top-app,rt}` 생성
  - One UI 9 system: `task_profiles/` 폴더 없음, `init.rc`에 stune 블록 없음. libprocessgroup은 여전히 `ro.product.first_api_level`(28)로 `/etc/task_profiles/cgroups_%u.json`, `task_profiles_%u.json`을 읽음 (`libprocessgroup.so`, `libprocessgroup_setup.so` 문자열 확인)
  - vendor `init.exynos9825.rc`(순정과 같음) `on init`의 `top-app` boost 5, prefer_idle 1, util_est_en 1, ontime_en 1 등 쓰기가 대상 경로 없이 실패
  - 커널 `kernel/sched/tune.c` 루트 그룹 기본값 0, `kernel/sched/ems/ontime.c`는 `schedtune_ontime_en(p)`가 0이면 큰 코어 이동 대상에서 제외, `multi_load.c`는 `util_est_en`이 0이면 사용률 추정 미사용
  - 결과: 앱과 SystemUI를 포함한 모든 스레드가 루트 그룹(부스트 없음, ontime 이동 없음, util_est 없음). 12:34 트레이스에서 SystemUI 메인 스레드가 큰 코어 24%, 중간 코어 65%로 실행된 것과 일치
  - `/dev/cpuctl` 그룹은 모두 `cpu.shares` 1024, uclamp 파일 없음(4.14 커널). donor 프로필이 쓰는 cpu 그룹은 사실상 효과 없음
- 사용자 공간 부스트(HyPer HAL `vendor.samsung.hardware.hyper-service`)
  - `config_vendor.json` 부스트 정의는 순정과 같음(donor 쪽 11개 hint 추가). 로그의 `list :` 빈칸은 표시 형식이며, HAL 덤프에 CPUMinFreq/GPUMinFreq 요청 기록 있음(launcher 2,530,000 등) → 동작
  - `/sys/power/cpufreq_min_limit`은 ACME가 PM QoS로 직접 반영하므로 `scaling_min_freq`에 나타나지 않음
  - TABoost(`/dev/cpuctl/top-app/cpu.uclamp.min`), OverLimit(`/sys/devices/system/cpu/cpufreq_limit/*`), `kswapd_perftune_cpumask` 경로는 커널에 없음 (순정 설정에도 같은 항목 있음)
- 발열 제한(SIOP)
  - 순정 d1x 모델 AP 구성요소(LRP): `temp="350:380:450:470"`, CPUFreqMax `-1:1378000:1378000:1248000`, GPUFreqMax `-1:377000:377000:260000` → LRP 38.0 °C 이상에서 큰 코어 1,378 MHz, GPU 377 MHz 고정
  - HyPer 덤프 누적: SDHMS CPUMaxFreq 1,378,000 732초, GPUMaxFreq 377,000 849초
  - SDHMS SIOP 로그(30초 간격 241개, 01:00~12:47): LRP 38 °C 이상 47개, 모두 01:00~01:16(첫 부팅 직후 설정, 충전 중). 최고 LRP 40.2 °C, AP 57.5 °C. 오전 일상 사용 구간은 38 °C 미만
  - donor S24 FE 모델(`siop_r12s_s5e9945`): AP 구성요소 SKIN 기준 38/40/42/45 °C 다단계 PID 제어, CPU 최소 하한 1.6/1.536/1.44/1.056 GHz, GPU 최소 하한 500/450/400/252 MHz
- 확인 못 한 항목: EMS ontime 경계값, `kernel_prefer_perf` 등은 shell 권한으로 읽기 불가(`su` 없음)

## 2026-12-10 12:54 성능 개선 수정 A, B, C (사용자 결정: 진행)
- 수정 전 사본: `oneui-9/backup/perf-sched-20261210/` (`product_abilist/customize.sh`, `legacy32/stage-runtime.sh`, `miscs/customize.sh`)
- A. schedtune 복원 (`target/d1xks/patches/product_abilist/system/etc/`, 모듈 `system/` 폴더라 빌드 때 system 파티션에 복사)
  - `task_profiles/cgroups_28.json`: 순정 HXJ2 파일 그대로(`cmp` 동일). schedtune을 `/dev/stune`에 마운트
  - `task_profiles/task_profiles_28.json`: 순정 파일 기준. JoinCgroup 프로필마다 schedtune 동작 뒤에 donor의 cpu 그룹 동작을 이어 붙임
    - donor 전용 프로필에 schedtune 그룹 추가: `HighPerformanceWI`·`SystemServicePerformance` → foreground, `ServicePerformance`·`MidgroundProcess` → 루트(""), `Dex2oatPerformance` → background (donor 동작 유지)
    - 이유: schedtune 동작이 없는 프로필로 옮겨진 프로세스가 이전 schedtune 그룹(예: top-app)에 남는 것 방지
    - `CpuPolicySpread`/`Pack`은 순정 `STunePreferIdle` 그대로 (donor uclamp 파일은 4.14 커널에 없음)
  - `init/init.d1xks-schedtune.rc`: `on init`에서 `/dev/stune/{foreground,background,top-app,rt,camera-daemon,nnapi-hal}` 생성, `tasks`·`cgroup.procs` system 소유 0664
    - 그룹별 값(top-app boost 5, prefer_idle 1, util_est_en 1, ontime_en 1 등)은 순정 vendor `init.exynos9825.rc`가 기록
- B. 32비트 vendor 실행 파일 (`legacy32/stage-runtime.sh`, `product_abilist/customize.sh`)
  - 대상: `bin/hw/android.hardware.drm@1.3-service.widevine`, `bin/hw/vendor.samsung_slsi.hardware.iva@1.0-service`, `bin/hw/android.hardware.cas@1.2-service-lazy`, `bin/wvkprov`
  - 순정 vendor 바이너리의 interpreter를 `/vendor/bin/s10-linker32`, rpath를 `/vendor/lib/s10-runtime32`로 바꾸고 의존 라이브러리를 s10-runtime32에 추가
  - 같은 경로에 설치, SELinux 라벨은 `vendor_file_contexts` 값(`hal_drm_default_exec`, `hal_camera_default_exec`, `hal_cas_default_exec`, `wvkprov_exec`)
  - 단독 시험(순정 HXJ2 펌웨어, 출력 scratchpad): 284개 라이브러리 staging 성공, `libwvhidl.so`, `liboemcrypto.so` 포함, 4개 실행 파일 interpreter/rpath 변경 확인
- C. HWUI 렌더러 (`platform/exynos9825/patches/miscs/customize.sh`)
  - `ro.hwui.use_vulkan` `true` → `false` (빈 값의 기본 해석에 기대지 않도록 명시)
  - OneROM 설정의 Vulkan 토글(`VulkanPreferenceController`, `persist.sys.unica.vulkan` 기본 true, 토글 시 `debug.hwui.renderer`만 변경되어 재부팅 시 사라짐) 대응
    - system `persist.sys.unica.vulkan=false` 기본값 추가
    - `miscs/system/etc/init/init.d1xks-hwui.rc`: 이 속성 값에 따라 부팅 때 `debug.hwui.renderer`를 `skiavk`/`skiagl`로 설정

## 2026-12-10 13:30 make_rom 10차 결과
- 첫 실행(12:55:08 시작, 13:11:31 완료, 16분 23초): `--debug`로 실행한 판단 착오. 9차는 릴리스 빌드였음(9차 로그의 "Debug USB" 줄은 모듈 속성 파일 적용분)
  - 디버그 빌드 차이: `ro.adb.secure=0`, `persist.log.semlevel=0xFFFFFFFF`(삼성 로그 전체 출력), 각 파티션 `persist.sys.usb.config`에 adb, zip 미서명
  - 결과 zip(5,133,944,685 B) 삭제
- 재실행(13:12:06 시작, 13:28:54 완료, 16분 48초): `DEBUG=false`, `make_rom -f`. 로그 `out/target/d1xks/make_rom-20261210_131206.log`, 콘솔 `oneui-9/make_rom-d1xks-10.console`
  - 로그 오류 없음. 새 파일 5개는 "No fs_config/file_context entry found ... Using default" 경고 후 기본값 적용
- work_dir 확인
  - A: `system/etc/task_profiles/cgroups_28.json`, `task_profiles_28.json` 소스와 바이트 일치. 라벨 `cgroup_desc_file`, `task_profiles_file` (Android 17 `plat_file_contexts`의 `cgroups_[0-9]+.json`, `task_profiles_[0-9]+.json` 항목과 같음, `domain` 읽기 허용). `init.d1xks-schedtune.rc` `system_file`
  - SELinux: `genfscon cgroup` → `cgroup`. `base_typeattr_409`, `vendor_init`, `init`에 cgroup 파일 쓰기 허용. 기기 Enforcing
  - B: 4개 실행 파일 interpreter `/vendor/bin/s10-linker32`, RUNPATH `/vendor/lib/s10-runtime32`, 라벨 `hal_drm_default_exec`, `hal_camera_default_exec`, `hal_cas_default_exec`, `wvkprov_exec`. s10-runtime32에 `libwvhidl.so`, `liboemcrypto.so`
  - C: vendor `ro.hwui.use_vulkan=false`(순정 빈 줄 51행은 그대로, 208행이 뒤에서 덮어씀), system `persist.sys.unica.vulkan=false`, `init.d1xks-hwui.rc`
- 결과: `OneROM/out/OneROM_Delta_9.0.1.1_20261210_d1xks-sign.zip` 5,134,817,842 B, SHA-256 `61892d4d09a3dce00b0b5fb5b16996e93e7da335e6b701079589acba63214135`, `unzip -tq` 오류 없음
- 설치 후 확인 항목
  - `/proc/cgroups` schedtune hierarchy 0이 아님, `/dev/stune/top-app/schedtune.boost` 5, SystemUI와 런처가 `/dev/stune/top-app/tasks`에 있음
  - `init.svc.slsi-iva-1-0` running, `flags_health_check` 반복 없음, Widevine 서비스 등록
  - `dumpsys gfxinfo` `Pipeline=Skia (OpenGL)`, 알림창 측정(12:31 기준 끊김 24~26%)과 비교

## 2026-12-12 01:09 커널 빌드: Issue #7 수정 + KernelSU-Next 33314, target 이미지 교체
- 빌드: `EXTRA_CONFIGS=onerom.config ./build.sh -m d1xks -k y` (사용자 지시), 01:04:31~01:08:43, exit 0. 로그 `kernel/build-d1xks-issue7.log`
  - `-- KernelSU-Next version: 33314`. 경고 2건: defconfig `ONEUI7_WORKAROUND` 재지정, 호스트 도구 `modpost.c` 형 변환(이전 빌드와 같은 종류)
  - Kbuild 메시지에 preinit 관련 출력 없음(465490a2에는 preinit 코드 없음)
- 확인
  - `out/vmlinux` 역어셈블: `sys_newfstat`의 `cp_new_stat` 뒤 경로에서 `ksu_common_newfstat_ret` 호출. LTO로 `ksu_handle_newfstat_ret`이 인라인됨
  - `boot.img` 문자열: `KernelSU: welcome to KernelSU version 33314`, `Linux version 4.14.356-openela-rc1-OneKernel-9.0+ ... Sat Dec 12 01:06:37 KST 2026`
  - `dtb.img` sha256 `71efbafb...`가 이전 빌드와 같음 → 전기적 특성 값 변화 없음. `dtbo.img`는 순정 그대로 두고 교체하지 않음
- 반영
  - 백업: `oneui-9/backup/kernel-ksu33294-20261212/` (이전 `boot.img` sha256 `4305dd57...`, `SHA256SUMS`, `README.md`)
  - `target/d1xks/kernel/boot.img` 교체 (sha256 `e2ce4133ac42312e6d842bec9ce9f92f27747daaece06cce91dec2b0923a78a6`), `SHA256SUMS` 갱신
  - `target/d1xks/kernel/d1xks-ksu-newfstat-hook.patch` 추가 (`fs/stat.c` 차이, 25줄)
  - `target/d1xks/kernel/README.md`, `oneui-9-port.md` 빌드 절차와 버전 표기 갱신
- 커널 저장소 상태: `KernelSU-Next` 서브모듈 커밋 변경과 `fs/stat.c` 수정 모두 미커밋
- 실기기 부팅 미확인. 롬 빌드 안 함, 커밋 없음

## 2026-12-12 01:20 Issue #7 실기기 확인: ksud 부팅 단계 동작, system 마운트는 메타모듈 필요
- 1차 부팅(boot.img 33314 플래시, 관리자 v3.4.0 그대로, 01:15 확인)
  - dmesg: `sys_newfstat: stat init.rc`, `adding ksu_rc_len: 144656 -> 145011`, `read_iter_proxy: append 355`, `append done`
  - init: `processing action (post-fs-data) from (/system/etc/init/hw/init.rc:2983)` → `exec 10 (/data/adb/ksud post-fs-data)` `u:r:ksu:s0`로 실행. init.rc 덧붙이기 수정 확인
  - logcat: 세 단계 모두 `UAPI version mismatch: kernel=5, ksud=4 ... skip`. 관리자 versionCode 33294, `/data/adb/ksud` 3.4.0(uapi 4)
- 2차 부팅(사용자가 관리자 v3.4.2 설치 후 재부팅, 01:19 확인)
  - `ksud 3.4.2 (uapi: 5)`, 관리자 versionCode 33355
  - post-fs-data(0.77초), services, boot-completed 모두 실행(`on_services triggered!`, `on_boot_completed triggered!`)
  - 모듈 8개 `modules_update` → `modules` 이동, `update` 표시 해제. 모듈 `post-fs-data.sh`, `service.sh` 실행, 모듈 `sepolicy.rule` 적용, zygisk(zn-daemon64) 모듈 3개 로드(playintegrityfix, zygisk-detach, zygisk-sui)
  - 경고: 모듈 sepolicy 일부만 적용(zygisksu 10/12, teesim 3/13, zygisk-sui 1/6). 관리자 앱의 SUSFS 조회 오류(`SUSFS operation not supported`)는 커널에 SUSFS가 없어 생기는 정상 응답
  - `siop_model` md5 `923ad373` 그대로, `/proc/1/mountinfo`에 모듈 마운트 없음
- system 파일 미적용 원인: KernelSU-Next 3.x ksud는 모듈 system 파일을 직접 마운트하지 않음
  - `init_event.rs` `on_post_fs_data()`: 모듈 스크립트 실행 뒤 `metamodule::exec_mount_script()` → `/data/adb/metamodule/metamount.sh`가 없으면 마운트 단계 없음
  - 공식 문서(`website/docs/guide/metamodule.md`): "Without a metamodule installed, modules will NOT be mounted"
  - 기기에 `/data/adb/metamodule` 없음. 롬·커널 문제 아님
  - 커널 `CONFIG_OVERLAY_FS=y`, `/proc/filesystems`에 `overlay` 있음 → overlayfs 방식 메타모듈 사용 가능
  - 관리자 앱 공식 목록(`KernelSU-Next-Modules-Repo/meta_modules.json`): meta-overlayfs(KernelSU Developers, 공식 참조 구현), Meta Magic Mount, Meta Magic Mount RS, Hybrid Mount, Mountify, ZeroMount, NoMount
- 자료: `/tmp/claude-1000/s/040742264702/scratchpad/boot-ksu33314/`(1차), `boot-ksu33314-2/`(2차) dmesg·logcat

## 2026-12-12 01:25 meta-overlayfs 설치 후 확인: 기존 모듈의 system 파일이 이미지에 없음
- 사용자: meta-overlayfs v1.3.1(KernelSU Developers, `Meta_OverlayFS_v1.3.1.zip`) 설치 후 재부팅
- 동작한 것: `/data/adb/metamodule` → `/data/adb/modules/meta-overlayfs`, ksud가 `metamount.sh` 실행(`Metamodule mount script executed successfully`), `post-mount.sh` 실행, `modules.img`(2 GiB ext4) loop 마운트
- 결과: `siop_model` md5 `923ad373` 그대로, init 마운트 공간(`/proc/1/mountinfo`)에 overlay 마운트 없음
- 원인: meta-overlayfs는 이중 폴더 구조. 모듈 메타데이터는 `/data/adb/modules/<id>`, 마운트할 내용(`system/` 등)은 `modules.img`의 `mnt/<id>/`
  - 내용 복사는 모듈 설치 때 `metainstall.sh`의 `post_install_to_image()`(`cp -af "$MODPATH/$partition" "$MNT_DIR/$MODID/"`)에서만 일어남
  - 메타모듈보다 먼저 설치된 모듈은 이미지에 내용이 없음. `mnt/`에는 `lost+found`만 있음
  - `system/`이 있는 모듈은 `adguardcert`, `d1xks_siop_test` 2개. 나머지(zygisk, 스크립트 모듈)는 마운트할 파일이 없어 영향 없음
- 조치: 두 모듈을 관리자 앱에서 다시 설치(사용자). 기기에 `d1xks_siop_test.zip`(md5 `55516de5`, 원본과 같음), `adguardcert-v2.3.zip` 있음

## 2026-12-12 01:29 Issue #7 해결 확인: 모듈 system 파일 overlay 적용
- 사용자: `adguardcert`, `d1xks_siop_test` 재설치 후 재부팅
- `modules.img`의 `mnt/`에 `adguardcert/system`, `d1xks_siop_test/system` 생성(01:26, 재설치 때 `metainstall.sh`가 복사)
- `/proc/1/mountinfo`: `/system`에 `overlay KSU ro,lowerdir=.../mnt/adguardcert/system:.../mnt/d1xks_siop_test/system:/system`. `/apex/com.android.tethering/javalib` 바인드에도 같은 overlay가 전파됨
- `/system/etc/s10-sdhms/siop_model` md5 `ed8fdf69`(시험 모듈 파일과 같음), 크기 10,480 B, 레이블 `u:object_r:system_file:s0`
- SDHMS가 새 정책을 읽었는지는 logcat에 직접 표시 없음. Issue #6 부하 재측정으로 확인
- Issue #7 정리
  - 커널: Android 17 init의 `fstat` 크기만큼 읽기에 맞춰 `fs/stat.c` newfstat 수동 훅 추가, KernelSU-Next legacy `465490a2`(33314, UAPI 5)
  - 사용자 쪽 필요 조건: 관리자 v3.4.2(UAPI 5 일치), 메타모듈(meta-overlayfs) 설치, 메타모듈 설치 전에 깔린 `system/` 보유 모듈은 재설치
- 자료: `/tmp/claude-1000/s/040742264702/scratchpad/boot-ksu33314-3/`(meta-overlayfs 첫 부팅), `boot-ksu33314-4/`(재설치 후)

## 2026-12-12 01:32 Issue #7 커밋, push, 이슈 닫기 (사용자 지시)
- 사용자 지시: 커밋, push, Issue #7 닫기. README는 갱신하지 않음. 롬 빌드는 다른 작업 이후로 보류
- 커널 저장소 `kernel/9820_kernel` 로컬 브랜치 `d1xks-stock-electrical`: `c8986484` (`fs/stat.c` newfstat 훅, KernelSU-Next 서브모듈 `465490a2`)
  - 원격 `origin`은 `aaronthetechie1/9820_kernel`(사용자 소유 아님) → push 안 함. 이전 커밋 `4114e6f6`과 같은 방식
  - 작성자는 이전 커밋과 같은 `kevin110419`를 `git -c`로 지정(저장소 설정 변경 없음)
- OneROM `d1xks`: `da4fa78` "d1xks: kernel with KernelSU-Next 33314, init.rc rc injection fix (#7)"
  - 포함: `target/d1xks/kernel/` `boot.img`, `SHA256SUMS`, `README.md`(KernelSU 버전·UAPI, newfstat 훅, 커널 커밋 `c898648`), `d1xks-ksu-newfstat-hook.patch`
  - `git hash-object --no-filters`와 인덱스 비교로 4개 파일 바이트 일치 확인(boot.img는 `binary` 속성)
  - 제외(미커밋 유지): 저장소 `README.md`, `target/d1xks/dvfs/siop_model.xml`(Issue #6), `product_abilist/customize.sh`(sysfs_thermal 규칙). 저장소 `docs/` 사본 갱신 안 함(태그 때 갱신)
  - 버전 번호와 태그 없음(빌드 없음)
- push: `git push mine d1xks` `479f9ec..da4fa78`. GitHub 경고 `boot.img is 50.91 MB; larger than recommended maximum 50.00 MB`(거부 한도 100 MB 미만, 이전 boot.img도 53.3 MB)
- Issue #7: `gh issue close 7 --reason completed`, 원인·수정·실기기 확인·사용 조건(관리자 v3.4.2, 메타모듈, 기존 모듈 재설치) 댓글. 01:32:57 닫힘

## 2026-12-12 01:36 v1.2.2 지정 (사용자 결정)
- 사용자: Issue #7 수정을 v1.2.2로 지정, 다시 커밋·push 지시
- 롬 빌드 없이 커널만 빌드한 변경에 버전을 붙인 첫 사례. 버전 문서에 "롬 빌드 없음 (커널 빌드)", 시각은 커널 빌드 시작(2026-12-12 01:04)으로 기록
- 분류: 수정(Z). KernelSU 모듈 기능이 동작하지 않던 문제 수정
- 01:34 삭제한 커널 빌드 결과는 커널 저장소 `.gitignore`의 `/build/out/` 대상이라 커밋할 변경 없음
- 커밋 대상: 저장소 `docs/` 사본 4개 갱신(`oneui-9-port.md`, `oneui-9-versions.md`, `oneui-9-progress.md`, `oneui-9-progress.log`). 저장소 `README.md`, `siop_model.xml`, `customize.sh`는 계속 제외

## 남은 일 (2026-12-12 01:36 기준)
1. 9차 설치 후 남은 확인: 빠른 설정 배터리 표시 위치, 통화 녹음 (부팅, KOO, SDHMS, wm size/density는 00:53 확인 완료)
   - 해상도 항목 제거(00:57)는 9차 zip에 없음. make_rom 10차 후 설치. 확인 항목: 디스플레이 메뉴에 화면 해상도 항목 없음
2. 실기기 확인: 순정 dtbo와 새 커널 dtb의 오버레이 적용, 순정 HIDL health/thermal/power HAL이 One UI 9에서 동작하는지
3. 검증 필요: 잠금화면 dimens(S10 값), legacy32 스테이징이 9825 vendor에서 성공하는지, 9825 vendor의 audio.service와 legacy32 audio.service 중복
4. git 워크플로 정리 후 저장소 다시 등록 (`OneROM/.git` 없음, 커널은 로컬 브랜치 `d1xks-stock-electrical`)

## 2026-12-10 14:46 Samsung Cloud 동기화 복구 - knoxpatch One UI 9 포팅

### 배경
- 커스텀 롬에서 Samsung Cloud 강화된 데이터 보호(E2EE)/FMM 동기화가 막힘. 이를 푸는 패치가 KnoxPatch(salvogiangri)
- KnoxPatch README는 Samsung Pass/Wallet을 미지원(TEE 내부라 소프트웨어로 못 속임)으로 명시. Samsung Cloud는 지원
- 유지되는 소스는 UN1CA `sixteen`(One UI 8)의 `unica/mods/knoxpatch`. One UI 9 포팅본은 공개 트리에 없음(OneROM seventeen/seventeenqpr2, UN1CA/ExtremeROM 전부 확인, knoxpatch는 구 Ocin4ever One UI 7판이고 disable됨)

### 핵심 근거
- 도너 KmxService(`out/fw/SM-S721B_EUX`, ver 2.0.17.2200) 디코드: `RootOfTrust.<init>(ASN1Encodable)`이 bouncycastle ASN1 시퀀스(=TEE 키 증명 인증서)에서 `mVerifiedBootState`를 파싱. `getVerifiedBootState()`는 그 필드를 반환
- 즉 verified boot 상태는 TEE가 서명한 인증서에서 옴. rezetprop의 prop 스푸핑(`ro.boot.verifiedbootstate=green` 등)으로는 못 바꿈 → 판정 메서드 자체를 덮어써야 함(knoxpatch가 필요한 이유)

### 충돌/제약 (조사 결과)
- OneROM `deknox`(Nuke Knox)가 knoxpatch보다 먼저(d<k) 실행되며 Knox Matrix 스택(KmxService, fabric_crypto, FKeyMaster)을 삭제. 그러면 knoxpatch의 KmxService 패치가 `-f` 가드에서 건너뛰어짐. 실제 10차 빌드 work_dir에 KmxService 없음 확인. UN1CA의 deknox는 이들을 삭제하지 않음(OneROM이 추가한 삭제)
- UN1CA knoxpatch의 git 패치는 One UI 9에 안 맞음: `framework.jar` SystemProperties 훅은 OneROM appspoof의 CrewSpoof 훅과 충돌, `services.jar` ICD 우회(7파일 라인 고정 diff)는 컨텍스트 불일치, `knoxsdk.jar` getAPILevel은 One UI 8 값 39 하드코딩(One UI 9=41)
- 빌드 중 `GET_GALAXY_STORE_DOWNLOAD_URL com.samsung.android.kmxservice`는 `Application is not allowed to use stubDownload` 반환 → UN1CA의 KmxService 다운로드 단계 사용 불가. 도너 번들 apk를 그대로 패치

### 적용한 변경 (1차, Samsung Cloud 집중, 빌드 안전)
- `unica/mods/deknox/customize.sh`: Knox Matrix 삭제 10줄 주석 처리(fabric_crypto, fabric_crypto.rc, FabricCryptoLib.xml/jar, kmxservice 권한 xml, vintf manifest, cryptod/fkeymaster so, KmxService). 나머지 Knox bloat 삭제(DualDAR, HDM, SEM, KnoxGuard 등)는 유지
- `unica/mods/knoxpatch/`: `disable`와 구 Ocin4ever smali 패치 제거. `module.prop`, `customize.sh` 재작성
  - SMALI_PATCH 12개(전부 메서드 시그니처 매칭이라 라인 고정 git 패치보다 견고):
    - `samsungkeystoreutils.jar` AttestParameterSpec `isVerifiableIntegrity()Z` → true
    - KmxService RootOfTrust 3클래스 `getVerifiedBootState()I`→0, `isDeviceLocked()Z`→true
    - KmxService IntegrityStatus common/sdk `getStatus()I`→0, common/fabrickeystore/sdk `isNormal()Z`→true
  - 클래스가 들어가는 dex(smali/ vs smali_classes2/)가 apk마다 달라, 경로 하드코딩 대신 디코드 후 `ls smali*/...`로 실제 경로를 찾는 `KP_FIND` 헬퍼 사용(도너 KmxService는 smali_classes2, samsungkeystoreutils는 smali)

### 검증
- OneROM `scripts/utils/smali_utils.sh`를 소스해 디코드한 One UI 9 바이너리에 실제 SMALI_PATCH를 실행하는 하네스 작성. 12개 패치 전부 적용 성공, LOGE 없음. instance 메서드에 `.locals 0` + `const/4 p0, X` + `return p0` 정상 생성 확인

### 제외(2차 후보, Samsung Cloud가 여전히 안 되면 추가)
- `framework.jar`/`knoxsdk.jar` KnoxPatchHooks 레이어(scpm용 ro.build.type 스푸핑, EDM API 레벨). SystemProperties 훅은 appspoof와 병합 필요, classes6 메서드 수 65022로 dex 한도(65536) 근접 위험
- `services.jar` ICD 증명 재작성 7파일 패치(주로 키스토어 증명/Pass/엔터프라이즈용). `isDeviceRootKeyInstalled`는 One UI 9에서 `Injector.smali`로 이동(경로도 다름)
- Pass/DualDAR용 `DarManagerService.checkDeviceIntegrity`/`isDeviceRootKeyInstalled`, `StorageManagerService.isRootedDevice`(범위 제외)

### 남은 일
1. make_rom 재빌드 후 실기기 설치: Samsung Cloud 로그인 → 강화된 데이터 보호/자동 동기화 동작, FMM 등록 확인. CSC 변경 이력 있으면 data wipe 필요
2. 안 되면 2차(KnoxPatchHooks 레이어 또는 ICD 패치) 추가 검토

## 2026-12-10 15:08 make_rom 11차 결과 (knoxpatch 포팅 반영)
- 실행: 14:59:03 시작, 15:07:58 완료(8분 54초). `source buildenv.sh d1xks; DEBUG=false bash scripts/make_rom.sh -f`(릴리스). 콘솔 `oneui-9/make_rom-d1xks-11.console`
- 결과: `OneROM/out/OneROM_Delta_9.0.1.1_20261210-1_d1xks-sign.zip` 5,151,062,779 B, SHA-256 `0c20f1ca28b99adcc2e699c419b1e0cea6022920f82dfb6baf979d3bb3608fbc`, `unzip -tq` 오류 없음
  - 같은 날짜 zip이 있어 파일 이름에 `-1`이 붙음. 10차 zip(`..._20261210_d1xks-sign.zip`)은 그대로 남음
- 콘솔 경고: `Can't open /vendor/lib/s10-runtime32/...` 284줄, 10차와 같은 수(legacy32 staging의 기존 경고)
- knoxpatch: `ro.config.iccc_version` 삭제, `wlan.wfd.hdcp=disable`, samsungkeystoreutils `isVerifiableIntegrity` 1개 + KmxService RootOfTrust/IntegrityStatus 11개 적용. KmxService 재빌드, 서명
- deknox: KmxService, FabricCryptoLib.jar/xml, kmxservice 권한 xml 유지 확인
- 확인된 제약: `target/d1xks/patches/product_abilist/customize.sh:315-319`(beyond1lte에서 가져온 블록)가 `fabric_crypto`, `fabric_crypto.rc`, `fabric_crypto_manifest.xml`, fkeymaster cpp/ndk so를 따로 삭제
  - 원인: 기기 vendor에 `vendor.samsung.hardware.security.fkeymaster` HAL이 없음(vendor에는 keymaster 4.0, drk 2.0, sem, skpm만 있음). fabric_crypto는 이 HAL을 쓰는 Knox Matrix 데몬
  - 따라서 KmxService는 있지만 fabric_crypto 경로는 동작하지 않음. Samsung Cloud 동기화가 fabric_crypto 없이 되는지는 실기기 확인 필요. 이번 빌드에서는 이 블록을 바꾸지 않음
- 설치 후 확인 항목: Samsung Cloud 로그인 → 강화된 데이터 보호/자동 동기화, FMM 등록, `logcat | grep -i kmx` 오류. 10차 확인 항목(schedtune, IVA/Widevine, HWUI)도 이 zip으로 함께 확인

## 2026-12-10 15:54 11차 설치와 첫 부팅 확인
- 설치: 9차 실행 중이던 기기에 data 유지 설치(CSC 같은 KOO). `adb.exe reboot recovery` → TWRP sideload 상태(15:34:49) → `adb.exe sideload`(15:34:53~15:44:35, Total xfer 1.00x), Updater RC=0, 설치 580초, cache 포맷
- 첫 부팅: 15:44:51 재부팅, 15:46:22 `sys.boot_completed=1`. `ro.build.display.id` `OneROM Delta 9.0.1.1 (d1xks) (S721BXXSFEZJ1) 20261210`, `ro.csc.sales_code=KOO`
- 15:52~15:53 adb 연결이 한 번 끊김. uptime 8분으로 재부팅은 아님. 부하 평균 11~12는 9차(14시간 가동)와 같은 수준

### 10차 변경(A, B, C) 확인
- A: `/proc/cgroups` schedtune hierarchy 5. top-app `prefer_idle 1`, `util_est_en 1`, `ontime_en 1`, foreground `util_est_en 1`, `ontime_en 1`. SystemUI는 top-app, 런처는 foreground
  - top-app `schedtune.boost`는 0. vendor `init.exynos9825.rc:46`이 5를 쓰지만 부팅 후 0으로 읽힘(부팅 1분, 1분 20초 후 모두 0). 다른 경로(perf HAL 등)가 다시 쓰는지 추가 확인 필요
- B: `android.hardware.drm@1.3-service.widevine`(pid 1291), `vendor.samsung_slsi.hardware.iva@1.0-service`(pid 1362) 실행, lshal에 widevine `IDrmFactory`/`ICryptoFactory` 등록. `init.svc.slsi-iva-1-0=running`
- C: `ro.hwui.use_vulkan=false`, `persist.sys.unica.vulkan=false`, `debug.hwui.renderer=skiagl`

### knoxpatch 결과 (문제 2건)
1. KmxService 서명 변경으로 인한 크래시
   - 15:47:05 `KmxServiceReceiver.setForceUpdateVerifierFlag`에서 `NullPointerException`(Boolean null), 이후 15:54까지 재발 없음
   - 직전 로그: `hiddenapi: Accessing hidden method UserInfo->isSecureFolder()Z ... domain=platform, api=blocked) from ... (domain=app) ... denied`
   - 원인: knoxpatch가 apk를 디코드, 재빌드해서 빌드 서명 단계가 AOSP 테스트 키로 다시 서명. 도너 KmxService와 `framework-res.apk`는 Samsung 플랫폼 인증서(SHA-256 `34df0e7a...0a42`), 빌드 결과 KmxService는 AOSP 테스트 키(`c8a2e9bc...2ab8`). 플랫폼 서명이 아니어서 hidden API 도메인이 `app`으로 바뀜
2. Samsung Cloud 앱이 자체 KmxSdk로 판정
   - `com.samsung.android.scloud`(pid 5392) 안에 KmxSdk v2.0.18이 들어 있어, KmxService가 아니라 앱 안에서 키 증명 인증서를 직접 해석
   - 로그: `Verified boot state : Unverified`, `ROT : VerifiedBootState is invalid`, `certificate chain verification failed.`, `1-1| FAIL to Get SAK UID.`, 이어서 `Re-register is required due to e2eeType changed`
   - 증명 인증서의 OS Patch Level은 202308(TEE가 보고하는 기기 값)
   - 따라서 KmxService 패치만으로는 Samsung Cloud의 판정을 바꾸지 못함
   - Samsung Cloud 앱을 같은 방식(smali 수정 후 재서명)으로 고치면 서명이 바뀜. 증명 인증서의 Attestation Application ID에 앱 서명 digest(Samsung `34DF0E7A...`)가 들어가므로 재서명은 서버 쪽 검증에도 영향 가능

### 남은 일 (2026-12-10 15:54 기준)
1. 사용자 실기기 확인: Samsung Cloud 로그인 → 강화된 데이터 보호/자동 동기화, FMM 등록
2. 동기화가 안 되면 방식 재검토: 재서명 없는 방식(프로세스 안 후킹) 또는 KmxService 플랫폼 서명 문제 대응. 결정은 사용자
3. top-app `schedtune.boost` 0 원인 확인

## 2026-12-10 16:04 Samsung Cloud E2EE 심층 확인 1차 (사용자 지시 15:58, 루트 전)
- 사용자 정보: ExtremeROM One UI 7에서도 E2EE가 동작하지 않았음. 패치가 outdated일 가능성
- 분석 대상: 기기 `/data/app`의 Samsung Cloud(`com.samsung.android.scloud`, Galaxy Store 업데이트본), SCPM(`com.samsung.android.scpm` 9.0.09.2, data/app). scratchpad에서 baksmali로 디코드

### Samsung Cloud 앱 내장 KmxSdk(v2.0.18)
- `com/samsung/android/kmxservice/sdk/util/k.g(Certificate[], byte[])`: 키 증명 체인 검사. challenge 일치 → 하드웨어 키 → `h.c`(VerifiedBootState) 0 → `h.b`(deviceLocked) true → 루트 인증서 검증 순서. 실패 시 `ROT : VerifiedBootState is invalid` 또는 `ROT : Device is unlocked`
- 실패하면 SAK UID를 KmxService에서 받는 대체 경로 사용(`VC :201702200` 로그 뒤 `getSAKUid` 값). KmxService가 있어야 이 경로가 동작
- 인증서 내용은 TEE가 서명하므로 기기 쪽 패치로 바꿀 수 없음

### SCPM KPS 거부
- `KpsPackageChecker`(`com/samsung/scpm/pam/kps/d0`): 허용 서명 목록 `g0.a`(HashMap)가 비어 있으면 `signatures is empty`, 이어서 Samsung 서명(`34df0e7a...`)인 scpm, scloud도 `signature is not allowed` → `rcode 80100000 Unauthorized`
- 목록은 `ScspKps.getConfigurations()`의 `KpsAppVo.signatures`로 채워짐(서버 설정). 같은 시각 SCPM `identity/v2/user/register`가 IOException으로 실패해 목록을 못 받은 상태

### 네트워크
- 기기가 비행기 모드(`airplane_mode_on=1`, `wifi_on=3`, `Active default network: none`)
- 부팅 이후 SCPM, Samsung Cloud의 서버 요청(user/register, challenge, EDP 정책, E2EE 상태)이 모두 `60000004 IOException`, `60000001 No network`로 실패. 위 KPS 거부도 이 영향일 수 있어 네트워크 연결 후 재확인 필요

### 서버 쪽 증명
- Samsung Cloud attestation 플러그인(`com/samsung/scsp/plugin/attestation/`): `ChallengeGenerator`가 서버에서 challenge를 받고, `SakAttestationProvider`(Samsung 증명 키)/`GakAttestationProvider`(Google 증명 키)로 키 증명 후 `AttestationExecutor.encode`가 인증서 체인을 Base64로 만들어 등록 요청에 담음
- 서버가 이 체인의 RootOfTrust(verified boot 상태 Unverified, 잠금 해제)를 직접 검사한다면 기기 쪽 smali 패치로는 우회 불가. knoxpatch(KmxService/samsungkeystoreutils 반환값 변경)는 이 단계에 관여하지 않음
- 서버 응답 코드는 네트워크 연결 후 확인 필요

## 2026-12-10 16:10 Samsung Cloud E2EE 심층 확인 2차 (네트워크 연결 후)
- 루트: `adb root`는 릴리스 빌드라 거부, shell에 KernelSU Next su 미허용. 아래 확인은 루트 없이 진행
- 재현: 16:06 SCPM, Samsung Cloud 강제 종료 후 `am start -a com.samsung.android.scloud.app.activity.LAUNCH_EDP_SKS_MAIN`(향상된 데이터 보호 화면)으로 서버 흐름 시작

### 결과 (16:07:00~16:07:02 로그)
1. KPS 서명 허용 목록: 네트워크 연결 후 정상 로드. `requestKeySync` 1단계 `result = 1, rcode = 20000000`. 1차의 `signatures is empty`, `80100000`은 네트워크 없음 때문이었음
2. 서버 `POST /kps/v2/manage/check-essential` 응답: `{"rcode":40305002,"rmsg":"fabric key distribution required"}`
3. 이어서 KmxService `E2eeService.getMemberKeyPQC` → `FabricKeyStoreImpl` → `FabricCrypto.existKey`에서 `IFabricCryptoService` null로 NPE → SCPM `rcode 90005001 KMX ERROR` → Samsung Cloud `Service key sync was failed`
4. 화면(스크린샷 `oneui-9/backup/screen-edp.png`): "백업 및 동기화된 데이터 암호화됨 ... 향상된 데이터 보호 기능을 사용하고 있습니다. 암호화 설정을 확인하거나 변경하려면 One UI 5.1.1 이상이 설치된 기기가 필요합니다." 계정은 이미 E2EE 사용 중이고, 이 기기는 E2EE 참여 기기로 인정되지 않음

### 원인: Knox Matrix fabric key 하드웨어 기반 없음
- `IFabricCryptoService`는 system 데몬 `fabric_crypto`가 제공. `target/d1xks/patches/product_abilist/customize.sh:315-319`가 이 데몬을 삭제(11차 결과 절 참고)
- `fabric_crypto`는 vendor AIDL HAL `vendor.samsung.hardware.security.fkeymaster`(`ISehFkeymaster`)가 필수. 바이너리에 `Check failed: fKeymaster`
- 도너(SM-S721B) `vendor/bin/vendor.samsung.hardware.security.fkeymaster-service`는 TEE 앱 UUID `00000000-0000-0000-0000-4662436b6d52`("FbCkmR", fabric keymaster)에 `TEECS_OpenSession`으로 연결. 이 TEE 앱은 도너 `vendor/tee/`에 있고 순정 d1xks `vendor/tee/`에는 없음
- TEE 앱은 SoC별 TEEgris 버전과 서명에 묶여 있어 Exynos 2400용 파일을 Exynos 9825에 옮겨 쓸 수 없음. 따라서 fkeymaster HAL, fabric_crypto, fabric key 발급 모두 이 기기에서 불가
- 결론: 향상된 데이터 보호(E2EE)는 기기 TEE 기능(fabric key)이 필요하고, Note10의 TEE에는 이 기능이 없음. 부트로더 잠금/verified boot 우회 패치(knoxpatch)와 무관하게 동작 불가. ExtremeROM One UI 7에서 안 된 것도 같은 원인으로 판단

### knoxpatch 변경의 효과
- KmxService smali 패치(RootOfTrust/IntegrityStatus)는 위 흐름에 영향 없음. 반대로 재서명 때문에 부팅 때 1회 크래시(15:47 기록)
- KmxService 자체는 Samsung Cloud 내장 KmxSdk의 SAK UID 대체 경로(`getSAKUid`)에 쓰임

### 남은 일 (2026-12-10 16:10 기준)
1. knoxpatch/deknox 변경 처리 방향 결정(사용자): 11차 상태 유지, KmxService만 유지하고 smali 패치 제거(Samsung 서명 유지), 10차 상태로 되돌림 중 선택
2. E2EE 없이 쓰려면 계정의 향상된 데이터 보호를 지원 기기에서 끄는 방법뿐(기기 쪽 해결 불가)
3. top-app `schedtune.boost` 0 원인 확인(15:54 절)

## 2026-12-10 16:30 보안 폴더, 향상된 데이터 보호 메뉴 "루팅된 기기" 차단 수정 (사용자 지시 16:12)
- 사용자 판단: E2EE 미작동은 불가피(Note10 공식 One UI 4.1, E2EE는 One UI 5.1.1 이상). 메뉴 진입 차단만 수정

### 원인
- 향상된 데이터 보호(SCPM `com.samsung.scpm.pdm.e2ee.view.MainActivity`): 화면 "보안을 위해 루팅되거나 허가되지 않은 방법으로 수정된 폰에서는 향상된 데이터 보호 설정을 사용할 수 없습니다."
  - `MainActivityViewModel.getDeviceIntegrity` → SCPM 내장 KmxSdk `d3/e`: `ro.build.type`이 user면 `k.b()` 실행, 아니면 `This is not USER binary. Skip check integrity`
  - `k.b()`: `AttestParameterSpec.Builder.setDeviceAttestation(true).setVerifiableIntegrity(true)` → `AttestationUtils.attestDevice` → keystore2 `add_attestation_parameters : attestDevice()` → skeymint `errorCode : -66`(`CANNOT_ATTEST_IDS`) → 결과 2147483647 → `deviceIntegrityLive is false. Rooting device?`
- 보안 폴더(`com.samsung.knox.securefolder` 2.0.30.32): 화면 "폰에 승인되지 않은 소프트웨어가 설치되어 있어 보안 폴더를 사용할 수 없습니다."(`sf_creation_failed_by_rooted_device_message`)
  - `WelcomeViewModel.onClickContinue` → `isCompromisedDevice()`: `IDarManagerService.isKnoxKeyInstallable()`(`verifyDeviceIntegrity`)와 `isDeviceRootKeyInstalled()` 중 하나라도 false면 차단
  - services.jar `DarManagerService.checkDeviceIntegrity`: `KnoxTestKey` 증명 인증서의 Integrity Status를 읽음. 로그 `TrustBoot : Abnormal`, `Warranty : Abnormal`, `ICD : Abnormal`, `Kernel Status : Abnormal`, `EM Token status : false` → false
  - 기기 속성(`ro.boot.warranty_bit=0`, `verifiedbootstate=green`)은 이미 정상값이지만 TEE 서명 값이라 무관

### 수정 (UN1CA sixteen knoxpatch와 같은 방식, 수정 전 사본 `oneui-9/backup/knox-sf-scpm-20261210/`)
- `unica/mods/knoxpatch/customize.sh`: services.jar SMALI_PATCH 3개
  - `DarManagerService.checkDeviceIntegrity([Ljava/security/cert/Certificate;)Z` → true
  - `DarManagerService.isDeviceRootKeyInstalled()Z` → true
  - `StorageManagerService.isRootedDevice()Z` → false (flash.locked와 su 파일 검사)
- `platform/exynos9825/patches/appspoof/port_appspoof.py`: 기존 CrewSpoof(SystemProperties/SemSystemProperties.get 훅, Instrumentation.newApplication 훅)에 `sScpm` 필드 추가. `apply()`에서 패키지가 `com.samsung.android.scpm`이면 표시, `prop()`에서 표시된 프로세스의 `ro.build.type`만 `eng` 반환
  - KmxSdk는 리플렉션으로 `android.os.SystemProperties.get(String)`을 호출하므로 훅 적용됨. 다른 프로세스 영향 없음
  - UN1CA KnoxPatchHooks의 `sSpoofBuildTypeProp`(SCPM만 eng)과 같은 동작

### make_rom 12차 (사용자 요청 없이 시작한 빌드, 16:19 지시 후 전역 규칙 11 추가)
- 16:19:29 시작, 16:28:55 완료(9분 26초), 릴리스. 콘솔 `oneui-9/make_rom-d1xks-12.console`
- 로그: `+ ro.build.type=eng for: com.samsung.android.scpm`, knoxpatch services.jar 3개 반환값 교체. `Can't open` 경고 284줄(11차와 같음), 공간 부족 오류 없음
- 결과물 확인(work_dir 디컴파일): `DarManagerService.checkDeviceIntegrity`/`isDeviceRootKeyInstalled` `const/4 p0, 0x1; return p0`, `StorageManagerService.isRootedDevice` `const/4 v0, 0x0; return v0`, framework.jar classes7 `CrewSpoof.prop` 첫 분기 `sScpm` → `ro.build.type` → `"eng"`
- zip: `OneROM/out/OneROM_Delta_9.0.1.1_20261210-2_d1xks-sign.zip` 5,151,173,652 B, SHA-256 `c428e185fe55eee94062d2228d08a393ab0408401f92648c39918f800758c993`, `unzip -tq` 오류 없음
- 설치 후 확인 항목: 설정 > 보안 > 보안 폴더 생성 화면에서 차단 대화상자 없음, 향상된 데이터 보호 메뉴에서 루팅 안내 없음(E2EE 자체는 fabric key 부재로 계속 불가), logcat `isCompromisedDevice() - This device is normal state`

### 남은 일 (2026-12-10 16:30 기준)
1. 12차 설치 여부 사용자 결정
2. knoxpatch KmxService smali 패치 처리 방향 사용자 결정(16:10 절 1번)
3. top-app `schedtune.boost` 0 원인 확인

## 2026-12-10 16:59 KmxService 패치 제외(사용자 결정), 12차 설치와 보안 폴더 확인
### KmxService (사용자 결정: 2번, 유지하고 smali 패치 제외)
- `unica/mods/knoxpatch/customize.sh`: KmxService RootOfTrust/IntegrityStatus SMALI_PATCH 11개 블록 삭제. 남은 패치는 samsungkeystoreutils `isVerifiableIntegrity`, services.jar 3개. 머리 주석에 제외 이유(재서명 크래시, fabric key 부재로 E2EE 불가) 기록. `module.prop` 설명 갱신
- `unica/mods/deknox/customize.sh`: Knox Matrix 주석을 KmxService 원본 유지 이유로 갱신(동작 변화 없음)
- 수정 전 사본: `oneui-9/backup/kmx-smali-20261210/`
- 빌드 없음(전역 규칙 11). 12차 zip에는 KmxService 패치가 남아 있음

### 12차 설치
- 9차 이후 같은 KOO CSC라 data 유지. `adb.exe reboot recovery` 후 sideload 모드가 자동으로 켜지지 않아 `adb shell twrp sideload`로 진입(16:39:07)
- 전송 16:39:10~16:48:41(adb exit 0, Total xfer 1.00x). 이후 기기가 sideload 상태로 남았다가 16:52:47 recovery로 복귀, TWRP가 재시작되어(uptime 29초, `sec_reset.reset_reason=5`) `/tmp/recovery.log`와 `/cache/recovery/last_log`에 설치 기록 없음
- 설치 완료 판단 근거: system 파티션 `services.jar`, `framework.jar` SHA-256이 12차 work_dir과 일치, `boot`/`up_param` 파티션이 zip의 `boot.img`/`up_param.bin`과 일치, `/data/dalvik-cache` 비워짐(updater 마지막 단계 cleanup.sh 실행)
- 첫 부팅: 16:53:38 재부팅, 16:55:09 `sys.boot_completed=1`

### 확인 결과
- 보안 폴더: 설정 > 보안 및 개인정보 보호 > 기타 보안 설정 > 보안 폴더 > 계속에서 차단 대화상자 없이 "보안 폴더 만들기" 진행. `pm list users`에 `UserInfo{150:Secure Folder:61010} running`. 잠금 방식 설정 화면(`LockTypePreferenceActivity`)에서 중단(사용자 선택 필요)
  - 판정만 확인하려 했으나 "계속" 이후 생성이 자동으로 진행됨. 생성 중단 시 상태 손상 우려로 끝까지 대기
- KmxService 크래시 2회(16:55:58, 16:57:56). 12차 zip의 KmxService 패치 때문이며 다음 빌드에서 제거
- 향상된 데이터 보호 메뉴: 보안 폴더 설정 화면이 열려 있어 아직 확인 안 함

### 남은 일 (2026-12-10 16:59 기준)
1. 사용자: 보안 폴더 잠금 방식 설정(또는 취소) 후 향상된 데이터 보호 메뉴 진입 확인
2. 다음 빌드(사용자 지시 시)에 KmxService 패치 제외 반영
3. top-app `schedtune.boost` 0 원인 확인

## 2026-12-10 17:02 향상된 데이터 보호 메뉴 "Knox Matrix에서 응답이 없음" (사용자 보고 17:00)
- 사용자 확인: 보안 폴더 동작
- 향상된 데이터 보호 메뉴: 루팅 안내 대신 "Knox Matrix에서 응답이 없음 / 이 문제가 지속되면 삼성 멤버스로 문의하여 도움을 받으세요." 화면
- 로그(SCPM pid 15572, 16:59:23~16:59:25)
  - `[SCPMV2][MainActivityViewModel]: getDeviceIntegrity` → `KMX|DeviceInfoManagementImpl: This is not USER binary. Skip check integrity` (12차 CrewSpoof 수정 동작 확인)
  - `E2eeApi.GetStates: onSuccess: {GALLERY=OFF, BACKUP=ON, SYNC=ON}` (계정은 E2EE 사용 중)
  - `E2eeApi.getStatesWithKeySync` → 서버 `kps/v2/manage/check-essential` `{"rcode":40305002,"rmsg":"fabric key distribution required"}` → KmxService `FabricCrypto.existKey`에서 `IFabricCryptoService` null → `[rcode] 90005001 KMX ERROR` → `[SCPMV2][ErrorFragment]: onViewCreated: 90005001`
- 원인: 16:10 절과 같음. fabric_crypto 데몬은 vendor fkeymaster HAL과 TEE 앱("FbCkmR")이 필요하고 Note10에는 없음. 루팅 판정 이후 단계의 하드웨어 한계로 기기 쪽 해결 불가

## 2026-12-10 17:17 GitHub 저장소 재등록 준비, 버전 규칙 (사용자 지시 17:10, 결정 17:13)
- 버전 규칙과 1~12차 버전 표: `oneui-9-versions.md`. 12차 = `v1.0.0`, 1~11차는 소스 이력이 없어 표로만 기록
- 저장소 구성 (사용자 결정)
  - `OneROM/`을 다시 git 저장소로: upstream DaDevMikey/OneROM `seventeen` 전체 이력 fetch 후 `d1xks` 브랜치를 `551a42e`(2026-12-02, upstream 최신)에 연결하고 index만 리셋
  - 기반 커밋 근거: 계획 문서 기록 "seventeen 최근 커밋 2026-12-02"와 일치, 리셋 후 upstream 파일 변경 11개, 삭제 6개(knoxpatch 구 패치)로 작업 이력과 일치
  - `v1.0.0` 태그는 현재 소스(12차 + KmxService smali 패치 제외)에 붙임
- `.gitattributes`에 `*.ttf binary` 추가
  - 원인: upstream `platform/exynos9820/patches/emoji_95/files/SamsungColorEmoji_95.ttf`가 CRLF 바이트를 포함한 채 저장되어 `* text eol=lf` 규칙으로 변경 파일로 표시. 내용은 upstream과 같음(20,451,449 B)
- 문서 사본: `oneui-9/docs/` 문서와 `oneui-9/README.md`를 저장소 `docs/`에 복사 (`README.md`는 `docs/oneui-9-install.md`로)

## 2026-12-10 17:19 GitHub 비공개 저장소 발행, v1.0.0
- 저장소: github.com/kevin110419/d1xks-oneui9 (PRIVATE, 기본 브랜치 `d1xks`). remote `origin` = DaDevMikey/OneROM, `mine` = 이 저장소
- 커밋 `e7b5c5d`(upstream `551a42e` 위 1개), 주석 태그 `v1.0.0`. 585개 파일 변경(추가 569, 수정 10, 삭제 5, 이름 변경 1)
  - 확인: 추가·수정 579개 파일의 index 해시가 작업 트리(`git hash-object --no-filters`)와 일치, 모드 변경 없음, 커밋 후 작업 트리 깨끗함
- 작성자: 저장소 전용 설정 `kevin110419`, GitHub noreply 주소
- push 경고: 50 MB 넘는 파일(S10 `boot.img` 등)은 upstream 이력의 파일. 100 MB 넘는 파일 없음
- 저장소 `docs/`는 이 커밋 시점 사본이라 이 절과 17:18 이후 기록은 없음. 다음 태그 때 갱신

## 2026-12-10 17:22 12차 실기기 logcat 오류 점검 (logcat 수집 17:19, 부팅 16:53:38 이후 전체 버퍼)
- 수집: `adb.exe logcat -d -b all`(260,630줄), crash 버퍼, `dumpsys sensorservice`, `ps -A` D 상태, `top`. dmesg는 klogctl 권한 거부로 확인 못함
- 1. 후면 4K 60fps 동영상에서 프레임 손실 (실제 결함)
  - 17:05:56~17:06:03 후면 카메라(CAM0) 3840x2160, `recording-fps=60`, `sw-vdis=true` 세션에서만 `REQUEST ERROR` 51회, 약 5프레임마다 1회(초당 약 12회)
  - HAL 경로: `ExynosCameraBufferSupplier [ISP_BUF] Failed to getBuffer. ret -22` → `PIPE_ISP Frame get src buffer fail` → `REQUEST ERROR` → 앱 `BeautyVideoMaker: onPreviewRequestError` 51회
  - FHD 60fps VDIS, 논리 카메라 20(후면) FHD 30fps 세션은 REQUEST ERROR 없음(프레임 드롭 7~12회). 17:36 정정: 처음 기록의 "전면"은 오기, ID 20은 후면 논리 카메라
  - 원인 후보: `target/d1xks/patches/camera/system/cameradata/camera-feature.xml`(Impulse 출처, 기기 설치본과 md5 `9c9c85af...` 일치)의 `BACK_CAMCORDER_RESOLUTION_FEATURE_MAP_3840X2160_60FPS`가 `vdis="true"`. 순정 N971N(`out/fw/SM-N971N_KOO`)은 `vdis="false"`. 3840X1644_60FPS도 순정 `vdis="false"`
  - 이 xml은 순정 대비 다른 줄도 다름(초광각 해상도 4608 계열, 촬영 모드 목록 등, diff 208줄)
- 2. SensorService 클라이언트 리스너 등록 실패 (영향 확인 필요)
  - `SensorService: Failed to addFrozenStateChangeCallback (pid, uid), error=-38. Cleaning up linkToDeath and aborting registration.` 20회, 카메라(uid 10117), Google 앱(10228), 보안 폴더 앱(15010277) 등
  - -38 = ENOSYS: 4.14 커널 binder에 frozen 상태 알림 미지원. DisplayManagerService는 `not supported`로 넘어가고 AudioFlinger는 W 로그 후 계속 진행, SensorService만 등록 중단
  - `dumpsys sensorservice`: 일반 이벤트 연결 5개 정상, `Client Listeners (0 registered)`. 등록이 막히는 API가 무엇인지, 앱 기능 영향은 미확인
- 3. KmxService 크래시 2회(16:55:58, 16:57:56): 기록된 예상 동작(12차 smali 패치 포함), 13차에서 제거 예정
- 4. 기능 영향 낮음(로그 잡음, 순정 커널 한계)
  - `ResilientAtomicFile: Failed to enable fs-verity ... Permission denied` 57회: package restrictions, user info 파일 verity 보호 실패, 파일 쓰기는 계속 진행. 4.14 커널 fs-verity 미지원
  - `libprocessgroup: Failed to write '0-7' to /dev/cpuset/cpus` 139회(system_server): 루트 cpuset의 cpus는 cgroup v1에서 쓰기 불가
  - `gralloc: Unrecognized format 0x5 usage 0x8000` 115회: 터치할 때마다 커서 플레인 4x4 버퍼 할당 시도, Exynos gralloc 미지원
  - 카메라 앱 `VendorTagDescriptor: Tag name 'cameraType' does not exist` 등 약 3,000회: 신형 카메라 앱이 S10 HAL에 없는 vendor tag 조회
  - `MediaProviderConfigOverlay` idmap 생성 실패(`config_disable_media_processing_for_search` 리소스 없음)
- 정상 범위로 판단
  - load average 12: tz_worker 8개, sugov, dhd 등 커널 스레드와 동결 앱(갤러리 등) D 상태 집계, CPU 유휴 786%/800%
  - lmkd 회수 13회: 16:58:27~30 보안 폴더 생성 시점 집중, 현재 MemAvailable 5.8 GB
  - RILClient 연결 거부 116회: 부팅 16:54:37~16:54:43 rild 준비 전, 이후 연결 성공
  - SELinux avc denied 없음(logcat 기준), native crash와 ANR 없음

## 2026-12-10 17:33 make_rom 13차 결과 (KmxService 패치 제외 반영, 사용자 지시 17:23)
- 실행: 17:23:18 시작, 17:31:53 완료(8분 34초). `source buildenv.sh d1xks; DEBUG=false bash scripts/make_rom.sh -f`(릴리스). 콘솔 `oneui-9/make_rom-d1xks-13.console`
- 결과: `OneROM/out/OneROM_Delta_9.0.1.1_20261210-3_d1xks-sign.zip` 5,152,107,252 B, SHA-256 `33ba3fef6a8e8c93c74a4a27aa50b9981bd29787d4b8070b084946b19f7327cc`, `unzip -tq` 오류 없음
- 콘솔: error/fail 0줄, `Can't open` 경고 284줄(12차와 같음)
- knoxpatch: `ro.config.iccc_version` 삭제, `wlan.wfd.hdcp=disable`, samsungkeystoreutils `isVerifiableIntegrity`, services.jar `checkDeviceIntegrity`/`isDeviceRootKeyInstalled`/`isRootedDevice` 적용. KmxService 패치 줄 없음
- work_dir `KmxService.apk`가 도너 `fw/SM-S721B_EUX` 원본과 SHA-256 `b5dd35d0...9174` 일치(재서명 없음)
- 설치 후 확인 항목: KmxService 크래시 없음, 보안 폴더 진입 유지

## 2026-12-10 17:34 13차 v1.0.1 커밋과 push (사용자 결정 17:33)
- 분류: 버그 수정(12차 KmxService 크래시) → `v1.0.1`
- 13차 빌드 소스는 `v1.0.0` 커밋(e7b5c5d)과 같음. KmxService 패치 제외가 이미 그 커밋에 들어 있었음
- 커밋 `c68a988`: `docs/` 사본 3개 갱신(progress.log, progress.md, versions.md). 태그 `v1.0.1`
- push: `mine` d1xks, v1.0.1. `git ls-remote`로 원격 d1xks = v1.0.1 = c68a988 확인
- 저장소 `docs/oneui-9-progress.log` 사본에는 17:34 git 기록 두 줄이 없음(커밋 뒤에 기록)

## 2026-12-10 17:36 카메라 문제 GitHub Issue #3 발행 (사용자 지시)
- https://github.com/kevin110419/d1xks-oneui9/issues/3 , 라벨 `bug`
- 제목: 카메라: camera-feature.xml이 Note10 하드웨어와 불일치 (4K 60fps 프레임 손실, 렌즈 종류별 미사용)
- 사용자 보고: 카메라가 센서를 종류별로 모두 사용하지 않음
- 추가 확인(`dumpsys media.camera` 17:33 수집, 17:34 재수집한 logcat의 17:24:57~17:25:36 카메라 세션)
  - 하드웨어: 광각 0, 초광각 2·50, 망원 52(6.0 mm), 전면 1·91, 전면 화각 조절 3, 논리 20{0,52,2}·21{52,0}·23{0,2}. 논리 20 `zoomRatioRange` 1.0~8.0
  - 앱 배율 버튼: 0.5x WIDE, 1x, 2x(NORMAL_X2), 3x TELE, 5x SECOND_TELE
  - 2x는 광각 디지털 확대(`m_checkDualOperationMode ... forcedly set to dualOperationMode(3 -> 1)`), 망원 52 전환은 3x에서 처음(`runningPhysicalId: 52`)
  - 5x SECOND_TELE는 존재하지 않는 두 번째 망원, ID 52
  - 초광각(2, 50)과 전면(1, 3, 91) 사용 기록 없음. 앱이 연 카메라는 20과 0뿐
  - 원인 후보: 패치 xml에 순정에 없는 `BACK_TELE_CAMERA_ZOOM_LEVEL=3.0`, `SUPPORT_BACK_SECOND_TELE_CAMERA=true`, `BACK_SECOND_TELE_CAMERA_ID=52`, `BACK_SECOND_TELE_CAMERA_ZOOM_LEVEL=5.0`, `SUPPORT_ZOOM_SHORTCUT_WITH_LENS_BUTTON`, `SUPPORT_CAMERA_ASSISTANT_AUTO_LENS_SWITCHING`
- 이슈 본문 사본: 없음(GitHub 이슈가 원본)

## 2026-12-11 00:08 13차 설치와 KmxService 크래시 재발 원인
### 설치
- data 유지(CSC 같은 KOO). `adb.exe reboot recovery`(17:37:32) → `adb shell twrp sideload`(17:38:33 sideload 확인) → `adb.exe sideload`(17:38:35~17:48:53, adb exit 0, Total xfer 1.00x)
- 전송 후 TWRP 화면: 제목 OpenRecoveryScript, "waiting for sideload"만 표시, Cancel 버튼 없음, Updater RC 문구 없음(사용자 보고). 12차와 같은 현상, 설치 로그 없음
- 기기는 2026-12-10 23:59:45 Android로 부팅(`ro.boot.bootreason=recovery`), 00:00:58 부팅 애니메이션 종료. 재부팅 계기는 미확인
- 설치 확인: `/system/framework/services.jar`, `framework.jar`, `/system/priv-app/KmxService/KmxService.apk`가 13차 work_dir과 SHA-256 일치

### KmxService 크래시 재발
- 00:01:51 `KmxServiceReceiver.setForceUpdateVerifierFlag` NPE(11차와 같은 위치). 직전 `hiddenapi: ... UserInfo->isSecureFolder()Z ... (domain=app) ... denied`
- 디스크의 apk 서명은 Samsung 플랫폼 인증서(`34df0e7a...0a42`, framework-res.apk와 같음)
- `dumpsys package`: `android` 서명 `b378e95c`, `com.samsung.android.kmxservice` 서명 `b4addb29`
  - Java `Signature.hashCode`(DER 바이트의 `Arrays.hashCode`) 계산: Samsung 인증서 = `b378e95c`, `OneROM/security/aosp_platform.x509.pem` = `b4addb29`
  - PackageManager가 11차, 12차 재서명 apk의 서명을 그대로 기록하고 있어 플랫폼 서명으로 인정하지 않음 → hidden API 도메인 `app`
- 원인: 시스템 앱 스캔 시 경로와 수정 시각이 기록과 같고 기기 업그레이드(fingerprint 변경)가 아니면 PackageManager가 인증서를 다시 읽지 않고 `/data/system/packages.xml`의 서명을 재사용
  - 빌드의 모든 system 파일 수정 시각은 `2009-01-01 00:00:00`(KmxService `timeStamp=2009-01-01 00:00:00`, `lastUpdateTime=2026-12-10 15:45:59` = 11차 첫 부팅)
  - `ro.build.fingerprint`는 모든 차수에서 같음(`samsung/d1xks/d1x:17/CP2A.260605.016/S721BXXSFEZJ1:user/release-keys`)
  - 설치 zip의 `prebuilts/extras/cleanup.sh`는 `/data/system/package_cache`를 지우지만 `packages.xml`의 서명 기록은 남음
- 영향 범위: data 유지 설치에서 차수 사이에 서명이 바뀐 시스템 앱 전부. 13차에서 확인된 것은 KmxService

## 2026-12-11 00:20 data 초기화 후 KmxService 확인 (사용자 결정 00:09: 1번 data 초기화)
- 재설치 생략 근거: `ro.crypto.state=unsupported`(F2FS, 암호화 없음), updater-script의 `/data` 작업은 `cleanup.sh`뿐, system은 13차와 이미 일치
- 진행: `adb.exe reboot recovery`(00:10:05) → 사용자가 TWRP Wipe → Swipe to Factory Reset(내부 저장소 유지, Format Data 아님) → Reboot System. 부팅 00:12:17, `sys.boot.reason=reboot,factory_reset`, CSC KOO
- 결과
  - `dumpsys package`: `android`, `com.samsung.android.kmxservice` 모두 `signatures:[b378e95c]`(Samsung 플랫폼), `firstInstallTime=2026-12-11 00:13:21`
  - `logcat -b crash` 비어 있음
  - 00:15:57 `KmxServiceReceiver`: `forceUpdateVerifier` → `isManagedProfile = false`, `isSecureFolder = false`(hidden API 리플렉션 성공, 이전 크래시 지점 통과)
- 현재 OneROM `aosp_platform` 키(`b4addb29`) 서명 패키지: `com.android.settings.intelligence`, `com.android.storagemanager`, `android.auto_generated_rro_product__`, `com.android.systemui.auto_generated_rro_product__`(빌드에서 수정 후 재서명된 앱, 차수 간 같은 키라 정상)
- 남은 위험: 이후 data 유지 설치에서 차수 사이에 서명이 바뀌는 시스템 앱이 있으면 같은 문제 재발(fingerprint와 파일 시각이 빌드마다 같음)

## 2026-12-11 01:14 카메라 Issue #3 갱신, 슈퍼 슬로우 모션 크래시 Issue #4 발행 (사용자 보고)
- 사용자 보고: 3x 이상(3x, 5x, 10x)에서 망원 미사용, 5x와 10x 같은 센서. 0.5x는 초광각 사용. 슈퍼 슬로우 모션 진입 시 크래시
- 확인 자료: 01:11 수집 logcat 전체 버퍼(277,211줄, 00:12 data 초기화 후 부팅, v1.0.1)와 `dumpsys media.camera`
- 망원
  - `runningPhysicalId` 기록: 0 = 162회, 2 = 7회, 1 = 1회, 52 = 0회. TELE(3x)·SECOND_TELE(5x) 선택 후에도 0
  - `setFallbackResult ... change fallback state(0 -> 1) ... lux(1618), objectDistance(14)`(01:07:20) 후 세션 끝까지 변화 없음
  - 17:36 절의 "3x에서 망원 전환"은 v1.0.0에서 약 2초 전환 후 폴백(objectDistance 31)된 경우. 유지된 기록 없음 → Issue #3을 "망원 미사용"으로 정정
  - 0.5x 초광각(2), 전면(1, FULL/CROP 버튼)은 정상
- 4K 60fps VDIS REQUEST ERROR v1.0.1에서도 재현: 01:09:45~01:10:04 세션 166회
- 슈퍼 슬로우 모션(#4)
  - 01:10:09 ID 0, `shootingmode=20;recording-fps=240`, `extendedmode=3`에서 FLITE 노드 `VIDIOC_S_FMT` EINVAL(W:32 H:64) → `3AA setupPipe fail, ret(-38)` → `Failed to initPipes`
  - 01:10:44부터 `Wait to RUN state` 31회 후 `ASSERT(m_transitState):Failed to wait Other state. curState 3 newState 5` → 프로바이더 SIGABRT(01:10:47) → 카메라 앱 `unknown device 20` 크래시(01:10:57)
  - 원인 후보: 커널(9820 OneKernel 기반) fimc-is2 드라이버와 순정 N971N 커널 차이. HAL과 dtbo는 순정
  - `crash_dump32` 없음(`/apex/com.android.runtime/bin`에 `crash_dump64`만) → 32비트 프로바이더 tombstone 없음
- 카메라와 별개: 01:11:08 `vendor.samsung.hardware.snap-service` SIGABRT(`armnn::ParseException: Couldn't find requested output node 'Edgetpu_M/prob_L2'`), 호출자 `com.samsung.ipservice`. 이슈 미발행
- Issue #3: 제목 변경(렌즈 종류별 미사용 → 망원 미사용), 본문 갱신, 변경 내용 댓글. Issue #4: https://github.com/kevin110419/d1xks-oneui9/issues/4

## 2026-12-11 01:16 snap-service 크래시 GitHub Issue #5 발행 (사용자 지시)
- https://github.com/kevin110419/d1xks-oneui9/issues/5 , 라벨 `bug`
- 원인: 도너 IPService(`/system/priv-app/IPService`, 12.0.07)가 분류 모델 출력 노드 `Edgetpu_M/prob_L2`를 요청. 순정 N971N `/vendor/saiv/image_understanding/db/aig_classifier/aig_classifier_cnn.tf` 그래프에는 `Edgetpu_M/prob`, `prob_openset`만 있음 → `armnn::ParseException` 미처리로 snap-service SIGABRT
- 도너 S721B vendor에는 `aig_classifier` 모델 없음(`hdr_verifier`, `moon_verifier`만)
- snap-service(AIDL)와 `libsnap_compute.so`, `libsnap_vndk.so`는 `platform/exynos9825/patches/vendor`(OneROM upstream exynos9820과 같은 파일), 기기 설치본과 md5 일치. 순정은 HIDL `snap@1.2-service`
- 영향 추정: 갤러리 사물·장면 인식. 발생은 IPService 첫 실행 때 1회 확인

## 2026-12-11 01:21 README 기능 상태 절 추가 (사용자 지시)
- `oneui-9/OneROM/README.md`에 "기능 상태" 절(What works, Not working, Not supported) 추가, XDA 릴리스 스레드 구성 참고. 원본 `oneui-9/README.md`에 같은 내용 반영(두 파일 동일)
- 기준: v1.0.1 실기기, data 초기화 후 부팅. 목록에 없는 기능은 미확인으로 명시
- What works 근거: 부팅·CSC·디스플레이(00:53, 15:54 절), GPU·HWUI(12:36, 15:54 절), Wi-Fi(16:05 기록), 충전·배터리·SDHMS(00:53 절), 카메라 광각·초광각·전면(01:14 절), 보안 폴더(17:02 절), Widevine(15:54 절), SELinux Enforcing(13:30 절)
- Not working: Issue #3, #4, #5, data 유지 설치 서명 기록 문제(00:08 절)
- Not supported: 향상된 데이터 보호(16:10 절), Knox 보증 비트 기능(README 1장), 고주사율(60Hz 패널), 해상도 변경(00:16 절)
- 미확인으로 남긴 항목: 통화·모바일 데이터·VoLTE, Bluetooth, 지문, S펜, NFC, GPS, 오디오 출력, 통화 녹음, KernelSU-Next 매니저
- README의 기존 내용(상태 줄 "실기기 미검증", 준비물의 9차 zip 이름과 SHA-256, 1장의 "보안 폴더 영구 사용 불가")은 이번에 바꾸지 않음

## 2026-12-11 01:31 Issue #3, #4, #5 점검 (사용자 지시)
- 범위: 세 이슈 본문의 근거를 빌드 트리, 순정 펌웨어, 커널 바이너리와 다시 대조. 기기 조작과 GitHub 이슈 수정 없음
- 본문 확인 결과: #3의 md5, 순정 대비 키 차이 표, #5의 snap 파일 md5와 출처, #4의 "dtbo 순정"(`target/d1xks/kernel/dtbo.img` = `stock/dtbo.img`, md5 `de781ad3...`) 모두 일치

### Issue #3 (camera-feature.xml)
- d1xks 파일은 OneROM upstream `target/beyond2lte/camera/camera-feature.xml`(S10+, Note10과 같은 광각·초광각 16MP·2배 망원 구성)과 diff 46줄. 순정 N971N과는 208줄
- upstream beyond2lte도 `BACK_TELE_CAMERA_ZOOM_LEVEL=3.0`, 4K 60fps `vdis="true"` 사용. 두 번째 망원 키 3개(`SUPPORT_BACK_SECOND_TELE_CAMERA`, `BACK_SECOND_TELE_CAMERA_ID=52`, `BACK_SECOND_TELE_CAMERA_ZOOM_LEVEL=5.0`)는 d1xks 파일에만 있음
- 도너 S721B(S24 FE, 3배 망원)의 `BACK_TELE_CAMERA_ZOOM_LEVEL`도 3.0 → 3.0은 도너 기기 값
- 카메라 앱(도너 원본, `smali_classes2/c5/f.smali`): 망원 ID가 있고 `BACK_TELE_CAMERA_ZOOM_LEVEL` 키가 없으면 기본값 2.0, `BACK_SECOND_TELE_CAMERA_ZOOM_LEVEL` 기본값 10.0
  - 순정처럼 키를 빼거나 2.0으로 두면 망원 배율이 Note10 하드웨어(2배)와 일치
- `BACK_WIDE_CAMERA_ID`: 순정·d1xks 2, beyond2lte 50
- `BACK_WIDE_CAMERA_RESOLUTION_*` 4608 계열은 초광각 센서 화소 배열(4608x3456, `dumpsys media.camera`)과 일치. 순정 4032 계열과 다르나 하드웨어 범위 안
- 폴백 판정: 기록된 `objectDistance`(14, 31)는 가까운 피사체 값. 가까운 피사체에서 광각을 쓰는 동작은 순정에도 있는 동작일 수 있어 먼 피사체 확인이 먼저 필요

### Issue #4 (슈퍼 슬로우 모션)
- `extendedmode=3`은 커널 enum `EX_DUALFPS_960`
- 순정 커널(`stock/boot.img`, 4.14.113-27170661)과 13차 커널(`target/d1xks/kernel/boot.img`)의 2L4 슈퍼 슬로우 모드 표(모드 14~17, 2016x1134·1280x720, EX_DUALFPS_960/480)가 바이트 단위로 같음
- fimc-is 포맷 이름 35개 모두 두 커널에 있음. IKCONFIG 카메라 관련 옵션 차이는 `CONFIG_SENSOR_A96T3X6_LDO_SHARE`(미설정) 1줄
- 커널 fimc-is2는 M62(M625F) 소스 위에 다른 stock 소스를 덮은 것(커밋 `8f5426b3cf41`). ex_mode 설정 경로는 순정과 같은 s_parm `extendedmode`
- 결론: 센서 모드 표와 커널 설정에서는 원인을 찾지 못함. 커널 원인 가설은 약해짐
- 새 후보(앱 쪽): 도너 S721B xml에는 슈퍼 슬로우 모드가 없음(도너에서 쓰이지 않던 앱 경로). 앱은 `SUPER_SLOW_MOTION_RECORDING_FPS` 키가 없으면 `SLOW_MOTION_RECORDING_FPS` 기본값 240을 사용 → 로그의 `recording-fps=240`과 일치. 순정 xml의 `info="5"`, `SUPER_SLOW_MOTION_MAX_FRC_TIME=800`은 패치 xml에 없음
- 순정 One UI 4.1 앱의 슈퍼 슬로우 세션 fps는 확인 못함(FRC 요청 값 4/5만 확인)
- 판정에 필요한 자료: 재현 시점 커널 로그(`su -c dmesg`, fimc-is의 `pixel format is not found` 또는 `s_format is fail` 여부)

### Issue #5 (snap-service)
- `prob_L2`를 요청하는 주체는 IPService 앱이 아니라 `/system/lib64/libImageTagger.camera.samsung.so`(work_dir 전체 grep 결과 이 파일 하나)
- 호출 경로: IPService(`vizinsight.atl.vzimageclassifier.VZGalleryClassifier`) → libImageTagger(JNI) → snap-service
- 이 라이브러리는 `platform/exynos9825/patches/camera/system/lib64/`(upstream exynos9820과 같은 파일, md5 `c5047d4a...`, upstream 첫 커밋 `243cec5`부터 있음, 출처 기록 없음)가 순정 파일을 덮은 것
- 출력 노드 비교
  - 순정 N971N libImageTagger: `Edgetpu_M/prob`, `prob_openset`, `output_add`, `output_reshape` → 순정 모델 그래프와 일치
  - 패치 libImageTagger: `prob_L2`, `prob_scene`, `prob_catsndogs`, `output_add_L2` 등 → 순정 모델에 없음
- JNI 함수 이름 6개(`initJni`, `getTagsFromBufferJni` 등)는 두 라이브러리가 같음. 도너 S721B에는 libImageTagger 없음
- 수정 후보: d1xks에서 libImageTagger를 순정 N971N 파일로 유지(모델과 라이브러리 버전 일치). JNI 인자 호환은 실기기 확인 필요

## 2026-12-11 01:34 Issue 점검 댓글 등록, Issue #3 camera-feature.xml 수정 (사용자 지시)
- 댓글: Issue #3 `issuecomment-7593031281`, #4 `issuecomment-7593031846`, #5 `issuecomment-7593032308`(01:31 절 내용)
- 수정 파일: `target/d1xks/patches/camera/system/cameradata/camera-feature.xml`(md5 `9c9c85af...` → `7aeba665...`). 빌드 스크립트가 이 파일을 고치지 않고 그대로 복사하는 것 확인
  - `BACK_CAMCORDER_RESOLUTION_FEATURE_MAP_3840X2160_60FPS`, `..._3840X1644_60FPS`: `vdis="true"` → `"false"`(순정 값)
  - `BACK_TELE_CAMERA_ZOOM_LEVEL`: 3.0 → 2.0(카메라 앱 기본값이자 Note10 망원 배율)
  - 삭제: `SUPPORT_BACK_SECOND_TELE_CAMERA`, `BACK_SECOND_TELE_CAMERA_ID`, `BACK_SECOND_TELE_CAMERA_ZOOM_LEVEL`(순정에 없음)
- XML 문법 검사 통과
- 바꾸지 않은 순정 대비 차이(이슈 범위 밖, 실패 근거 없음)
  - 전면 `FRONT_..._3840X2160_60FPS`, `FRONT_..._1920X1080_60FPS` `vdis`: 순정 false, 패치 true
  - 후면 `1440X1440`, `1920X1440`, `2288X1080` `super-vdis`: 순정 false, 패치 true
  - `DIGITAL_ZOOM_SHORTCUT_LIST`(5.0, 10.0), `SUPPORT_ZOOM_SHORTCUT_WITH_LENS_BUTTON`, `SUPPORT_CAMERA_ASSISTANT_AUTO_LENS_SWITCHING`
- 분류: 버그 수정 → 다음 빌드 v1.0.2 예정. 빌드, 커밋은 사용자 지시 대기
- 설치 후 확인 항목: 2x 버튼에서 망원(52) 전환(먼 피사체, 밝은 곳), 5x 버튼 사라짐, 후면 4K 60fps REQUEST ERROR 없음

## 2026-12-11 01:52 make_rom 14차 결과 (Issue #3 camera-feature.xml 수정 반영, 사용자 지시 01:36)
- 실행: 01:36:08 시작, 01:51:51 완료(15분 41초, 13차 8분 34초보다 김). `source buildenv.sh d1xks; DEBUG=false bash scripts/make_rom.sh -f`(릴리스). 콘솔 `oneui-9/make_rom-d1xks-14.console`
- 결과: `OneROM/out/OneROM_Delta_9.0.1.1_20261211_d1xks-sign.zip` 5,152,042,465 B, SHA-256 `3d0f47a750667c88217b00050eaa2078f5698f616acd87f8626a7c840e3545e0`, `unzip -tq` 오류 없음
- 콘솔: error/fail 0줄, `Can't open` 경고 284줄(13차와 같음)
- work_dir `system/cameradata/camera-feature.xml` md5 `7aeba665...`(01:34 수정본과 일치)
- 변경 내용은 Issue #3 xml 수정뿐(전면 60fps vdis 미변경). 분류 버그 수정 → v1.0.2 제안, 커밋·태그는 사용자 결정 대기
- 설치 후 확인 항목: 01:34 절과 같음

## 2026-12-11 09:13 14차 설치와 첫 부팅 확인 (사용자 지시 08:44)
- data 유지 설치(13차 실행 중, CSC 같은 KOO, 배터리 94%). `adb.exe reboot recovery`(08:44:19) → 08:45:15 TWRP 3.7.1_12-ExtremeXT_v2 연결
- sideload 시작 방법 변경: `adb shell twrp sideload`(OpenRecoveryScript) 대신 사용자가 TWRP 화면 Advanced > ADB Sideload로 직접 시작(Wipe Dalvik Cache, Wipe Cache 끔)
- 전송 `adb.exe sideload` 08:57:44~09:11:43(adb exit 0, Total xfer 1.00x)
- `/tmp/recovery.log`: `Updater process ended with RC=0`, `Install took 836 second(s)`, 이어서 cache 포맷. 12차, 13차와 달리 설치 결과가 로그에 남음 → 화면에서 직접 시작하는 방식이 정상 동작
- 첫 부팅: `adb.exe reboot` 09:11:56, 09:13:24 `sys.boot_completed=1`. `ro.build.display.id` `OneROM Delta 9.0.1.1 (d1xks) (S721BXXSFEZJ1) 20261211`, KOO
- `/system/cameradata/camera-feature.xml` md5 `7aeba665...`(14차 수정본과 일치)
- `logcat -b crash` 비어 있음. KmxService 서명 `b378e95c`(Samsung 플랫폼) 유지
- 다음: 사용자 카메라 확인(01:34 절의 설치 후 확인 항목)

## 2026-12-11 09:21 14차 카메라 확인 결과와 망원 미사용 원인 분석 (사용자 보고 09:18)
- 사용자 보고: 망원 전환은 10배까지 어느 배율에서도 안 됨. 배율 버튼 0.5x/1x/2x로 바뀌고 최대 10배. 4K 60fps 녹화 중·녹화 파일 이상 없음
- 수집(09:18): `oneui-9/backup/logs-14/` logcat 전체 버퍼(218,154줄), crash 버퍼, `dumpsys media.camera`

### 결과
- 4K 60fps: REQUEST ERROR 0회 → vdis 순정 값 반영으로 해결
- 배율 버튼: 사진 `[WIDE 500, NORMAL 1000, NORMAL_X2 2000]`, 동영상 60fps `[NORMAL 1000, NORMAL_X2 2000]` → 두 번째 망원 제거 반영
- 망원: `runningPhysicalId` 0 = 6회, 2 = 2회, 52 = 0회. 09:14:12.666 `change fallback state(0 -> 1) ... lux(2097), objectDistance(25)` 후 해제 기록 없음
- HAL 내부 번호: CAM(0) 광각 4032x3024, CAM(2) 망원(센서 4032x3024, Back_2), CAM(4) 초광각(4608x3456, Back_3)
- 2x 선택 시 `not ready of cameraId(2) state(3) forcedly set to dualOperationMode(3 -> 1)` → 망원이 standby라 광각 디지털 확대로 고정

### 순정 HAL 디스어셈블 (`vendor/lib/libexynoscamera3.so`, llvm-objdump-21, Thumb)
- `ExynosCameraConfigurations::checkFallbackCondition`(0x17a45c)
  - `1 <= objectDistance <= 39` 또는 `lux <= 768`(특정 모드 384)가 3프레임 연속 → fallback 1
  - `objectDistance >= 50` 그리고 `lux >= 896`(특정 모드 512)이 30프레임 연속 → fallback 0
  - 그 사이 값은 카운터 초기화. 함수 첫머리의 상태값 조건([+0x268], [+0x2e4], [+0x270])에 걸리면 판정 없이 반환
- 2x 버튼 감지 `ExynosCameraMetadataConverter::translateScalerControlData`(0x101b7c~0x101bde)
  - `새 배율 < 2.1` 그리고 `새 배율 - 이전 배율 >= 1.0` → "detect 2x Button"(1x→2x), 역방향도 같은 방식
  - 감지 결과는 `m_updateCropRegion_vendor`의 "complete to processing 2x Button ... targetFallbackState" 처리로 이어짐
- 이번 로그의 앱 요청: 2x 버튼 한 번에 `SAMSUNG_ANDROID_SCALER_ZOOM_RATIO`가 1.000→1.009→1.075→…→2.000(약 0.33초, 10단계), `TRANSIENT_ACTION(1)`. 한 요청 증가폭 최대 약 0.16 → 2x 버튼 감지 조건을 만족하지 못함(로그에 "detect 2x Button" 0회)
- 판단: 순정 HAL은 2x 버튼을 "한 번에 1.0 이상 뛰는 배율"로 인식하고 이때 폴백을 풀어 망원으로 전환하는 구조. One UI 9 앱은 배율을 단계적으로 올려 이 경로가 동작하지 않음. 폴백 해제의 다른 경로(거리 50 이상·밝기 896 이상 30프레임)도 기록되지 않음. 거리 값이 계속 낮게 나오는지, 판정 자체가 호출되지 않는지는 로그로 확인 못함
- `zoomInOutPhoto` vendor tag는 듀얼샷(줌 인·아웃 동시 촬영) 기능으로 2x 버튼과 무관
- 앱 기능 키 비교: `SUPPORT_SEAMLESS_ZOOM`은 순정·패치·도너 모두 true. 단계적 배율을 끄는 키는 아직 찾지 못함

### 새 크래시
- 09:16:30 snap-service SIGABRT(`Edgetpu_M/prob_L2`) → Issue #5와 같음
- 09:17:30 `com.samsung.faceservice` SIGSEGV: `libtensorflowlite_c.2.16.1` `TfLiteInterpreterGetInputTensor` null 역참조, 호출 `libImageCropper.camera.samsung.so`(`VZImageCropper.setImageByteBuf`, ICE 검출 모델). libImageCropper는 도너 S721B 원본(md5 `fa5717f0...`), 순정 N971N에는 없음. 모델 미존재 추정, 미확인

## 2026-12-11 09:32 망원 전환 확인, Issue #3 해결 (사용자 결정)
- 사용자 시험: 카메라를 원거리 피사체로 향하면 2배 줌에서 렌즈 전환, 근거리에서는 광각 유지
- logcat(09:32 재수집, `backup/logs-14/logcat-all-0932.txt`)
  - 09:30:01.694 `change fallback state(1 -> 0) ... lux(2126), objectDistance(409)`
  - 09:30:02.444 `DispType(32->33) ... Zoom(2.000000,1.941180)`(망원 표시), `runningPhysicalId: 52` 2회
  - 09:30:08.870 `change fallback state(0 -> 1) ... lux(2401), objectDistance(29)`(근거리로 되돌림)
  - 디스어셈블한 판정 조건(거리 50 이상·밝기 896 이상이면 해제, 거리 39 이하면 폴백)과 일치
- 09:21 절의 "앱 단계적 배율로 2x 버튼 감지 실패" 판단 정정: 망원 미사용의 원인은 근거리 피사체로 인한 폴백. 2x 버튼 감지 경로가 동작하지 않는 점은 남지만 거리 기준 전환은 정상
- 사용자 결정: 거리 기준 폴백은 다른 갤럭시 기종 순정과 같은 동작이므로 추가 패치 불필요. 카메라 패치 완료, Issue #3 해결
- Issue #3 반영 내용: 4K 60fps vdis 순정 값, 망원 배율 2.0, 두 번째 망원 키 제거(01:34 절). 14차 빌드
- 바꾸지 않은 항목(전면 60fps vdis, super-vdis 등)은 실패 근거가 없어 현 상태 유지

## 2026-12-11 09:38 v1.0.2 커밋, push, Issue #3 닫음 (사용자 결정)
- 분류: 버그 수정 → `v1.0.2`(14차)
- 커밋 `d4412c4`: `target/d1xks/patches/camera/system/cameradata/camera-feature.xml`, `docs/` 사본 3개(progress.log, progress.md, versions.md). 태그 `v1.0.2`
- push: `mine` d1xks(`256362c..d4412c4`), v1.0.2. `git ls-remote`로 원격 d1xks = v1.0.2 = d4412c4 확인
- 저장소 `README.md`(01:21 기능 상태 절)는 #3을 Not working으로 적고 있어 갱신 결정 전까지 커밋 제외, 작업 트리 수정 상태 유지
- 저장소 `docs/` 사본에는 09:38 git·이슈 기록과 이 절이 없음(커밋 뒤에 기록)
- Issue #3: 해결 댓글(`issuecomment-7605536026`) 후 닫음(completed)

## 2026-12-11 09:46 Issue #4 원인 확인: 앱의 슈퍼 슬로우 녹화 fps 240 요청 (사용자 지시)
- 범위: 커널 소스, 09:32 수집 로그, 순정·One UI 9 카메라 앱 smali 대조. 파일 수정, 빌드, 기기 조작, GitHub 이슈 수정 없음

### 재현 기록 (v1.0.2)
- `backup/logs-14/logcat-all-0932.txt` 09:32:28에 같은 실패 재현(v1.0.2에서도 발생)
  - 앱 세션 키: `recordingMaxFps : 240`, `recordingMinFps : 240`, `ssmShotMode : 2`
  - HAL: `RECORDING_MAX_FPS(240)`, `ANDROID_CONTROL_AE_TARGET_FPS_RANGE(240-240)`, `BnsSize 1280x720`, `Set framerate (denominator=240)`, `extendedmode=3`
  - 직후 FLITE `VIDIOC_S_FMT` EINVAL → `3AA setupPipe fail` → 09:32:47 ASSERT, 프로바이더 SIGABRT
- FLITE `bytesperline(0) < width(32), height(64)` 경고는 일반 사진 세션(09:29:57)에도 매번 출력되는 정상 동작. 32x64는 원인 아님

### 커널 경로 (`kernel/9820_kernel`, 9820은 `fimc-is-device-sensor_v2.c` 사용)
- `VIDIOC_S_FMT` → `fimc_is_video_set_format_mplane` → `fimc_is_sensor_s_format`
- `fimc_is_sensor_s_format`은 HAL이 준 센서 크기(`sensor_width/height`, 1280x720), s_parm의 fps(240), `ex_mode`(3)로 `fimc_is_sensor_g_mode` 호출
- `fimc_is_sensor_g_mode`: 크기와 `ex_mode`가 같고 `표 fps - 요청 fps >= 0`인 항목만 선택. 없으면 `sensor mode(...) is not found` → `-EINVAL`
- 2L4 표(`fimc-is-device-module-2l4.c`) SSM 모드 14~17은 모두 60fps. 1280x720 `EX_DUALFPS_960`은 모드 16 하나
- 240fps 요청은 `60 - 240 < 0`이라 선택 불가 → EINVAL. 순정 커널도 같은 표(01:31 절, 바이트 단위 일치)라 순정 커널에서도 같은 결과

### 앱 비교
- 순정 One UI 4.1 앱(`stock/system.raw` `/system/priv-app/SamsungCamera`): `SuperSlowMotionPresenter` 연결 준비에서 `setVideoFpsRange(0x3c, 0x3c)` → 60-60 요청
- One UI 9 앱(`se/d.smali` `onConnectMakerPrepared`): HAL 능력 `AVAILABLE_HAL_FRC_FPS` 최대값이 있으면 사용, 없으면 xml 키 `SUPER_SLOW_MOTION_RECORDING_FPS` 사용
  - 순정 HAL은 `availableHalFrcFps`를 광고하지 않음(`media.camera.txt` 카메라 0 정적 메타데이터)
  - `SUPER_SLOW_MOTION_RECORDING_FPS` 기본값은 `SLOW_MOTION_RECORDING_FPS` 값(기본 `0xf0` = 240, `c5/f.smali`). 순정·패치 xml 모두 이 키 없음 → 240
- 같은 값의 다른 사용처
  - `onStartPreviewPrepared`: 반복 요청의 fps 범위 키(`MakerPublicKey.i`)
  - `updateVideoSavingTime`: 저장 시간 표시 계산(`fps / 30 × 촬영 프레임 수 × FRC 배수 + 2000ms`). 촬영 동작과 무관

### 결론
- 원인: One UI 9 앱이 슈퍼 슬로우 세션을 240fps로 요청. 순정 앱은 60fps를 요청했고, 커널 SSM 모드 표도 60fps만 정의
- 커널 원인 가설(01:14, 01:31 절) 철회. 커널·HAL·dtbo 변경 불필요
- 프로바이더 ASSERT와 앱 `unknown device 20` 크래시는 파이프 초기화 실패 뒤의 2차 증상

### 수정 후보 (미적용, 사용자 결정 대기)
- `target/d1xks/patches/camera/system/cameradata/camera-feature.xml`에 `<local name="SUPER_SLOW_MOTION_RECORDING_FPS" value="60"/>` 추가. 값 60은 순정 앱 요청 값
- 순정 xml과의 나머지 슈퍼 슬로우 차이: `SHOOTING_MODE_SUPER_SLOW_MOTION`의 `info="5"`, `SUPER_SLOW_MOTION_MAX_FRC_TIME=800`. 함께 순정 값으로 맞출지 결정 필요
- 확인하지 못한 부분: 60fps로 바꾼 뒤 HAL의 SSM 녹화(960fps 버스트) 단계까지 정상인지는 실기기 재현으로만 확인 가능

## 2026-12-11 09:49 Issue #4 camera-feature.xml 수정 (사용자 지시)
- `target/d1xks/patches/camera/system/cameradata/camera-feature.xml` "Super Slow Motion features"에 `<local name="SUPER_SLOW_MOTION_RECORDING_FPS" value="60"/>` 추가. md5 `79146bfb...`
- 근거: 09:46 절(순정 앱 요청 값 60, 커널 2L4 SSM 모드 60fps)
- `info="5"`, `SUPER_SLOW_MOTION_MAX_FRC_TIME=800`은 실패 근거가 없어 미반영. 실기기에서 FRC·저장 단계 문제가 나오면 반영
- 빌드는 사용자가 추후 별도 실행. 커밋 없음

## 2026-12-11 09:49 카메라 촬영음 켜기/끄기 패치 (사용자 지시)
- 요청: 카메라 앱의 촬영음을 켜고 끌 수 있게
- 범위: smali 패치 추가와 적용·어셈블 검증. 빌드, 기기 조작, 커밋 없음

### 현재 동작 (기기 읽기 전용 확인, 14차 v1.0.2)
- 한국 CSC(KOO, KTC, SKC, LUC) `customer.xml`의 `<Multimedia><Camera><ShutterSound>on</ShutterSound>`
- CSC.apk(`tgmanager/tg/a.smali` `updateCameraShutterSound`)가 CSC 적용 시점에 이 값을 `Settings.System` `csc_pref_camera_forced_shuttersound_key`에 기록(`on` = 1, `off` = 0). 기기 값 1
- 오디오 프레임워크 강제는 없음: `dumpsys audio`의 `mCameraSoundForced=false`, `audio.camerasound.force` 속성 없음
- 카메라 앱(`SamsungCamera`, `y7/j.smali` `onResume`)
  - 소유자 사용자(user 0): `csc_pref_camera_forced_shuttersound_key == 1`이면 강제 촬영음 플래그 `o = true`
  - 다른 사용자(보안 폴더 등): `IS_COUNTRY_JAPAN` 또는 `IS_COUNTRY_KOREA`면 `o = true`
  - 네트워크 국가가 kr, jp, 빈 값이 아니면 강제 해제(해외 로밍 예외)
- 재생 여부(`h()`): `o`가 true면 항상 재생. 아니면 `g()`(촬영음 스위치 켜짐, 통화 중 아님) 그리고 `STREAM_SYSTEM` 음소거 아님
- 촬영음 스위치 표시 조건(`c5/f.smali` `SUPPORT_SHUTTER_SOUND_MENU`): 국가 코드 US, USA, CHINA일 때만. 한국에서는 설정 화면(`sc/q1.smali`), 설정 목록(`sb/h.smali`), 설정 검색(`CustomIndexablesSearchProvider`)에서 제외

### 패치
- 파일: `target/d1xks/patches/camera/smali/system/priv-app/SamsungCamera/SamsungCamera.apk/0001-Shutter-sound-menu-without-forced-sound.patch`
  - `smali_classes2/c5/f.smali`: `SUPPORT_SHUTTER_SOUND_MENU` 값 계산의 `T1()`(US 판정) 호출을 `const/4 v4, 0x1`로 교체 → 모든 국가에서 스위치 표시
  - `smali_classes2/y7/j.smali` `onResume`: `iput-boolean v1, p0, Ly7/j;->o:Z` 앞에 `const/4 v1, 0x0` → 강제 촬영음 플래그 항상 false
- 결과 동작: 카메라 설정 > 촬영음 스위치로 켜고 끔. 켠 상태에서도 무음/진동 모드(`STREAM_SYSTEM` 음소거)면 재생하지 않음(US 순정과 같은 동작)
- CSC `customer.xml`과 기기 설정값(`csc_pref_camera_forced_shuttersound_key=1`)은 변경하지 않음. 앱이 그 값을 무시하므로 data 초기화 불필요
- 적용 경로: 이 모듈(`target/d1xks/patches/camera`)의 `smali/` 폴더는 `scripts/internal/apply_modules.sh`의 `APPLY_SMALI_PATCHES`가 적용하고 `scripts/apktool.sh`가 `s10-app-overrides/SamsungCamera.apk/classes.jar`로 생성. 플랫폼 패치 0001, 0002(Node.smali, FilterDetailBigSliderView.smali)와 파일이 겹치지 않음

### 검증 (scratchpad 사본)
- 14차 `out/target/d1xks/apktool/.../SamsungCamera.apk/smali_classes2` 사본에 빌드와 같은 `git apply --directory ... --unsafe-paths`: 두 파일 모두 적용 성공
- `smali assemble --api 34`로 `smali_classes2` 어셈블 성공(classes2.dex 10,188,784 B, 8초)
- 실기기 동작은 빌드 후 확인 필요

## 2026-12-11 10:13 make_rom 15차 결과 (촬영음 패치, Issue #4 xml 반영, 사용자 지시 10:02)
- 실행: 10:02:08 시작, 10:11:50 완료(9분 41초). `source buildenv.sh d1xks; DEBUG=false bash scripts/make_rom.sh -f`(릴리스). 콘솔 `oneui-9/make_rom-d1xks-15.console`
- 결과: `out/OneROM_Delta_9.0.1.1_20261211-1_d1xks-sign.zip` 5,152,049,538 B, `unzip -t` 오류 없음, SHA-256 `22e939520dc6b270e3affa796965b3f9f134eb48dbce674e3d089b41f640d991`
- 포함 변경
  - 촬영음 smali 패치(09:49 절): 콘솔에 `Applying "Shutter sound menu without forced sound"` 출력. work_dir `system/framework/s10-app-overrides/SamsungCamera.apk/classes.jar`의 classes2.dex baksmali 결과에서 `c5/f.smali` `const/4 v4, 0x1`, `y7/j.smali` 강제 플래그 저장 앞 `const/4 v1, 0x0` 확인. `apk.sha256`이 설치 apk(`SM-S721B_EUX` 원본) SHA-256 `03a054dc...797e`와 일치
  - Issue #4(09:49 다른 절): work_dir `camera-feature.xml` md5 `79146bfb...`, `SUPER_SLOW_MOTION_RECORDING_FPS` 1줄
- 버전: 기능 추가(촬영음 스위치)가 있어 규칙상 `v1.1.0` 후보. 커밋·태그는 사용자 결정 대기

## 2026-12-11 10:49 15차 설치와 첫 부팅 확인 (사용자 지시 10:33)
- 설치: `adb.exe reboot recovery`(10:33:20) 후 기기가 TWRP에서 sideload 상태로 연결(10:34:45). sideload 10:34:49~10:46:02(adb exit 0), `/tmp/recovery.log` Updater RC=0, 설치 671초. data 유지
- 첫 부팅: `adb.exe reboot`(10:47:42), 10:49:09 `sys.boot_completed=1`. 표시 버전 20261211, CSC KOO, crash 버퍼 비어 있음
- 파일 확인: `/system/cameradata/camera-feature.xml` md5 `79146bfb...`(Issue #4 수정본), `/system/framework/s10-app-overrides/SamsungCamera.apk/classes.jar` SHA-256 `5a2ee81f...`(work_dir와 일치), `apk.sha256` = 설치 apk SHA-256 `03a054dc...`

## 2026-12-11 11:10 카메라 촬영음 패치 실기기 확인 (사용자 보고)
- 사용자 보고: 촬영음 정상 패치(카메라 설정의 촬영음 스위치로 켜고 끔)
- logcat(11:09, 읽기 전용 수집)
  - `AudioUtil: isForceShutterSoundRequired owner is true : 1` → 기기 설정값 `csc_pref_camera_forced_shuttersound_key`는 1 그대로
  - `CameraAudioManager: checkForcedShutterSound : result = false` → 패치로 강제 플래그 해제
  - `isPlaySoundAvailable : Sound option is turned off.` → 스위치 끔 상태에서 재생 안 함
- 같은 crash 버퍼에 11:03:41 faceservice SIGSEGV(`androidx.work-3`) 1건. 14차부터 있던 남은 일 11번 항목과 같은 프로세스, 이번 변경과 무관
- 결론: 촬영음 기능 완료. 버전 분류는 기능 추가(`v1.1.0` 후보), 커밋·태그는 사용자 결정 대기

## 2026-12-11 11:14 v1.1.0 커밋, push (사용자 결정)
- 분류: 기능 추가(카메라 촬영음 스위치) → `v1.1.0`(15차). Issue #4 xml 수정도 15차 빌드 소스라 같은 커밋에 포함
- 커밋 `325df26`: 촬영음 smali 패치, `camera-feature.xml`, `docs/` 사본 3개(progress.log, progress.md, versions.md). 태그 `v1.1.0`
- 스테이징 확인: 두 소스 파일의 `git hash-object --no-filters`와 인덱스 해시 일치, md5가 15차 빌드 시작 시 기록 값과 일치
- push: `mine` d1xks(`d4412c4..325df26`), v1.1.0. `git ls-remote`로 원격 d1xks = v1.1.0 = 325df26 확인
- 저장소 `README.md`는 계속 커밋 제외(작업 트리 수정 상태). 저장소 `docs/` 사본에는 11:14 git 기록과 이 절이 없음(커밋 뒤에 기록)

## 2026-12-11 11:19 Issue #4 2단계: 슈퍼 슬로우 '동영상 저장 중…' 고정 원인 (사용자 보고)
- 사용자 보고(15차, v1.1.0): 모드 진입 가능. 진입 직후부터 '동영상 저장 중…' 표시가 사라지지 않음. 녹화 버튼 후 중단 불가
- 수집(11:14): `backup/logs-15/` logcat 전체, crash, `dumpsys media.camera`. 기기 `camera-feature.xml` md5 `79146bfb...`(09:49 수정본)

### 1단계 해결 확인
- `Set framerate (denominator=60)`, `extendedmode=3` 후 `VIDIOC_S_FMT` 실패 없음. SSM 버퍼(`SSM_BUF` 68개) 할당, 미리보기 정상

### 로그 흐름 (첫 세션 11:09:11~11:09:49)
- 11:09:11.754 모드 진입과 동시에 배경 녹화 시작(`STARTING -> RECORDING`, `MediaRecorderJNI: start`, `setMaxDuration(-1)`)
- 11:09:12.005 MediaRecorder `onInfo 901(0)`(경과 시간 0 신호). 이후 500ms 간격 901
- 11:09:23.653 녹화 버튼 → `startSuperSlowMotionRecording`, HAL `SUPER_SLOW_MOTION_TRIGGER(1)`, SSM 상태 2
- 11:09:26.28~26.75 HAL `RESULT ERROR`(errorCode 3) 약 60회, 앱 `onRecordRequestError : 5` 60회
- 11:09:26.772 SSM 상태 1, 11:09:27.774 메시지 1, 2. 이후 녹화 종료 이벤트 없음
- 11:09:40.322 뒤로 가기 → `showPopup : SUPER_SLOW_MOTION_WAIT_FOR_SAVING_FINISHED`
- 11:09:49 모드 종료 시에야 `RECORDING -> STOPPING -> IDLE`

### '동영상 저장 중…' 표시 원인
- 표시 요소: 스타일 `SuperSlowMotionSaveProcessingNotice`(`record_saving_warning`, 시간 제한 없는 토스트)
- One UI 9 앱 `se/d.smali` `m(JJ)`(녹화 경과 시간 콜백): 배경 녹화 플래그 `A`가 켜져 있고 경과 시간이 0이면 이 토스트와 진행 표시를 띄움
- 순정 One UI 4.1 앱 `SuperSlowMotionPresenter.onRecordingTick`: `mIsBackgroundRecording && isFrcSupported()`일 때만 같은 처리. `isFrcSupported()`는 `SUPPORT_SUPER_SLOW_MOTION_FRC_FIXED` 또는 FRC 설정 켜짐. 순정 xml에는 FRC 키 없음, 설정 기본값 0 → 순정에서는 이 경로를 타지 않음
- One UI 9 앱은 FRC 조건 없이 "경과 시간 0 = FRC 인코딩 시작"으로 판단. Note10 순정 HAL은 모드 진입부터 녹화 스트림을 60fps로 채워 경과 시간 0 신호가 진입 직후 도착 → 진입하자마자 저장 중 표시

### 녹화 중단 불가 원인
- 녹화 버튼 시 플래그 `B`(슈퍼 슬로우 녹화 중) 설정. `B`는 녹화 이벤트 STOPPED(`A(Lx8/h1;)V`)에서만 해제
- `B`가 켜진 동안 녹화 버튼은 `Returned because it's on super slow recording`, 뒤로 가기는 저장 대기 팝업
- 녹화 종료 이벤트를 발생시키는 신호는 확인 못함. MediaRecorder onInfo 코드 표(800, 801, 802, 803, 901, 902, 905, 906)에 SSM 전용 코드 없음, 최대 길이 제한도 없음(-1). 순정 앱 presenter의 상태 처리(상태 1 → 메시지 1, 2)도 One UI 9와 같은 구조
- 촬영 직후 HAL `RESULT ERROR` 60회가 순정에서도 나오는 동작인지 확인 못함

### 결론
- 1단계(진입 실패)는 해결. 2단계는 One UI 9 앱의 SSM 처리 흐름이 Note10 HAL(2019년 SSM 구현)의 동작과 맞지 않아 발생
- xml 키로 바꿀 수 있는 부분은 찾지 못함. 수정하려면 카메라 앱 smali 수정(최소 `m(JJ)`의 FRC 조건 복원, 녹화 종료 경로 추가)이 필요하고 종료 경로는 추가 분석 필요

### 선택지 (사용자 결정 대기)
1. 카메라 앱 smali 추가 분석과 수정
2. `SHOOTING_MODE_SUPER_SLOW_MOTION`을 `enable="false"`로 비활성화, README Not supported에 기록
3. 현 상태 유지(알려진 문제로 기록)

## 2026-12-11 11:21 Issue #4 2단계 현 상태 유지 (사용자 결정)
- 저장 중 표시 고정과 녹화 중단 불가(11:19 절)는 수정하지 않고 알려진 문제로 기록
- 유지되는 상태: 슈퍼 슬로우 모드 진입과 미리보기는 가능(15차 xml 수정). 녹화 버튼 후 중단 불가, 모드를 나가면 녹화 종료
- 카메라 앱 smali, camera-feature.xml 변경 없음

## 2026-12-11 11:26 README 기능 상태 절 정리 (사용자 지시)
- 대상: `oneui-9/README.md`, `oneui-9/OneROM/README.md`(두 파일 동일)
- What works, Not working, Not supported 항목을 기능 명칭만 남기고 기반 기술과 상세 설명 삭제. Issue 링크(#3, #4, #5)는 유지
- Not working의 #4 문구: "슈퍼 슬로우 모션 진입 시 카메라 앱 크래시" → "슈퍼 슬로우 모션"
- "기준" 줄(v1.0.1 zip 이름, 날짜)과 #3 항목(v1.0.2에서 해결)은 이번 지시 범위 밖이라 유지. 커밋 없음

## 2026-12-11 11:35 기기 정보를 SM-S721N으로 변경 (사용자 결정)
- 결정 근거: Note10은 공식 One UI 4.1까지만 지원되어 One UI 9 롬에서 Note10으로 표시되면 모순. 후보(S24 FE, S24, S23 FE, S23/S24 Ultra) 중 donor 계열이고 CSC(SM-S721N/KOO)와 일치하는 SM-S721N 선택
- 값 출처: SM-S721N/KOO S721NKSUFEZJB AP의 meta-data/fota.zip(SYSTEM/VENDOR build.prop)과 super의 system(floating_feature.xml), product(build.prop). 임시 추출 후 삭제
  - model SM-S721N, name r12sksx, device r12s(vendor, odm), essi(system, product), PDA S721NKSUFEZJB, build id CP2A.260605.016(donor S721B와 같음)
  - 실기기 ro.build.fingerprint = `samsung/r12sksx/r12s:17/CP2A.260605.016/S721NKSUFEZJB:user/release-keys`
  - 한국판 floating_feature에는 FCC_ID 항목 없음, BRAND_NAME = Galaxy S24 FE
- Google Play: 기기 이름은 supported_devices.csv의 Device(ro.product.device) + Model(ro.product.model)로 결정. `r12s` + `SM-S721N` = Galaxy S24 FE(목록 확인)
- 수정 파일
  - `target/d1xks/patches/product_abilist/customize.sh`: system, product, vendor, odm의 ro.product.<파티션>.model/name/device, ro.product.model/name/device, ro.build.product, ro.build.flavor(system, product), PDA, incremental, description, 파티션별 fingerprint를 S721N 값으로 지정. donor build id가 S721N과 다르면 빌드 중단
  - `target/d1xks/patches/product_abilist/redirect_vendor_props.py`(신규): 순정 vendor 바이너리의 prop 이름을 같은 길이의 `ro.d1xks.*`로 치환해 순정 값(SM-N971N, d1xks, d1x, d1xks-user, 순정 vendor fingerprint)을 계속 읽게 함. 앞뒤가 NUL인 정확한 일치만 치환. SELinux는 `ro.d1xks.` → build_prop(plat_property_contexts에 추가)
  - `target/d1xks/sff.sh`: BRAND_NAME Galaxy S24 FE, FCC_ID 삭제
  - `unica/mods/csc/customize.sh`: optics의 SAOMC 모델명 치환을 표시 모델 기준으로 변경(d1xks는 SM-S721N → SM-S721N, 치환 없음). 표시 모델이 donor와 같은 다른 타겟은 기존 동작 유지
- vendor 우회 대상(지난 빌드 work_dir/vendor dry-run 51곳): 카메라 알고리즘(livefocus, DualCamBokeh, MultiFrameProcessing, dualcam_refocus, arcsoft, Beauty, unihal), RIL(libsec-ril, libsecril-client), 지문(libbauthserver), GPS(gpsd), Widevine(libwvhidl, libwvdrmengine), NPU(libsnap*), libdk_vnd_service_core, s10-runtime32 라이브러리
- 우회 제외(S721N 표시): EXIF 기록(`lib/libexynoscamera3.so`, `lib/s10-runtime32/libexynoscamera3.so`, `lib/libjpegencoder_sw.unifunc.so`: manufacturer, model, PDA를 함께 읽는 EXIF 패턴), Wi-Fi Direct/WPS 기기 정보(`bin/hw/wpa_supplicant`)
- 발견: 지금까지 product build.prop의 `ro.build.flavor=r12sxxx-user`가 unica/patches/miscs의 system 값(d1xks-user)을 덮어써서 "Fix portrait mode" 설정이 실제로는 적용되지 않았음. 이번 변경으로 카메라 라이브러리는 `ro.d1xks.flavor=d1xks-user`(순정 값)를 읽게 됨. 인물 사진 모드 동작 변화 여부는 실기기에서 확인 필요
- 바꾸지 않은 값
  - `ro.factory.model=SM-N971N`: 엣지 라이팅 모서리 반경 선택용(unica/patches/miscs, edge_lighting 패치)
  - `ro.product.board`, `ro.board.platform`, `ro.soc.*`, `ro.hardware*`: 실제 칩 정보. HAL 로딩과 GPU 드라이버 선택에 쓰임
  - vendor의 build id, Android 버전, sdk: 실제 vendor(Android 12) 동작에 쓰임
  - 부트로더(`ro.bootloader`)와 베이스밴드(`gsm.version.baseband`): 부트로더와 모뎀이 넣는 값이라 build.prop으로 바꿀 수 없음
  - 롬 식별값 `ro.onerom.device=d1xks`, 빌드 번호의 `(d1xks)`: 롬 대상 기기 표시
  - `vendor/odm/etc/build.prop`: odm 파티션이 있어 기기에서 읽지 않음
- 검증: 지난 빌드 build.prop 사본에 새 블록 실행 → Build.MODEL SM-S721N, DEVICE r12s, PRODUCT r12sksx, 계산한 FINGERPRINT가 실기기 S721N 값과 일치. 빌드 번호 `OneROM Delta 9.0.1.1 (d1xks) (S721NKSUFEZJB) <날짜>`. 빌드 안 함, 커밋 없음

## 2026-12-11 11:53 16차 빌드 결과, vendor 치환 누락 8곳 수정
- 16차: 11:43:49~11:52:46(8분 57초), 릴리스. `out/OneROM_Delta_9.0.1.1_20261211-2_d1xks-sign.zip` 5,152,099,193 B. 콘솔 `oneui-9/make_rom-d1xks-16.console`
- 반영 확인(work_dir): system, product, vendor, odm의 model SM-S721N, ro.product.device r12s, name r12sksx, PDA S721NKSUFEZJB, flavor r12sksx-user(system, product), 파티션별 fingerprint, 빌드 번호 `OneROM Delta 9.0.1.1 (d1xks) (S721NKSUFEZJB) 20261211`, BRAND_NAME Galaxy S24 FE, FCC_ID 없음, optics `SAOMC_SM-S721N`
- 문제: vendor prop 치환이 43곳으로 11:35 dry-run(51곳)보다 적음
  - 원인: 같은 customize.sh 뒷부분(`legacy32/stage-runtime.sh`)이 `vendor/lib/s10-runtime32`를 치환 뒤에 추가함
  - 누락 파일: s10-runtime32의 libgraphicsenv, libsecril-client, libsfplugin_ccodec, libstagefright, libwvhidl, unihal_main@2.1(8곳). 16차 zip에서는 이 32비트 라이브러리들(카메라 provider, RIL 클라이언트, Widevine 경로)이 S721N 값을 읽음
- 수정: `redirect_vendor_props.py` 호출을 customize.sh 맨 끝으로 이동. 16차 최종 work_dir/vendor dry-run에서 남은 대상이 위 8곳뿐임을 확인. 빌드 안 함

## 2026-12-11 12:44 17차 빌드 결과 (SM-S721N 기기 정보, vendor 치환 51곳)
- 17차: 12:35:13~12:44:58(9분 44초), 릴리스. `out/OneROM_Delta_9.0.1.1_20261211-3_d1xks-sign.zip` 5,152,105,209 B, SHA-256 `215d259702d31291235b74fca341ed1b346ba2b08f875ed01ca1eaf00cc0a23b`. 콘솔 `oneui-9/make_rom-d1xks-17.console`
- vendor prop 치환 51곳(s10-runtime32 8곳 포함), 치환 안 된 일치 0곳. 결과 work_dir/vendor 재검사에서 제외 4개 파일 외에 원래 prop 이름 0곳
- system build.prop: ro.product.model SM-S721N, name r12sksx, device r12s, 빌드 번호 `OneROM Delta 9.0.1.1 (d1xks) (S721NKSUFEZJB) 20261211`, ro.d1xks.* 9개
- 경고 수(No fs_config entry 310, Can't open 284)는 16차와 같음
- 16차 zip(`-2`)은 s10-runtime32 치환 누락본이라 사용하지 않음

## 2026-12-11 13:23 17차 설치 (data 유지)
- `adb.exe sideload`(Windows platform-tools), 12:55:33~13:23:48, adb 종료 코드 0, Total xfer 1.00x
- 리커버리 로그: `script succeeded: result was [ ]`, `Process ended with no errors`, `Install took 1691 second(s)`
- 설치 시간 1691초로 14차(836초), 15차(671초)보다 김. 리커버리가 TWRP 3.7.1이 아니라 OrangeFox(`product:fox_d1x`)로 바뀐 상태. 시간 차이 원인은 확인하지 않음

## 2026-12-11 15:25 17차 실기기 확인, v1.2.1 커밋 (사용자 보고, 사용자 결정)
- 사용자 보고: 17차 실기기에서 기기 정보 변경이 정상 적용됨
- 버전 분류
  - 16차 `v1.2.0`(기능): 기기 정보 SM-S721N 변경. zip은 s10-runtime32 치환 누락본이라 사용하지 않음, 소스는 커밋하지 않음(태그 없음)
  - 17차 `v1.2.1`(수정): vendor prop 치환 호출 위치 수정(s10-runtime32 8곳 포함)
- 커밋 대상: `target/d1xks/patches/product_abilist/customize.sh`, `redirect_vendor_props.py`(신규), `target/d1xks/sff.sh`, `unica/mods/csc/customize.sh`, `docs/` 사본 3개(progress.log, progress.md, versions.md). 네 소스 파일 수정 시각(11:31~11:53)이 17차 빌드 시작(12:35) 이전이라 17차 빌드 소스와 같음
- 저장소 `README.md`는 계속 커밋 제외(11:26, 11:33 수정분 포함)
- 15:27 태그 `v1.2.1`, `mine`에 d1xks(`325df26..479f9ec`)와 v1.2.1 push(사용자 지시). `git ls-remote`로 원격 d1xks = v1.2.1 = 479f9ec 확인. 저장소 `docs/` 사본에는 15:25 커밋 기록 이후 내용 없음

## 2026-12-11 15:32 17차 기기 내부 값 adb 확인, system_ext 누락 수정
- 방법: Windows `adb.exe`로 읽기 전용 명령만 실행(getprop, 파일 읽기, logcat). 기기 조작 없음. 부팅 후 약 1시간 57분 시점
- `adb devices -l`: `product:r12sksx model:SM_S721N device:r12s`

### 정상 반영
- 빌드 정보: `ro.build.fingerprint` = `samsung/r12sksx/r12s:17/CP2A.260605.016/S721NKSUFEZJB:user/release-keys`, description `r12sksx-user 17 CP2A.260605.016 S721NKSUFEZJB release-keys`, flavor `r12sksx-user`, ro.build.product `r12s`, PDA와 incremental `S721NKSUFEZJB`, display id `OneROM Delta 9.0.1.1 (d1xks) (S721NKSUFEZJB) 20261211`
- `ro.product.model/name/device` = SM-S721N / r12sksx / r12s (Google Play 기기 이름 결정 값)
- system, product: SM-S721N / r12sksx / essi, fingerprint `samsung/r12sksx/essi:17/...`
- vendor, odm: SM-S721N / r12sksx / r12s, fingerprint `samsung/r12sksx/r12s:14/UP1A.231005.007/S721NKSUFEZJB:user/release-keys`
- 우회용 `ro.d1xks.*` 9개가 순정 값(SM-N971N, d1xks, d1x, d1xks-user, `samsung/d1xks/d1x:12/SP1A.210812.016/N971NKSU2HXJ2:user/release-keys`)으로 로드됨. `plat_property_contexts`에 `ro.d1xks. u:object_r:build_prop:s0` 있음
- floating_feature: BRAND_NAME `Galaxy S24 FE`, FCC_ID 항목 없음, ELECTRIC_RATED_VALUE 순정 값 유지
- 의도적으로 유지한 값: `ro.factory.model=SM-N971N`, `ro.onerom.device=d1xks`, board/platform/hardware(exynos9825, universal9825), `ro.bootloader=N971NKSU2HWH5`, `gsm.version.baseband=N971NKOU2HWH3`
- CSC: `ro.csc.sales_code=KOO`, `persist.sys.omc_etcpath=/prism/etc/carriers/single/KOO`. 검증 부팅 상태 green

### 누락: system_ext
- `ro.product.system_ext.model/name` = SM-S721B / r12sxxx, `ro.system_ext.build.fingerprint` = `samsung/r12sxxx/essi:17/CP2A.260605.016/S721BXXSFEZJ1:user/release-keys`, incremental `S721BXXSFEZJ1`
- 원인: system_ext가 별도 파티션이 아니라 `system/system/system_ext/etc/build.prop`이고 customize.sh가 system, product, vendor, odm만 지정
- 영향: `Build.MODEL`, `Build.DEVICE`, `Build.FINGERPRINT`는 `ro.product.model` 등 직접 지정한 값을 써서 Google Play 표시에는 영향 없음. `getprop`이나 파티션별 fingerprint를 읽는 앱에서 S721B 값이 보임
- 수정: `target/d1xks/patches/product_abilist/customize.sh`에 `SET_PROP "system_ext"` 5줄 추가(model, name, device essi, fingerprint, incremental). 17차 work_dir의 system_ext build.prop 사본에 실행해 4개 값이 S721N 값으로 바뀌는 것 확인(device는 원래 essi). 빌드 안 함, 커밋 없음

### 확인 못한 항목
- vendor 바이너리의 치환 상태: shell 권한으로는 `/vendor/lib/*.so` 등 대부분 읽기 거부(Permission denied). 빌드 출력 work_dir 검사(12:44 절, 51곳 치환, 남은 원래 이름 0곳)로 대신함

### crash 버퍼 (이번 변경과 무관으로 판단)
- 13:42:27 `com.samsung.android.kmxservice`: `FabricEscrowVault` 초기화 중 `IFabricCryptoService` null(NullPointerException)
- 14:49:46 `com.android.settings`: `SupervisionDashboardActivity` 시작 시 `NameNotFoundException: com.samsung.android.app.parentalcare`(설치되지 않은 패키지)

## 2026-12-11 15:56 root 권한으로 기기 내부 재확인, vendor_dlkm 누락 수정
- 사용자가 이번 확인에 한해 KernelSU-Next에서 Shell(`com.android.shell`) root 허용. `su -c id` = `uid=0(root) context=u:r:ksu:s0`. 읽기 명령만 실행(파일 읽기, md5sum, `/proc/<pid>/maps`, getprop, logcat)

### vendor 치환 상태
- 기기 `/vendor` 전체 1,860개 파일의 md5가 17차 `out/target/d1xks/work_dir/vendor`와 모두 일치(차이 0줄)
- `ro.d1xks.`를 포함한 파일: 기기 39개, work_dir 39개, 목록 동일
- 치환 제외 4개 파일(`bin/hw/wpa_supplicant`, `lib/libexynoscamera3.so`, `lib/s10-runtime32/libexynoscamera3.so`, `lib/libjpegencoder_sw.unifunc.so`)도 md5 일치
- work_dir에서 원래 prop 이름이 남은 파일은 제외 4개뿐, `redirect_vendor_props.py --dry-run` 남은 치환 0곳 → 기기도 같은 상태
- 실행 중인 프로세스가 치환된 라이브러리를 로드함(`/proc/<pid>/maps`)
  - Widevine(`drm@1.3-service`): `s10-runtime32/libwvhidl.so`
  - 카메라 provider: `s10-runtime32/libgraphicsenv.so`, `libsecril-client.so`, `unihal_main@2.1.so`
  - gpsd: 실행 파일 자체와 `lib64/libsecril-client.so`
  - 지문 HAL: `lib64/libbauthserver.so`
  - rild: `lib64/libsec-ril.so`
- 기기 `/vendor` 다중 패턴 grep은 15:35~15:55 동안 끝나지 않아 중단, md5 비교로 대체

### system_ext (15:32 절)
- root로 `/system/system_ext/etc/build.prop` 원문 확인: model SM-S721B, name r12sxxx, fingerprint와 incremental S721BXXSFEZJ1. 15:32 수정 대상과 같음

### 추가 발견: vendor_dlkm
- `ro.product.vendor_dlkm.model/name/device` = SM-N971N / d1xks / d1x, `ro.vendor_dlkm.build.fingerprint` = 순정 N971N 값, incremental N971NKSU2HXJ2
- 위치: `vendor/vendor_dlkm/etc/build.prop`(별도 파티션 아님). customize.sh가 vendor, odm만 지정해서 누락
- 17차 work_dir의 vendor, odm, system 바이너리 중 `ro.(product.)vendor_dlkm.`을 읽는 파일 없음 → S721N 값으로 바꿔도 동작 영향 없음
- 수정: `target/d1xks/patches/product_abilist/customize.sh`의 vendor, odm 루프에 vendor_dlkm 추가. `SET_PROP "vendor_dlkm"`은 키가 이미 있으면 `vendor/vendor_dlkm/etc/build.prop`(`_GET_PROP_FILES_PATH`의 두 번째 경로)을 수정. 17차 사본에 실행해 model, name, device r12s, fingerprint(S721N vendor 값), incremental 변경 확인. 빌드 안 함, 커밋 없음

### 바꿀 수 없거나 바꾸지 않는 값
- `ril.product_code=SM-N971NZSAKOO`: RIL이 EFS `/efs/imei/prodcode.dat`에서 읽어 지정. Samsung 계정(PkiRepository), ATD 로그에 이 값이 보임. EFS는 기기 고유 영역이라 롬에서 바꾸지 않음
- `ro.boot.em.model=SM-N971N`: 부트로더 커널 명령줄(`androidboot.em.model`)
- `selinux.policy_version=SEPF_SM-N971N_12_0001`: init이 vendor SELinux 정책 버전에서 지정. 정책 로딩 값이라 유지
- `ro.hardware=exynos9825`: Play 스토어 요청에 `hardware=exynos9825`로 포함되나 HAL 로딩 값이라 유지(11:35 절)

### Google Play 요청 값
- logcat `google_http_request`의 Play 스토어(Finsky) User-Agent: `device=r12s, hardware=exynos9825, product=r12sksx, platformVersionRelease=17, model=SM-S721N, buildId=CP2A.260605.016`(13:38~14:47 요청 전부)

## 2026-12-11 22:28 CPU/GPU 온도 제한 임계값 정리 (사용자 질문)
- 두 단계 구조: 커널 TMU(SoC 센서) 제한, 사용자 공간 SDHMS SIOP(LRP 등 추정 온도) 제한
- 커널 DT `thermal-zones` 온도는 기본값. `exynos_tmu_parse_ect()`가 부팅 시 ECT 값으로 덮어씀. ECT는 bootloader(`sboot.bin`) 안에 있어 롬 설치로 바뀌지 않음
- 순정 BL `N971NKSU2HXJ2` `sboot.bin` 0x4cc00(`PARA2005`) 해석 결과 (커널 `ect_parser.c` 구조 그대로 따른 파서)
  - BIG, MID: IPA(power_allocator) 트립 20/60/83/95/100/105/110/115 °C → 60 °C 제어 시작, 83 °C 목표. BIG k_po/k_pu/k_i 120/120/20, i_max 1000, p_control_t 1000. MID 60/60/20, 700, 500
  - G3D: 트립 20/65/88/95/100/105/110/115 °C → 65 °C 시작, 88 °C 목표. 60/60/10, 600, 1700
  - BIG hotplug: 96 °C 이상에서 LITTLE만 남기고 MID, BIG 코어 끔, 91 °C 미만에서 복귀
  - LITTLE(step_wise): 76 °C 1,846,000, 81 °C 1,456,000, 86 °C 1,300,000, 91 °C 1,157,000, 96 °C 이상 546,000
  - ISP: 카메라 fps 상한 100 °C 15, 105 °C 이상 5
- IPA 영역의 제어 시작과 목표 온도는 DT 트립 종류(`active, active, passive, ...`)와 `get_governor_trips()`로 결정
- SIOP 순정 모델 AP 구성요소: LRP 38 °C 이상 CPU 1,378,000, GPU 377,000, 47 °C 이상 1,248,000, 260,000

## 2026-12-11 22:48 SIOP 제한 실기기 측정 (사용자 지시 A안)
- 조건: 부팅 후 21분(22:26 부팅 추정, `uptime` 기준), 22:36:30부터 USB 충전. 수집 22:47:53~22:48:15, 읽기 전용(logcat, dumpsys). thermal_zone sysfs는 shell 권한 거부, su 미사용
- HyPer HAL 덤프(`dumpsys vendor.samsung.hardware.hyper.ISehHyPer/default`, base64 해독) SDHMS 요청 누적
  - CPUMaxFreq 1,378,000 716,354 ms, 2,470,000~1,456,000 각 약 10초(단계적 하향), 2,730,000 53,606 ms
  - GPUMaxFreq 377,000 806,295 ms, 754,000 53,606 ms
- SDHMS 로그(`SIOP:: AP:... LRP:...` 10~30초 간격 96개, `LoadsFreqs` 10초 간격)와 대조
  - 22:31:42 큰 코어 2,470,000으로 하향 시작(LRP 37.1 °C), 10초마다 한 단계씩 내려 22:34:04 1,378,000 도달. 중간 코어도 2,400,000 → 1,690,000
  - LRP 38 °C 이상: 22:31:58~22:36:08(약 4분), 최고 40.4 °C. 22:39 이후 36 °C 미만
  - 해제: 22:46:12~22:46:22 큰 코어 2,730,000 복귀. 직전 LRP 34.9~35.0 °C
  - 제한 구간 약 14분 30초 중 LRP 38 °C 이상은 약 4분. 해제는 LRP 35 °C 부근
  - 같은 구간 AP(SoC) 최고 57.1 °C → 커널 IPA 시작 온도(60 °C) 미만. 이 구간의 주파수 하향은 SIOP 요청에 의한 것
- 판단: 일상 부하에서도 LRP 38 °C에 닿으면 큰 코어 약 50%, GPU 50% 상한이 10분 이상 유지되어 체감 성능 저하에 영향 있음
- 확인 못 한 항목: 순정 One UI 4.1 SDHMS의 LRP 계산이 One UI 9 SDHMS(LRP = SKIN 값으로 기록됨)와 같은지. 같지 않으면 순정보다 일찍 제한이 걸리는 것
- 측정 자료: 임시 폴더 `/tmp/claude-1000/s/860310965588/scratchpad/siop-2211/`(logcat 전체, HyPer 덤프 원본과 해독본), ECT 파서 `/tmp/claude-1000/s/860310965588/scratchpad/ect_thermal.py`

## 2026-12-11 22:59 LRP 계산 순정 One UI 4.1 비교 (사용자 지시)
- 대상: 순정 SDHMS(`stock/files/sdhms.apk`, One UI 4.1)와 기기 SDHMS(`SamsungDeviceHealthManagerService.apk`, donor S721B 원본과 md5 `4fbd82e1` 동일). 두 `classes.dex`를 baksmali로 해체
- LRP 계산 경로
  1. 순정 vendor `vendor.samsung.hardware.thermal@1.0-service`(ISehThermal)가 서미스터(AP, BAT, USB, CHG, PA, CP, WIFI)를 읽고, `/vendor/etc/mercury.json`의 회귀식으로 LRF(앞면), LRB(뒷면) 추정 온도 계산
     - 식: `Y = mean_Y + scale_Y * sum(coef_i * (x_i - mean_i) / scale_i)`
  2. SDHMS가 HAL 값을 이름으로 받아 LRP = max(LRF, LRB)로 지정(HAL에 LRP 항목이 없을 때). APR/APT, CAMT 대체는 기능 플래그가 켜진 기기에서만 사용
  3. 제한 비교에는 각 온도의 `pst + shift` 사용 (순정 `Temperature.r()`, One UI 9 `Temperature.p()` 같은 코드)
- 확인 결과
  - 기기 `/vendor/etc/mercury.json`(md5 `27cc2c77`), `btcon.json`(md5 `3d29a75f`)이 순정과 같음. HAL 실행 파일은 12-09 14:11 절에서 순정과 같음 확인
  - 서미스터 ADC-온도 변환표(`sec-thermistor` `adc_array`/`temp_array`)는 순정 `dtbo.img`에만 있고 빌드한 `dtb.img`에는 없음 → 순정 dtbo 사용으로 입력값도 순정과 같음
  - 22:29~22:45 SIOP 로그 12개로 회귀식 검산: 계산 LRF/LRB와 로그 값 차이 최대 0.1 °C(반올림). LRP는 매번 LRF, LRB 중 큰 값
  - SDHMS 가공 함수(이름별 대응, 최댓값 선택, 시험용 대체값)와 제한 단계 클래스(순정 `E1/L1`, One UI 9 `j5/a5`) 구조 같음. `gap`은 `temp`가 하나일 때 다음 단계 온도를 만드는 값으로 두 버전 같은 처리
- 결론: LRP는 순정 One UI 4.1과 같은 방식, 같은 입력으로 계산됨. LRP 38 °C에서 CPU 1,378 MHz, GPU 377 MHz 제한은 순정 Note10의 원래 동작
- 비교하지 않은 부분: 제한을 단계적으로 내리고 올리는 시간(22:48 절의 10초 단위 하향, LRP 35 °C 부근 해제)을 결정하는 코드. One UI 9의 단계 생성 함수는 해제용 온도 배열을 따로 받는 인자가 추가되어 있으나 순정 모델에는 해당 속성이 없음
- 자료: `/tmp/claude-1000/s/860310965588/scratchpad/sdhms/`(두 버전 smali), `/tmp/claude-1000/s/860310965588/scratchpad/mercury_check.py`(회귀식 검산)

## 2026-12-11 23:42 고부하 스로틀링 측정 (사용자 지시 23:29, 측정 종료 지시 23:40)
- 조건: 부팅 22:27 무렵(가동 1시간 5분 @23:32), 측정 내내 USB 충전(AVGCUR +800~1,000 mA). 부하 앱 `CPU Throttling Test`(com.texts.throttlebench, CPU 전용)
- 수집(읽기 전용, 약 2초 간격): 클러스터 주파수, 켜진 코어, GPU 클럭·상한·TMU 온도·사용률, AP 서미스터, 배터리 온도, /proc/stat, logcat. 23:32:57부터 사용자 허용 root로 thermal_zone 0~4, cooling_device 0~4 단계, BIG 센서 5개, `/sys/power/cpufreq_max_limit`·`min_limit`
  - 23:31:54~23:32:15 USB 재연결로 공백(기기 재부팅 아님). logcat은 끝난 뒤 버퍼 전체로 보완
- 기기에 실제 적용된 커널 값(root 확인)
  - BIG, MID: 트립 20/60/83/95/100/105/110/115 °C, BIG sustainable 1000, k_po/k_pu/k_i 120/120/20, MID 500, 60/60/20 → 순정 HXJ2 ECT와 같음
  - G3D: 트립 20/**75**/88/95/... °C, sustainable 1700, k_po/k_pu/k_i 60/**120**/10 → HXJ2 ECT(65 °C, k_pu 60)와 다름
  - 기기 bootloader `N971NKSU2HWH5`(ECT가 BL에 들어 있음). 22:28 절의 ECT는 `firmware/`의 HXJ2 BL 파일 기준. G3D 차이는 HWH5 ECT 값으로 추정(HWH5 BL 파일 없어 미확인). 커널 소스에 G3D 전용 덮어쓰기 없음
  - LITTLE, ISP 트립도 HXJ2 ECT와 같음
- SIOP 제한 시점
  - LRP 38 °C 이상(23:07~23:25) 구간에서 걸린 CPU 1,378,000, GPU 377,000 상한이 측정 끝(23:40)까지 유지. 23:26~23:36 LRP 36.4~37.7 °C에서도 해제되지 않음. 해제 온도는 22:48 절과 같이 LRP 35 °C 부근, 충전 중에는 LRP가 35 °C 아래로 잘 내려가지 않음
  - 부팅 후 누적(HyPer 덤프 23:40): SDHMS CPUMaxFreq 1,378,000 1,950초, GPUMaxFreq 377,000 2,391초
  - 앱 화면 시작 순간(예: 23:34:51 throttlebench 시작) 1~수 초 동안 상한이 2,730,000 / 754,000으로 풀림. siop_model의 AppStart 시나리오(우선순위 2, AP 55 °C 미만 제한 없음)와 맞음
  - CPUMaxFreq 1,378,000 요청 시 클러스터별 실제 상한: BIG 1,378 MHz, MID 1,690 MHz, LITTLE 제한 없음(1,950 MHz)
- 부하 구간(23:36:51~23:38:45, 약 2분)
  - CPU 사용률 평균 LITTLE/MID/BIG 49/99/99 %. BIG 1,378 MHz, MID 1,690 MHz로 87개 표본 전부 고정. GPU 상한 377 MHz 유지(GPU 부하 없음)
  - 앱 시작 순간(23:36:51) 상한 해제 상태로 BIG 2,340~2,600 MHz → BIG TMU 1~2초 만에 71 °C, 커널 BIG cooling 단계 3. 다음 표본(23:36:52)부터 SIOP 상한 복귀
  - SIOP 상한 아래에서 BIG TMU 57~65 °C, MID 최고 60 °C, LITTLE 최고 60 °C, G3D 최고 52 °C. 커널 cooling 단계 >0은 BIG만 8개 표본(제어 시작 60 °C 부근), 나머지 0. 켜진 코어 항상 0-7(hotplug 없음)
  - LRP 37.3 → 39.2 °C(2분), AP 서미스터 최고 48.8 °C
- 판단
  - 이번 부하에서 실제 상한을 정한 것은 SIOP(LRP 기준). 커널 IPA는 BIG 60 °C 부근에서 잠깐 개입하는 정도
  - SIOP 상한이 없으면 BIG은 1~2초 만에 70 °C를 넘고, 이후 커널 IPA가 83 °C 목표로 전력을 조절하는 구조
- 자료: `/tmp/claude-1000/s/860310965588/scratchpad/load-run/`(samples.txt, root-samples.txt, sdhms-logcat.txt, logcat-all.txt, hyper-decoded.txt, merge.py, timeline.tsv)

## 2026-12-11 23:42 온도 앱 센서 미인식 원인 (사용자 보고 23:40)
- 앱 2종 APK(기기에서 pull)의 문자열 확인: `CPU Throttling Test`는 `/sys/class/thermal/thermal_zone0~3/temp`, `/sys/devices/virtual/thermal`, DevInfoOverlay는 `/sys/class/thermal/`, `/sys/devices/virtual/thermal/`을 직접 읽음
- 기기 thermal_zone 파일: DAC `0444 root`, SELinux 레이블 `sysfs_thermal`, Enforcing. shell에서도 Permission denied
- `sysfs_thermal` 읽기 허용 규칙: 순정 vendor 정책(`vendor_sepolicy.cil`)의 `system_app`, `platform_app`, `hal_thermal_default`, `dumpstate`. 순정과 donor plat 정책은 `system_server`만. 일반 앱(`untrusted_app`)은 순정 One UI 4.1에서도 허용 없음 → 이식으로 생긴 차이 아님
- 일반 앱이 쓸 수 있는 표준 경로는 동작: `dumpsys thermalservice` `ThermalHAL 2.0 connected: yes`, HAL 온도 AP/BAT/PA/SKIN/USB, headroom 임계값 있음, 배터리 온도(`dumpsys battery`)
- GPU 쪽 `/sys/kernel/gpu/gpu_tmu`는 shell에서 읽힘(앱 접근 여부는 미확인)

## 2026-12-11 23:52 온도 앱 sysfs_thermal 읽기 허용 규칙 추가 (사용자 결정)
- 결정: 일반 앱이 `/sys/class/thermal/thermal_zone*/temp`를 읽을 수 있게 SELinux 규칙 추가. 순정에 없는 권한이며 읽기만 추가
- 수정 전 사본: `oneui-9/backup/sysfs-thermal-app-20261211/customize.sh` (md5 `e90293ea`)
- `target/d1xks/patches/product_abilist/customize.sh`: `/dev/ion` 블록 다음에 추가. `plat_sepolicy.cil` 끝에 줄바꿈을 보장한 뒤 아래 3줄 추가, 이미 있으면 건너뜀
  - `(allow untrusted_app_all sysfs_thermal (dir (ioctl read getattr lock open watch watch_reads search)))`
  - `(allow untrusted_app_all sysfs_thermal (file (ioctl read getattr lock map open watch watch_reads)))`
  - `(allow untrusted_app_all sysfs_thermal (lnk_file (read getattr)))`
  - 권한 목록은 같은 정책의 기존 규칙과 같은 형태. `untrusted_app_all` = runas_app, untrusted_app, untrusted_app_25/27/29/30/32/34
- 반영 근거: 기기 `/vendor/etc/selinux/precompiled_sepolicy.plat_sepolicy_and_mapping.sha256`(`9fc6e4d3`)과 `/system/etc/selinux/plat_sepolicy_and_mapping.sha256`(`4bde39a2`)이 달라 init이 부팅 때 cil로 정책 컴파일
- 경로 접근: `/sys/class/thermal`은 `sysfs` 레이블. 경로 통과(`domain sysfs dir search`)와 심볼릭 링크 읽기(`domain sysfs lnk_file read getattr`)는 기존 규칙으로 허용. `/sys/class/thermal` 목록 읽기(sysfs dir read)는 추가하지 않음 → 목록으로 센서를 찾는 앱은 `/sys/devices/virtual/thermal`(sysfs_thermal) 목록으로만 찾을 수 있음
- 검증
  - donor `plat_sepolicy.cil` 사본에 블록 실행: 3줄 추가, 2회 실행 시 중복 없음, `bash -n` 통과
  - neverallow 검사(`/tmp/claude-1000/s/860310965588/scratchpad/sepol-test/neverallow_check.py`, plat·system_ext·product neverallow 5,435개, and/or/not 속성식 전개): 충돌 0. 검사기는 `untrusted_app_all sysfs file read` 금지 규칙을 잡아내는 것으로 동작 확인
  - secilc 전체 컴파일은 미실행: PC에 secilc 없음(apt 후보 3.9-1, 설치에 sudo 필요), 기기 `/system/bin/secilc`는 root 전용(0700)
- 빌드 안 함, 커밋 없음

## 2026-12-11 23:59 SIOP 임계 온도 수정 (사용자 결정, 규칙 9 예외)
- 근거: 23:42 절 측정. LRP 38 °C에서 걸린 CPU 1,378 / GPU 377 MHz 상한이 LRP 35 °C 부근까지 풀리지 않아 충전 중 사실상 상시 적용. SIOP를 없애도 커널 보호(IPA 60/83 °C, GPU 75/88 °C, hotplug 96 °C, 115 °C)는 유지되나 표면, 배터리 온도 관리가 사라지므로 삭제 대신 상향 선택
- 값 출처: 사용자 지정. 같은 모델(SM-N971N)로 검증된 자료 없음 → 전역 규칙 9의 사용자 결정 예외
- 수정 전 사본: `oneui-9/backup/siop-threshold-20261211/siop_model.xml` (순정 `siop_davinci1x_exynos9820.xml`, md5 `53576045`)
- `target/d1xks/dvfs/siop_model.xml` (md5 `33e84d64`, 크기 10,454 B 그대로, 바뀐 줄 29개). 수정 스크립트 `/tmp/claude-1000/s/860310965588/scratchpad/siop_edit.py`(원문 일치 개수 확인 후 치환)
  - AP 구성요소(LRP): `temp` 350:380:450:470 → **350:410:460:500**
    - CPUFreqMax -1:1378000:1378000:1248000 → **-1:1820000:1378000:1248000**
    - GPUFreqMax -1:377000:377000:260000 → **-1:572000:433000:260000**
  - 시나리오: 주파수 값은 순정 유지, CPU/GPU 제한의 LRP 온도 중 37 °C 이상만 +3 °C (35 °C 첫 단계 유지)
    - Heavyuser CPU 550 → 580, GPU 400:430 → 430:460
    - MultiWindow, Dex 350:380:410:430 → 350:410:440:460
    - CameraRecording CPU/GPU, CameraLiveFocusPreview GPU, PowerSharing CPU, SpayClockLimit, SmartSwitch 350:380 → 350:410
    - EarlySIP 370:390 → 400:420
    - SIP(LRP*BAT, 점 앞 LRP) 370.0:390.0:410.360:420.380 → 400.0:420.0:440.360:450.380 (BAT 값 유지)
    - GameThermalCpuControl id -6~3, GameThermalGpuControl id -2~2: 370:380:400 → 400:410:430
  - 바꾸지 않음: AP 구성요소 MultiWindow 제한(450:470:500), AppStart/Badge/WakeUp(AP 서미스터 55/60/62 °C), LowTemp(배터리 저온), 온도 조건 없는 고정값(CameraNight, ARemoji 377, PowerSharing GPU 377, 게임 id -7/4, -3/3), BackgroundCpuset(주파수 제한 아님), 밝기·충전·CP 등 다른 제한
- 검증: XML 파싱 통과. `prepare-policies.py`를 임시 폴더로 실행해 정책 3개 생성, `siop_model` 복호화 결과가 수정 파일과 바이트 일치
- 빌드 안 함, 커밋 없음

## 2026-12-12 00:41 시험용 SIOP 모듈 미적용 원인: KernelSU-Next 부팅 단계 미실행, Issue #6·#7 등록
- 00:05 시험용 모듈 `d1xks_siop_test.zip`을 `/sdcard/Download/`에 복사, 사용자가 KernelSU-Next로 설치 후 00:34 재부팅
- 00:36 확인: `/system/etc/s10-sdhms/siop_model` md5가 원래 값(`923ad373`) 그대로
- 사용자 허용 su로 읽기 전용 확인
  - 모듈 파일은 `/data/adb/modules_update/d1xks_siop_test/`에만 있음(`siop_model` md5 `ed8fdf69`, 레이블 `system_file`). `/data/adb/modules/<id>`에는 모든 모듈이 `module.prop`와 `update`만 있음(16:32, 21:24 설치 모듈 포함)
  - dmesg: `KernelSU: read init.rc, comm: init, rc_count: 355, module_rc: 0`, `module rc: open /metadata/ksu/modules.rc failed: -2`
  - `/system/etc/init/hw/init.rc` 2,981줄. 처리된 `post-fs-data` 동작 중 2,981줄을 넘는 위치에서 온 것 없음, `ksud` 실행 기록 없음
  - 커널 `KernelSU-Next/kernel/runtime/ksud_integration.c`: init.rc 읽기에서 EOF 때 `on post-fs-data` 등 4개 동작(`exec u:r:ksu:s0 root -- /data/adb/ksud ...`)을 덧붙이는 방식. 감지는 됐으나 init 파서가 덧붙인 내용을 받지 못함
  - 결론: 이 롬에서 KernelSU-Next 모듈 기능 전체 미동작, su는 정상
- 바인드 마운트로 시험 가능 확인(읽기 전용): adb `su`가 init과 같은 마운트 공간(`mnt:[4026534915]`), SDHMS는 `PERSISTENT`·`system_app`이라 종료 시 자동 재시작하며 정책 재로딩. 명령 실행은 사용자 결정 대기
- Issue 등록(사용자 지시): #6 SIOP 임계 온도 상향(enhancement), #7 KernelSU-Next 부팅 단계 미실행(bug). 본문 사본 `/tmp/claude-1000/s/581376147028/scratchpad/issue6.md`, `issue7.md`

## 2026-12-12 00:45 Issue #7 원인 확정과 커널 소스 수정: newfstat 수동 훅 누락
- 원인: Android Canary 2601(Android 17 계열)부터 libbase `ReadFdToString`이 `fstat`의 `st_size`만큼만 읽고 끝냄. EOF에서 `read()`가 0을 돌려주는 시점이 오지 않아 KernelSU-Next의 `read_proxy`/`read_iter_proxy` 덧붙이기가 호출되지 않음
  - KernelSU-Next는 이 변화에 맞춰 init의 init.rc `fstat` 결과 `st_size`에 덧붙일 길이(`ksu_rc_len` + `module_rc_len`)를 더하는 처리를 추가함
    - `f9df4c57` "Refine rc injection, fix issue of Android Canary 2601": kprobes 방식(`sys_newfstat` kretprobe)
    - `8eacec77` "handle newfstat rc size injection": 수동 훅 방식용 `ksu_handle_newfstat_ret()` (tiann/KernelSU `df640917` 이식)
  - 이 커널은 `exynos9820_defconfig`에 `# CONFIG_KPROBES is not set` → 수동 훅 방식(`KSU_MANUAL_HOOK`). 훅은 `fs/` 공통 코드에 직접 들어 있음
  - `fs/stat.c`에는 `vfs_statx`의 `ksu_handle_stat`만 있고 `newfstat` 훅이 없음. 원본 저장소 `aaronthetechie1/9820_kernel` `onekernel-ksun-legacy`의 `fs/stat.c`도 같음(마지막 변경 `68c4e59c` 2025-01-06 "fs: add KSU hooks")
  - 결과: `read init.rc ... rc_count: 355` 로그(감지, 프록시 교체)까지만 동작하고 init은 원래 파일 크기만 읽음. 2026-12-12 00:41 절의 관찰(덧붙인 위치의 동작 없음)과 맞음
- 부팅 초기 dmesg 재확인: 00:44 adb `su` dmesg 읽기에서 초기 로그는 버퍼에서 밀려나 확인 불가. `stat init.rc` 로그 유무는 수정 커널로 검증
- 수정: `kernel/9820_kernel/fs/stat.c` (md5 `f09749d4`, 수정 전 상태는 커밋 `4114e6f6`)
  - `SYSCALL_DEFINE2(newfstat)`에서 `cp_new_stat()` 성공 뒤 `ksu_handle_newfstat_ret(&fd, &statbuf)` 호출, `#ifdef CONFIG_KSU`로 감쌈
  - 함수는 KernelSU-Next `runtime/ksud_integration.c` 수동 훅 분기(`#ifdef KSU_KPROBES_HOOK`의 `#else`)에 정의돼 이 빌드에서 컴파일됨. init 프로세스와 init.rc일 때만 동작(`is_init()`, `is_init_rc()`)
  - kprobes 방식이 거는 지점(`sys_newfstat` 반환)과 같은 위치. arm64 bionic `fstat()`은 `__NR_fstat`(= `sys_newfstat`) 사용
  - `fstat64`(32비트 호환)는 추가하지 않음: init은 64비트
- 별개 문제(이번 수정 범위 밖): 이 롬은 early-init에서 `/metadata`를 tmpfs로 마운트하므로 `/metadata/ksu/modules.rc`(모듈이 제공하는 rc)는 매 부팅 비어 있음. 기본 부팅 단계(`ksud post-fs-data` 등)와 모듈 파일 마운트에는 영향 없음
- 커널 빌드 안 함, 커밋 없음

## 2026-12-12 00:54 KernelSU-Next 업그레이드: legacy 465490a2 (UAPI 5), 관리자 v3.4.2 (사용자 결정)
- 사용자 지시: KernelSU 버전도 최신으로 업그레이드
- 조사 (gh api 읽기, 00:53)
  - 최신 릴리스 `v3.4.2`(2026-10-13, 관리자 `KernelSU_Next_v3.4.2_33355-release.apk`). 4.14 같은 비GKI 커널용 `legacy` 브랜치에는 `-legacy` 태그가 `v3.4.0-legacy`까지만 있음
  - `legacy` 브랜치 최신 `e5f5ec998d`(2026-11-09)는 고정점 `8af3d4fe`(v3.4.0-legacy) 이후 33커밋. dev 3.4.x 수정 사항을 옮긴 것
  - ksud는 부팅 단계(`on_post_fs_data`, `on_services`, `on_boot_completed`)와 모듈 설치에서 `ensure_uapi_version_matched()`로 커널 UAPI와 자기 UAPI가 **같은지** 검사하고, 다르면 건너뜀
  - UAPI: 릴리스 v3.4.0 = 4, v3.4.1·v3.4.2 = 5, dev 최신 = 7(2026-12-11). legacy는 `2d99a2da12`(10-04)에서 5, `0b17f24246`(10-17, module preinit)에서 6
  - legacy 최신(UAPI 6)에 맞는 공식 관리자는 없음. dev CI 빌드(`b810f4c6e7`, run 47655699097, 2026-12-06, 산출물 2027-03-06 만료)만 UAPI 6
- 결정: legacy의 UAPI 5 마지막 커밋 `465490a266`(2026-10-17 "kernel: selinux: never sleep while holding the policy rwlock write side") + 공식 관리자 v3.4.2
  - 빠지는 것(legacy `0b17f24246` 이후): module preinit, 4.9 커널 빌드 수정, 감싼 파일 참조 균형(tiann#3958), bind mount된 init.rc 감지(tiann#3924), SELinux `add_type()` 실패 경로 수정, `set_cred_ucounts` 오류 반환
- 적용: `kernel/9820_kernel/KernelSU-Next`에서 `git fetch origin legacy`, `git checkout --detach 465490a26667` (사용자 허락). `git describe` = `v3.4.0-legacy-20-g465490a2`
  - 버전: Kbuild 식 30000 + `rev-list --count` 3025 + 289 = **33314** (이전 33294)
  - 포함된 변경(20커밋): SELinux hide 정리, sucompat 수정(execveat 플래그 PARM5, ksud 설치 전 sh 대체), service 단계 중복 실행 방지(tiann#3800), 관리자 패키지 이름 고정(tiann#3868), avtab/xperms·policydb.len·pkg_observer 교착 수정, `shell_su_adb_only`·`force_feature` 기능, SELinux 정책 쓰기 잠금 중 sleep 금지
  - init.rc 덧붙이기 쪽: `is_init_rc()` 경로 비교, `ksu_handle_vfs_read()`가 `ksu_init_rc_hook`이 꺼지면 바로 반환(수동 훅 오버헤드 감소). `ksu_handle_newfstat_ret()` 그대로 → 00:45 절 `fs/stat.c` 수정과 함께 동작
- 검증(빌드 전)
  - 커널이 수동 훅으로 호출하는 KernelSU 함수·변수 11개(`ksu_handle_execveat`, `_sucompat`, `ksu_handle_faccessat`, `ksu_handle_stat`, `ksu_handle_vfs_read`, `ksu_handle_newfstat_ret`, `ksu_handle_input_handle_event`, `ksu_handle_sys_reboot`, `ksu_execveat_hook`, `ksu_input_hook`, `ksu_vfs_read_hook`) 모두 새 코드에 정의, 인자 형식 동일
  - Kbuild 변경에 커널 소스를 고치는 `sed -i` 규칙 추가 없음
- 상위 저장소 `kernel/9820_kernel` 상태: `KernelSU-Next`(서브모듈 커밋 변경), `fs/stat.c` 미커밋 수정. 커널 빌드 안 함
- 실기기 쪽: 관리자 앱(현재 ksud 3.4.0, UAPI 4)을 v3.4.2로 바꿔야 함. 커널만 바꾸고 관리자를 그대로 두면 UAPI 불일치로 부팅 단계가 계속 건너뜀

## 2026-12-12 11:33 SIOP 시험 모듈 적용 확인, 새 기준 동작, 게임 중 상한 주체 (사용자 지시)
- 조건: 사용자가 meta-overlayfs 메타모듈(KernelSU Developers, 1.3.1)과 `d1xks_siop_test` 설치, 01:23·01:27 재부팅. 확인 11:30(가동 10시간 3분)
- 적용 확인
  - `/system/etc/s10-sdhms/siop_model` md5 `ed8fdf69`(새 정책). `/proc/mounts`에 `/system` overlay(lowerdir에 `meta-overlayfs/mnt/d1xks_siop_test/system`)
  - SDHMS 01:29:11 시작. HyPer 누적(부팅 후)에 SDHMS CPUMaxFreq 1,820,000 259,945 ms, GPUMaxFreq 572,000 289,923 ms → 순정에 없던 새 1단계 값이 실제로 쓰임
- KernelSU 부팅 단계(Issue #7 관련): `/data/adb/ksu/log/dmesg.log`(01:27), `dmesg.old.log`(01:23) 모두 `init: processing action (post-fs-data) from (/system/etc/init/hw/init.rc:2983)` → `exec ... /data/adb/ksud post-fs-data`(u:r:ksu:s0) 실행, `nonencrypted`(2987줄)도 처리. `modules_update` 비고 모듈이 `modules`로 이동. 00:34 부팅에서는 2,981줄 넘는 동작과 ksud 실행 기록, `ksu/log/dmesg.log` 모두 없었음 → 항상 실패하는 것이 아니라 00:34 부팅에서만 실패. 차이 원인 미확인 → 정정(2026-12-12 11:44 절): 00:34 부팅은 수정 전 커널, 01:23·01:27 부팅은 newfstat 훅 수정 커널(01:06 빌드)과 ksud 3.4.2. 차이는 Issue #7 수정(2026-12-12 00:45, 01:32 절)
- 새 기준 동작 (부팅 직후, 화면 기록 없음)
  - 01:29:23 LRP 40.3 → 01:29:33 41.5 °C(AP 58.6 °C)에서 시작. CPU 상한 2,530 → 2,340 → 2,080 → 1,976 → 1,820 MHz 약 10초 단위 하향, GPU 572 MHz
  - LRP 최고 42.1 °C(01:29:53~01:30:03) 뒤 하강. 01:30:43 LRP 39.0 °C(41 - 2)에서도 유지, 1,820 MHz를 260초 유지한 뒤 01:34:30 무렵(LRP 34.7~35.1 °C) 해제
  - 해제 온도: 순정(38 °C 시작)과 같이 첫 단계 온도(35 °C) 아래에서 해제. 시작 온도를 올려도 해제 온도는 35 °C로 같음 → 해제는 `temp` 첫 값이 결정
- 게임 (NIKKE `com.proximabeta.nikke`, 01:37:37~01:45:11, 배터리 방전 -0.4~-1.4 A)
  - SGM 게임 설정: `performancePolicyForSsrm {"cpu_level":2,"gpu_level":0,"siop_mode":1}` → siop_model 게임 시나리오 CPU id 2(LRP 40/41/43 °C → 제한없음/1,664/1,560 MHz), GPU id 0(→ 제한없음/433/377 MHz)
  - LRP 33.4 → 최고 40.1 °C(01:45:19), AP 서미스터 최고 52.4 °C. 게임 시나리오(41 °C부터)와 AP 구성요소(41 °C부터) 모두 제한 단계에 닿지 않음 → SDHMS 상한 요청 없음
  - 게임 중 상한은 GOS(`com.samsung.android.game.gos`) IPM이 HyPer에 직접 요청: CPUMaxFreq 2,236,000 39초, 1,820,000 66초, 1,560,000 7초, 1,378,000 53초, 1,248,000 2초 / GPUMaxFreq 650,000 17초, 572,000 36초, 433,000 22초, 377,000 13초, 325,000 133초, 260,000 74초, 200,000 57초, 156,000 32초(두 게임 구간 누적)
  - IPM 설정: `checkLrpstAvailability mTargetLRPST 42 mTargetPST 53`, ML로 FPS 추정(`Using ML to infer the FPS`), `maxFps=60`
  - IPM 오류(donor GOS와 Note10 플랫폼 차이로 추정): `Failed to get platform virtual frequency table: BAD_DATA`, `Failed on setaffinity Invalid argument with 192`(CPU 6·7, BIG), `Disabled bus min frequency control: failed to initialize`
  - 01:42:43~01:43:23 BIG 최대 1,248~1,560 MHz 구간은 LRP 37.7~38.3 °C로 SIOP 제한이 아님 → GOS IPM 상한
- 판단
  - 새 SIOP 기준은 의도대로 41 °C에서 1,820/572 MHz로 시작. 일상 게임 7분에서는 SIOP 제한 없음
  - 게임 중 체감 성능은 SIOP보다 GOS IPM 동작(오류 포함)의 영향이 큼
  - 한 번 걸리면 35 °C 아래까지 유지되는 해제 방식은 그대로 → 해제를 앞당기려면 첫 단계 온도 조정 필요(사용자 결정 사항)
- 자료: `/tmp/claude-1000/s/581376147028/scratchpad/game/`(logcat-all.txt, hyper.txt)

## 2026-12-12 11:44 SIOP 시험 모듈 재검증: 두 번째 게임, CPU Throttling Test (사용자 지시)
- 사용자 지시: 게임과 일반 부하를 더 실행했으니 앞의 검증 사항 재검증
- 수집(읽기 전용, 11:40~11:42): `adb.exe logcat -d -b all`(384,302줄 + 11:40:50 이후 3,252줄), HyPer 덤프, md5, `/proc/mounts`, `uname`, 사용자 허용 `su` 읽기(thermal_zone, cooling_device, `cpufreq_max_limit`, `ksud -V`)
- 적용 상태 유지: `siop_model` md5 `ed8fdf69`, `/proc/mounts`에 모듈 경로 2건. 커널 `#1 SMP PREEMPT Sat Dec 12 01:06:37 KST 2026`(newfstat 훅 수정 커널), `ksud 3.4.2 (uapi: 5)`
- 부하 구간과 SDHMS 동작
  | 구간 | 앱 | LRP | AP 서미스터 | SDHMS 상한 요청 |
  |---|---|---|---|---|
  | 11:29:59~11:36:57 | NIKKE(충전 중) | 26.4~37.4 °C | 최고 49.9 °C | 없음 |
  | 11:37:48~11:41:05 | CPU Throttling Test(`com.texts.throttlebench`) | 34.3~40.3 °C | 최고 57.3 °C | 없음 |
  - HyPer 덤프 SDHMS 항목을 11:31 덤프와 비교: 제한 값(2,530~1,820 / 572)은 변화 없음, 2,730,000·754,000(상한 해제 값)만 125,240 → 144,780 ms. 늘어난 것은 앱 실행 때 `APP_START` 힌트(PID 4121)
  - 두 구간 모두 LRP가 41 °C(AP 구성요소 1단계)와 게임 시나리오 CPU id 2의 41 °C에 닿지 않음 → 새 기준대로라면 제한 없음이 맞는 결과
- CPU Throttling Test 중 클럭 (SDHMS `LoadsFreqs`, 10초 단위 관측 평균:최대:최소)
  - `LoadsFreqs` 값의 주파수 칸은 상한이 아니라 10초 동안 관측한 평균/최대/최소 주파수(쉬는 구간에서 BIG 최대 624 MHz 같은 값이 나옴)
  - 11:39:15~11:41:00 BIG 평균 2,025~2,309 MHz(최대 2,080~2,600, 최소 1,976~2,236), MID 평균 2,242~2,351 MHz(최대 2,314~2,400)
  - 같은 시간 HyPer의 CPU 상한 요청 없음(GOS 마지막 요청 11:36:57). BIG 2,080 MHz 부근 유지는 커널 IPA(power_allocator) 동작으로 추정. TMU와 cooling_device 상태는 부하 종료 뒤(11:42) 읽어 모두 0이라 직접 확인은 못 함
  - 비교: 순정 정책 측정(2026-12-11 23:36~23:38, 같은 앱)에서는 LRP 38 °C 이상에서 SIOP가 BIG을 1,378 MHz로 고정
- 두 번째 NIKKE 구간 GOS IPM 상한(HYPER-HAL `acquire` 로그로 계산, 11:30:10~11:36:57)
  - GPUMaxFreq 259초: 650 23초, 572 80초, 433 56초, 377 5초, 325 60초, 260 17초, 200 2초, 156 16초
  - CPUMaxFreq 38초: 2,236 20초, 1,820 7초, 1,560 1초, 1,248 10초(11:30:11 로딩 직후)
  - LRP 26~28 °C에서도 CPU 1,248 MHz, GPU 156 MHz 상한 요청 → IPM 상한은 온도만이 아니라 FPS/부하 판단으로도 걸림
  - IPM 오류 재현: `Failed to get platform virtual frequency table: BAD_DATA` 5회, `Cluster 2 couldn't perform the setAffinity`/`Failed on setaffinity Invalid argument with 192` 8회
- 앞 절(11:33) 판단 재검증 결과
  - 새 정책 적용: 유지 확인
  - 41 °C 미만에서 SIOP 제한 없음: 두 구간 모두 맞음
  - 게임 중 상한 주체가 GOS IPM: 맞음. 낮은 온도에서도 상한을 거는 것을 추가 확인
  - 35 °C 아래에서만 해제: 이번 부하에서는 제한이 걸리지 않아 다시 확인하지 못함
  - Issue #7 "00:34 부팅만 실패, 원인 미확인": 잘못된 판단. 00:34 부팅은 수정 전 커널. 이슈는 이미 01:32에 수정·종료됨(11:33 절에 정정 표시)
- 자료: `/tmp/claude-1000/s/581376147028/scratchpad/recheck/`(logcat-all.txt, logcat-tail.txt, hyper-dec.txt, hyper-timeline.txt)

## 2026-12-12 11:53 SIOP 35 °C 단계 삭제, 마지막 단계 53 °C (사용자 결정)
- 사용자 결정: 35 °C 단계를 삭제하고 한 단계씩 당긴 뒤 마지막 단계 추가. 범위는 AP 구성요소와 시나리오 모두, 마지막 단계 53 °C(처음 지시 51 °C에서 변경)
- 적용 방식: `temp` 목록에서 첫 값(350)을 빼고 끝에 530 추가, `value`는 그대로. 대상은 첫 값이 350인 CPUFreqMax/GPUFreqMax 10줄. Brightness, Charging, VideoLowPowerMode, CameraFps, WifiTput은 그대로
  | 줄 | 항목 | 이전 temp | 새 temp | value |
  |---|---|---|---|---|
  | 76 | AP CPUFreqMax | 350:410:460:500 | 410:460:500:530 | -1:1820000:1378000:1248000 |
  | 77 | AP GPUFreqMax | 350:410:460:500 | 410:460:500:530 | -1:572000:433000:260000 |
  | 130, 134 | MultiWindow, Dex CPUFreqMax | 350:410:440:460 | 410:440:460:530 | -1:1378000:1378000:1040000 |
  | 143, 144 | CameraRecording CPU/GPU | 350:410 | 410:530 | -1:1560000 / -1:433000 |
  | 153 | CameraLiveFocusPreview GPU | 350:410 | 410:530 | -1:572000 |
  | 174 | PowerSharing CPU | 350:410 | 410:530 | 1560000:1378000 |
  | 179 | SpayClockLimit CPU | 350:410 | 410:530 | 2080000:1378000 |
  | 204 | SmartSwitch CPU | 350:410 | 410:530 | 2236000:1378000 |
- 결과 동작(AP 구성요소 기준): 46 °C부터 1,820/572 MHz, 50 °C 1,378/433, 53 °C 1,248/260. 제한 해제는 첫 값 41 °C 아래(2026-12-12 11:33 절의 해제 방식 기준)
  - 첫 값이 -1이 아닌 PowerSharing, SpayClockLimit, SmartSwitch는 41 °C부터 첫 값 상한(이전 35 °C부터)
- 파일: `target/d1xks/dvfs/siop_model.xml` md5 `33e84d64` → `b8d75c9a`, 크기 10,454 B 그대로. 수정 전 사본 `oneui-9/backup/siop-shift-20261212-1150/siop_model.xml`
- 검증: XML 파싱 정상. `prepare-policies.py`(donor S721B SDHMS APK, floating_feature, `siop_davinci1x_exynos9820`)로 임시 폴더에 암호화 → 복호화 결과가 수정 파일과 바이트 일치
- 기기 시험 모듈(`d1xks_siop_test`, md5 `ed8fdf69` 정책)은 아직 이전 값. 롬 빌드, 커밋 안 함

## 2026-12-12 11:53 GOS IPM 오류 조사 (사용자 지시)
- 수집: 11:40 logcat(11:29:59 NIKKE 시작 구간), `libipm.so` 문자열(donor `GameOptimizingService.apk`, GOS 4.4.00.30, SPA 3.46.32), 기기 sysfs·SELinux 정책 읽기(사용자 허용 `su` 포함)
- GOS 프로세스: `u0_a88`, 도메인 `platform_app_36`, cpuset `/background`(`Cpus_allowed_list: 0-2`)
- 오류 1 `Failed to get platform virtual frequency table: BAD_DATA`
  - 같은 순간(11:29:59.919~978) HYPER-HAL: `getSupportedFrequency(): AIDL getTable is NULL`, `Resouce not supported on this device - resourceID : 0x10002004, 0x11001002/4/6/8, 0x60004000/1, 0x60003003/13`
  - 원인: 기기 vendor HyPer HAL(Note10 순정)에 GOS가 요청하는 주파수 표 조회 자원이 없음
  - 영향: 작음. `libipm.so`는 `/sys/power/cpufreq_table`도 읽음. 기기 파일 `r--r--r-- system radio u:object_r:sysfs_power:s0`, vendor 정책 `(allow platform_app_31_0 sysfs_power_31_0 (file (... read ... open ...)))`, mapping `31.0.cil`에 `(typeattributeset platform_app_31_0 (platform_app platform_app_36))` → GOS가 읽을 수 있음
  - IPM이 요청한 CPU 상한(2,236/1,820/1,560/1,378/1,248 MHz)은 모두 `/sys/power/cpufreq_table` 값. 11:30:21 BIG 관측 최대 2,236 MHz로 상한 적용 확인
- 오류 2 `Failed on setaffinity Invalid argument with 192`, `Cluster 2 couldn't perform the setAffinity`
  - 192 = 0xC0 = CPU 6·7(BIG). `sched_setaffinity`는 스레드의 cpuset에 지정 코어가 하나도 없으면 EINVAL
  - 순정 vendor `init.exynos9825.rc` 669~673줄: top-app 0-7, foreground 0-2,4-7, background·system-background·restricted 0-2. GOS가 0-2 cpuset에 있으면 BIG 고정 실패
  - cluster 1(CPU 4·5) 실패 로그는 없음 → IPM이 어느 스레드에 클러스터 고정을 쓰는지는 미확인. 게임 중 GOS 스레드 cpuset은 아직 직접 읽지 못함
  - 영향: IPM 작업 스레드 하나가 BIG 대신 LITTLE(0-2)에서 실행. 상한 제어 자체는 동작
- 오류 3 `Disabled bus min frequency control: failed to initialize`
  - HyPer 자원 `0x6000400x`/`0x6000300x` 미지원(위 HYPER-HAL 로그)과 같은 시점. sysfs 경로 `/sys/class/devfreq/17000010.devfreq_mif/scaling_devfreq_min`은 `-rw-rw-r-- radio system`이라 `u0_a88`은 쓸 수 없음
  - 영향: 게임 중 IPM이 메모리 버스(MIF) 최소 클럭을 올리지 못함. 앱 실행 때 system_server의 `MIFMinFreq 2093000`(10초) 요청은 정상 동작
- 기타: `Kernel freq changes GPU 433000000/433000000; CPU 2236000000/2730000000` 경고 8회, 11:36:44 이후 `Max log count reached; suppressing subsequent logs`로 IPM 로그 중단
- 판단: 세 오류 모두 donor GOS가 새 플랫폼 기능(HyPer 자원 조회, 버스 제어)을 찾다가 실패하고 대체 경로로 동작하는 것. 게임 중 클럭을 낮게 묶는 직접 원인은 오류가 아니라 IPM의 상한 판단(LRP 26~28 °C에서도 GPU 156~325 MHz)
- 수정 후보(전기적 특성/DVFS 정책 변경이라 사용자 결정 필요, 적용 안 함)
  - 버스 최소 클럭: GOS에 MIF 쓰기 권한 부여(DAC + SELinux) 또는 vendor HAL 변경 → 권장하지 않음
  - setaffinity: cpuset 범위 변경은 순정 vendor 값 변경 → 권장하지 않음
- 자료: `/tmp/claude-1000/s/581376147028/scratchpad/gos-apk/lib/arm64-v8a/libipm.so`, `/tmp/claude-1000/s/581376147028/scratchpad/recheck/logcat-all.txt`

## 2026-12-12 11:58 SIOP 브랜치 분리, 게시 (사용자 지시)
- 사용자 지시: 35 °C부터 시작하는 직전 설정은 기본 브랜치, 35 °C 단계 삭제와 GOS 작업은 `siop` 브랜치로 분기해 게시
- `d1xks`(GitHub 기본 브랜치): `dc2dc88` "d1xks: SIOP thresholds 35/41/46/50 °C, scenarios +3 °C (#6)"
  - `target/d1xks/dvfs/siop_model.xml` md5 `33e84d64`(사본 `oneui-9/backup/siop-shift-20261212-1150/`에서 복원)
- `siop`(새 브랜치, `dc2dc88`에서 분기): `3a43ebb` "d1xks: SIOP drop the 35 °C step, last step 53 °C (#6)"
  - 같은 파일 md5 `b8d75c9a`
- push: `git push mine d1xks` `49b7ffc..dc2dc88`, `git push mine siop` 새 브랜치. `git ls-remote`로 두 브랜치 커밋 확인
- 작성자는 이전 커밋과 같은 `kevin110419`(`git -c`로 지정, 저장소 설정 변경 없음)
- 미커밋 유지: 저장소 `README.md`, `target/d1xks/patches/product_abilist/customize.sh`(sysfs_thermal 규칙 등). 작업 트리는 `siop` 브랜치에 있음
- GOS 쪽 소스 수정은 아직 없음(커밋할 내용 없음)
- 검증 때 생긴 `sdhms/__pycache__/`(11:51 생성) 삭제

## 2026-12-12 11:58 SIOP 시험 모듈 v2 (사용자 지시)
- `prepare-policies.py`로 `siop` 브랜치 정책(md5 `b8d75c9a`)을 암호화, 복호화 결과가 원본과 바이트 일치
- 모듈 `d1xks_siop_test` v2(versionCode 2, id는 v1과 같아 설치하면 v1을 대체). 구성은 v1과 같음(`module.prop`, `customize.sh`의 `set_perm_recursive ... u:object_r:system_file:s0`, `system/etc/s10-sdhms/siop_model`, META-INF)
  - 암호화본 `siop_model` md5 `cce48f26`(IV가 무작위라 v1의 `ed8fdf69`와 다름), zip md5 `d9d2adda`
- `adb.exe push`로 `/sdcard/Download/d1xks_siop_test_v2.zip` 복사, 기기 쪽 md5 일치. 기존 `d1xks_siop_test.zip`(v1)은 그대로 둠
- 설치와 재부팅은 사용자

## 2026-12-12 12:01 GOS 개입을 막는 방법 조사 (사용자 질문)
- 수집(읽기 전용): 사용자 허용 `su`로 `/data/data/com.samsung.android.game.gos/databases/gos-db.db`(+wal)와 `shared_prefs/shared.xml` 복사, `settings list`, `getprop`, donor `GameOptimizingService.apk` `classes.dex` 역어셈블(`dexdump -d`)
- GOS가 받은 서버 정책 (`Global` 표)
  - `deviceName = r12s`, `targetServer = 2`, `automaticUpdate = 1`. 기기 `ro.product.device=r12s`, `ro.product.model=SM-S721N` → GOS는 S24 FE용 서버 정책을 받음
  - `ipmPolicy = {"ipm_target_lrp_high":"420","ipm_target_pst_high":"530","state":"forcibly_enabled"}`, `ipmMode = 2`, `siopMode = 1`
  - `GlobalFeatureFlag` `ipm`: `state forcibly_enabled`, `forcedFlag 1`, `enabledFlagByServer 1`, `enabledFlagByUser 0` → 사용자 설정과 관계없이 서버가 IPM을 강제로 켬
  - NIKKE `Package`: `appliedCpuLevel 2`, `appliedGpuLevel 0`, `customSiopMode 1`, `allowMoreHeatValue 30`
- `allow_more_heat_value` (Settings.Secure)
  - `com.samsung.android.game.gos.ipm.Labs.getExtraAllowedTemperature()`가 `Settings.Secure.getFloat("allow_more_heat_value", 0) / 10.0`을 돌려줌. `Ipm.startNative()`가 게임 시작 때 이 값을 추가 허용 온도로 넘기고, 값이 있으면 Labs용 주파수 설정(`mLabsAllowedFrequencySettings`)을 사용
  - 기기 값 `allow_more_heat_value=30`(+3.0 °C), 기록 `allow_more_heat_history=2026/12/11-15:12:00-0.0,2026/12/11-15:12:24-30.0` → 사용자가 Game Booster에서 이미 설정. 이번 게임 측정은 이 설정이 켜진 상태
  - 네이티브(`libipm.so`)가 이 값을 어디까지 받는지(상한)는 미확인
- IPM 정책 JSON 키(`com.samsung.android.game.gos.ipm.Policy.parse`): `siop_modes`, `default`, `ipm_target_hardlimit`, `ipm_target_pst_high`, `ipm_target_lrp_high`, `ipm_bottom_freqs`, `ipm_cpu_min_freqs`, `ipm_gpu_min_freqs`, `ipm_cpu_max_freqs`·`ipm_gpu_max_freqs`(allow more heat 상태에서는 읽지 않음), `thread_control` 등. 기본값은 모두 null(네이티브 기본값 사용)
- 방법별 판단
  - IPM만 끄기: 사용자 설정으로는 불가(서버 강제). root로 DB를 고치면 가능하지만 서버 동기화(`automaticUpdate 1`) 때 덮어쓰일 수 있음
  - GOS 비활성화·삭제: 시험은 `pm disable-user --user 0 com.samsung.android.game.gos`(되돌리기 `pm enable`). 롬에서는 OneROM debloat 목록(`SYSTEM_DEBLOAT`, 예 `platform/exynos9825/debloat.sh`)에 `system/priv-app/GameOptimizingService` 추가. 영향(Game Booster 기능, SGM이 SDHMS에 보내는 게임별 cpu/gpu 단계)은 실기기 확인 필요
  - 트리거 높이기: `allow_more_heat_value` 증가(현재 30), 또는 DB의 `ipm_target_lrp_high`/`ipm_target_pst_high` 수정(서버 동기화로 덮어쓰일 수 있음). 단, IPM은 LRP 26~28 °C에서도 GPU 156~325 MHz 상한을 걸었으므로 온도 목표만 올려서는 저온 상한이 없어지지 않을 수 있음
- 변경 없음(기기 설정, 앱 상태, 소스 모두)
- 자료: `/tmp/claude-1000/s/581376147028/scratchpad/gos-data/`, `/tmp/claude-1000/s/581376147028/scratchpad/gos-apk/classes.dump`

## 2026-12-12 12:32 GOS 비활성화 상태 게임 측정 (사용자 지시)
- 조건
  - 사용자가 12:19:48 PC에서 `pm disable-user --user 0 com.samsung.android.game.gos` 실행(logcat `PackageManager: setEnabledSetting ... newState = 3`, GOS 프로세스 종료)
  - 재부팅 안 함 → SIOP 정책은 시험 모듈 v1(`ed8fdf69`, 35/41/46/50 °C). v2는 설치 전
  - NIKKE 12:20:09 시작, 배터리 방전(-0.1~-0.9 A)
- 수집(읽기 전용, 12:22:00~12:31:02)
  - 사용자 허용 `su`로 2초 간격 240개 샘플: 클러스터 현재·`scaling_max_freq`, `/sys/power/cpufreq_max_limit`, 켜진 코어, GPU 클럭·`gpu_busy`, thermal_zone 0~4, cooling_device 0~4, 배터리 전류·온도, `/proc/stat`
  - `dumpsys SurfaceFlinger --latency`(NIKKE SurfaceView 층) 1초 간격 → 프레임 21,319개로 FPS 계산
  - logcat, HyPer 덤프(시작·끝)
- 결과
  - HyPer 상한 요청 0건(GOS 없음, SDHMS 상한 없음). HyPer 덤프 차이도 SDHMS `APP_START` 해제 값(2,730/754) 7초 증가뿐. `cpufreq_max_limit` 계속 2,730,000
  - LRP 33.2 → 40.4 °C(최고 12:30:09), AP 서미스터 최고 54.0 °C → v1 기준 41 °C에 닿지 않아 SIOP 제한 없음
  - 커널: BIG 냉각 장치(thermal-cpufreq-2) 단계 1~5가 활성 샘플의 64%. BIG `scaling_max_freq` 2,730 77회, 2,600 66회, 2,530 74회, 2,470 8회, 2,340 3회. MID, LITTLE, GPU 냉각 장치는 계속 0. 코어 꺼짐 없음
  - 온도: BIG 평균 63.2, 최고 76 °C / MID 최고 71 °C / G3D 최고 63 °C
  - FPS(게임 중 510초): 평균 41.2, 앞 절반 44.3, 뒤 절반 38.1. 10초 구간 최고 59.9
  - BIG 냉각 단계별: 0단계 FPS 47.1(BIG 평균 1,750 MHz) / 1단계 42.7(2,195) / 2단계 36.4(2,459) / 3단계 이상 34.8(2,456). BIG 실제 클럭은 단계가 높을 때 오히려 높음 → FPS 차이는 장면 부하 차이가 주원인이고 커널 제한 폭(최대 2,730 → 평균 약 2,520 MHz)은 작음
  - GPU: Interactive governor, 상한 754 MHz 그대로. 평균 283 MHz, `gpu_busy` 평균 59%. BIG 사용률 75~88%로 CPU 쪽 부하가 큼
- GOS 비활성화의 부작용
  - SGM이 NIKKE를 게임으로 인식하지 않음: `SGM:SemGameManager: isGamePackage(), pkgName=com.proximabeta.nikke, ret=false`, `SGM:GosClientManager: bindService: result=false` → SDHMS 게임 시나리오(GameThermal)와 SGM의 SDHMS 동기화 없음
  - Game Booster(`GameTools`): `InitializationUseCase: va.q: bind with GOS is failed.` → 게임 부스터 기능 사용 불가
  - 앱 충돌(FATAL EXCEPTION, ANR) 없음
- 한계: GOS 켠 상태의 FPS 기록이 없어 FPS 향상 여부는 비교 불가
- 자료: `/tmp/claude-1000/s/581376147028/scratchpad/nogos/`(samples.txt, fps.txt, logcat.txt, logcat-before.txt, hyper-*-dec.txt), 분석 스크립트 `/tmp/claude-1000/s/581376147028/scratchpad/analyze_nogos.py`

## 2026-12-12 12:51 GOS 비활성화 유지 (사용자 결정)
- 사용자: GOS를 껐을 때 체감 성능이 더 좋아 비활성화 유지. 기기 상태 `enabled=3`(사용자 비활성화), 재부팅 뒤에도 유지
- 롬에서 GOS를 뺄지(debloat)는 아직 결정 없음

## 2026-12-12 13:02 SIOP v2 + GOS 비활성화 게임 측정 (사용자 지시)
- 조건: 사용자가 v2 모듈 설치 후 재부팅(SDHMS `onCreate` 12:36:19). `siop_model` md5 `cce48f26`(v2), 모듈 `version=v2`. GOS `enabled=3`, 프로세스 없음. NIKKE 12:50:17 시작, 배터리 방전(평균 -224 mA)
- 수집: 12:51:20~13:00:24, 방법은 12:32 절과 같음
- 부팅 직후: 12:36:24 LRP 40.2 °C(AP 57.5 °C)에서도 SDHMS 상한 없음(v1에서는 같은 상황인 01:29:33 LRP 41.5 °C에서 1,820 MHz 제한) → v2의 AP 구성요소 46 °C 시작이 반영됨
- 게임 중 SDHMS 제한 (HYPER-HAL `[4089 / 3]` CPU, `[4089 / 5]` GPU)
  - 12:56:35 LRP 41.0 °C에서 시작. CPU 상한 2,600 → 2,530 → 2,470 → 2,340 → 2,236 → 2,080 → 1,976 → 1,820 → 1,664 → 1,560 MHz(12:58:05), 10초에 한 단계. GPU 650 → 572 → 433 MHz
  - 12:58:15 LRP 39.8 °C에서 해제 시작, CPU 1,664 → … → 2,530 MHz(12:59:25)로 10초에 한 단계씩 복귀, GPU 12:58:35 해제
  - 12:59:35 LRP 41.0 °C에서 다시 하향 시작, 12:59:37 해제(앱 전환), 12:59:39~12:59:55 짧게 다시 걸린 뒤 해제
  - LRP 최고 41.3 °C(12:56:45~12:57:05 구간 41.1~41.3), AP 서미스터 최고 54.5 °C
  - 값 대응: GPU 433 = GameThermal GPU id 0의 41 °C 값, CPU 1,560 = GameThermal CPU id 1의 41 °C 값(41 °C에서 1,560인 것은 id 1뿐). 이 시나리오의 temp는 `400:410:430`(+3 °C 적용본, v2에서 바꾸지 않은 항목) → 41 °C 시작, 40 °C 아래에서 해제
  - GOS가 꺼져 SGM `isGamePackage(nikke)`는 false지만, SGM `handleResume(). ... category: game`, SSRM `GameAppUtils.isGame` 호출 뒤 SDHMS 게임 시나리오는 적용됨. 단계(CPU id 1)를 어디서 받는지는 미확인(GOS 켠 상태에서는 SGM `cpu_level 2`)
- 커널: BIG 냉각 단계 1~4가 샘플의 65%, BIG `scaling_max_freq` 2,730 71회, 2,600 72회, 2,530 69회, 2,470 8회, 2,340 1회. MID, LITTLE, GPU 냉각 장치 0, 코어 꺼짐 없음. BIG 평균 63.1, 최고 75 °C / MID 최고 69 °C / G3D 최고 61 °C
- GPU: 평균 158 MHz, `gpu_busy` 평균 43%
- FPS: 수집 실패. 원인은 FPS 스크립트의 층 이름 패턴 `f[0-9a-f]*`가 이번 층 이름의 16진수 앞부분을 잘라 없는 층을 조회한 것(319회 모두 `n=1`). 12:32 절 측정은 층 이름이 `f`로 시작해 우연히 동작. 패턴을 `(^|[ {])[0-9a-f]+ SurfaceView...`로 고침
- 판단
  - 일반 부하에서는 v2(46 °C 시작)가 의도대로 동작. 부팅 직후 제한이 없어짐
  - 게임 중에는 AP 구성요소보다 게임 시나리오(41 °C 시작, 40 °C 아래 해제)가 먼저 걸림. 게임에서 제한을 더 늦추려면 GameThermal 그룹 temp(`400:410:430`) 조정이 필요(사용자 결정 사항)
  - 제한은 10초에 한 단계씩 내려가고 올라오므로, 41 °C 부근을 오가면 1~2분 단위로 클럭이 출렁임
- 자료: `/tmp/claude-1000/s/581376147028/scratchpad/v2game/`(samples.txt, logcat*.txt, hyper-*-dec.txt)

## 2026-12-12 13:15 SIOP 모든 LRP 시나리오 46 °C 시작, 시험 모듈 v3에 GOS 제거 선택 추가 (사용자 결정)
- 사용자 결정: SIOP 제한 시작 온도를 모든 시나리오에서 46 °C로. 방식은 "해제(-1) 온도 유지, 첫 제한 단계를 46 °C로, 이후 단계는 같은 폭 이동". KernelSU 모듈에 GOS 제거를 볼륨키 선택으로 추가, 5초 입력 없으면 유지
- 제한 시작 온도 = 각 항목에서 값이 -1(제한 없음)이 아닌 첫 단계의 온도
- 대상: tempType이 LRP, LRP*BAT인 CPUFreqMax/GPUFreqMax 항목. 제외: AppStart, Badge, WakeUp(tempType AP, AP 서미스터 60 °C 시작), LowTemp(BAT 저온 보호), 온도 조건 없는 고정값 항목, 밝기·충전·Wi-Fi·모뎀 등 CPU/GPU 외 제한
- 변경(`target/d1xks/dvfs/siop_model.xml`, `siop` 브랜치 작업 트리, 25줄)
  | 줄 | 항목 | 이전 temp | 새 temp | value(그대로) |
  |---|---|---|---|---|
  | 209~218 | GameThermalCpuControl id -6~3 | 400:410:430 | 400:460:480 | -1:…:… |
  | 225~229 | GameThermalGpuControl id -2~2 | 400:410:430 | 400:460:480 | -1:…:… |
  | 130, 134 | MultiWindow, Dex CPU | 410:440:460:530 | 410:460:480:550 | -1:1378000:1378000:1040000 |
  | 143, 144 | CameraRecording CPU/GPU | 410:530 | 410:460 | -1:1560000 / -1:433000 |
  | 153 | CameraLiveFocusPreview GPU | 410:530 | 410:460 | -1:572000 |
  | 196 | EarlySIP CPU | 400:420 | 400:460 | -1:1560000 |
  | 200 | SIP CPU (LRP.BAT) | 400.0:420.0:440.360:450.380 | 400.0:460.0:480.360:490.380 | -1:1560000:1456000:1378000 |
  | 174, 179, 204 | PowerSharing, SpayClockLimit, SmartSwitch CPU | 410:530 | 460:580 | 1560000/2080000/2236000:1378000 |
  - 그대로: AP 구성요소(410:460:500:530), Heavyuser GPU(430:460) → 이미 46 °C 시작
  - 카메라 녹화·LiveFocus는 이전(v2) 53 °C 시작에서 46 °C 시작으로 앞당겨짐
  - 게임 시나리오는 46 °C에서 시작해 LRP 40 °C 아래에서 해제
- 검증: XML 파싱 정상. 다시 계산한 결과 LRP·LRP*BAT CPU/GPU 항목 28개 모두 46 °C 시작. md5 `b8d75c9a` → `6db3cd57`, 크기 10,454 B 그대로. 수정 전 사본 `oneui-9/backup/siop-start46-20261212-1313/`. `prepare-policies.py` 암호화·복호화 바이트 일치
- 시험 모듈 v3 (`d1xks_siop_test`, versionCode 3)
  - 정책: 위 46 °C 정책 암호화본(md5 `d5196986`)
  - GOS 제거: `customize.sh`에서 `timeout 5 /system/bin/getevent -lq | grep -m 1 -E 'KEY_VOLUME(UP|DOWN) +DOWN'`로 키를 읽고, 볼륨 위면 `REMOVE="/system/priv-app/GameOptimizingService"`, 설명 끝에 `[GOS removed]` 추가
  - 근거(기기 `ksud` 3.4.2 내장 설치 스크립트): `install_module`이 `customize.sh` 실행 뒤 `for TARGET in $REMOVE; do mark_remove $MODPATH$TARGET`, `mark_remove`는 `mknod $1 c 0 0`(overlayfs 화이트아웃). meta-overlayfs `metainstall.sh`는 `install_module` 뒤 `cp -af`로 ext4 이미지(`modules.img`)에 복사하고 `mark_replace`만 재정의 → 화이트아웃 유지
  - 시험: `bash -n` 통과. 가짜 getevent로 볼륨 위/아래/입력 없음 세 경우 분기와 `REMOVE`, 설명 표시 확인. 실제 키 입력과 GOS 숨김은 기기 설치 후 확인 필요
  - zip md5 `26a4fa53`, `adb.exe push`로 `/sdcard/Download/d1xks_siop_test_v3.zip` 복사(13:15), 기기 쪽 md5 일치
  - 원본 폴더: `/tmp/claude-1000/s/581376147028/scratchpad/siop-module-v3/`(scratchpad라 지워질 수 있음)
- 롬 빌드, 커밋 안 함

## 2026-12-12 13:17 siop 브랜치 폐쇄, 모듈 별도 배포로 전환 (사용자 지시)
- 사용자 지시: `siop` 브랜치 폐쇄, KernelSU 모듈을 별도로 배포
- 보관(브랜치 삭제 전): `oneui-9/backup/siop-module-v3-20261212-1317/`에 46 °C 평문 정책(`siop_model.xml` md5 `6db3cd57`), v3 모듈 원본, v3 zip
- git: 작업 트리의 `siop_model.xml` 변경을 되돌린 뒤(`git checkout --`) `git switch d1xks`, `git branch -D siop`(was `3a43ebb`), `git push mine --delete siop`. `git ls-remote`로 원격 `siop` 없음 확인. 작업 트리 `siop_model.xml`은 `d1xks`의 35/41/46/50 °C 판(`33e84d64`)
- 삭제된 커밋 `3a43ebb`(35 °C 단계 삭제, v2 정책)는 필요하면 로컬 reflog나 SHA로 복구 가능

## 2026-12-12 13:21 모듈 siop_hotter_46C 작성 (사용자 결정)
- 사용자 결정: 배포는 d1xks-oneui9 저장소 Release 첨부, 롬 정책은 35/41/46/50 °C(`dc2dc88`) 유지, 모듈 id `siop_hotter_46C`, 볼륨키 대기 10초
- 위치: `target/d1xks/modules/siop_hotter_46C/` (미커밋)
  - `siop_model.xml`: 46 °C 평문 정책(md5 `6db3cd57`, 13:15 절 내용)
  - `module/module.prop`: `id=siop_hotter_46C`, `name=SIOP hotter 46C (d1xks)`, `version=v1.0.0`, `versionCode=1`, `author=kevin110419`
  - `module/customize.sh`: 대상 확인 → 권한·레이블 지정 → 볼륨키로 GOS 제거 선택(10초, 입력 없으면 유지)
    - 대상 확인: `getprop ro.boot.em.model`이 `SM-N971N`이 아니거나 `/system/etc/s10-sdhms/siop_model`이 없으면 `abort`. 롬 설치 스크립트(`scripts/internal/build_flashable_zip.sh`)도 `ro.boot.em.model`로 모델 확인
  - `module/META-INF/com/google/android/`: v3와 같은 `update-binary`, `updater-script`
  - `build.py`: `prepare-policies.py`의 `strip_complex_dex`, `transform`을 불러 암호화, 키는 `target/d1xks/sff.sh`의 SIOP 모델 이름(`siop_davinci1x_exynos9820`), 결과 `out/modules/siop_hotter_46C-<version>.zip`. `sys.dont_write_bytecode`로 `__pycache__` 생성 막음
- 빌드: `out/modules/siop_hotter_46C-v1.0.0.zip` md5 `22706995`. zip 안 정책 복호화 결과가 평문 xml과 바이트 일치
- 시험(가짜 getprop·getevent): 다른 모델 → abort, 정책 파일 없음 → abort, 볼륨 위 → `REMOVE`와 `[GOS removed]`, 볼륨 아래 → 유지, 입력 없음 → 10초 뒤 유지. 키를 떼는 이벤트가 오면 바로 진행
- 미확인: 실기기의 `ro.boot.em.model` 값(기기 연결 끊김, adb `no devices`). 값이 다르면 설치가 거부되므로 배포 전에 확인 필요
- 커밋, push, Release 생성 안 함

## 남은 일 (2026-12-12 13:21 기준)
1. 사용자 실기기 확인: 보안 폴더 생성(초기화로 삭제됨), 계정 재로그인
2. data 유지 설치 시 서명 기록 문제 재발 방지: 빌드마다 fingerprint를 바꾸는 방식 검토 여부 사용자 결정
3. TWRP `twrp sideload`(OpenRecoveryScript) 현상: 14차에서 화면 직접 시작 방식으로 정상 설치 확인(09:13 절). README 설치 절차 반영 여부 결정
4. top-app `schedtune.boost` 0 원인 확인
5. (해결) 4K 60fps REQUEST ERROR 0회(09:21 절)
6. SensorService ENOSYS 등록 중단의 대상 API와 앱 영향 확인
7. (해결) 카메라 Issue #3, v1.0.2 커밋·push, 이슈 닫음(09:38 절)
8. 카메라 Issue #4: 진입 실패 해결(15차). 저장 중 표시 고정·녹화 중단 불가는 알려진 문제로 유지(11:21 절). README #4 문구 갱신 완료(11:26 절). 이슈 댓글 여부 결정
9. snap-service 크래시 Issue #5: libImageTagger 순정 파일 유지 여부 결정, 갤러리 인식 기능 영향 확인
10. README 갱신 여부 결정: 상태 줄, 준비물 zip 이름·SHA-256(v1.0.2 = 14차 zip), 1장의 보안 폴더 문구, 기능 상태 절의 #3 항목(해결됨). 저장소 README.md는 미커밋 수정 상태
11. faceservice 크래시(libImageCropper ICE 모델) 원인 확인, 이슈 등록 여부 결정
12. (해결) 카메라 촬영음 패치: 15차 실기기 확인(11:10 절), v1.1.0 커밋·push(11:14 절)
13. (해결) SM-S721N 기기 정보(11:35, 11:53, 12:44 절): 17차 설치(13:23 절), 사용자 실기기 확인, `v1.2.1` 커밋, 태그, push(15:25 절). system_ext(15:32 절), vendor_dlkm(15:56 절) 식별값 누락 수정은 소스만 반영, 다음 빌드에 포함
14. kmxservice `IFabricCryptoService` null 크래시, 설정 앱 자녀 보호(Supervision) 메뉴 크래시(`com.samsung.android.app.parentalcare` 없음) 원인 확인 여부 결정(15:32 절)
15. KernelSU-Next 관리자에서 Shell root 허용 해제(사용자, 15:56 절, 23:32에 다시 허용)
16. SIOP 임계 온도 상향(Issue #6): 소스 반영(2026-12-11 23:59 절). 시험 모듈로 기기 적용됨(2026-12-12 01:29 절, siop_model md5 ed8fdf69). 같은 부하로 재측정. 41 °C 이상이 이어지는 부하에서 1,820 MHz 단계와 35 °C 해제 재확인 필요(2026-12-12 11:44 절: 이번 부하는 LRP 최고 40.3 °C로 제한 없음). 첫 단계 온도 조정은 결정·소스 반영(2026-12-12 11:53 절: 35 °C 단계 삭제, 410:460:500:530). `siop` 브랜치 `3a43ebb`, 시험 모듈 v2 폰 복사(2026-12-12 11:58 절). v2 설치 확인(2026-12-12 13:02 절: 부팅 직후 LRP 40.2 °C 제한 없음). 46 °C 시작·41 °C 해제는 게임 외 고부하에서 확인 필요(게임 중에는 GameThermal 41 °C가 먼저 걸림). GameThermal 포함 모든 LRP CPU/GPU 46 °C 시작으로 결정·반영(2026-12-12 13:15 절, 미커밋). 46 °C 정책은 롬이 아니라 모듈 `siop_hotter_46C`로 배포(2026-12-12 13:21 절). 롬은 35/41/46/50 °C 유지. 실기기 `ro.boot.em.model` 확인, 모듈 설치 시험, 커밋·push·Release 생성은 사용자 허락 대기. 기본 브랜치(`d1xks`)에 둘지 결정
17. 온도 앱용 `sysfs_thermal` 읽기 규칙: 소스 반영(2026-12-11 23:52 절). 다음 빌드 후 실기기에서 온도 앱 확인. 빌드 전 secilc 전체 컴파일 검사 여부 결정
18. G3D ECT 차이(기기 BL HWH5, 트립 75 °C·k_pu 120)와 문서 기준 BL(HXJ2) 정리 여부 결정(23:42 절)
19. (해결) KernelSU-Next 모듈 미적용(Issue #7): 커널 `c8986484`(로컬), OneROM `da4fa78` push, 이슈 닫음(2026-12-12 01:32 절). 롬 zip 반영은 다음 빌드(사용자: 다른 작업 이후로 보류). README 갱신 안 함(사용자 결정)
20. GOS IPM 오류: 조사 완료(2026-12-12 11:53 절). 세 오류 모두 대체 경로로 동작, 수정 안 함. 게임 중 GOS 스레드 cpuset 직접 확인(사용자가 게임 실행 중 읽기)은 선택. GOS 개입 차단 방법 조사(2026-12-12 12:01 절): 비활성화 시험 1회(2026-12-12 12:32 절: 상한 요청 0건, FPS 평균 41.2, Game Booster·SGM 게임 인식 상실). GOS 켠 상태 FPS 비교 측정 여부, 롬 debloat 여부 결정(시험 모듈 v3에 볼륨키 선택 GOS 제거 추가, 2026-12-12 13:15 절). 기기에서 GOS는 현재 비활성화 상태(되돌리기 `pm enable com.samsung.android.game.gos`)

## 2026-12-12 13:59 18차 빌드 결과 (system_ext 기기 정보, sysfs_thermal 읽기 규칙, SIOP 35/41/46/50 °C)
- 18차: 13:42:51~13:59:19(16분 28초), 릴리스. `source buildenv.sh d1xks; DEBUG=false bash scripts/make_rom.sh -f`. 콘솔 `oneui-9/make_rom-d1xks-18.console`
- 결과: `out/OneROM_Delta_9.0.1.1_20261212_d1xks-sign.zip` 5,152,070,009 B, SHA-256 `4d801e8a7725e41974c53c7f00aba804c2ad8144c6ac138bad2904d2bf825142`
- 반영 확인(14:00)
  - `system/system/system_ext/etc/build.prop`: model `SM-S721N`, name `r12sksx`, device `essi`, fingerprint `samsung/r12sksx/essi:17/CP2A.260605.016/S721NKSUFEZJB:user/release-keys`, incremental `S721NKSUFEZJB`
  - `vendor/vendor_dlkm/etc/build.prop`: model `SM-S721N`, device `r12s`
  - `plat_sepolicy.cil`: `allow untrusted_app_all sysfs_thermal` 규칙 3줄
  - `etc/s10-sdhms/siop_model`: 복호화 결과 md5 `33e84d64`, `target/d1xks/dvfs/siop_model.xml`(커밋 `dc2dc88`)과 일치
  - vendor prop 치환 51곳, 남은 원래 이름 0곳(17차와 같음)
  - zip의 `boot.img`: `target/d1xks/kernel/boot.img`(v1.2.2 커널, KernelSU-Next 33314, 2026-12-12 01:06:37 빌드)와 앞부분 53,383,168 B 일치, 끝에 `SEANDROIDENFORCE` 16 B 추가
  - `target/d1xks/modules/siop_hotter_46C/`는 work_dir과 zip에 없음(롬 미포함)
- 미커밋 상태로 빌드: `target/d1xks/patches/product_abilist/customize.sh`, `target/d1xks/modules/`, 저장소 `README.md`
