# d1xks One UI 9 커스텀롬 이식 프로젝트 개요

> 작성일 2026-12-09. One UI 8(ExtremeROM `sixteen`) 작업의 후속 (One UI 8 개요 문서는 2026-12-09 삭제). 기기 공통 순정 자료는 `~/d1xks/docs/d1xks-stock.md`
> 저장소 내용은 이 날짜에 직접 확인한 값이고, XDA 스레드는 사이트가 자동 접근을 막아 검색 결과 요약만 반영함(본문 미확인 표시).

## 1. 프로젝트 개요

### 목표
- Galaxy Note10 5G 한국판(SM-N971N, 코드명 `d1xks`)에 **One UI 9.0 (Android 17)** 이식
- 이후 같은 구조에서 One UI 9.5 (Android 17 QPR2)로 확장 검토

### 방식
- One UI 프레임워크는 비공개 소스이므로 바이너리 포팅만 가능 (이전과 같음)
- 구성 원리
  - system 쪽(`system`, `product`): S24 FE의 One UI 9 펌웨어에서 가져옴
  - 하드웨어 쪽(`vendor`, `odm`, `boot`, `dtb`, `dtbo`): Note10 5G 순정 펌웨어와 커스텀 커널(OneKernel 9.0, Linux 4.14.356, KernelSU-Next 포함) 사용
  - 두 영역 사이의 불일치는 패치 스크립트로 해결
- 기반 빌드 시스템: **OneROM** (`DaDevMikey/OneROM`, `seventeen` 브랜치)
  - ExtremeROM 포크(UN1CA 파생). 저장소 구조와 모듈 방식이 ExtremeROM과 같음
  - 확인한 범위에서 Exynos 9820/9825용 One UI 9 소스가 공개된 유일한 트리
- 보조 참고: EternityROM(`Ocin4ever/EternityROM` `fifteen`)의 `target/d1xks`와 `platform/exynos9825` (One UI 7 기준)

### 관련 기기

| 기기 | 모델 / 코드명 | SoC | 역할 |
|---|---|---|---|
| Galaxy Note10 5G (한국) | SM-N971N / `d1xks` | Exynos 9825 | 대상 기기. vendor, BL, CP 원본 |
| Galaxy S24 FE | SM-S721B / `r12s` | Exynos 2400e | One UI 9.0 system donor (OneROM `seventeen`) |
| Galaxy S26 Ultra | SM-S948B / `m3q` | Snapdragon | One UI 9.5 베타 donor (OneROM `seventeenqpr2`). 후속 단계 참고용 |
| Galaxy S10 / S10+ | `beyond1lte` / `beyond2lte` | Exynos 9820 | OneROM 공식 지원 기기. `target/` 복사 원본 |
| Galaxy S10 5G | SM-G977B/N / `beyondx` | Exynos 9820 | 5G 모뎀 구성 참고. OneROM은 미지원 |
| Galaxy Note10+ | `d2s`, `d2x` | Exynos 9825 | 같은 플랫폼 참고. XDA에 d2s용 One UI 9 알파 스레드 있음(본문 미확인) |
| Galaxy Note20 계열 | `c1s`, `c2s` | Exynos 990 | S펜 설정 참고 (ExtremeROM, ArtisanROM) |

### 기반 저장소 상태 (2026-12-09 확인)

| 저장소 | 상태 | One UI 9 여부 |
|---|---|---|
| `DaDevMikey/OneROM` | 활동 중. `seventeen` 최근 커밋 2026-12-02, `seventeenqpr2` 2026-12-03. GPL-3.0 | `seventeen` = One UI 9.0 (S24 FE donor), `seventeenqpr2` = One UI 9.5 베타 (S26 Ultra donor) |
| `skizilisik/OneROM` | OneROM `seventeen` 포크, 커밋 1개 추가(2026-12-04, `beyond1lte` USB 패치) | 같음 |
| `ExtremeXT/ExtremeROM` | EOL. `sixteen` 미완성 | 없음 |
| `Ocin4ever/EternityROM` | `fifteen`(One UI 7) 중심. `seventeen` 없음 | 없음 |
| `salvogiangri/UN1CA` | `sixteen`(One UI 8.0, S22 donor) 최근 2026-10-16. `main`은 빈 브랜치 | 없음 |
| `ArtisanROM/ArtisanROM` | Exynos 990 전용. `sixteen`, `sixteen-qpr2` | 없음 |

