"""Delete this wearer's pairing with one watch face and everything said on it from the relay. It cannot be undone.

  python3 -B muse/forget.py yes             Lulu
  python3 -B muse/forget.py yes jolly       Jolly
"""
import sys

import lulu

if sys.argv[1:2] != ['yes'] or len(sys.argv) > 3:
    raise SystemExit(__doc__)
name, known = (sys.argv[2:] or ['lulu'])[0], lulu.entries()
if name not in known or not (client := lulu.face_client(known[name])).KEY.is_file():
    raise SystemExit(f'This Muse is not paired with {name}, so there is nothing it may delete.')
if client.call('/pair', 'DELETE') != {'deleted': True}:
    raise SystemExit('The relay did not confirm. Nothing was removed here.')
client.KEY.unlink()
print('Deleted from the relay. Still on this computer:', client.HOME, 'and', lulu.ROOT)
