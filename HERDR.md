# 在 herdr 裡派工

`HERDR_ENV=1` 時，用這份取代 Orca 的指南。流程、次數、判定、merge 規則都照 [SKILL.md](SKILL.md)，這裡只說明怎麼開 worker、派工、等待和收結果。
指令細節以 `herdr --skill` 和 `herdr <指令> --help` 為準。回應是 JSON，id 從回應讀取。

`<紀錄>` 是 PM 自己工作區 `.scratch/pm-loop` 的絕對路徑，`<skill>` 是本 skill 資料夾的絕對路徑。

| SKILL.md 的說法 | herdr 的做法 |
|---|---|
| 開 worker | 「開 worker」 |
| `send` 給原本的 worker | 同一個 agent 名稱，再做一次「派工」 |
| dispatch id | agent 名稱和 pane id |

## 準備

1. 三個角色對應的 kind：`claude` → `claude`、`codex` → `codex`、`antigravity` → `agy`。用 `command -v` 確認都裝了。
2. 確認 `.scratch/pm-loop/` 不會被 git 追蹤（`git check-ignore`）。會的話，請使用者同意後加進 `.gitignore` 並 commit。
3. 讀 `~/.config/pm-loop/roles.json` 的 `herdr_permission`。沒有就問使用者一次，再寫進去：
   - `auto`：worker 直接執行指令，不逐一詢問，也自動信任 PM 開的 worktree。流程不會中斷，但 worker 能存取整台電腦。
   - `ask`：worker 照各工具的設定詢問，使用者要到它的分頁按同意。

## 開 worker

Developer 開新的 worktree，分支名稱用 `pm/<識別碼>`（識別碼的規則見 SKILL.md「準備」）：

```bash
herdr worktree create --cwd "$PWD" --branch <分支> --base <目標分支> --label "<識別碼>" --no-focus
```

回應的 `workspace.workspace_id`、`root_pane.pane_id`、`worktree.path` 記進紀錄檔。Developer 用這個 pane，並用 `herdr tab rename <root_pane.tab_id> developer` 標出角色；Reviewer 和 QA 在同一個 workspace 各開一個分頁：

```bash
herdr tab create --workspace <workspace_id> --cwd <worktree 路徑> --label reviewer --no-focus
```

啟動 agent，名稱用 `<專案簡稱>-<識別碼>-dev`、`-rev`、`-qa`（小寫英數和 `-`，英文字母開頭，最長 32 字）。太長時縮短專案簡稱和功能名稱，保留編號，並先用 `herdr agent list` 確認沒有重複。實際名稱寫進紀錄檔，之後都用它：

```bash
herdr agent start <名稱> --kind <kind> --pane <pane_id> --timeout 60000 -- <參數>
```

| kind | `auto` 的參數 | 指定模型 | 指定 effort |
|---|---|---|---|
| `claude` | `--dangerously-skip-permissions` | `--model <id>` | `--effort <值>` |
| `agy` | `--dangerously-skip-permissions` | `--model <id>` | `--effort <值>` |
| `codex` | `--dangerously-bypass-approvals-and-sandbox` | `--model <id>` | `-c model_reasoning_effort=<值>` |

`codex` 的 effort 維持用 `-c`：Codex 0.180.0 的 `codex exec` 會提示它已過時、改用 `--effort`，但這裡啟動的互動模式不接受 `--effort`，會直接報錯。等 `codex --effort medium --help` 不再報錯時才改。

`agy` 以完整路徑記錄信任，每個新 worktree 都會再問一次。`herdr_permission` 是 `auto` 時，`agy` 再加這個參數，只對這次啟動生效，不會寫進它的設定檔：

```bash
--settings '{"trustedWorkspaces":["<worktree 路徑>"]}'
```

路徑只能填 PM 這次用 `herdr worktree create` 從目前專案開出來的 worktree。

回應 `agent_not_ready` 時，用 `herdr agent read <名稱> --source visible` 看畫面。通常是在問要不要信任這個資料夾。照「等人同意」處理。

agent 可以接任務後，讓側邊欄顯示它是誰、用哪個模型：