- OneROM 지원 대상: `target/beyond1lte`, `target/beyond2lte`만 있음. `platform/exynos9820`만 있고 9825 전용 플랫폼 없음
- OneROM 라이선스 GPL-3.0. 파생물도 GPL-3.0으로 소스 공개 및 원저작자(OneROM, ExtremeROM, UN1CA, EternityROM) 표기 유지 필요

## 2. 개발 환경

| 항목 | 내용 |
|---|---|
| 빌드 호스트 | WSL2 Ubuntu 26.04 (12코어, 15 GiB RAM, ext4 루트 약 950 GB 여유) |
| 저장소 위치 | 리눅스 쪽 파일시스템에 직접 클론 (Windows에서 클론하면 심볼릭 링크가 깨짐) |
| 디스크 | OneROM 전체 클론은 prebuilt blob 때문에 수 GB 이상. 펌웨어 원본, 추출물, 작업 폴더까지 넉넉히 확보 |
| 펌웨어 플래시 | Windows의 Odin, 또는 Heimdall |
| 리커버리 | d1x용 TWRP. **F2FS 포맷 지원 필수** (One UI 9는 `/data` F2FS 요구) |
| 기기 디버깅 | `adb`, `logcat`, `dmesg`, `/sys/fs/pstore` |
| 기기 사전 조건 | 부트로더 언락(Knox e-fuse 영구 기록), EFS 백업, system 파티션 확장(7 GB 이상) |

- 알려진 호스트 함정
  - 전역 git 사용자 정보가 없으면 `android-tools` CMake 단계의 `git am`이 실패함 (`GIT_AUTHOR_*`, `GIT_COMMITTER_*` 환경변수로 회피)
  - `extract_fw.sh`는 `sudo mount`/`fuse.erofs`를 쓰므로 사용자가 직접 실행해야 함

## 3. 의존성

### 빌드 도구 (저장소 서브모듈, `external/`)
OneROM `seventeen`의 `.gitmodules` 기준. ExtremeROM과 같은 구성

| 서브모듈 | 원본 | 용도 |
|---|---|---|
| `android-tools` | `ExtremeXT/android-tools` | `lpmake`, `simg2img` 등 이미지 도구 |
| `apktool` | `iBotPeaches/Apktool` | APK, JAR 디컴파일과 재빌드 |
| `smali` | `google/smali` | smali 어셈블과 디스어셈블 |
| `erofs-utils` | `sekaiacg/erofs-utils` | EROFS 이미지 생성과 추출 |
| `img2sdat` | `salvogiangri/img2sdat` | 이미지를 `.new.dat` 형식으로 변환 |
| `samloader` | `ExtremeXT/samloader` | Samsung 서버에서 펌웨어 다운로드 |
| `signapk` | `salvogiangri/signapk` | APK와 zip 서명 |
| `omcdecoder` | `soulr344/OMCDecoder` | CSC(OMC) 파일 디코딩 |

- OneROM 추가 스크립트: `scripts/patch_bluetooth_apex.py`(Bluetooth APEX 패치), `scripts/internal/build_app_code_override.sh`

### 호스트 패키지
- `scripts/build_dependencies.sh`가 위 도구를 직접 빌드함
- 사용 확인된 도구: `git`, `clang`/`clang++`, `cmake`, `python3`(venv), `protoc`, `ccache`(선택)
- 필요 추정 도구: JDK(apktool, smali 빌드용), `brotli`

### 커널 (KernelSU-Next 포함)
**결정: d1xks 커널은 S10 번들 커널(OneKernel 9.0)과 같은 소스에서 KernelSU-Next를 넣어 빌드한다.**

OneROM은 `platform/exynos9820/patches/extremekrnl` 모듈을 꺼 두고(`disable` 파일), `target/<기기>/kernel/`의 미리 빌드된 `boot.img`, `dtb.img`, `dtbo.img`를 `scripts/internal/create_work_dir.sh`가 작업 폴더에 복사하는 방식을 씀. d1xks도 같은 방식을 따름

