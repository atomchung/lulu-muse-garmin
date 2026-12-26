# For AI agents

This repo has two watch faces: Jolly in `jolly/watchface/` and Lulu in `watchface/`. They share the relay and the tool for Muse.

Two ways to put one on the user's Garmin watch. Use the first unless the user asks to keep every message on their own server.

| Way | Who does it | Guide |
|---|---|---|
| Ready file for the watch, shared relay | The user's own Muse, with the user copying one file over USB | [SKILL.md](SKILL.md) |
| Own relay, own build | An agent on the user's computer | [docs/self-host.md](docs/self-host.md) |

You are Muse: follow [SKILL.md](SKILL.md).

You are another agent, on the user's computer: you can do section 1 of [SKILL.md](SKILL.md), the file for the watch. Pairing belongs to the user's Muse. Give the user the message in [README.md](README.md) to paste there, and do not ask for the six digits.

If the user only has a phone, or their watch is not in the table in [README.md](README.md#支持的手表), say so and stop.

`SKILL.md` and `muse/lulu.py` are generated. Change `Skill.template`, `cloudflare/muse.md` or `backend/`, then run `release.py`. `cloudflare/muse.md` comes from another project: only its section 每輪 is used here, and the paths in the rest of it do not exist in this repo.

`watchface/`, `jolly/watchface/`, `backend/` and in `cloudflare/` the files `worker.mjs`, `schema.sql`, `faces.mjs`, `muse.md` and `core.json` are copies that the maintainer replaces with every update. A change made only here is lost then: say so, and propose it as an issue.
