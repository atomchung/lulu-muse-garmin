"""Check the setup on this computer without a Cloudflare account, Garmin's tools or a watch.

  python3 -X utf8 tests/check.py

Works on a copy in a folder with a space and Chinese in its name. Needs Node.js, OpenSSL and a JDK. The compiler is a
stand-in that only shows it was called correctly: whether the watch face compiles is not checked here.
"""
from hashlib import sha256
from importlib import reload
import json
import os
from pathlib import Path
import secrets
from shutil import copytree, ignore_patterns, which
import subprocess
import sys
import tempfile
import time
from urllib.error import HTTPError
from urllib.request import Request, urlopen

HOME = Path(__file__).resolve().parents[1]
FAKE = '''package com.garmin.monkeybrains;
public class Monkeybrains { public static void main(String[] a) throws Exception {
  String out = null, jungle = null, key = null;
  for (int i = 0; i < a.length - 1; i++) { if (a[i].equals("-o")) out = a[i+1]; if (a[i].equals("-f")) jungle = a[i+1]; if (a[i].equals("-y")) key = a[i+1]; }
  if (!new java.io.File(jungle).isFile()) throw new Exception("no jungle");
  java.security.KeyFactory.getInstance("RSA").generatePrivate(new java.security.spec.PKCS8EncodedKeySpec(java.nio.file.Files.readAllBytes(java.nio.file.Path.of(key))));
  java.nio.file.Files.writeString(java.nio.file.Path.of(out), "built"); } }'''


def stops(call, words):
    try:
        call()
    except SystemExit as stop:
        assert words in str(stop), stop
        return
    raise AssertionError('Did not stop: '+words)


def post(url, body):
    request = Request(url, json.dumps(body).encode(), {'content-type': 'application/json', 'User-Agent': 'LuluSetup/1.0'})
    with urlopen(request, timeout=20) as answer:
        return json.load(answer)


def deploying(deploy, build, root):
    """Every way a deployment can go, with Cloudflare's answers made up."""
    config, clean = root/'cloudflare/wrangler.toml', (root/'cloudflare/wrangler.toml').read_bytes()
    real, calls, built = deploy.wrangler, [], []
    answers = {}

    def pretend(*args, quiet=False, send=None):
        calls.append(args[:2])
        if send:
            assert len(send) > 40
        return answers.get(args[:2], (True, ''))
    deploy.wrangler, deploy.install, deploy.healthy = pretend, lambda: None, lambda address: None
    main, build.main = build.main, lambda *asked: built.append(asked)
    good = {('whoami',): (True, 'You are logged in'), ('deployments', 'list'): (False, 'This Worker does not exist on your account.'),
            ('d1', 'create'): (True, 'database_id = "11111111-2222-3333-4444-555555555555"'),
            ('deploy',): (True, 'https://lulu-relay.someone.workers.dev'), ('secret', 'list'): (True, '[]')}

    answers.update(good)
    answers[('deployments', 'list')] = (True, 'Created: today')
    stops(lambda: deploy.main('fr965'), 'already has a Worker')
    answers[('deployments', 'list')] = (False, 'fetch failed')
    stops(lambda: deploy.main('fr965'), 'Could not tell')
    assert config.read_bytes() == clean and ('d1', 'create') not in calls and ('deploy',) not in calls

    answers.update(good)
    deploy.main('fr965')
    assert built == [('fr965', 'lulu')] and b'11111111-2222' in config.read_bytes() and ('secret', 'put') in calls
    calls.clear()
    answers[('secret', 'list')] = (True, '[{"name":"PAIRING_SECRET"}]')
    deploy.main('fr965', 'jolly')
    assert built[1:] == [('fr965', 'jolly')]
    assert not {('secret', 'put'), ('d1', 'create')} & set(calls)
    answers[('secret', 'list')] = (False, 'fetch failed')
    stops(lambda: deploy.main('fr965'), 'Stopped at')
    assert ('secret', 'put') not in calls
    deploy.wrangler, build.main = real, main
    config.write_bytes(clean)

    tool, letter = (root/'WristTools.py').read_bytes(), (root/'Pair.txt').read_text(encoding='utf-8')
    assert sha256(tool).hexdigest() in letter and b'\r' not in tool
    for face, folder in build.faces().items():
        assert f'lulu-relay.someone.workers.dev/{face}"' in (folder/'source/Config.mc').read_text(encoding='utf-8')


