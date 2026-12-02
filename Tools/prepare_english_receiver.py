#!/usr/bin/env python3
"""Generate the English MotoLink receiver using the reviewed upstream browser translations."""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CJK = re.compile('[\u3400-\u9fff]')


def render():
    rows = json.loads((ROOT / 'docs/localization/en/translations.json').read_text(encoding='utf-8'))['entries']
    source = (ROOT / 'App/BrowserReceiverPage.swift').read_text(encoding='utf-8')
    html = source.split('private static let chineseHTML = Data(#"""', 1)[1].split('"""#', 1)[0].strip()
    replacements = {}
    for row in rows:
        if row['scope'] != 'browser':
            continue
        # The translation table is an upstream snapshot. Map only display text,
        # not JavaScript storage keys, protocol names or the archived evidence.
        zh, en = (re.split(r'\{\d+\}', row[lang].replace('CarWithin', 'MotoLink')) for lang in ('zh', 'en'))
        if len(zh) != len(en):
            raise ValueError('Browser translation parameter count differs: ' + row['zh'])
        replacements.update((z, e) for z, e in zip(zh, en) if CJK.search(z))
    for z, e in sorted(replacements.items(), key=lambda pair: -len(pair[0])):
        html = html.replace(z, e)
    if CJK.search(html):
        raise SystemExit('Untranslated browser text remains; review the browser translations.')
    return html.replace('lang="zh-CN"', 'lang="en"') + '\n'


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Verify the checked-in page without modifying it')
    args = parser.parse_args()
    output = ROOT / 'App/Localization/Receiver.en.html'
    page = render()
    if args.check:
        if output.read_text(encoding='utf-8') != page:
            parser.exit(1, 'Receiver.en.html is stale; run Tools/prepare_english_receiver.py.\n')
    else:
        output.write_text(page, encoding='utf-8')
