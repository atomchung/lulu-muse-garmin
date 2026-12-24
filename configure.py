"""Point the watch face and the tool for Muse at your relay, and write what you give to Muse.

  python3 -B configure.py https://RELAY            your own relay, from deploy.py
  python3 -B configure.py https://RELAY/lulu      the same, or a relay that several faces share

Writes watchface/source/Config.mc, WristTools.py and Pair.txt. They hold the address of the relay and stay out of Git.
"""
from hashlib import sha256
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parent
PLAIN = dict(encoding='utf-8', newline='\n')  # The same bytes on Windows, or the SHA256 in Pair.txt would be wrong.
sys.path.insert(0, str(ROOT/'backend'))
from build import utf8  # noqa: E402
from wink_muse import FACE  # noqa: E402
from wrist_core import check_face  # noqa: E402
from wrist_pack import assemble  # noqa: E402


def rules():
    """How to talk on the watch: the same text for every face, from Wrist Core."""
    text = (ROOT/'cloudflare/muse.md').read_text(encoding='utf-8')
    start, end = '## 每輪\n', '\n指令的完整說明'
    if text.count(start) != 1 or text.count(end) != 1:
        raise SystemExit('Review configure.py: cloudflare/muse.md has other headings now.')
    return text[text.index(start):text.index(end)].strip()


def main(address):
    name = check_face(FACE)['target'].lower()
    url = address.rstrip('/').removesuffix('/'+name)+'/'+name
    if not re.fullmatch(r'https://[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+/'+name, url):
        raise SystemExit('Give the https address of the relay, without a path, a port or credentials.')
    (ROOT/'watchface/source/Config.mc').write_text(f'// The relay this watch talks to.\n(:background) const BASE_URL = "{url}";\n', **PLAIN)
    tool = assemble(dict(url=url, ref=FACE['ref'], face=FACE))
    (ROOT/'WristTools.py').write_text(tool, **PLAIN)
    letter = (ROOT/'Pair.template').read_text(encoding='utf-8')
    (ROOT/'Pair.txt').write_text(letter.replace('{{SHA256}}', sha256(tool.encode()).hexdigest()).replace('{{RULES}}', rules()), **PLAIN)
    print('Wrote watchface/source/Config.mc, WristTools.py and Pair.txt for', url)


if __name__ == '__main__':
    utf8()
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    main(sys.argv[1])
