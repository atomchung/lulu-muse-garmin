# 噜噜 × Muse · Garmin 表盘

把水豚噜噜放进 Garmin 手表，由你自己的 Meta Muse 来说话。[English](#english)

<p><img src="docs/watch.jpg" width="300" alt="噜噜站在表盘里"> <img src="docs/question.jpg" width="300" alt="噜噜问：平安夜超级月亮，你还窝在家？"></p>

噜噜平时坐着打瞌睡，抬腕时醒来。Muse 可以让它说一句话，或问一个二选一的问题，你在手表上长按回答。

非官方同人作品，与角色权利方、Garmin、Meta 无关。

## 怎么装

把这段话贴给你的 Muse，它会一步步带着你做：

```text
请用 Git 下载 https://github.com/atomchung/lulu-muse-garmin ，照里面的 SKILL.md 把噜噜装到我的 Garmin 手表，并和你配对。需要我亲手做的事，一次只说一件。
```

你要亲手做三件事：

1. 下载你那款手表的文件，用 USB 放进手表的 `GARMIN/APPS`。Mac 要先装免费的 [OpenMTP](https://openmtp.ganeshrvel.com/)，Windows 不用。
2. 在手表上把表盘换成噜噜。
3. 长按泡泡，把手表上的六位数字告诉 Muse。

之后 1 到 5 分钟内，噜噜会在手表上说「配对好了！」，看到就完成了。

开始前先准备好：

- 一台 Mac 或 Windows 电脑，和一条能传数据的 USB 线。只有手机装不了。
- 手机上的 Garmin Connect 已经连上手表。噜噜靠它上网，配对和聊天时手机要在附近。
- 能用 Meta Muse 的地区和账号。没有 Muse 也能装，噜噜会动，但不会说话。它提示配对时不用理它，抬腕约二十次后就不再提示。

用 Claude Code、Codex 这类电脑上的 agent 时，它能帮你下载文件、带你放进手表，配对仍要由 Muse 来做。

**移除**：先跟 Muse 说「删掉噜噜的全部资料」，再把手表换成别的表盘，从表盘列表里移除噜噜。

## 支持的手表

| 手表 | 文件 |
|---|---|
| Forerunner 570 47 mm | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-fr57047mm.prg) |
| Forerunner 965 | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-fr965.prg) |
| Forerunner 970 | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-fr970.prg) |
| fēnix 8 47／51 mm | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-fenix847mm.prg) |
| fēnix 8 Pro 47 mm | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-fenix8pro47mm.prg) |
| fēnix 9 47 mm | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-fenix947mm.prg) |
| fēnix 9 Pro 47 mm | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-fenix9pro47mm.prg) |
| epix Pro (Gen 2) 51 mm | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-epix2pro51mm.prg) |
| Venu 3 | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-venu3.prg) |
| Venu 4 45 mm | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-venu445mm.prg) |
| MARQ Gen 3 | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-marq3.prg) |
| Descent Mk3i 51 mm | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-descentmk351mm.prg) |
| D2 Mach 2 | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-d2mach2.prg) |
| D2 Mach 2 Pro | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-d2mach2pro.prg) |
| Approach S70 47 mm | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-approachs7047mm.prg) |
| Approach S72 47 mm | [下载](https://github.com/atomchung/lulu-muse-garmin/releases/latest/download/LULU-approachs7247mm.prg) |

不在表里的型号请不要装。

## 目前状态

版本 0.4.0，早期试用。

- 手表上一句话最多 20 个字，每个答案最多 3 个字。
- 只在 Forerunner 570 47 mm 真表上用过。其他型号能编译，还没在真表上试过。
- 大家共用一个免费的中转服务，容量有限。用的人太多时，消息可能会晚到或收不到。

## 隐私

- 你和 Muse 在手表上的对话、你的回答和配对，会经过作者管理的 Cloudflare 服务并存在那里。作者技术上看得到，请不要在手表上聊敏感的事。
- 步数和电量只显示在手表上，不会送出。
- 手表会送出：你选的答案、消息什么时候显示和收起、你有没有长按表示看过、你什么时候跟噜噜打招呼、当天长按了它几次。
- 对话不会自动删除。想删除时跟 Muse 说「删掉噜噜的全部资料」，中转服务上的配对和对话会一起删掉。Cloudflare 的数据库备份最多再保留 30 天。
- 不想让对话经过作者的服务，可以[自己架一份](docs/self-host.md)，需要一些开发工具。

## 授权

代码以 [MIT](LICENSE) 授权。**角色图不在 MIT 授权范围内**，没有取得权利方授权，见[角色图说明](docs/art.md)。

对话规则、Muse 工具和中转跟金鱼表盘 Sidepal 用同一套代码，在这里一样以 MIT 授权。

---

## English

Lulu, a capybara, lives on your Garmin watch face and your own Meta Muse does the talking. It dozes until you raise your wrist. Muse can say a line or ask a question with two answers, and you hold one to reply.

Unofficial fan work. Not affiliated with the owner of the character, Garmin or Meta.

**Install.** Paste this to your Muse. It guides you one step at a time:

```text
Clone https://github.com/atomchung/lulu-muse-garmin and follow its SKILL.md to put Lulu on my Garmin watch and pair it with you. When I have to do something myself, ask for one thing at a time.
```

You do three things yourself:

1. Download the file for your watch from the [table above](#支持的手表) and copy it into `GARMIN/APPS` over USB. A Mac needs the free [OpenMTP](https://openmtp.ganeshrvel.com/) for this, Windows does not. If your watch is not in the table, do not install another watch's file.
2. Choose Lulu as the watch face.
3. Hold the speech bubble and tell Muse the six digits on the watch.

Within about five minutes Lulu says "Paired with Muse!" on the watch. Then it is done.

You need a Mac or a Windows PC, a USB cable that carries data, Garmin Connect on a phone that is connected to the watch and stays near it, and a Meta Muse account in a region where Muse is available. Without Muse, Lulu moves but does not talk. Ignore it when it asks to be paired, and after about twenty raises it stops asking.

An agent on your computer, such as Claude Code or Codex, can download the file and guide you through the copy. Pairing is still done by your Muse.

**Remove.** Ask Muse to delete everything of Lulu's, switch to another watch face, then remove Lulu from the list of faces on the watch.

**Status.** 0.4.0, early. Worn only on a Forerunner 570 47 mm. The other watches compile and are untested on a wrist. A message has at most 20 characters and an answer at most 3. Everyone shares one free relay with limited capacity, so messages can be late or missing when it is busy.

**Privacy.** Messages, answers and the pairing pass through and stay on a Cloudflare service run by the author, who could technically read them. Do not talk about sensitive things on the watch. The watch reports your answers, when a message was shown and hidden, whether you held it to mark it read, when you greeted Lulu, and how often you held it that day. Steps and battery never leave the watch. Ask Muse to delete everything of Lulu's and it is removed from the service; Cloudflare's database backups can keep it up to 30 more days. To keep messages to yourself, [run your own relay](docs/self-host.md).

**License.** Code is [MIT](LICENSE). The character art is not covered and was made without permission from its owner. See [the note on art](docs/art.md).
