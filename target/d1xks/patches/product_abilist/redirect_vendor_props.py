#!/usr/bin/env python3
#
# 순정 vendor 바이너리가 읽는 prop 이름을 같은 길이의 다른 prop 이름으로 바꾸는 스크립트
# 롬 표시 모델(SM-S721N)과 무관하게 vendor(카메라, RIL, 생체 인증 등)는 순정 값을 계속 읽게 하는 용도
# unica/patches/miscs의 ro.product.name -> ro.unica.camera 치환과 같은 원리
#
# 사용법: redirect_vendor_props.py [--dry-run] [--keep <vendor 기준 상대 경로>]... <vendor 디렉터리> <원래 prop>=<대체 prop> ...
#   --keep: 치환하지 않을 파일 (모델명을 사용자나 다른 기기에 보여주는 EXIF, WPS 용도)
# 치환 조건
#   - 바이너리: 앞뒤가 NUL(문자열 경계)인 정확한 일치만 치환
#   - 텍스트 설정 파일: 큰따옴표로 감싼 정확한 일치만 치환 (예: midas_config.json)
#   - 더 긴 prop 이름의 일부(예: ro.product.model_for_attestation)는 치환하지 않고 보고
# 출력: 파일별 치환 개수와 치환하지 않은 일치 위치
#

import os
import sys


def main():
    args = sys.argv[1:]
    dry_run = False
    keep = set()
    while args and args[0].startswith('--'):
        if args[0] == '--dry-run':
            dry_run = True
            args = args[1:]
        elif args[0] == '--keep' and len(args) > 1:
            keep.add(args[1])
            args = args[2:]
        else:
            print(f'unknown option: {args[0]}', file=sys.stderr)
            return 1
    if len(args) < 2:
        print('usage: redirect_vendor_props.py [--dry-run] [--keep <path>]... <vendor dir> <old>=<new> ...', file=sys.stderr)
        return 1

    vendor_dir = args[0]
    pairs = []
    for a in args[1:]:
        old, new = a.split('=', 1)
        # 바이너리 문자열 길이를 바꾸지 않기 위해 같은 길이만 허용
        if len(old) != len(new):
            print(f'length mismatch: {old} ({len(old)}) -> {new} ({len(new)})', file=sys.stderr)
            return 1
        pairs.append((old.encode(), new.encode()))

    total = 0
    skipped = []
    for root, _, files in os.walk(vendor_dir):
        for name in sorted(files):
            path = os.path.join(root, name)
            # 심볼릭 링크와 build.prop 류는 대상 아님
            if os.path.islink(path) or name.endswith('.prop'):
                continue
            if os.path.relpath(path, vendor_dir) in keep:
                print(f'kept: {os.path.relpath(path, vendor_dir)}')
                continue
            with open(path, 'rb') as f:
                data = f.read()
            if not any(old in data for old, _ in pairs):
                continue

            buf = bytearray(data)
            changed = []
            for old, new in pairs:
                start = 0
                while True:
                    i = data.find(old, start)
                    if i < 0:
                        break
                    start = i + 1
                    before = data[i - 1:i] if i > 0 else b'\x00'
                    after = data[i + len(old):i + len(old) + 1]
                    if (before == b'\x00' and after in (b'\x00', b'')) or (before == b'"' and after == b'"'):
                        buf[i:i + len(old)] = new
                        changed.append(old.decode())
                    else:
                        skipped.append((os.path.relpath(path, vendor_dir), old.decode(),
                                        data[max(0, i - 16):i + len(old) + 16]))

            if changed:
                total += len(changed)
                rel = os.path.relpath(path, vendor_dir)
                counts = {p: changed.count(p) for p in dict.fromkeys(changed)}
                print(f'{rel}: ' + ', '.join(f'{p} x{c}' for p, c in counts.items()))
                if not dry_run:
                    with open(path, 'wb') as f:
                        f.write(bytes(buf))

    for rel, prop, ctx in skipped:
        print(f'not replaced (part of a longer string): {rel}: {prop}: {ctx!r}')
    print(f'{"would replace" if dry_run else "replaced"} {total} occurrence(s), {len(skipped)} not replaced')
    return 0


if __name__ == '__main__':
    sys.exit(main())
