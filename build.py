"""Build LULU.PRG for one watch, on a Mac or on Windows.

  python3 build.py fr965        on Windows: py build.py fr965

Without a name it builds for the Forerunner 570 47 mm. Needs the relay's address, which deploy.py writes.
"""
import os
from pathlib import Path
import re
from shutil import copy, copytree, which
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parent
WINDOWS = os.name == 'nt'
DATA = Path(os.environ['APPDATA']) if WINDOWS else Path.home()/'Library/Application Support'
CIQ = DATA/'Garmin/ConnectIQ'


def utf8():
    """Windows reads and writes text in another encoding unless Python is told not to."""
    if not sys.flags.utf8_mode:
        raise SystemExit(subprocess.run([sys.executable, '-X', 'utf8', *sys.argv]).returncode)


def runs(*command):
    try:
        return subprocess.run(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0
    except OSError:
        return False


def plain(path):
    """The path for Java. On Windows it cannot read letters from outside the system's language, so use the short name."""
    if WINDOWS and not str(path).isascii():
        from ctypes import create_unicode_buffer, windll
        short = create_unicode_buffer(32768)
        if windll.kernel32.GetShortPathNameW(str(path), short, len(short)) and short.value.isascii():
            return short.value
    return str(path)


def java():
    name = 'java.exe' if WINDOWS else 'java'
    places = [Path(os.environ['JAVA_HOME'])/'bin'/name] if os.environ.get('JAVA_HOME') else []
    places += [which('java'), '/opt/homebrew/opt/openjdk/bin/java', '/usr/local/opt/openjdk/bin/java']
    for place in places:
        if place and runs(str(place), '-version'):
            return str(place)
    raise SystemExit('Java is missing. Install version 17 or later: '
                     + ('winget install EclipseAdoptium.Temurin.21.JDK, then open a new terminal.' if WINDOWS
                        else 'brew install openjdk'))


def openssl():
    found = [which('openssl')]
    if which('git'):  # Git for Windows brings its own.
        home = Path(subprocess.run(['git', '--exec-path'], capture_output=True, text=True).stdout.strip())
        found += [folder/part/'openssl.exe' for folder in home.parents for part in ('usr/bin', 'mingw64/bin', 'bin')]
    for place in found:
        if place and runs(str(place), 'version'):
            return str(place)
    raise SystemExit('OpenSSL is missing. '+('Install Git for Windows, which includes it.' if WINDOWS
                                             else 'Install it: brew install openssl'))


def signing_key():
    """Your own key. An update has to be signed with the same one, so keep a copy."""
    key = Path(os.environ.get('SIGNING_KEY') or DATA/'Lulu/developer.der')
    if not key.is_file():
        tool = openssl()
        pem = subprocess.run([tool, 'genrsa', '4096'], check=True, capture_output=True).stdout
        der = subprocess.run([tool, 'pkcs8', '-topk8', '-inform', 'PEM', '-outform', 'DER', '-nocrypt'],
                             input=pem, check=True, capture_output=True).stdout
        if len(der) < 2000:
            raise SystemExit('OpenSSL did not make a signing key.')
        key.parent.mkdir(parents=True, exist_ok=True)
        with os.fdopen(os.open(key, os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, 'O_BINARY', 0), 0o600), 'wb') as file:
            file.write(der)
        print('Made your signing key. Keep a copy of', key)
    return key


def compile_face(device, out):
    """Compile for one watch into the file out."""
    devices = re.findall(r'product id="(\w+)"', (ROOT/'watchface/manifest.xml').read_text(encoding='utf-8'))
    if device not in devices:
        raise SystemExit(f'Lulu does not support {device}. See the list in README.md.')
    if not (ROOT/'watchface/source/Config.mc').is_file():
        raise SystemExit('No relay yet. Run deploy.py first.')
    if not (CIQ/'current-sdk.cfg').is_file():
        raise SystemExit("Install the Connect IQ SDK with Garmin's SDK Manager first.")
    if not (CIQ/'Devices'/device).is_dir():
        raise SystemExit(f"Download the device {device} in Garmin's SDK Manager first.")
    compiler = Path((CIQ/'current-sdk.cfg').read_text(encoding='utf-8').strip())/'bin/monkeybrains.jar'
    if not compiler.is_file():
        raise SystemExit("The Connect IQ SDK is not complete. Install it again with Garmin's SDK Manager.")
    program, key = java(), signing_key()
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as stage:  # The compiler leaves files beside its output.
        copytree(ROOT/'watchface', Path(stage)/'watchface')
        made = Path(plain(stage))/'LULU.PRG'
        done = subprocess.run([program, '-Xms1g', '-Dfile.encoding=UTF-8', '-Dapple.awt.UIElement=true',
                               '-classpath', plain(compiler), 'com.garmin.monkeybrains.Monkeybrains', '-r', '-l', '0',
                               '-f', str(Path(plain(stage))/'watchface/monkey.jungle'), '-d', device, '-y', plain(key), '-o', str(made)])
        if done.returncode or not made.is_file():
            raise SystemExit('The watch face was not built. The reason is above.')
        copy(made, out)


def main(device='fr57047mm'):
    compile_face(device, ROOT/'LULU.PRG')
    print(f'LULU.PRG is ready for {device}.')


if __name__ == '__main__':
    utf8()
    main(*sys.argv[1:2])
