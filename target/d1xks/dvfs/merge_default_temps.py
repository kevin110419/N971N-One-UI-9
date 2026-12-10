'''
순정 SDHMS 기본 정책(siop_default, ssrm_default)에 donor의 temp 속성 값만 옮겨 넣음

- 기준은 순정 파일. 순정과 donor에 모두 있는 같은 항목의 temp 값만 donor 값으로 교체
- 항목 식별: 상위 요소부터의 (태그, name/type/id/limiter 속성) 경로와 같은 경로 안의 순번
- 다단계 temp(예: 350:370)는 donor와 단계 수가 같을 때만 교체 (value 단계와 짝을 유지)
- 순정 파일의 DOCTYPE, 주석, 줄 배치는 유지하고 해당 줄의 temp="..." 문자열만 교체
- 사용자 결정(2026-12-09): 온도만 donor 값, 나머지는 순정

사용법:
  python3 merge_default_temps.py <donor SDHMS apk> <donor floating_feature.xml> <순정 SDHMS apk> <출력 폴더>
'''
import hashlib
import subprocess
import sys
import xml.parsers.expat
import xml.etree.ElementTree as ET
from collections import Counter
from pathlib import Path
from zipfile import ZipFile

ID_KEYS = ('name', 'type', 'id', 'limiter')


def decrypt(data: bytes, model: str) -> bytes:
    key = hashlib.sha256(model.encode('utf-8')).hexdigest()
    return subprocess.run(
        ['openssl', 'enc', '-aes-256-cbc', '-d', '-K', key, '-iv', data[:16].hex()],
        input=data[16:], stdout=subprocess.PIPE, check=True,
    ).stdout


def index_temps(data: bytes) -> dict:
    '''temp 속성이 있는 요소마다 {경로 키: (줄 번호, temp 값)}'''
    result, stack, seen = {}, [], Counter()
    parser = xml.parsers.expat.ParserCreate()

    def start(tag, attrs):
        stack.append((tag,) + tuple((k, attrs[k]) for k in ID_KEYS if k in attrs))
        path = tuple(stack)
        seen[path] += 1
        if 'temp' in attrs:
            result[path + (seen[path],)] = (parser.CurrentLineNumber, attrs['temp'])

    parser.StartElementHandler = start
    parser.EndElementHandler = lambda tag: stack.pop()
    parser.Parse(data, True)
    return result


def merge(stock: bytes, donor: bytes, label: str) -> bytes:
    stock_temps, donor_temps = index_temps(stock), index_temps(donor)
    lines = stock.decode('utf-8').split('\n')
    changed = skipped = 0
    for key, (line_no, old) in stock_temps.items():
        if key not in donor_temps:
            continue
        new = donor_temps[key][1]
        if new == old:
            continue
        if new.count(':') != old.count(':'):
            print(f'  [{label}] 단계 수 다름, 순정 유지: {key[-2]} 순정 {old} / donor {new}')
            skipped += 1
            continue
        line = lines[line_no - 1]
        assert line.count(f'temp="{old}"') == 1, f'{label} {line_no}행에서 temp="{old}"를 하나로 찾지 못함'
        lines[line_no - 1] = line.replace(f'temp="{old}"', f'temp="{new}"')
        changed += 1
    only_stock = sum(1 for k in stock_temps if k not in donor_temps)
    print(f'  [{label}] temp 교체 {changed}개, 단계 수 달라 유지 {skipped}개, donor에 없어 순정 유지 {only_stock}개')
    return '\n'.join(lines).encode('utf-8')


def check(stock: bytes, merged: bytes, label: str) -> None:
    '''temp 속성 외에는 순정과 같은지 확인'''
    s, m = ET.fromstring(stock), ET.fromstring(merged)
    s_items, m_items = list(s.iter()), list(m.iter())
    assert len(s_items) == len(m_items), f'{label}: 요소 수가 달라짐'
    for a, b in zip(s_items, m_items):
        assert a.tag == b.tag, f'{label}: 태그가 달라짐'
        assert {k: v for k, v in a.attrib.items() if k != 'temp'} == {k: v for k, v in b.attrib.items() if k != 'temp'}, \
            f'{label}: temp 외 속성이 달라짐 ({a.tag})'
    diff_lines = [1 for x, y in zip(stock.split(b'\n'), merged.split(b'\n')) if x != y]
    print(f'  [{label}] 확인: temp 외 속성 동일, 바뀐 줄 {len(diff_lines)}개')


def main() -> None:
    donor_apk, donor_ff, stock_apk, out_dir = (Path(p) for p in sys.argv[1:5])
    donor_model = ET.parse(donor_ff).getroot().findtext('SEC_FLOATING_FEATURE_SYSTEM_CONFIG_SIOP_POLICY_FILENAME').strip()
    out_dir.mkdir(parents=True, exist_ok=True)
    with ZipFile(donor_apk) as d, ZipFile(stock_apk) as s:
        for name in ('siop_default', 'ssrm_default'):
            donor = decrypt(d.read(f'assets/{name}'), donor_model)
            stock = s.read(f'res/raw/{name}.xml')
            merged = merge(stock, donor, name)
            check(stock, merged, name)
            (out_dir / f'{name}.xml').write_bytes(merged)


if __name__ == '__main__':
    main()
