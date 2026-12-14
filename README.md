<a id="english"></a>

**English** | [한국어](#korean)

# OneROM Delta 9.0.1.1 (One UI 9) for Galaxy Note10 5G (SM-N971N) Installation Guide

- Target device: Galaxy Note10 5G Korean model SM-N971N (`d1xks`, Exynos 9825) only. The installer aborts on any other model
- Build: 2026-12-10, system based on Galaxy S24 FE One UI 9.0 (`S721BXXSFEZJ1`), vendor based on Note10 5G stock (`N971NKSU2HXJ2`)
- Region (CSC): Korean CSC from the Galaxy S24 FE Korean model `S721NOKRFEZJB` (`KOO`, including SKC, KTC, LUC carrier settings). Carrier preloaded apps are excluded
- Kernel: OneKernel 9.0 (Linux 4.14.356) + KernelSU-Next v3.4.0-legacy, overclock and undervolt removed, stock dtbo
- Status: **build not yet verified on a real device**. Includes the fixes that were applied directly on the device and confirmed to boot on the previous build (20261209) (audio HAL 6.0, emoji font), plus the SDHMS crash fix, Korean CSC, and the resolution setting fix (S10 multi-resolution patches removed). Problems may occur, so prepare the recovery options below first

## Feature status

- Basis: v1.0.1 (`OneROM_Delta_9.0.1.1_20261210-3_d1xks-sign.zip`), real SM-N971N device, booted after a data wipe (2026-12-11)
- Features not listed below have not been checked on a real device yet

### What works

- Boot, initial setup
- Korean CSC
- Display
- Touch
- GPU acceleration
- Wi-Fi
- Charging, battery
- Thermal control
- Camera wide, ultra-wide, front
- Secure Folder
- Widevine DRM
- SELinux Enforcing

### Not working

- Camera telephoto lens ([#3](https://github.com/kevin110419/d1xks-oneui9/issues/3))
- Rear 4K 60fps video ([#3](https://github.com/kevin110419/d1xks-oneui9/issues/3))
- Super Slow-mo ([#4](https://github.com/kevin110419/d1xks-oneui9/issues/4))
- Image analysis service ([#5](https://github.com/kevin110419/d1xks-oneui9/issues/5))
- Dirty flash over a previous build (keeping data)

### Not supported

- Enhanced Data Protection
- Samsung Pay, Samsung Pass, some Samsung Health features
- High refresh rate
- Screen resolution change

## 1. Warnings

- Unlocking the bootloader permanently trips the Knox warranty bit. Samsung Pay, Secure Folder, and some Samsung Health features become permanently unavailable
- Repartitioning and formatting **erase all data on the device**. Back up photos, messages, etc. to a PC first
- EFS (IMEI, radio calibration) backup is required. If EFS is damaged, calls and mobile data stop working
- If the partition table is written incorrectly, the device must be restored in Download mode with the stock firmware and PIT (section 8)

## 2. Requirements

| Item | Details | Where to get it |
|---|---|---|
| ROM | `OneROM_Delta_9.0.1.1_20261210_d1xks-sign.zip` (5,129,335,228 B) | Build output (work folder root `~/d1xks/oneui-9/`) |
| Repartition zip | `Exynos9820_Repartition.zip` (system 7,000 MiB version, N971 supported) | OneROM GitHub releases |
| Cleaner zip | `Exynos9820_Cleaner.zip` | OneROM GitHub releases |
| TWRP | For d1x, **build with F2FS format support** | XDA Note10 device thread |
| Stock firmware | `SM-N971N_KOO_N971NKSU2HXJ2` (AP, BL, CP, CSC, HOME_CSC) | Samfw. Keep on the PC for recovery |
| PC tools | Odin (Windows), Samsung USB driver, `adb` (platform-tools) | |
| KernelSU-Next manager (optional) | A version compatible with the kernel's KernelSU-Next v3.4.0-legacy (ksuver 33294) | KernelSU-Next GitHub releases |

- Verify the ROM zip integrity (SHA-256)

```bash
sha256sum OneROM_Delta_9.0.1.1_20261210_d1xks-sign.zip
# 5c2b78fe7839133abdfe8c93f7590d97e086355c135dee7afda7740dbe108b9d
```

- The Note10 5G has no microSD slot and the ROM zip is larger than 4 GB, so install with `adb sideload` (a FAT32 USB drive cannot be used)

## 3. Bootloader unlock and TWRP installation

1. Settings → About phone → Software information → tap Build number 7 times to enable Developer options
2. Settings → Developer options → turn on OEM unlocking
3. Power off, then hold Volume Up + Volume Down and connect the USB cable to the PC → on the warning screen, long-press Volume Up to enter unlock mode → follow the prompts to unlock (the device is wiped)
4. After unlocking, finish setup on the first boot and check again in Developer options that OEM unlocking is on
5. In Download mode, put the TWRP tar in Odin's AP slot, turn off Auto Reboot in Options, and press Start
6. Right after it finishes, turn the screen off with Volume Down + Power, then immediately enter TWRP with Volume Up + Power (+ USB connected). If the stock system boots first, TWRP is overwritten by the stock recovery
- If the TWRP source gives separate instructions (vbmeta handling, etc.), follow those first

## 4. EFS backup

- TWRP → Backup → select `EFS` (`efs`, `sec_efs`) → back up, then copy to the PC

```bash
adb pull /sdcard/TWRP/BACKUPS ./twrp-backup
```

- Internal storage is erased in later steps, so continue only after the copy to the PC is done

## 5. Repartition

The stock system partition is 6,180 MiB, too small for this ROM's system image (6,882 MiB). The ROM installer also aborts if system is smaller than 7,000,000,000 B

| Partition | Stock (MiB) | After repartition (MiB) | ROM written size (MiB) |
|---|---|---|---|
| system | 6,180 | 7,000 | 6,882 |
| vendor | 1,270 | 1,500 | 1,222 |
| product | 200 | 1,500 | 1,309 |
| odm, prism, optics | none | 4, 600, 30 | newly created |
| cache | 600 | 600 | |

1. TWRP → Advanced → ADB Sideload → Start
2. Run on the PC

```bash
adb sideload Exynos9820_Repartition.zip
```

3. The script waits 15 seconds, deletes and recreates the partitions after system, then reboots to recovery automatically
   - If you started it by mistake, force reboot with Volume Down + Power within 15 seconds to stop it

## 6. Clean partitions (format)

The repartitioned partitions have no file system, so they must be formatted. The Cleaner formats system, vendor, product, odm, prism, optics, cache, etc. as ext4 and `/data` (userdata) as F2FS

1. TWRP → Advanced → ADB Sideload → Start
2. Run on the PC

```bash
adb sideload Exynos9820_Cleaner.zip
```

3. Reboots to recovery automatically
- One UI 9 requires `/data` to be F2FS. With ext4 it bootloops via `rescueparty_by_bootchecker`

## 7. ROM installation

1. TWRP → Advanced → ADB Sideload → Start
2. Run on the PC

```bash
adb sideload OneROM_Delta_9.0.1.1_20261210_d1xks-sign.zip
```

3. Installation steps
   - Model check (`SM-N971N`), system partition size check
   - Writes system, vendor, product, odm, prism, optics, then dtb, dtbo, boot, up_param (boot logo)
   - e2fsck and resize2fs on each partition, cache cleanup
4. After installation the screen recommends Format Data, but it can be skipped because `/data` was freshly formatted as F2FS in section 6
   - If you do it, first check that TWRP's Format Data formats as F2FS (Wipe → Advanced Wipe → Data → Repair or Change File System shows the current file system). If it formats as ext4, the device will not boot
5. Reboot → System. The first boot takes 2-4 minutes

## 8. Restoring stock if something goes wrong

1. Long-press Volume Down + Power to force reboot, and the moment the screen turns off, hold Volume Up + Volume Down and connect USB to enter Download mode
2. Odin settings
   - BL: `BL_N971NKSU2HXJ2_...tar.md5`
   - AP: `AP_N971NKSU2HXJ2_...tar.md5`
   - CP: `CP_N971NKOU2HWH3_...tar.md5`
   - CSC: `CSC_OKR_N971NOKR2HXJ2_...tar.md5` (use `CSC`, not `HOME_CSC`. Includes the stock PIT `D1X_KOR_SINGLE.pit`)
   - Options: turn on Re-Partition (restores the stock partition table)
3. Start → reboots automatically when done
4. If the IMEI is gone, install TWRP again and restore the EFS backup from section 4

## 9. After installation

- KernelSU-Next: install the manager app and it detects the kernel (v3.4.0-legacy, ksuver 33294). Root access is granted per app in the manager
- Items to check after the first boot (not verified on this build)
  - Boot completes, no boot loop
  - Charging, battery level display, thermal control (uses stock HIDL health/thermal/power HAL)
  - Display, touch, fingerprint, S Pen, Bluetooth audio, camera, calls and 5G/VoLTE
- Collect logs when reporting a problem

```bash
adb logcat -b all -d > logcat.txt
adb shell dmesg > dmesg.txt
adb shell cat /sys/fs/pstore/console-ramoops-0 > ramoops.txt
```

## 10. Credits and license

- Build system: OneROM (`DaDevMikey/OneROM` `seventeen`), derived from ExtremeROM and UN1CA, GPL-3.0
- References: EternityROM, ImpulseROM (`platform/exynos9825` vendor)
- Kernel: `aaronthetechie1/9820_kernel` `onekernel-ksun-legacy` (`dc48c7b`, originally `Creeeeger/9820_kernel`) + overclock commits reverted, KernelSU-Next
- Repartition and cleaner zips: @ExtremeXT, @david42069

---

<a id="korean"></a>

[English](#english) | **한국어**

# OneROM Delta 9.0.1.1 (One UI 9) for Galaxy Note10 5G (SM-N971N) 설치 가이드

- 대상 기기: Galaxy Note10 5G 한국판 SM-N971N (`d1xks`, Exynos 9825) 전용. 다른 모델에서는 설치 스크립트가 중단됨
- 빌드: 2026-12-10, system은 Galaxy S24 FE One UI 9.0(`S721BXXSFEZJ1`), vendor는 Note10 5G 순정(`N971NKSU2HXJ2`) 기반
- 지역(CSC): Galaxy S24 FE 한국판 `S721NOKRFEZJB`의 한국 CSC(`KOO`, 통신사 설정 SKC, KTC, LUC 포함). 통신사 선탑재 앱은 제외
- 커널: OneKernel 9.0 (Linux 4.14.356) + KernelSU-Next v3.4.0-legacy, 오버클럭과 언더볼트 제거, dtbo는 순정 파일
- 상태: **실기기 미검증 빌드**. 이전 빌드(20261209)에서 기기에서 직접 고쳐 부팅을 확인한 항목(audio HAL 6.0, 이모지 폰트)과 SDHMS 크래시, 한국 CSC, 해상도 설정(S10 다중 해상도 패치 제거)을 반영. 문제가 생길 수 있으므로 아래 복구 수단을 먼저 준비

## 기능 상태

- 기준: v1.0.1 (`OneROM_Delta_9.0.1.1_20261210-3_d1xks-sign.zip`), SM-N971N 실기기, data 초기화 후 부팅 (2026-12-11)
- 아래 목록에 없는 기능은 실기기에서 아직 확인하지 않음

### What works

- 부팅, 초기 설정
- 한국 CSC
- 디스플레이
- 터치
- GPU 가속
- Wi-Fi
- 충전, 배터리
- 발열 제어
- 카메라 광각, 초광각, 전면
- 보안 폴더
- Widevine DRM
- SELinux Enforcing

### Not working

- 카메라 망원 렌즈 ([#3](https://github.com/kevin110419/d1xks-oneui9/issues/3))
- 후면 4K 60fps 동영상 ([#3](https://github.com/kevin110419/d1xks-oneui9/issues/3))
- 슈퍼 슬로우 모션 ([#4](https://github.com/kevin110419/d1xks-oneui9/issues/4))
- 이미지 분석 서비스 ([#5](https://github.com/kevin110419/d1xks-oneui9/issues/5))
- 이전 빌드 위에 data 유지 설치

### Not supported

- 향상된 데이터 보호
- Samsung Pay, Samsung Pass, Samsung Health 일부 기능
- 고주사율
- 화면 해상도 변경

## 1. 주의 사항

- 부트로더 언락 시 Knox 보증 비트가 영구 기록됨. Samsung Pay, 보안 폴더, Samsung Health 일부 기능 영구 사용 불가
- 파티션 재구성(repartition)과 포맷으로 **기기의 모든 데이터가 삭제됨**. 사진, 메시지 등은 미리 PC로 백업
- EFS(IMEI, 통신 보정값) 백업 필수. EFS가 손상되면 통화와 데이터 통신 불가
- 파티션 표를 잘못 쓰면 다운로드 모드에서 순정 펌웨어와 PIT로 복구해야 함 (8장)

## 2. 준비물

| 항목 | 내용 | 구하는 곳 |
|---|---|---|
| ROM | `OneROM_Delta_9.0.1.1_20261210_d1xks-sign.zip` (5,129,335,228 B) | 빌드 결과물 (작업 폴더 루트 `~/d1xks/oneui-9/`) |
| 파티션 재구성 zip | `Exynos9820_Repartition.zip` (system 7,000 MiB 버전, N971 지원) | OneROM GitHub 릴리스 |
| 파티션 정리 zip | `Exynos9820_Cleaner.zip` | OneROM GitHub 릴리스 |
| TWRP | d1x용, **F2FS 포맷 지원 빌드** | XDA Note10 기기 스레드 |
| 순정 펌웨어 | `SM-N971N_KOO_N971NKSU2HXJ2` (AP, BL, CP, CSC, HOME_CSC) | Samfw. 복구용으로 PC에 보관 |
| PC 도구 | Odin(Windows), Samsung USB 드라이버, `adb` (platform-tools) | |
| KernelSU-Next 매니저 (선택) | 커널의 KernelSU-Next v3.4.0-legacy(ksuver 33294)와 호환되는 버전 | KernelSU-Next GitHub 릴리스 |

- ROM zip 무결성 확인 (SHA-256)

```bash
sha256sum OneROM_Delta_9.0.1.1_20261210_d1xks-sign.zip
# 5c2b78fe7839133abdfe8c93f7590d97e086355c135dee7afda7740dbe108b9d
```

- Note10 5G는 microSD 슬롯이 없고 ROM zip이 4 GB를 넘으므로 `adb sideload`로 설치 (FAT32 USB 메모리 사용 불가)

## 3. 부트로더 언락과 TWRP 설치

1. 설정 → 휴대전화 정보 → 소프트웨어 정보 → 빌드번호 7회 터치로 개발자 옵션 활성화
2. 설정 → 개발자 옵션 → OEM 잠금 해제 켜기
3. 전원을 끈 뒤 볼륨 위 + 볼륨 아래를 누른 채 PC와 USB 연결 → 경고 화면에서 볼륨 위 길게 눌러 언락 모드 진입 → 안내에 따라 언락 (기기 초기화됨)
4. 언락 후 첫 부팅에서 설정을 마치고, 개발자 옵션에서 OEM 잠금 해제 항목이 켜져 있는지 다시 확인
5. 다운로드 모드에서 Odin의 AP 슬롯에 TWRP tar를 넣고 Options의 Auto Reboot를 끈 상태로 Start
6. 완료 즉시 볼륨 아래 + 전원으로 화면을 끄고, 바로 볼륨 위 + 전원(+ USB 연결)으로 TWRP 진입. 순정 시스템으로 먼저 부팅되면 TWRP가 순정 리커버리로 덮어써짐
- TWRP 배포처에 별도 안내(vbmeta 처리 등)가 있으면 그 안내를 우선

## 4. EFS 백업

- TWRP → Backup → `EFS`(`efs`, `sec_efs`) 선택 → 백업 후 PC로 복사

```bash
adb pull /sdcard/TWRP/BACKUPS ./twrp-backup
```

- 이후 단계에서 내부 저장소가 지워지므로 PC 복사까지 마친 뒤 진행

## 5. 파티션 재구성

순정 system 파티션은 6,180 MiB로, 이 ROM의 system 이미지(6,882 MiB)가 들어가지 않음. ROM 설치 스크립트도 system이 7,000,000,000 B 미만이면 중단함

| 파티션 | 순정 (MiB) | 재구성 후 (MiB) | ROM 기록 크기 (MiB) |
|---|---|---|---|
| system | 6,180 | 7,000 | 6,882 |
| vendor | 1,270 | 1,500 | 1,222 |
| product | 200 | 1,500 | 1,309 |
| odm, prism, optics | 없음 | 4, 600, 30 | 새로 생성 |
| cache | 600 | 600 | |

1. TWRP → Advanced → ADB Sideload → Start
2. PC에서 실행

```bash
adb sideload Exynos9820_Repartition.zip
```

3. 스크립트가 15초 대기 후 system 뒤쪽 파티션을 지우고 다시 만든 뒤 자동으로 리커버리로 재부팅
   - 잘못 실행했으면 15초 안에 볼륨 아래 + 전원으로 강제 재부팅해 중단

## 6. 파티션 정리 (포맷)

재구성한 파티션은 파일시스템이 없으므로 포맷 필요. Cleaner가 system, vendor, product, odm, prism, optics, cache 등을 ext4로, `/data`(userdata)를 F2FS로 포맷

1. TWRP → Advanced → ADB Sideload → Start
2. PC에서 실행

```bash
adb sideload Exynos9820_Cleaner.zip
```

3. 자동으로 리커버리로 재부팅
- One UI 9는 `/data`가 F2FS여야 함. ext4이면 `rescueparty_by_bootchecker`로 부팅 반복

## 7. ROM 설치

1. TWRP → Advanced → ADB Sideload → Start
2. PC에서 실행

```bash
adb sideload OneROM_Delta_9.0.1.1_20261210_d1xks-sign.zip
```

3. 설치 과정
   - 모델 확인(`SM-N971N`), system 파티션 크기 확인
   - system, vendor, product, odm, prism, optics 기록, dtb, dtbo, boot, up_param(부팅 로고) 기록
   - 각 파티션 e2fsck와 resize2fs, 캐시 정리
4. 설치 후 화면에 Format Data 권장 문구가 나오지만, 6장에서 `/data`를 F2FS로 새로 포맷했으므로 생략 가능
   - 하려면 TWRP의 Format Data가 F2FS로 포맷하는지 먼저 확인 (Wipe → Advanced Wipe → Data → Repair or Change File System에서 현재 파일시스템 확인). ext4로 포맷되면 부팅 불가
5. Reboot → System. 첫 부팅은 2~4분 소요

## 8. 문제 발생 시 순정 복구

1. 볼륨 아래 + 전원을 길게 눌러 강제 재부팅하고, 화면이 꺼지는 순간 볼륨 위 + 볼륨 아래를 누른 채 USB 연결해 다운로드 모드 진입
2. Odin 설정
   - BL: `BL_N971NKSU2HXJ2_...tar.md5`
   - AP: `AP_N971NKSU2HXJ2_...tar.md5`
   - CP: `CP_N971NKOU2HWH3_...tar.md5`
   - CSC: `CSC_OKR_N971NOKR2HXJ2_...tar.md5` (`HOME_CSC`가 아닌 `CSC` 사용. 순정 PIT `D1X_KOR_SINGLE.pit` 포함)
   - Options: Re-Partition 켜기 (파티션 표를 순정으로 되돌림)
3. Start → 완료 후 자동 재부팅
4. IMEI가 사라졌으면 TWRP를 다시 설치해 4장의 EFS 백업 복원

## 9. 설치 후

- KernelSU-Next: 매니저 앱을 설치하면 커널(v3.4.0-legacy, ksuver 33294)을 인식. 루트 권한은 매니저에서 앱별로 부여
- 첫 부팅 후 확인할 항목 (이 빌드에서 미검증)
  - 부팅 완료 여부, 반복 재부팅 여부
  - 충전, 배터리 잔량 표시, 발열 제어 (순정 HIDL health/thermal/power HAL 사용)
  - 화면, 터치, 지문, S펜, Bluetooth 오디오, 카메라, 통화와 5G/VoLTE
- 문제 보고 시 로그 수집

```bash
adb logcat -b all -d > logcat.txt
adb shell dmesg > dmesg.txt
adb shell cat /sys/fs/pstore/console-ramoops-0 > ramoops.txt
```

## 10. 출처와 라이선스

- 빌드 시스템: OneROM (`DaDevMikey/OneROM` `seventeen`), ExtremeROM, UN1CA 파생, GPL-3.0
- 참고: EternityROM, ImpulseROM (`platform/exynos9825` vendor)
- 커널: `aaronthetechie1/9820_kernel` `onekernel-ksun-legacy` (`dc48c7b`, 원본 `Creeeeger/9820_kernel`) + 오버클럭 커밋 역적용, KernelSU-Next
- 파티션 재구성과 정리 zip: @ExtremeXT, @david42069
