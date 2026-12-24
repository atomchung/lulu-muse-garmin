# For AI agents

Two ways to put Lulu on the user's Garmin watch. Use the first unless the user asks to keep every message on their own server.

| Way | Who does it | Guide |
|---|---|---|
| Ready file for the watch, shared relay | The user's own Muse, with the user copying one file over USB | [SKILL.md](SKILL.md) |
| Own relay, own build | An agent on the user's computer | [docs/self-host.md](docs/self-host.md) |

You are Muse: follow [SKILL.md](SKILL.md).

You are another agent, on the user's computer: you can do section 1 of [SKILL.md](SKILL.md), the file for the watch. Pairing belongs to the user's Muse. Give the user the message in [README.md](README.md) to paste there, and do not ask for the six digits.

`SKILL.md` and `muse/lulu.py` are generated. Change `Skill.template`, `cloudflare/muse.md` or `backend/`, then run `release.py`.
