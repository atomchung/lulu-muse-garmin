# 噜噜 × Muse · Garmin 表盘

把水豚噜噜放进 Garmin 手表，由你自己的 Meta Muse 来说话。[English](#english)

<p><img src="docs/watch.jpg" width="300" alt="噜噜站在表盘里"> <img src="docs/question.jpg" width="300" alt="噜噜问：平安夜超级月亮，你还窝在家？"></p>

噜噜平时坐着打瞌睡，抬腕时醒来。Muse 可以让它说一句话，或问一个二选一的问题，你在手表上长按回答。

非官方同人作品，与角色权利方、Garmin、Meta 无关。

## 怎么装

整个过程由 AI 带着你做。在 Mac 或 Windows 电脑上打开 Claude Code 或 Codex，贴上这段话：

```text
请用 Git 下载 https://github.com/atomchung/lulu-muse-garmin ，照里面的 AGENTS.md 一步步带我把噜噜装到 Garmin 手表，并接上我的 Muse。需要我亲手做的事，一次只说一件。
```

AI 会部署你自己的中转服务、编译表盘，并检查每一步。这几件事要你亲手做：

1. 登录 Garmin 的 SDK Manager，下载你那款手表的设备文件。
2. 登录你自己的 Cloudflare 账号并同意授权。
3. 用 USB 接上手表，把 `LULU.PRG` 放进 `GARMIN/APPS`。
4. 把 `WristTools.py` 和 `Pair.txt` 交给你的 Muse，再告诉它手表上的六位数字。

## 需要什么

- 一台 Mac 或 Windows 电脑。
- 能用 Meta Muse 的地区和账号，而且你的 Muse 能执行 Python 3.11 和定时任务。
- 一个 Cloudflare 账号，免费方案就可以开始。
- 下面其中一款手表：

| 系列 | 型号 |
|---|---|
| Forerunner | 570 47 mm、965、970 |
| fēnix、epix | fēnix 8 47／51 mm、8 Pro 47 mm、9 47 mm、9 Pro 47 mm；epix Pro 51 mm |
| Venu | Venu 3、Venu 4 45 mm |
| 其他 | MARQ Gen 3、Descent Mk3i 51 mm、D2 Mach 2、D2 Mach 2 Pro、Approach S70 47 mm、Approach S72 47 mm |

## 目前状态

版本 0.3.5，早期试用。

- 只在 Forerunner 570 47 mm 真表上用过。其他型号能编译，还没在真表上试过。
- Windows 的脚本、中转服务和配对有自动测试。编译表盘和 USB 传文件还没有人在 Windows 上完整试过。
- 中转服务和配对在本机测过。部署脚本还没在全新的 Cloudflare 账号上完整跑过。
- 没有现成的安装文件，因为表盘里要写进你自己的服务地址。

## 隐私

- 对话、回答和配对存在你自己的 Cloudflare 数据库，作者看不到。你的 Muse 也会留一份对话记录。两边目前都不会自动删除，不用时照[移除步骤](AGENTS.md#remove)分别删掉。
- 步数和电量只显示在手表上，不会送出。
- 手表会送出：你选的答案、消息什么时候显示和收起、你什么时候跟噜噜打招呼、最近看到它在做什么。
- `LULU.PRG`、`WristTools.py` 和 `Pair.txt` 里有你的服务地址，不要公开。

## 授权

代码以 [MIT](LICENSE) 授权。**角色图不在 MIT 授权范围内**，没有取得权利方授权，见[角色图说明](docs/art.md)。

对话规则、Muse 工具和中转来自 [sidepal-muse-garmin](https://github.com/atomchung/sidepal-muse-garmin)。

---

## English

Lulu, a capybara, lives on your Garmin watch face and your own Meta Muse does the talking. It dozes until you raise your wrist. Muse can say a line or ask a question with two answers, and you hold one to reply.

Unofficial fan work. Not affiliated with the owner of the character, Garmin or Meta.

**Install.** An AI agent guides you. On a Mac or a Windows PC, open Claude Code or Codex and paste:

```text
Clone https://github.com/atomchung/lulu-muse-garmin and follow its AGENTS.md to put Lulu on my Garmin watch and connect my Muse, step by step. When I have to do something myself, ask for one thing at a time.
```

You sign in to Garmin's SDK Manager and to your own Cloudflare account, copy one file to the watch over USB, and give Muse two files and the six digits on the watch.

**Status.** 0.3.5, early. Worn only on a Forerunner 570 47 mm. The other watches in the table above compile and are untested on a wrist. The deploy script has not yet run from start to end on a new Cloudflare account. On Windows, the scripts, the relay and pairing are tested automatically; compiling the face and copying it over USB have not been tried there yet.

**Privacy.** Messages and answers are kept in your own Cloudflare database, and your Muse keeps a copy. Neither is deleted by itself; see [Remove](AGENTS.md#remove). Steps and battery never leave the watch.

**License.** Code is [MIT](LICENSE). The character art is not covered and was made without permission from its owner. See [the note on art](docs/art.md).
