#!/bin/bash
# Build LULU.PRG for one watch: ./Build.command fr965. Without a name it builds for the Forerunner 570 47 mm.
set -euo pipefail
cd "$(dirname "$0")"
device="${1:-fr57047mm}"
grep -q "\"$device\"" watchface/manifest.xml || { echo "Lulu does not support $device. See the list in README.md."; exit 1; }
if [ ! -f watchface/source/Config.mc ]; then echo "No relay yet. Run ./cloudflare/Deploy.command first."; exit 1; fi
ciq="$HOME/Library/Application Support/Garmin/ConnectIQ"
[ -f "$ciq/current-sdk.cfg" ] || { echo "Install the Connect IQ SDK with Garmin's SDK Manager first."; exit 1; }
[ -d "$ciq/Devices/$device" ] || { echo "Download the device $device in Garmin's SDK Manager first."; exit 1; }
[ -d /opt/homebrew/opt/openjdk/bin ] && export PATH="/opt/homebrew/opt/openjdk/bin:$PATH"
java -version >/dev/null 2>&1 || { echo "Java is missing. Install it, for example: brew install openjdk"; exit 1; }
# Your own signing key. An update has to be signed with the same one, so keep a copy.
key="${SIGNING_KEY:-$HOME/Library/Application Support/Lulu/developer.der}"
if [ ! -f "$key" ]; then
  mkdir -p "$(dirname "$key")"
  (umask 077; openssl genrsa 4096 2>/dev/null | openssl pkcs8 -topk8 -inform PEM -outform DER -nocrypt -out "$key")
fi
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -R watchface "$stage/"
"$(cat "$ciq/current-sdk.cfg")/bin/monkeyc" -r -l 0 -f "$stage/watchface/monkey.jungle" -d "$device" -y "$key" -o "$stage/LULU.PRG"
cp "$stage/LULU.PRG" LULU.PRG
echo "LULU.PRG is ready for $device."