| 저장소 | 상태 | `d1xks` 지원 | KernelSU |
|---|---|---|---|
| **`aaronthetechie1/9820_kernel` `onekernel-ksun-legacy`** | **채택.** OneROM S10 번들 커널의 실제 소스, 4.14.356, 최근 2026-11-21 | `build.sh`에 `d1xks` 분기 (`SOC=exynos9825`, `BOARD=SRPSD23A002KU`) | KernelSU-Next 서브모듈, v3.4.0-legacy 고정 |
| `Creeeeger/9820_kernel` | 위 저장소의 원본, 최근 2026-06-29 | `d1xks` 분기 있음 | KernelSU-Next 있음(이전 버전) |
| `DaDevMikey/OneKernel-9820` | OneROM 저장소가 가리키는 커널, 최근 2026-11-19 | `d1xks` 분기 있음 | **없음. 사용하지 않음** |
| `ExtremeXT/M62-backport` | 보관(읽기 전용), 최근 2025-09-23 | `d1xks` 분기 있음 | One UI 9 검증 안 됨 |
| `Ocin4ever/ExtremeKernel` | EternityROM용. v1.0(2025-05)에만 `ExtremeKRNL-Nexus-d1xks.zip` | prebuilt | One UI 9 검증 안 됨. 비상용 |

#### KernelSU가 들어가는 방식
- `build.sh -k y`가 `arch/arm64/configs/ksu.config`(`CONFIG_KSU=y`, `CONFIG_KSU_ALLOWLIST_WORKAROUND=y`)를 붙임. 모든 기종 공통이고, `d1xks.config`에는 KernelSU 항목 없음
- 훅은 기종 공통 코드에 수동으로 들어 있음: `fs/exec.c`, `fs/open.c`, `fs/read_write.c`, `fs/stat.c`, `drivers/input/input.c`, `kernel/reboot.c`
- `drivers/Makefile`의 `obj-$(CONFIG_KSU) += kernelsu/`로 KernelSU-Next 서브모듈을 빌드
- S10 번들 `boot.img`(2026-11-21 01:42 빌드)는 v3.4.0-legacy 고정 커밋(`372e9e8`) 이후 빌드라 같은 KernelSU 버전

#### 빌드 절차
```bash
git clone --branch onekernel-ksun-legacy --recurse-submodules \
    https://github.com/aaronthetechie1/9820_kernel ~/d1xks/kernel/9820_kernel
cd ~/d1xks/kernel/9820_kernel
git -C KernelSU-Next fetch origin legacy
git -C KernelSU-Next checkout --detach 465490a26667   # legacy UAPI 5 마지막 커밋, ksuver 33314 (git 이력 필요: 얕은 클론 금지)
git apply ~/d1xks/oneui-9/OneROM/target/d1xks/kernel/d1xks-ksu-newfstat-hook.patch   # Issue #7: newfstat 수동 훅
EXTRA_CONFIGS=onerom.config ./build.sh -m d1xks -k y -g 754
# 결과: build/out/d1xks/{boot.img,dtb.img,dtbo.img}
```
- 툴체인: `build.sh`가 AOSP `clang-r547379`를 `toolchain/`에 자동으로 받음. sudo 불필요. 호스트 도구(cpio, bc, flex, bison, libelf, openssl 헤더)는 있음. ccache는 선택
- `-k y`를 빼면 KernelSU 없는 커널이 나오므로 반드시 지정. 결과 zip 이름에 `_KSU_`가 붙는지로 확인 가능
- GPU: d 계열 기본 최대 754 MHz. S10의 806 MHz 오버클럭(`onerom_oc.config`, "OneKernel+")은 Note10에서 검증 안 됨. 처음에는 기본값(754)과 `onerom.config`("OneKernel-9.0")로 빌드
- boot 이미지: `build.sh`가 저장소의 `build/ramdisk`와 자체 헤더(OS 16.0.0, 패치 레벨 2025-08)로 만듦. S10용 `build_onerom_s10.sh`는 S10 OneROM boot.img의 램디스크와 헤더로 다시 묶는 스크립트라 d1xks에는 쓰지 않음. 부팅에 문제가 있으면 순정 d1xks `boot.img`(`~/d1xks/stock/boot.img`) 헤더 값과 비교

