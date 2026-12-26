# 中转服务

手表和 Muse 都只跟这个服务沟通。它是一个 Cloudflare Worker 加一个 D1 数据库，放在你自己的账号里。部署步骤见 [self-host.md](../docs/self-host.md#3-relay-and-watch-face)。

- 手表产生十分钟有效的六位码，Muse 用它换到自己的凭证。手表和 Muse 的凭证分开验证。
- 数据库会保留问答内容，没有自动删除。`DELETE /lulu/v1/muse/pair` 会删掉一组配对和它的全部对话，要用 Muse 的凭证。
- 按这份说明架的服务是给你自己用的。要开放给别人，你就得负责他们的资料。
- 第一次部署会产生随机的 `PAIRING_SECRET` 并存进 Cloudflare。不要换掉它，否则新的配对可能会出错。换掉它也不会撤销已有的配对。
- `GET /lulu/face.json` 和 `GET /jolly/face.json` 公开两款表盘会的动作，不需要凭证，里面没有个人资料。
- `wrangler.toml` 部署后会写入你的数据库 ID。
