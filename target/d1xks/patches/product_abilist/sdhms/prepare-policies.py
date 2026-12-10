import argparse
import hashlib
import os
import re
from pathlib import Path
import subprocess
import xml.etree.ElementTree as ET
from zipfile import ZipFile


def transform(data: bytes, model: str, iv: bytes, decrypt: bool) -> bytes:
    result = subprocess.run(
        [
            "openssl", "enc", "-aes-256-cbc", "-d" if decrypt else "-e",
            "-K", hashlib.sha256(model.encode("utf-8")).hexdigest(),
            "-iv", iv.hex(),
        ],
        input=data,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=True,
    )
    return result.stdout


def strip_complex_dex(data: bytes) -> bytes:
    # One UI 9 SDHMS의 OverheatComplexType에 DEX가 없어 <complex> 아래 DEX가 있으면 시작 시 크래시
    # 기기 폴더 정책은 DOCTYPE과 주석을 유지해야 하므로 재직렬화 대신 DEX 요소 줄만 삭제
    root = ET.fromstring(data)
    count = sum(1 for c in root.iter("complex") for n in c if n.tag == "DEX")
    if count == 0:
        return data
    lines = data.splitlines(keepends=True)
    kept, depth, removed = [], 0, 0
    for line in lines:
        text = line.strip()
        if re.match(rb"<complex\b[^>]*>$", text):
            depth += 1
        elif text == b"</complex>":
            depth -= 1
        elif depth > 0 and re.match(rb"<DEX\b[^>]*/>$", text):
            removed += 1
            continue
        kept.append(line)
    result = b"".join(kept)
    rest = ET.fromstring(result)
    if removed != count or any(n.tag == "DEX" for c in rest.iter("complex") for n in c):
        raise ValueError("Failed to strip <complex>/<DEX> from device policy")
    return result


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("apk", type=Path)
    parser.add_argument("floating_features", type=Path)
    parser.add_argument("target_model")
    parser.add_argument("model_policy", type=Path)
    parser.add_argument("destination", type=Path)
    arguments = parser.parse_args()
    source_model = ET.parse(arguments.floating_features).findtext(
        "SEC_FLOATING_FEATURE_SYSTEM_CONFIG_SIOP_POLICY_FILENAME"
    )
    if not source_model or not source_model.strip():
        raise ValueError("Donor SIOP model is missing")
    policies = {}
    with ZipFile(arguments.apk) as archive:
        for name in ("siop_default", "siop_model", "ssrm_default"):
            encoded = archive.read(f"assets/{name}")
            decoded = transform(encoded[16:], source_model.strip(), encoded[:16], True)
            root = ET.fromstring(decoded)
            # 기기 폴더(dvfs/)에 있는 정책은 바이트 그대로 사용 (재직렬화하면 DOCTYPE과 주석이 빠짐)
            # siop_model: 순정 모델, siop_default/ssrm_default: 순정 + donor temp (merge_default_temps.py)
            target_policy = arguments.model_policy if name == 'siop_model' else arguments.model_policy.parent / f'{name}.xml'
            if name == 'siop_model' or target_policy.is_file():
                root = ET.parse(target_policy).getroot()
            if root.tag not in ("siop_document", "ssrm_document"):
                raise ValueError(f"Unexpected policy root for {name}: {root.tag}")
            if name == 'siop_model' or target_policy.is_file():
                decoded = strip_complex_dex(target_policy.read_bytes())
            else:
                for complex_node in root.iter("complex"):
                    for node in list(complex_node):
                        if node.tag == "DEX":
                            complex_node.remove(node)
                decoded = ET.tostring(root, encoding="utf-8", xml_declaration=True)
            iv = os.urandom(16)
            encoded = iv + transform(decoded, arguments.target_model, iv, False)
            if transform(encoded[16:], arguments.target_model, iv, True) != decoded:
                raise ValueError(f"Policy encoding round trip failed for {name}")
            policies[name] = encoded
    arguments.destination.mkdir(parents=True, exist_ok=True)
    for name, encoded in policies.items():
        (arguments.destination / name).write_bytes(encoded)
        print(f"Prepared S10 policy: {name}")


if __name__ == "__main__":
    main()