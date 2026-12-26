"""For the maintainer: what a wearer and their Muse get, for the relay that everyone shares.

  python3 release.py https://RELAY [OUTPUT_FOLDER]

Writes muse/lulu.py and SKILL.md. With OUTPUT_FOLDER it also compiles the face for every watch into it. Always sign with
the same key (SIGNING_KEY), or nobody can update.
"""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path
import re
import sys
import tempfile

import build
import configure

ROOT = Path(__file__).resolve().parent


def main(address, folder=None):
    configure.main(address)
    (ROOT/'WristTools.py').replace(ROOT/'muse/lulu.py')
    skill = (ROOT/'Skill.template').read_text(encoding='utf-8').replace('{{RULES}}', configure.rules())
    (ROOT/'SKILL.md').write_text(skill, **configure.PLAIN)
    (ROOT/'Pair.txt').unlink()
    if folder is None:
        return
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    devices = re.findall(r'product id="(\w+)"', (ROOT/'watchface/manifest.xml').read_text(encoding='utf-8'))
    build.signing_key()
    with tempfile.TemporaryDirectory(dir=folder) as made, ThreadPoolExecutor(4) as pool:  # All of them, or none.
        files = [Path(made)/f'LULU-{device}.prg' for device in sorted(devices)]
        list(pool.map(build.compile_face, sorted(devices), files))
        sums = ''.join(f'{sha256(file.read_bytes()).hexdigest()}  {file.name}\n' for file in files)
        for old in folder.glob('LULU-*.prg'):
            old.unlink()
        for file in files:
            file.replace(folder/file.name)
    (folder/'SHA256SUMS.txt').write_text(sums, **configure.PLAIN)
    print(len(devices), 'watches in', folder)


if __name__ == '__main__':
    build.utf8()
    if len(sys.argv) not in (2, 3):
        raise SystemExit(__doc__)
    main(*sys.argv[1:])