#### ROM에 넣기
- `target/d1xks/kernel/`에 `boot.img`, `dtb.img`, `dtbo.img`, `SHA256SUMS`, `README.md`(소스 저장소, 커밋, KernelSU 버전, 빌드 옵션) 배치. `target/beyond1lte/kernel/`과 같은 형식
- `extremekrnl` 모듈은 9825 플랫폼에서도 꺼 둔 채로 유지
- ROM에는 KernelSU 관련 처리가 없음(OneROM과 동일). 매니저 앱은 ROM에 넣지 않고 설치 후 사용자가 설치. 사전 설치는 필요해지면 별도 모듈로 검토

#### 확인할 것
- `strings boot.img | grep 'Linux version'`에 `4.14.356`, `OneKernel-9.0` 표기
- `strings boot.img | grep KernelSU`로 KernelSU 포함 확인
- 기기에서 KernelSU-Next 매니저(v3.4.2)가 커널을 인식하는지(버전 33314, UAPI 5), `su` 권한 부여 동작
- GPL: 커널 소스 저장소와 커밋을 `README.md`에 남겨 배포 시 소스 제공 조건 충족

### 펌웨어
- donor: `SM-S721B/EUX/S721BXXSFEZJ1` (`unica/configs/r12s_native.sh`의 `SOURCE_FIRMWARE`, `SOURCE_API_LEVEL=37`, `SOURCE_HAS_SYSTEM_EXT=false`)
  - samloader는 Samsung 서버의 최신 펌웨어만 받으므로 빌드 시점에 더 새 펌웨어가 나왔다면 config 값 갱신 필요
- 대상: `SM-N971N/KOO` (새로 만들 `target/d1xks/config.sh`의 `TARGET_FIRMWARE`, IMEI는 `D1XKS_IMEI` 환경변수)
- 추가 blob 원본: OneROM `prebuilts/samsung/` 아래 `a26xxx`, `a73xqxx`, `b0sxxx`, `b7rxxx`, `dm3qxxx`, `e1sxxx`, `e2sxxx`, `gts10fewifixx`, `p3sxxx`, `q7qzcx`, `r11sxxx`, `r12sxxx`, `r9sxxx`

## 4. 폴더/파일 구조

### 기반 저장소 구조 (OneROM `seventeen`)

```
OneROM/
├── build.sh                 # OneROM 진입점 (beyond1lte | beyond2lte만 허용)
├── buildenv.sh              # 빌드 대상 지정, run_cmd 정의
├── bugs.md, CHANGELOG.md    # 알려진 버그, 변경 기록
├── external/                # 빌드 도구 서브모듈
├── prebuilts/samsung/       # 다른 기기에서 가져온 blob 모음
├── scripts/
│   ├── make_rom.sh
│   ├── download_fw.sh, extract_fw.sh, build_dependencies.sh
│   ├── patch_bluetooth_apex.py
│   └── internal/            # 작업 폴더 생성, 모듈 적용, zip 생성
├── security/                # 서명 키
├── unica/
│   ├── configs/
│   │   ├── r12s_native.sh   # 실제 사용되는 donor 설정 (S24 FE, One UI 9)
│   │   ├── essi_64.sh       # S25 FE One UI 8 값 그대로 남음 (S10 대상은 사용 안 함)
│   │   └── version.sh       # OneROM Delta 9.0.1.1
│   ├── patches/             # 공통 패치 (spen, vndk, _desixtification, uwb 등)
│   └── mods/                # 추가 기능
├── platform/
│   └── exynos9820/
│       ├── debloat.sh
│       └── patches/
│           ├── extremekrnl/ # 커널 빌드
│           ├── vendor/      # vendor HAL 교체, SELinux, fstab
│           ├── stock_blobs/ # 순정 blob 추가
│           ├── camera/, audio/, hrm/, midas/, miscs/
│           ├── face_unlock/ # S10 얼굴 인식 이식 (faced, BioFaceService, S10FaceHal)
│           └── appspoof/, bixbykey/, emoji_95/, extradim/, wallpaper_tilt/
└── target/
    ├── beyond1lte/          # 복사 원본
    └── beyond2lte/
```

- donor 선택 방식: 대상 `config.sh`의 `TARGET_SINGLE_SYSTEM_IMAGE="r12s_native"`가 `unica/configs/r12s_native.sh`를 불러옴 (`scripts/internal/gen_config_file.sh`)

### 새로 만들 대상 폴더

