"""Deploy your own relay to Cloudflare, then build the watch face and the tool for it, on a Mac or on Windows.

  python3 deploy.py fr965             with Lulu. On Windows: py deploy.py fr965
  python3 deploy.py fr965 jolly       with Jolly

Run it again to update. The database, the secret and the pairing stay.
"""
import json
from pathlib import Path
import re
import secrets
from shutil import which
import subprocess
import sys
import time
from urllib.request import Request, urlopen

import build

ROOT = Path(__file__).resolve().parent
RELAY = ROOT/'cloudflare'
NAME, EMPTY = 'lulu-relay', '00000000-0000-0000-0000-000000000000'


def install():
    npm = which('npm')
    if not which('node') or not npm:
        raise SystemExit('Node.js 22.12 or later is missing. Install it from https://nodejs.org')
    version = subprocess.run(['node', '--version'], capture_output=True, text=True).stdout.strip()
    if tuple(map(int, version.lstrip('v').split('.')[:2])) < (22, 12):
        raise SystemExit(f'Node.js {version} is too old. Install 22.12 or later from https://nodejs.org')
    subprocess.run([npm, 'ci', '--no-fund', '--no-audit'], cwd=RELAY, check=True)


def wrangler(*args, quiet=False, send=None):
    """Run Cloudflare's tool. Returns whether it worked and everything it said."""
    command = ['node', str(RELAY/'node_modules/wrangler/bin/wrangler.js'), *args]
    process = subprocess.Popen(command, cwd=RELAY, stdin=subprocess.PIPE if send else None, stdout=subprocess.PIPE,
                               stderr=subprocess.STDOUT, encoding='utf-8', errors='replace')
    if send:
        process.stdin.write(send)
        process.stdin.close()
    said = []
    for line in process.stdout:
        said.append(line)
        if not quiet:
            print(line, end='', flush=True)
    return process.wait() == 0, ''.join(said)


def need(*args, **options):
    ok, said = wrangler(*args, **options)
    if not ok:
        raise SystemExit((said if options.get('quiet') else '')+f'\nStopped at: wrangler {" ".join(args[:2])}')
    return said


def sign_in():
    if 'You are logged in' not in wrangler('whoami', quiet=True)[1]:
        login = ['node', str(RELAY/'node_modules/wrangler/bin/wrangler.js'), 'login',
                 '--scopes', 'account:read', 'user:read', 'workers_scripts:write', 'd1:write']
        subprocess.run(login, cwd=RELAY, check=True)


def database():
    """The first run makes the database. It never writes over something of the user's that has the same name."""
    config = RELAY/'wrangler.toml'
    text = config.read_text(encoding='utf-8')
    if EMPTY not in text:
        return
    exists, said = wrangler('deployments', 'list', '--name', NAME, quiet=True)
    if exists:
        raise SystemExit(f'Your Cloudflare account already has a Worker named {NAME}. Nothing was changed. '
                         'Find out what it is first.')
    if 'This Worker does not exist' not in said:
        raise SystemExit(said+f'\nCould not tell whether a Worker named {NAME} exists. Nothing was changed.')
    ids = set(re.findall(r'[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}', need('d1', 'create', NAME, '--no-update-config')))
    if len(ids) != 1:
        raise SystemExit('Find the database ID above and set database_id in cloudflare/wrangler.toml before retrying.')
    fresh = config.with_suffix('.new')
    fresh.write_text(text.replace(EMPTY, ids.pop()), encoding='utf-8', newline='\n')
    fresh.replace(config)


def publish():
    need('d1', 'execute', NAME, '--remote', '--file', 'schema.sql', '--yes')
    address = re.search(rf'https://{NAME}\.[A-Za-z0-9-]+\.workers\.dev', need('deploy'))
    # The secret signs every pairing, so it is made once. A failed look stops here instead of replacing it.
    if 'PAIRING_SECRET' not in need('secret', 'list', quiet=True):
        need('secret', 'put', 'PAIRING_SECRET', send=secrets.token_urlsafe(48))
    if not address:
        raise SystemExit('Cloudflare did not say the address of the relay.')
    return address[0]


def healthy(address):
    """A new address can take a while."""
    for _ in range(24):
        try:
            with urlopen(Request(address+'/healthz', headers={'User-Agent': 'LuluSetup/1.0'}), timeout=15) as answer:
                if json.load(answer)['ok']:
                    return
        except (OSError, ValueError, KeyError):
            pass
        time.sleep(5)
    raise SystemExit('The relay does not answer yet. Wait a few minutes and run this again.')


def main(device='fr57047mm', face='lulu'):
    install()
    sign_in()
    database()
    address = publish()
    healthy(address)
    subprocess.run([sys.executable, '-X', 'utf8', '-B', str(ROOT/'configure.py'), address], check=True)
    build.main(device, face)


if __name__ == '__main__':
    build.utf8()
    main(*sys.argv[1:3])
