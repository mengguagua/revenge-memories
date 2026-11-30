#!/usr/bin/env python3
"""Compile the approved chapter-two tail only; leave other script editions intact."""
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
        if line.startswith('> ') and '：' in line[2:]:
            if group is None:
                group = {'condition': condition, 'source_line': n, 'lines': []}
                sections.setdefault(area, {}).setdefault(heading, []).append(group)
            group['lines'].append(line[2:])
    return {'source': 'docs2/完整台词汇总.md', 'revision': revision, 'sections': sections}


if __name__ == '__main__':
    target = ROOT / 'actual/data/dialogue_ch2_tail.json'
    target.write_text(json.dumps(compile_script(), ensure_ascii=False, indent=2) + '\n')
    print(target)