```
target/d1xks/
├── config.sh                # beyond1lte 구조 + Note10 5G 값
├── sff.sh                   # SEC_FLOATING_FEATURE 값
├── postinstall.edify        # 설치 후 파티션 확장 명령
├── overlay/values/          # framework-res 오버레이 (밝기, 지문 센서 위치, dimens 등)
├── kernel/                  # OneKernel 9.0 + KernelSU-Next (boot.img, dtb.img, dtbo.img, SHA256SUMS, README.md)
└── patches/
    └── camera/              # camera-feature.xml 등 카메라 설정
```

- 값의 출처 우선순위: Note10 5G 순정 펌웨어 > EternityROM `target/d1xks` > 기존 One UI 8 작업의 `target/d1xks`(`beyondx` 기반, 2026-12-09 삭제)

### 수정할 기존 파일

| 파일 | 수정 내용 |
|---|---|
| `build.sh` | 허용 대상에 `d1xks` 추가 (또는 `buildenv.sh` + `run_cmd make_rom`으로 직접 빌드) |
| `platform/exynos9820/patches/hrm/customize.sh` | `d1xks`면 HRM blob 건너뜀 (Note10에는 심박 센서 없음) |
| `platform/exynos9820/patches/camera/customize.sh` | `d1xks`용 중앙 펀치홀 애니메이션 에셋 분기 |
| `platform/exynos9820/patches/stock_blobs/customize.sh` | 커버 앱 분기, 펀치홀 에셋, S펜 기능 선언 파일 |
| `platform/exynos9820/patches/face_unlock/` | S10 전용 얼굴 인식 HAL이 Note10에서 동작하는지 확인, 안 되면 `d1xks` 제외 |
| `platform/exynos9820/patches/vendor/` | 9825 fstab 차이 반영 (EternityROM `platform/exynos9825/` 참고), `/data` F2FS 항목 |
| `platform/exynos9820/patches/extremekrnl/` | 수정 안 함. OneROM처럼 꺼 둔 상태 유지. 커널은 `target/d1xks/kernel/`의 KernelSU 포함 이미지 사용 |

- 9825 차이가 커지면 EternityROM처럼 `platform/exynos9825`를 따로 두는 것도 선택지. 처음에는 `exynos9820` 안에서 `d1xks` 분기로 시작하는 쪽이 변경 범위가 작음

### `config.sh` 변경점 (`beyond1lte` 대비)

```bash
TARGET_NAME="Galaxy Note10 5G (Exynos)"
TARGET_CODENAME="d1xks"                         # 커널 build.sh -m 인자와 일치
TARGET_ASSERT_MODEL=("SM-N971N")
TARGET_PLATFORM="exynos9820"
TARGET_FIRMWARE="SM-N971N/KOO/${D1XKS_IMEI}"    # IMEI는 환경변수로만
TARGET_API_LEVEL=31                             # TODO(stock) 순정 Android 12 예상
TARGET_PRODUCT_FIRST_API_LEVEL=28               # TODO(stock) 출시 Android 9 예상
TARGET_VNDK_VERSION=31                          # TODO(stock)
TARGET_SINGLE_SYSTEM_IMAGE="r12s_native"
TARGET_HAS_QHD_DISPLAY=false                    # FHD+
TARGET_LCD_DENSITY="<순정 값>"                   # 순정 ro.sf.lcd_density
TARGET_DISPLAY_CUTOUT_TYPE="center"             # 중앙 펀치홀
TARGET_FP_SENSOR_CONFIG="<순정 값>"              # 초음파 예상, 순정 floating_feature에서 확인
TARGET_DVFS_CONFIG_NAME="<순정 값>"
TARGET_NFC_CHIP_VENDOR="<순정 값>"
TARGET_IS_ESIM_SUPPORTED=false
```

## 5. 빌드 흐름

```
. ./buildenv.sh d1xks
run_cmd make_rom
```

1. 펌웨어 다운로드 (donor S24 FE, 대상 Note10 5G)
2. 펌웨어 추출
3. 작업 폴더 생성 (`target/d1xks/kernel/`의 KernelSU 포함 커널 이미지 복사)
4. `unica/patches` 적용 (모든 기기 공통)
5. `platform/exynos9825/patches` 적용 (커널 빌드 모듈 `extremekrnl`은 꺼져 있음)
6. `target/d1xks/patches` 적용
7. `unica/mods` 적용
8. APK/JAR 재빌드와 서명
9. 설치용 zip 생성

