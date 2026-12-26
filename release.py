"""For the maintainer: what a wearer and their Muse get, for the relay that everyone shares.

  python3 release.py https://RELAY [OUTPUT_FOLDER]

Writes muse/lulu.py and SKILL.md. With OUTPUT_FOLDER it also compiles every face for all of its watches into it. Always
sign a face with the same key (SIGNING_KEY_LULU, SIGNING_KEY_JOLLY), or nobody can update.
"""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path
import os
import sys
import tempfile

import build
import configure

ROOT = Path(__file__).resolve().parent


def compiled(device, out, face):
    """Several compilers at a time can run out of memory, so one that fails gets a second try."""
    try:
        build.compile_face(device, out, face)
    except SystemExit:
        build.compile_face(device, out, face)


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
    wanted = [(device, face) for face in build.faces() for device in sorted(build.devices(face))]
    for face in build.faces():
        if not Path(os.environ.get('SIGNING_KEY_'+face.upper(), '')).is_file():  # Or the build would make a new one.
            raise SystemExit(f'Set SIGNING_KEY_{face.upper()} to the key that signed the earlier files of this face.')
    with tempfile.TemporaryDirectory(dir=folder) as made, ThreadPoolExecutor(4) as pool:  # All of them, or none.
        files = [Path(made)/f'{face.upper()}-{device}.prg' for device, face in wanted]
        list(pool.map(compiled, [device for device, _ in wanted], files, [face for _, face in wanted]))
        sums = ''.join(f'{sha256(file.read_bytes()).hexdigest()}  {file.name}\n' for file in files)
        for old in [old for face in build.faces() for old in folder.glob(face.upper()+'-*.prg')]:
            old.unlink()
        for file in files:
            file.replace(folder/file.name)
    (folder/'SHA256SUMS.txt').write_text(sums, **configure.PLAIN)
    print(len(files), 'files in', folder)


if __name__ == '__main__':
    build.utf8()
    if len(sys.argv) not in (2, 3):
        raise SystemExit(__doc__)
    main(*sys.argv[1:])