def building(build, root):
    """The build, up to the compiler."""
    ciq, sdk = build.CIQ, root.parent/'SDK 測試'
    stops(lambda: build.main('nokia3310'), 'does not support')
    stops(lambda: build.main('fr265s'), 'Lulu does not support')
    stops(lambda: build.main('fr965', 'sidepal'), 'There is no sidepal')
    stops(lambda: build.main('fr965'), 'Install the Connect IQ SDK')
    (sdk/'bin').mkdir(parents=True)
    ciq.mkdir(parents=True)
    (ciq/'current-sdk.cfg').write_text(str(sdk), encoding='utf-8')
    stops(lambda: build.main('fr965'), 'Download the device')
    (ciq/'Devices/fr965').mkdir(parents=True)
    source = sdk/'com/garmin/monkeybrains/Monkeybrains.java'
    source.parent.mkdir(parents=True)
    source.write_text(FAKE)
    jdk = str(Path(build.java()).parent)  # A Mac without a JDK in its path still has a javac there that does nothing.
    subprocess.run([which('javac', path=jdk) or which('javac'), '-d', 'classes', str(source.relative_to(sdk))], cwd=sdk, check=True)
    subprocess.run([which('jar', path=jdk) or which('jar'), 'cf', 'bin/monkeybrains.jar', '-C', 'classes', '.'], cwd=sdk, check=True)
    build.main('fr965')
    assert (root/'LULU.PRG').read_text() == 'built'
    key = (build.DATA/'Lulu/developer.der').read_bytes()
    build.main('fr965')
    (ciq/'Devices/fr265s').mkdir()
    build.main('fr265s', 'jolly')
    assert (root/'JOLLY.PRG').read_text() == 'built'
    assert key == (build.DATA/'Lulu/developer.der').read_bytes(), 'The signing key changed'


def pairing(deploy, root):
    """The real relay on this computer: a watch and Muse find each other."""
    deploy.install()
    assert deploy.wrangler('--version', quiet=True)[0]
    (root/'cloudflare/.dev.vars').write_text('PAIRING_SECRET='+secrets.token_urlsafe(48))
    deploy.need('d1', 'execute', deploy.NAME, '--local', '--file', 'schema.sql', '--yes', quiet=True)
    server = subprocess.Popen(['node', 'node_modules/wrangler/bin/wrangler.js', 'dev', '--local', '--port', '8798'],
                              cwd=root/'cloudflare', stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        base = 'http://127.0.0.1:8798'
        for _ in range(60):
            try:
                urlopen(base+'/healthz', timeout=5).close()
                break
            except OSError:
                time.sleep(1)
        for name in ('Lulu', 'Jolly'):
            assert json.load(urlopen(f'{base}/{name.lower()}/face.json', timeout=20))['face']['target'] == name
        assert 'jolly' in urlopen(base+'/faces.json', timeout=20).read().decode()  # How the tool finds the other one.
        token = post(base+'/lulu/v1/muse/link', dict(code='482913'))['agentToken']
        assert post(base+'/lulu/v1/muse/watch/pair/poll', dict(code='482913', deviceSecret='v'+secrets.token_hex(16)))['credential']
        try:
            urlopen(base+'/lulu/v1/muse/capabilities', timeout=20)
            raise AssertionError('The relay answered without a credential')
        except HTTPError as error:
            assert error.code == 401
        mine = dict(authorization='Bearer '+token)
        assert json.load(urlopen(Request(base+'/lulu/v1/muse/pair', headers=mine, method='DELETE'), timeout=20)) == {'deleted': True}
        try:
            urlopen(Request(base+'/lulu/v1/muse/capabilities', headers=mine), timeout=20)
            raise AssertionError('The pairing still works after it was deleted')
        except HTTPError as error:
            assert error.code == 401
    finally:
        if os.name == 'nt':
            subprocess.run(['taskkill', '/F', '/T', '/PID', str(server.pid)], capture_output=True)
        else:
            server.terminate()
        server.wait()


def main():
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        root = Path(folder)/'Lulu 嚕嚕'
        copytree(HOME, root, ignore=ignore_patterns('.git', 'node_modules', '.wrangler', '.dev.vars', 'Config.mc', '*.PRG',
                                                    'WristTools.py', 'Pair.txt'))
        sys.path.insert(0, str(root))
        import build
        import deploy
        build.DATA = Path(folder)/'App Data 資料'
        build.CIQ = build.DATA/'Garmin/ConnectIQ'
        os.environ.pop('SIGNING_KEY', None)
        stops(lambda: build.main('fr965'), 'No relay yet')
        deploying(deploy, build, root)
        building(build, root)
        print('ok  deploy and build')
        pairing(reload(deploy), root)
        print('ok  relay and pairing')


if __name__ == '__main__':
    main()