패치 단위는 `module.prop`(설명)과 `customize.sh`(실행 내용)로 구성된 모듈 형식. 모듈 폴더 안에 `$TARGET_SINGLE_SYSTEM_IMAGE` 이름의 하위 폴더가 있으면 그쪽을 적용함

## 6. 최종 산출물 구조

- 출력 파일: `out/OneROM_<코드네임>_<버전>_<날짜>_d1xks-sign.zip` (TWRP 설치용. 비공식 디버그 빌드는 `-sign` 없음)
- zip 내부 구성

```
OneROM_Delta_9.0.x_..._d1xks-sign.zip
├── META-INF/com/
│   ├── android/metadata, metadata.pb
│   └── google/android/
│       ├── update-binary
│       └── updater-script     # 파티션 마운트 해제, 크기 검사, 기록, postinstall.edify
├── system.new.dat.br          # S24 FE One UI 9 기반 system
├── product.new.dat.br
├── vendor.new.dat.br          # Note10 순정 vendor + 9820 플랫폼 패치
├── odm.new.dat.br
├── boot.img                   # OneKernel 9.0 (4.14.356) + KernelSU-Next legacy 465490a (33314)
├── dtb.img
└── dtbo.img
```

- `updater-script`는 system 파티션이 7,000,000,000 바이트 미만이면 설치를 중단함 (메시지는 `Exynos9820_Repartition.zip` 안내). Note10 5G 순정 system 크기 확인 필요
- 9820 플랫폼은 `super` 파티션을 쓰지 않으므로(`TARGET_SUPER_PARTITION_SIZE=0`) 파티션별 개별 이미지 형식

## 7. 필요한 파일

| 파일 | 용도 | 구하는 곳 |
|---|---|---|
| Note10 5G 순정 펌웨어 (SM-N971N, KOO, 최종 One UI 4.1 예상) | vendor, odm, 순정 blob, floating_feature, framework-res, 펀치홀 에셋 원본 | samloader (빌드 시 자동) 또는 Samfw |
| S24 FE One UI 9 펌웨어 (SM-S721B, EUX, `S721BXXSFEZJ1` 이상) | system donor | 빌드 시 자동 다운로드 |
| Note10 5G용 BL, CP | 펌웨어 기반 갱신 | 순정 펌웨어, `corsicanu/9825-bootloaders_and_modems` (N971NKSU2HWH5) |
| d1x용 TWRP (F2FS 지원) | 롬 설치, `/data` F2FS 포맷 | XDA 기기 스레드 |
| 9825용 repartition zip | system 7 GB 이상 확보 | 직접 작성 필요 가능성 높음. OneROM의 `Exynos9820_Repartition.zip`은 S10 파티션 배치 기준 |
| EFS 백업 (`efs`, `sec_efs`) | IMEI, 보정값 복구 | TWRP로 직접 백업 |
| OneROM `seventeen` | 기반 빌드 시스템 | `github.com/DaDevMikey/OneROM` |
| 커널 소스 (KernelSU-Next 포함) | `target/d1xks/kernel/` 이미지 빌드 | `github.com/aaronthetechie1/9820_kernel` `onekernel-ksun-legacy` (서브모듈 포함 전체 클론) |
| KernelSU-Next 매니저 앱 | 설치 후 루트 관리 | KernelSU-Next GitHub 릴리스 v3.4.2 (커널과 UAPI 5로 일치해야 함) |
| EternityROM `fifteen` | `target/d1xks`, `platform/exynos9825` 참고 | `github.com/Ocin4ever/EternityROM` |
| OneROM `seventeenqpr2` (후속) | One UI 9.5 확장 | 같은 저장소 |

## 8. 조사해야 하는 항목

### 기기 설정값 (Note10 5G 순정 펌웨어에서 추출)
- `/system/etc/floating_feature.xml`의 `SEC_FLOATING_FEATURE_*` 값
  - 기기명, FCC ID, 정격 전력, SIOP 정책 파일명
  - DVFS 설정명, 자동 밝기 유형, NFC 칩 제조사, 지문 센서 유형
  - 펀치홀 위치와 크기(`LOCKSCREEN_CONFIG_PUNCHHOLE_VI`)
  - 카메라 ID, 카메라 라이브러리 목록
  - S펜 관련 항목 (`target/c1s/sff.sh`, `target/c2s/sff.sh` 참고)
