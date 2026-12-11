# d1xks 커널: OneKernel 9.0 + KernelSU-Next (순정 전기적 특성)

- 대상: Galaxy Note10 5G 한국판 (`d1xks`, SM-N971N, Exynos 9825)
- 소스: [aaronthetechie1/9820_kernel `onekernel-ksun-legacy`](https://github.com/aaronthetechie1/9820_kernel/tree/onekernel-ksun-legacy), 커밋 `dc48c7b` (2026-11-21)
  - 원본: [Creeeeger/9820_kernel](https://github.com/Creeeeger/9820_kernel) (ExtremeKRNL 2.6.5)
- Linux 4.14.356 (openela-rc1), `CONFIG_LOCALVERSION="-OneKernel-9.0"`
- KernelSU-Next `legacy` 브랜치 커밋 `465490a` (2026-10-17, `v3.4.0-legacy-20-g465490a2`, ksuver 33314, UAPI 5), 수동 훅
  - 관리자 앱은 UAPI가 같은 v3.4.2(33355) 사용. ksud는 커널과 UAPI가 다르면 부팅 단계(post-fs-data, services, boot-completed)를 건너뜀
  - 서브모듈 고정점 변경과 아래 `fs/stat.c` 수정은 커널 저장소 로컬 브랜치 `d1xks-stock-electrical`의 커밋 `c898648`(사용자 소유 원격 저장소 없음, push 안 함)
- 툴체인: AOSP clang-r547379

## 순정 전기적 특성 유지를 위한 변경
- 오버클럭, 언더볼트, 열 제한 관련 커밋 12개를 작업 트리에서 역적용 (커밋하지 않음)
  - `13e6b26` CPU 언더볼트 기본 35 mV, 클러스터 최대/최소 클럭 덮어쓰기, ECT 열 테이블 변경
  - `a15f94e` LITTLE thermal cooling map 해제
  - `6b26f29`, `9577e2d`, `f8d66d5`, `203d520`, `2fb927e`, `484f936`, `ecaccde`, `71ed5b1`, `f54321d`, `29222f8` GPU OC 테이블, G3D 고정 전압 오버라이드, 관련 CAL/ECT 변경
- `build.sh`: `DEFAULT_GPU_MAX_BEYOND`, `DEFAULT_GPU_MAX_D`를 비워 forOC GPU 테이블 적용 단계를 건너뜀
- 전체 차이: 같은 폴더의 `d1xks-stock-electrical.patch` (소스 `dc48c7b` 기준, `git apply`로 적용) (KernelSU-Next 빌드가 자동 수정한 `security/selinux/hooks.c` 포함)
- `fs/stat.c`: `newfstat`에 KernelSU 수동 훅 `ksu_handle_newfstat_ret()` 추가 (Issue #7). Android 17 계열 init이 `fstat` 크기만큼만 init.rc를 읽어 KernelSU 부팅 단계 덧붙이기가 무시되던 문제 수정. 차이는 같은 폴더의 `d1xks-ksu-newfstat-hook.patch`
- 빌드 명령

```bash
EXTRA_CONFIGS=onerom.config ./build.sh -m d1xks -k y
```

## 이미지
| 파일 | 출처 |
|---|---|
| `boot.img` | 위 소스 빌드 결과 |
| `dtb.img` | 위 소스 빌드 결과. 순정 `dt.img`(N971NKSU2HXJ2)와 비교해 전기적 특성 값 동일, 차이는 fstab/vbmeta 노드와 `mm_debug` 노드 제거뿐 |
| `dtbo.img` | 순정 펌웨어 N971NKSU2HXJ2의 `dtbo.img`를 수정 없이 사용 (배터리, 충전, GPU 설정 순정 그대로) |

- 체크섬은 `SHA256SUMS`
- `boot.img` 2026-12-12 01:08 빌드 (Issue #7 수정 + KernelSU-Next 33314). `dtb.img`는 이전 빌드와 바이트 동일
