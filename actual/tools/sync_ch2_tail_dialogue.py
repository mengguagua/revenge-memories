#!/usr/bin/env python3
"""Compile the approved chapter-two tail only; leave other script editions intact."""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'docs2/完整台词汇总.md'
AREAS = {'F23', 'H24', 'S22', 'F24', 'H25', 'F25', 'H26', 'F26'}


def compile_script():
    sections = {}
    area = heading = condition = ''
    group = None
    source = SOURCE.read_text()
    revision = re.search(r"更新于 (\d{4}-\d{2}-\d{2})", source).group(1)
    for n, line in enumerate(source.splitlines(), 1):
        if line.startswith('### '):
            area = line[4:].split(' · ')[0].split('〔')[0]
            heading = condition = ''
            group = None
        elif line.startswith('#### '):
            heading = line[5:]
            condition = ''
            group = None
        elif line.startswith('**'):
            condition = line.split('**')[1]
            group = None
        if not (area in AREAS or area == 'H23' and heading.startswith('起航前往')
                or area == 'H27' and heading.startswith('广场外的')):
            continue
        illustrated = area == 'H26' or (area == 'F25' and heading.startswith('王都侧写'))
        if illustrated and line.startswith('【转场字幕】'):
            dialogue = '转场字幕：' + line.removeprefix('【转场字幕】').strip()
        elif line.startswith('> ') and '：' in line[2:]:
            dialogue = line[2:]
        else:
            continue
        if group is None:
            group = {'condition': condition, 'source_line': n, 'lines': []}
            sections.setdefault(area, {}).setdefault(heading, []).append(group)
        group['lines'].append(dialogue)
    return {'source': 'docs2/完整台词汇总.md', 'revision': revision, 'sections': sections}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--only', choices=sorted(AREAS | {'H23', 'H27'}))
    args = parser.parse_args()
    target = ROOT / 'actual/data/dialogue_ch2_tail.json'
    compiled = compile_script()
    # The compatibility maps use frozen dialogue not present in the manuscript.
    if target.exists():
        current = json.loads(target.read_text())
        for area, groups in compiled['sections'].items():
            if not args.only or area == args.only:
                current['sections'][area] = groups
        current['revision'] = compiled['revision']
        compiled = current
    target.write_text(json.dumps(compiled, ensure_ascii=False, indent=2) + '\n')
    print(target)
