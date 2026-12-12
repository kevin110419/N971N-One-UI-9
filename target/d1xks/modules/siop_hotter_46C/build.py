#!/usr/bin/env python3
# Build the siop_hotter_46C KernelSU module zip
# - Encrypts siop_model.xml (plain policy) the same way the ROM build does and stores it as
#   system/etc/s10-sdhms/siop_model (uses strip_complex_dex and transform from
#   patches/product_abilist/sdhms/prepare-policies.py)
# - The key is the target SIOP model name: SEC_FLOATING_FEATURE_SYSTEM_CONFIG_SIOP_POLICY_FILENAME
#   in target/d1xks/sff.sh
# - Output: out/modules/siop_hotter_46C-<version>.zip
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
    # Do not write bytecode, so no __pycache__ is left in the source folder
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
