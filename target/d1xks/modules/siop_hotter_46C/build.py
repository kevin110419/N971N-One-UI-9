#!/usr/bin/env python3
# siop_hotter_46C KernelSU 모듈 zip 생성
# - siop_model.xml(평문 정책)을 롬 빌드와 같은 방식으로 암호화해 system/etc/s10-sdhms/siop_model로 넣음
#   (patches/product_abilist/sdhms/prepare-policies.py의 strip_complex_dex, transform 사용)
# - 암호화 키는 대상 기기 SIOP 모델 이름: target/d1xks/sff.sh의 SEC_FLOATING_FEATURE_SYSTEM_CONFIG_SIOP_POLICY_FILENAME
# - 결과: out/modules/siop_hotter_46C-<version>.zip
import importlib.util
import os
import re
import sys
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
TARGET = HERE.parent.parent
ROOT = TARGET.parent.parent


def load_prepare_policies():
    # 소스 폴더에 __pycache__가 생기지 않도록 바이트코드 저장을 끔
    sys.dont_write_bytecode = True
    path = TARGET / 'patches' / 'product_abilist' / 'sdhms' / 'prepare-policies.py'
    spec = importlib.util.spec_from_file_location('prepare_policies', path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def read_value(path, key):
    match = re.search(rf'^{key}=(\S+)$', path.read_text(), re.M)
    if not match:
        raise ValueError(f'{key} not found in {path}')
    return match.group(1)


def main():
    policies = load_prepare_policies()
    model = read_value(TARGET / 'sff.sh', 'SEC_FLOATING_FEATURE_SYSTEM_CONFIG_SIOP_POLICY_FILENAME')
    version = read_value(HERE / 'module' / 'module.prop', 'version')

    plain = policies.strip_complex_dex((HERE / 'siop_model.xml').read_bytes())
    iv = os.urandom(16)
    encoded = iv + policies.transform(plain, model, iv, False)
    if policies.transform(encoded[16:], model, iv, True) != plain:
        raise ValueError('Policy encoding round trip failed')

    out_dir = ROOT / 'out' / 'modules'
    out_dir.mkdir(parents=True, exist_ok=True)
    zip_path = out_dir / f'siop_hotter_46C-{version}.zip'
    with zipfile.ZipFile(zip_path, 'w', zipfile.ZIP_DEFLATED) as archive:
        for path in sorted((HERE / 'module').rglob('*')):
            if path.is_file():
                archive.write(path, path.relative_to(HERE / 'module').as_posix())
        archive.writestr('system/etc/s10-sdhms/siop_model', encoded)
    print(f'model: {model}')
    print(f'zip: {zip_path}')


if __name__ == '__main__':
    main()
