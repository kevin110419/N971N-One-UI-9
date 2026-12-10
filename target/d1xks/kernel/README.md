# d1xks 커널: OneKernel 9.0 + KernelSU-Next (순정 전기적 특성)

- 대상: Galaxy Note10 5G 한국판 (`d1xks`, SM-N971N, Exynos 9825)
- 소스: [aaronthetechie1/9820_kernel `onekernel-ksun-legacy`](https://github.com/aaronthetechie1/9820_kernel/tree/onekernel-ksun-legacy), 커밋 `dc48c7b` (2026-11-21)
  - 원본: [Creeeeger/9820_kernel](https://github.com/Creeeeger/9820_kernel) (ExtremeKRNL 2.6.5)
- Linux 4.14.356 (openela-rc1), `CONFIG_LOCALVERSION="-OneKernel-9.0"`
- KernelSU-Next v3.4.0-legacy (커밋 `8af3d4f`, ksuver 33294), 수동 훅
- 툴체인: AOSP clang-r547379

## 순정 전기적 특성 유지를 위한 변경
- 오버클럭, 언더볼트, 열 제한 관련 커밋 12개를 작업 트리에서 역적용 (커밋하지 않음)
  - `13e6b26` CPU 언더볼트 기본 35 mV, 클러스터 최대/최소 클럭 덮어쓰기, ECT 열 테이블 변경
  - `a15f94e` LITTLE thermal cooling map 해제
  - `6b26f29`, `9577e2d`, `f8d66d5`, `203d520`, `2fb927e`, `484f936`, `ecaccde`, `71ed5b1`, `f54321d`, `29222f8` GPU OC 테이블, G3D 고정 전압 오버라이드, 관련 CAL/ECT 변경
- `build.sh`: `DEFAULT_GPU_MAX_BEYOND`, `DEFAULT_GPU_MAX_D`를 비워 forOC GPU 테이블 적용 단계를 건너뜀
- 전체 차이: 같은 폴더의 `d1xks-stock-electrical.patch` (소스 `dc48c7b` 기준, `git apply`로 적용) (KernelSU-Next 빌드가 자동 수정한 `security/selinux/hooks.c` 포함)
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
- 실기기 부팅 미검증. 순정 dtbo가 이 커널의 dtb와 오버레이로 맞물리는지 부팅으로 확인 필요