- `framework-res.apk` 값: 밝기 단계, 지문 센서 위치(`config_AFPC_*`), 화면 관련 dimens
- `ro.sf.lcd_density`, mDNIE 지원 모드 값, 화면 주사율 설정
- S펜 기능 선언 파일명 (`com.sec.feature.spen_usp_level*.xml` 중 Note10 순정에 있는 것)

### 파티션과 부팅
- Note10 5G 순정 파티션 목록과 크기. system이 7 GB 미만이면 repartition 방법 마련
- `fstab`에서 `/data` F2FS 항목 가능 여부. OneROM 문서에 따르면 ext4면 `rescueparty_by_bootchecker` 부트루프
- `prism`, `optics` 파티션 존재 여부 (`postinstall.edify`, 설치 전 마운트 해제 목록)
- 9820 vendor 패치가 9825에서도 그대로 동작하는지 여부

### One UI 9에서 새로 생긴 문제 (OneROM `bugs.md`, `CHANGELOG.md` 기준, Note10에도 해당 가능성)
- Bluetooth A2DP: 9820 vendor에 `vendor.samsung.hardware.bluetooth.a2dp@1.0` 오프로드 HAL이 없어 Bluetooth가 죽음. OneROM은 `com.android.bt.apex` 패치와 소프트웨어 A2DP 강제로 해결
- system 이미지 크기: 약 7.5 GB. debloat 후 7,000 MiB 아래로 줄임
- `sead` 데몬 반복 크래시(RGB 센서 없음), Chromium 샌드박스 프로세스 크래시, 설정 검색 크래시 등은 OneROM 소스에 반영됨
- ARM64 전용 zygote, 32비트는 일부 멀티미디어와 SoundTrigger만 유지

### 기기별 차이 (S10 대비)
- 커버 앱 종류 (`LedBackCoverAppBeyond` 대체 대상)
- 펀치홀 애니메이션 lottie 파일 위치 (순정 SystemUI, SamsungCamera)
- 카메라 구성과 `camera-feature.xml` (OneROM은 S10+ 다중 카메라에서 아직 카메라 실행 실패)
- 얼굴 인식 HAL 호환 여부
- 5G 모뎀, IMS(VoLTE/VoNR) 동작 여부. OneROM은 5G 기기(`beyondx`)를 지원하지 않아 참고 자료가 없음
- 한국 CSC 기능 (통화 녹음 등) 유지 방법

### 외부 자료
- d1x용 TWRP의 F2FS 지원 여부와 버전
- XDA "Impulse ROM v1.0 | One UI 9 for N10+" (d2s, 2026-09-05 게시로 표시됨): donor, 소스 공개 여부, 9825 처리 방식
- XDA 종료된 Note10 One UI 8 포트 스레드 (S26 Ultra donor, SM-N971N 태그): 남은 자료 여부
- `aaronthetechie1/9820_kernel`(`onekernel-ksun-legacy`)으로 `d1xks` + KernelSU 빌드가 되는지, Note10에서 부팅하는지

## 9. 작업 순서

1. OneROM `seventeen`을 리눅스 쪽에 `--recurse-submodules`로 클론, `beyond1lte` 빌드로 환경 검증 (활동 중인 브랜치라 `sixteen`과 달리 빌드될 것으로 기대)
2. Note10 5G 순정 펌웨어 확보 및 설정값, 파티션 크기 추출
3. `target/d1xks` 생성과 `platform/exynos9820` 분기 수정
4. `d1xks` 커널을 KernelSU-Next 포함으로 빌드(`build.sh -m d1xks -k y`)해 `target/d1xks/kernel/`에 배치 (3장 "커널" 절차)
5. 파티션 확장 방법 확정, 빌드, 설치, 부팅 단계별 디버깅
6. 기능별 수정: 디스플레이, 터치, 지문, Bluetooth, S펜, 카메라, 통화/5G
7. One UI 9.5(`seventeenqpr2`)로 확장. donor가 Snapdragon 베타 펌웨어라 9.5 정식 출시 뒤 재검토

## 10. 조사 결과 (2026-12-09)

