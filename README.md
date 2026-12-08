# claude-rc

讓 Claude Code 的 [Remote Control](https://code.claude.com/docs/en/remote-control) 在 Mac 上常駐，從桌面 App、手機或 claude.ai 隨時連進來工作。

直接執行 `claude remote-control` 會占用一個終端機，視窗關掉、程式當掉或重開機後就斷線。`claude-rc` 把它交給 macOS 內建的 launchd 管理：

- 不占終端機
- 程式掛掉會自動重啟
- 登入 macOS 後自動啟動

## 安裝

需求：

- macOS
- [Claude Code](https://code.claude.com/docs) v2.1.238 以上，並以 claude.ai 訂閱帳號登入（API key 不能用 Remote Control）
- Xcode Command Line Tools，沒有的話執行 `xcode-select --install`

```bash
git clone https://github.com/VagrantPi/claude-rc.git ~/claude-rc
cd ~/claude-rc
./install.sh
```

`install.sh` 會在 `~/.local/bin` 建立連結，所以安裝後不要刪除或搬動這個資料夾。搬動了就重跑一次 `./install.sh`。

第一次使用前，確認已登入並啟用過 Remote Control：

```bash
claude auth login
cd ~/my-project
claude remote-control   # 依提示回答 y，連線成功後按 Ctrl+C
```

### 更新

```bash
cd ~/claude-rc && git pull
```

更新不會影響執行中的服務。要套用新設定，對該專案重跑一次 `claude-rc up`（或 `resume`）。

### 移除

先用 `claude-rc ls` 列出所有服務，逐一執行 `claude-rc down <目錄或 id>`，再刪除連結：

```bash
rm ~/.local/bin/claude-rc
```

## 快速開始

1. 在要使用的 Mac 上啟用一個專案：

   ```bash
   claude-rc up ~/my-project
   ```

2. 在桌面 App 的環境選單，選「Remote Control」底下的這台 Mac，再選資料夾。用手機或 claude.ai/code 時，直接從 session 列表打開。
3. 送出訊息，就會在這台 Mac 的該目錄開始工作。

## 指令

### 常駐一個專案目錄（平常用這個）

| 指令 | 作用 |
|---|---|
| `claude-rc up [目錄] [--name 名稱]` | 啟用，並設為登入後自動啟動；重跑會更新設定並重啟 |
| `claude-rc down [目錄]` | 停止，並取消自動啟動 |
| `claude-rc restart [目錄]` | 重啟 |
| `claude-rc logs [目錄]` | 追蹤日誌，按 `Ctrl+C` 離開 |
| `claude-rc ls` | 列出所有服務與狀態 |

目錄省略時，就是目前所在的目錄。

### 常駐一段舊對話

| 指令 | 作用 |
|---|---|
| `claude-rc resume <id> [--name 名稱]` | 在背景接續這段對話，並開啟 Remote Control |
| `claude-rc attach <id>` | 看它的畫面，按 `Ctrl+A` 再按 `D` 離開，不會停止 |
| `claude-rc restart <id>` | 重啟 |
| `claude-rc down <id>` | 停用，對話紀錄會保留 |

第一次 `resume` 後建議先 `attach` 看一眼，太久或太長的對話可能有提示在等你回答。

### 該用哪一個？

- **`up`**：一個服務就能開很多 session，大部分情況用這個。
- **`resume`**：需要某段舊對話的完整脈絡時才用。每段對話各占一個程序，可能用到幾百 MB 記憶體。

## 怎麼找 session id

`resume` 用的是**本機 session id**，格式像 `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`。網址裡 `session_` 開頭的是雲端 id，不能用。

對話紀錄放在 `~/.claude/projects/`，資料夾名稱是專案路徑，英數字以外的字元都換成 `-`。在專案目錄執行下面這行，由新到舊列出對話，檔名去掉 `.jsonl` 就是 id：

```bash
ls -lt ~/.claude/projects/"$(pwd | LC_ALL=en_US.UTF-8 sed 's/[^A-Za-z0-9]/-/g')"/*.jsonl | head
```

想先看內容再挑，可以在專案目錄執行 `claude --resume` 瀏覽。

## 運作方式

每個服務是一個 LaunchAgent，設定了 `RunAtLoad`（登入後啟動）和 `KeepAlive`（結束後重啟，連續失敗時間隔約 30 秒）。

- `up` 執行 `claude remote-control --spawn same-dir`
- `resume` 執行 `claude --resume <id> --remote-control`，並用 `screen` 提供它需要的終端機

| 位置 | 內容 |
|---|---|
| `~/Library/LaunchAgents/com.<使用者>.claude-rc.*.plist` | 服務設定 |
| `~/Library/Logs/claude-rc/` | 日誌 |

## 限制

- 停機太久可能接不回原本的 session。官方說明是約 4 小時內有效，超過就可能開新的。
- 要登入 macOS 後才會啟動。想在重開機後無人操作也能恢復，需要開啟自動登入，並讓 Mac 不要睡眠。
- 不支援家目錄 `~`，因為 Claude Code 不會保存家目錄的信任設定。
- 同一個目錄不要再另外手動執行 `claude remote-control`，否則停止後 session 可能不會保留。
- Claude Code 預設約 30 天會清掉本機對話紀錄，清掉後就無法 `resume`。

## 疑難排解

| 狀況 | 處理方式 |
|---|---|
| 顯示「目錄尚未信任」 | 在終端機執行 `claude-rc up <目錄>`，依提示回答 `y`，連線成功後按 `Ctrl+C` |
| 一直連不上 | 用 `claude-rc logs <目錄>` 看原因。登入過期就執行 `claude auth login`，再 `claude-rc restart <目錄>` |
| `resume` 後遠端看不到 | 用 `claude-rc attach <id>` 看是否有提示在等回答 |
| 找不到 `node` 等工具 | 服務用的是啟用當時的 PATH。換過 Node 版本後，重跑一次 `up` 或 `resume` |
| 重跑 `up` 後名稱變了 | 自訂名稱不會沿用，要再帶一次 `--name` |
| macOS 升級後沒有自動啟動 | 用 `claude-rc ls` 檢查，沒起來就 `claude-rc restart <目錄>`，或再重開機一次 |

## 安全提醒

- 啟用後，**能登入你 Claude 帳號的人，就能操作這台 Mac**。請保護好帳號，不用的服務記得 `down`。
- `claude-rc` 不會指定權限模式，一律沿用你的 Claude Code 設定。不建議為常駐服務開啟 `bypassPermissions`。