```bash
herdr pane report-metadata <pane_id> --source pm-loop --display-agent "<kind> <模型>"
```

- 模型和 effort 以 `herdr agent read <名稱> --source visible` 畫面上顯示的為準，因為 `roles.json` 填 `null` 時是用工具的預設。畫面上看不到就用指定的模型 id；也沒有指定就寫 `預設`。
- 側邊欄一行約 22 個半形字，放得下才加 effort，例如 `claude Opus 5.6 medium`、`agy Gemini 4 Neon`。
- 這只改顯示，下指令仍用原本的 agent 名稱。重開 agent 後要再標一次；失敗就略過，不影響流程。
- 把看到的模型和 effort 寫進紀錄檔。

## 派工

1. 把任務全文寫成 `<紀錄>/<識別碼>-<角色>-<第幾次>.task.md`。第幾次從 1 開始，每派一次加 1。同名的任務檔或結果檔已經存在時，繼續加到沒有為止，不覆蓋也不刪除；等待腳本看到舊的結果檔會馬上印出 `DONE`。任務結尾加上這段：

   > 做完後，把完整回報寫到 `<紀錄>/<識別碼>-<角色>-<第幾次>.result.md`。第一行照規定的格式，最後一行只寫 `PM-LOOP-END`。這個檔案不在你的 worktree，是唯讀規定的唯一例外。無法完成時也要寫，說明原因。

   Developer 的第一行是 `DONE <commit>`，無法完成時是 `BLOCKED <原因>`。Reviewer 和 QA 照「判定格式」。
2. 把任務檔、結果檔路徑寫進紀錄檔，再送出：

   ```bash
   herdr agent prompt <名稱> "讀 <任務檔的絕對路徑> 並照做。"
   ```

   送出失敗或逾時，先用 `agent read` 確認對方有沒有收到，確定沒收到才重送。

## 等待和收結果

```bash
<skill>/herdr-wait.sh <名稱> <結果檔> 540
```

它最久等 9 分鐘，執行它的工具逾時要設 10 分鐘，或放背景執行。只有它印出 `DONE` 才算做完：agent 顯示 `idle` 或 `done` 時，背景工作可能還在跑。

| 印出 | 意思 | 處理 |
|---|---|---|
| `DONE` | 結果檔寫完了 | 讀結果檔，照 SKILL.md 繼續 |
| `TIMEOUT` | 還在做 | 用 `agent read` 看有沒有進展，有就再等 |
| `BLOCKED` | 在等人回答 | 照「等人同意」處理 |
| `IDLE` | 閒置超過 90 秒，沒有結果檔 | 用 `agent read` 看原因，請它補寫結果檔，只補一次；仍沒有就停下 |
| `GONE` | agent 不見了 | 重開同一個角色，沿用 worktree，送出新的任務檔並附上之前的結果；同一角色第二次不見就停下 |

這些都不計入退回次數。

## 等人同意

信任資料夾、允許指令之類的詢問，都由使用者自己按。告訴使用者：到側邊欄的哪個 agent、它在問什麼、你建議怎麼選，然後停下。使用者說好了，再從等待繼續。

## 看板和通知

- herdr 沒有內建瀏覽器。剛建立看板時，用系統瀏覽器打開（Linux 用 `xdg-open`，macOS 用 `open`）；其他時候在回報附上看板網址就好。
- 每次停下或 PASS 時，除了回報，再送一次通知：`herdr notification show "<工作單編號> 等你決定" --body "<一句話原因>" --sound request`。

## 接續

電腦或 herdr 重開後，用 `herdr agent list` 找紀錄檔裡的 agent。名稱會在 agent 結束後消失，所以再用 pane id 和 worktree 路徑核對；核對得到就用 `herdr agent rename` 補回名稱。先看結果檔是不是已經寫完，再決定要不要重新派工。

## 清理

使用者下令刪除 worktree 時才做，只動紀錄檔記的那個 workspace：

```bash
herdr worktree remove --workspace <workspace_id>
```

它會一起關掉裡面的 agent，分支要另外用 `git branch -d` 刪除。有未 commit 的修改而失敗時，停下來問使用者。
