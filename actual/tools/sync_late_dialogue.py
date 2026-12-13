#!/usr/bin/env python3
"""Sync the approved F26–ending script. Keep pre-F26 and compatibility sections intact.

Run this script directly, or use --check to compare without writing. The two
chapters sharing H10 use the same headings and append groups in source order.
"""
import argparse
import json
import re
from pathlib import Path

if __package__:
    from . import sync_ch2_tail_dialogue as chapter_two
else:
    import sync_ch2_tail_dialogue as chapter_two

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'docs2/完整台词汇总.md'
DATA = ROOT / 'actual/data'


def compile_script(source):
    start = source.index('<a id="F26">')
    end = source.index('<a id="common">', start)
    sections = {}
    heading = condition = area = ''
    group = None
    for n, line in enumerate(source[start:end].splitlines(), source.count('\n', 0, start) + 1):
        if line.startswith('### '):
            area = line[4:].split(' · ')[0].split('〔')[0]
            heading = '正文'
            condition = ''
            group = None
        elif line.startswith('#### '):
            heading = line[5:]
            condition = ''
            group = None
        elif line.startswith('**'):
            condition = line.split('**')[1]
            group = None
        elif line.startswith('> '):
            text = line[2:]
            if '：' not in text:
                # Chapter-end captions occasionally wrap across quoted lines.
                if group and group['lines'][-1].startswith('画面说明：'):
                    group['lines'][-1] += '\n' + text
                    continue
                raise ValueError(f'{SOURCE}:{n}: dialogue needs a speaker or caption')
            if group is None:
                group = {'condition': condition, 'source_line': n, 'lines': []}
                sections.setdefault(area, {}).setdefault(heading, []).append(group)
            group['lines'].append(text)
        elif line.startswith('## '):
            group = None
    return sections


def lines(sections, area, prefix, index=0):
    [groups] = [groups for h, groups in sections[area].items() if h.startswith(prefix)]
    return groups[index]['lines']


def pages(rows):
    return [dict(zip(('speaker', 'text'), row.split('：', 1))) for row in rows]


def read(name):
    return json.loads((DATA / name).read_text())


def stage_files(source, sections, revision):
    # The controller dispatches later fights by event key. These text fields
    # are fallback copies only, never a concatenation of both possible outcomes.
    goals = dict(re.findall(r'^### ([MFJS]\d\d) · [^\n]+\n\n任务目标：([^\n]+)', source, re.M))
    for code, groups in sections.items():
        if not re.fullmatch(r'[MFJS]\d\d', code):
            continue
        name = f'stages/{code}.json'
        stage = read(name)
        stage['dialogue_revision'] = revision
        if code not in ('S41', 'J53'):  # Their goal depends on the map revision.
            old_goal = stage['goal']
            stage['goal'] = goals[code]
            stage['tactical_notes'] = [stage['goal'] if row == old_goal else row
                                       for row in stage['tactical_notes']]
        before = lines(sections, code, '开场')
        if code in ('F42', 'F51'):
            before = before + lines(sections, code, '开场', 1)
        after = lines(sections, code, '胜利')
        if code == 'M31':
            after = after + lines(sections, code, '胜利', 1)
        # Item acquisition runs separately after eligibility and room checks.
        after = after[:{'F33': 1, 'M52': 2, 'S42': 1, 'S51': 1}.get(code)]
        after = [row for row in after if not row.startswith('旁白：战后整理')]
        during = []
        if code == 'F26':
            during = lines(sections, code, '战中推进', 1)
        elif code == 'J53':
            during = lines(sections, code, '战中交互', 2)
        elif code != 'S32' and any(h.startswith('战中交互') for h in groups):
            # S32 has no unconditional mid-battle line. Its two alternatives
            # depend on the brother's status at the time of the interaction.
            index = 1 if code in ('M33', 'M42', 'F42', 'F44', 'S51') else 0
            during = lines(sections, code, '战中交互', index)
        stage.update(before='／'.join(before), during='／'.join(during), after='／'.join(after))
        if code == 'M42':
            tactics = stage['battlefield_tactics']
            tactics['intro'] = next(row for row in before if row.startswith('战场提示：铁骑统领'))
            tactics['command']['warning'] = '／'.join(lines(sections, code, '协同命令'))
        elif code == 'J54':
            tactics = stage['battlefield_tactics']
            tactics['intro'] = '／'.join(row for row in before if row.startswith('战场提示：'))
            [warning] = pages(lines(sections, code, '特殊攻击预告'))
            tactics['attacks'][0]['warning'] = warning['text']
        yield name, stage


def reward_files(sections, revision):
    # The command awarding an item owns the acknowledgement. Extract only the
    # lines directly before the receipt, without copying the receipt itself.
    weapons = read('story_armaments.json')
    weapons['revision'] = revision
    for key, (area, heading, count) in {
        '15': ('F33', '胜利', 1), '18': ('H33', '确认', 2),
        '10': ('S42', '胜利', 1), '17': ('H48', '局部', 2),
        '9': ('M52', '胜利', 1), '7': ('S51', '胜利', 2),
    }.items():
        item = weapons['items'][key]
        rows = lines(sections, area, heading)
        [end] = [i for i, row in enumerate(rows)
                 if row.startswith(f"旁白：守途兵装 · {item['name_zh']}已收入")]
        item['delivery_pages'] = pages(rows[end - count:end])
    yield 'story_armaments.json', weapons

    accessories = read('story_accessories.json')
    for item in accessories['items'].values():
        row = lines(sections, item['room'], item['name_zh'], 1)[0]
        item['speaker'], item['handover'] = row.split('：', 1)
    yield 'story_accessories.json', accessories


def compile_files():
    source = SOURCE.read_text()
    revision = re.search(r'更新于 (\d{4}-\d{2}-\d{2})', source).group(1)
    sections = compile_script(source)
    late = read('dialogue_ch2_5.json')
    late['updated'] = revision
    late['sections'].update(sections)
    yield 'dialogue_ch2_5.json', late

    tail = read('dialogue_ch2_tail.json')
    tail['revision'] = revision
    compiled = chapter_two.compile_script()['sections']
    for area in ('F26', 'H27'):
        tail['sections'][area] = compiled[area]
    yield 'dialogue_ch2_tail.json', tail

    campaign = read('campaign.json')
    scenes = campaign['scenes']
    scenes['D26_ARRIVAL'] = pages(lines(sections, 'H27', 'D26') + lines(sections, 'H27', 'D26', 1))
    scenes['D31'] = pages(lines(sections, 'H30', 'D31'))
    scenes['D32'] = pages(lines(sections, 'H31', 'D32'))
    scenes['D33'] = pages(lines(sections, 'H10', 'D33'))
    scenes['D41'] = pages(lines(sections, 'M44', '开场'))
    yield 'campaign.json', campaign
    yield from reward_files(sections, revision)
    yield from stage_files(source, sections, revision)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    stale = []
    for name, payload in list(compile_files()):
        path = DATA / name
        if read(name) == payload:
            continue
        stale.append(name)
        if not args.check:
            path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + '\n')
    if args.check and stale:
        raise SystemExit('Out of sync: ' + ', '.join(stale))
    print('F26 to ending: in sync' if args.check else f'F26 to ending: {len(stale)} files updated')


if __name__ == '__main__':
    main()
