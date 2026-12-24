#!/bin/bash
# Deploy your own relay, then build the face and the tool for it: ./cloudflare/Deploy.command fr965. Run it again to update.
set -euo pipefail
cd "$(dirname "$0")"
npm ci --no-fund --no-audit
wrangler=./node_modules/.bin/wrangler
if ! "$wrangler" whoami 2>&1 | grep -qi 'logged in'; then
  "$wrangler" login --scopes account:read user:read workers_scripts:write d1:write
fi
if grep -q '00000000-0000-0000-0000-000000000000' wrangler.toml; then
  # The first run. Never write over something of the user's that has the same name.
  if "$wrangler" deployments list --name lulu-relay >/dev/null 2>&1; then
    echo "Your Cloudflare account already has a Worker named lulu-relay. Nothing was changed. Find out what it is first."
    exit 1
  fi
  "$wrangler" d1 create lulu-relay --no-update-config | tee create.log
  python3 - <<'PY'
from pathlib import Path
import re
p=Path('wrangler.toml')
ids=set(re.findall(r'[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}',Path('create.log').read_text()))
if len(ids)!=1: raise SystemExit('Check the database ID in create.log and set database_id in wrangler.toml before retrying.')
p.write_text(p.read_text().replace('00000000-0000-0000-0000-000000000000',ids.pop()))
PY
fi
"$wrangler" d1 execute lulu-relay --remote --file schema.sql --yes
"$wrangler" deploy | tee deploy.log
# The secret signs every pairing, so it is made once. A failed look stops here instead of replacing it.
secrets=$("$wrangler" secret list)
if ! grep -q PAIRING_SECRET <<<"$secrets"; then
  python3 -c 'import secrets;print(secrets.token_urlsafe(48),end="")' | "$wrangler" secret put PAIRING_SECRET
fi
origin=$(grep -Eo 'https://lulu-relay\.[a-zA-Z0-9-]+\.workers\.dev' deploy.log | head -1)
test -n "$origin"
curl --retry 24 --retry-delay 5 --retry-all-errors -fsS "$origin/healthz" | python3 -c 'import json,sys;assert json.load(sys.stdin)["ok"]'
cd ..
python3 -B configure.py "$origin"
./Build.command "${1:-fr57047mm}"