### One UI 9 배포 현황
- Galaxy Z Fold8/Flip8가 2026-07 One UI 9 탑재로 출시, S26은 9월 한국부터, S25와 Fold7/Flip7은 9월 말부터 정식 배포
- S24 FE는 2026-10 유럽과 인도에서 One UI 9 배포 시작 보도 (SamMobile). OneROM은 그 뒤 빌드인 `S721BXXSFEZJ1` 사용
- One UI 9.5(Android 17 QPR2)는 2026-12 현재 S26 Ultra 베타 단계

### donor 선택
- One UI 9.0은 S24 FE(Exynos 2400e)로 결정. OneROM이 이 조합으로 S10(9820)을 실기기 구동 중이라 출발점으로 가장 안전함
- `essi_64.sh`는 S25 FE One UI 8 값이 남아 있어 그대로 쓰면 안 됨. `r12s_native` 사용
- One UI 9.5는 S26 Ultra(Snapdragon) 베타 펌웨어 donor라 후속 단계로 미룸

### 다른 One UI 9 포트 (본문 미확인)
- YuROM Ultra V35: S10e, S10, S10+ 대상, donor S26(`S942BXXU4ZZH6`). S10 5G와 한국 N 모델은 미지원. 소스 공개 여부 확인 안 됨
- Impulse ROM: Note10+(d2s) One UI 9 알파. GitHub 소스 찾지 못함

### 이번에 한 것
- 작업 폴더 이름을 `oneui-8`에서 `oneui-9`로 변경
  - 안에 있는 `ExtremeROM`(`sixteen` + 커밋 안 한 `target/d1xks`, `hrm` 수정)은 그대로 둠. 값 참고용
  - `ExtremeROM/external/android-tools/build/CMakeCache.txt`에 옛 경로가 들어 있음. 이 폴더에서 다시 빌드할 일이 있으면 해당 `build` 폴더를 지우고 `build_dependencies.sh` 재실행
- 이 문서 작성. OneROM 클론과 `target/d1xks` 생성은 아직 안 함

## 11. 주의 사항

- 부트로더 언락 시 Knox e-fuse 영구 기록 (Samsung Pay, 보안 폴더 복구 불가)
- 작업 전 EFS 백업과 순정 펌웨어 복구 수단 확보 필수
- repartition과 `/data` F2FS 포맷은 데이터를 모두 지움. 파티션 표를 잘못 쓰면 다운로드 모드 복구가 필요할 수 있음
- `TARGET_FIRMWARE`의 IMEI는 로컬에서만 사용. OneROM `target/beyond1lte/config.sh`와 EternityROM `target/d1xks/config.sh`에는 다른 사람의 IMEI가 들어 있으니 그 줄은 복사하지 말 것
- 결과물 공개 시 GPL-3.0 조건 준수와 원저작자 크레딧 유지

## 12. 진행 기록

- 버전별 변경 기록: `changelog/changelog-vX.Y.Z.md` (요약, 변경 사항, 추후 계획. 항목 종류 `[bugfix]` 버그 수정, `[update]` 내장 서비스·앱·바이너리 단순 버전 상승, `[enhance]` 기능 추가·고도화·개선(`[update]`로 생긴 기능 포함), `[info]` 작동 방식 등 수평적 변경)
- 작업 로그: `oneui-9-progress.log` (리눅스 로그 형식, 작업 과정, 기술적 검토 사항, 명령 실행 결과)
- 2026-12-12 이전 기록 문서 `oneui-9-progress.md`, `oneui-9-versions.md`는 changelog로 대체 후 삭제. 전문은 저장소 커밋 `6985939`의 `docs/`에 남음

### 버전 규칙
- 형식 `vX.Y.Z`, 빌드 한 차수에 버전 하나
- `Y`(가운데): 기능 추가 시 올림, `Z` 0으로
- `Z`(맨 뒤): 버그 수정 시 올림
- `X`(맨 앞): 사용자가 직접 정함. 12차 빌드를 `v1.0.0`으로 지정
- 태그는 빌드한 소스 상태의 커밋에 붙임. 빌드 전 변경은 태그 없이 커밋하고 다음 빌드에서 태그
- 1~11차는 git 이력이 없어(2026-12-09 `OneROM/.git` 삭제) changelog로만 기록
- 예외: v1.2.2는 사용자 결정으로 롬 빌드 없이 커널 수정에 버전 지정
