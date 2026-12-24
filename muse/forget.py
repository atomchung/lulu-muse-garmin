"""Delete this wearer's pairing and everything said from the relay. It cannot be undone.

  python3 -B muse/forget.py yes
"""
import sys

import lulu

if sys.argv[1:] != ['yes']:
    raise SystemExit(__doc__)
client = lulu.face_client(lulu.HOME_ENTRY)
if not client.KEY.is_file():
    raise SystemExit('This Muse is not paired with Lulu, so there is nothing it may delete.')
if client.call('/pair', 'DELETE') != {'deleted': True}:
    raise SystemExit('The relay did not confirm. Nothing was removed here.')
client.KEY.unlink()
print('Deleted from the relay. Still on this computer:', client.HOME, 'and', lulu.ROOT)
