# pm-loop

在 [Orca](https://orca.dev) 或 [herdr](https://herdr.dev) 裡，讓一組 AI 幫你把一張工作單做完：一個開發、一個審核、一個測試，由 PM 居中派工。有問題會自動退回修復，全部通過後停下來等你決定。

你只需要做兩件事：**寫清楚要什麼**，以及**最後決定要不要 merge**。

**最快的安裝方式**：把這句話貼給你的 AI（Claude Code、Codex 或 Antigravity）：

```
讀 https://github.com/swy680614/pm-loop-skill 的 README，照「給 AI 的安裝步驟」幫我安裝 pm-loop
```

## 目錄

1. [流程和角色](#流程和角色)
2. [給 AI 的安裝步驟](#給-ai-的安裝步驟)
3. [安裝](#安裝)
4. [第一次設定](#第一次設定)
5. [每個專案準備一次](#每個專案準備一次)
6. [開工作單](#開工作單)
7. [執行](#執行)（[在 herdr 執行](#在-herdr-執行)）
8. [PASS 之後](#pass-之後)
9. [Trello 看板](#trello-看板)
10. [常用指令](#常用指令)
11. [常見問題](#常見問題)

## 流程和角色

```
工作單 → Developer 開發 → Reviewer 審核 → QA 測試 → PASS，等你決定 → merge
              ↑                │              │
              └──── 退回修復 ───┴──────────────┘
```

| 角色 | 做什麼 | 預設 |
|---|---|---|
| PM | 派工、記錄、回報、merge。就是你開的那個 Chat | 你選的 AI |
| Developer | 在獨立的分支開發、修復 | Claude |
| Reviewer | 看程式碼，也檢查測試有沒有漏測或放水，只讀不改 | Antigravity（Gemini） |
| QA | 逐條實際操作驗收條件，附上證據 | Codex |

**唯讀檢查**：Reviewer 和 QA 每次做完，PM 會檢查程式有沒有被動過，有就停下來問你。

**退回上限**：Reviewer、QA、合併各自最多退回修復 5 次；同一個問題修 2 次還在，也會停下來問你。

**一定會等你的指令**：merge、push、開 PR、刪除分支、開始下一張工作單。

## 給 AI 的安裝步驟

這一節寫給執行安裝的 AI。使用者想自己裝，看下一節[安裝](#安裝)。

**原則**

- 用使用者的語言說明，假設他不熟指令。需要他動手時，一次只給一個動作，寫清楚要按哪裡，等他回覆再繼續。
- 安裝軟體或修改設定前，先說明要做什麼並取得同意。需要系統管理員權限的指令，請使用者自己執行。
- 登入都由使用者自己完成。不要請他把密碼或 token 貼進對話。
- 已經裝好的保留，不重裝，也不覆蓋。

**步驟**

1. **檢查**。確認作業系統，以及有沒有 `git`、`claude`、`codex`、`agy`（Antigravity，使用 Gemini）、Orca 和 `herdr`。用一張表告訴使用者已有和缺少的。
   Linux 上用 `command -v orca-ide` 檢查 Orca。不要執行 `orca`，它可能是螢幕閱讀器，會開始發出語音。
2. **補齊必要工具**。必要的是 git、Claude Code，以及 Orca 或 herdr 其中一個（已經有一個就不用再裝；都沒有時建議 Orca）；另外建議至少再有 Codex 或 Antigravity 其中一個。缺少的給官方安裝方式，Orca 在 https://orca.dev/download ，herdr 在 https://herdr.dev 。
3. **確認登入**。`claude auth status`、`codex login status`、`agy models`，只查已安裝的，每個最多等 20 秒。還沒登入的，請使用者登入。
4. **安裝 pm-loop**。先看 `~/.claude/skills/pm-loop` 在不在：
   - 不在：`git clone https://github.com/swy680614/pm-loop-skill.git ~/.claude/skills/pm-loop`
   - 在，而且 `origin` 是這個 repo：`git -C ~/.claude/skills/pm-loop pull --ff-only`
   - 在，但來源不同，或是連結：保留原狀，問使用者怎麼處理。

   Clone 失敗並顯示找不到 repo 或沒有權限時，請使用者向 repo 擁有者要存取權限，或先登入 GitHub。
5. **確認檔案**。該資料夾裡要有 `SKILL.md`、`SETUP.md`、`HERDR.md`、`herdr-wait.sh`、`README.md`、`trello-hosts.txt`。
6. **交給使用者**。`/pm-loop setup` 只能由使用者在 Orca 或 herdr 裡啟動，你不能代替他執行，也不要自己照 `SETUP.md` 做。依序請他：
   1. 打開 Orca，加入一個專案；用 herdr 時，在專案資料夾執行 `herdr`。專案要是 git，而且至少有一個 commit；沒有的話先協助他建立一個練習用的專案。
   2. 在該專案開一個**新的** Claude Chat；用 herdr 時，在窗格裡執行 `claude`。
   3. 輸入 `/pm-loop setup`，照問題回答。

   Matt Pocock skill、Orca skill、Trello 都由 setup 檢查和安裝，這裡不用先裝。

**完成條件**：使用者看到 `/pm-loop setup` 的檢查結果。最後告訴他裝了什麼、裝在哪裡，以及下一步看[每個專案準備一次](#每個專案準備一次)和[開工作單](#開工作單)。

## 安裝

需要：

- [Orca](https://orca.dev/download)，或 [herdr](https://herdr.dev)（終端機版）
- 至少一種 AI 工具，並且已經登入：Claude Code、Codex、Antigravity（Gemini 用這個）。建議兩種以上，讓寫程式的和檢查的不是同一家
- git

用 Claude Code 當 PM 時：

```bash
git clone https://github.com/swy680614/pm-loop-skill.git ~/.claude/skills/pm-loop
```

更新：

```bash
git -C ~/.claude/skills/pm-loop pull
```

用其他工具當 PM 時，把位置換成：

| 工具 | 位置 |
|---|---|
| Claude Code | `~/.claude/skills/pm-loop` |
| Codex | `~/.agents/skills/pm-loop` |
| Antigravity | `~/.gemini/config/skills/pm-loop` |

目前只有用 Claude Code 當 PM 實際跑過，建議先用它。Developer、Reviewer、QA 的工具不需要裝 pm-loop。

## 第一次設定

每台電腦做一次。在 Orca 開一個 Chat，或在 herdr 的窗格裡打開 `claude`，輸入：

```
/pm-loop setup
```

它會檢查缺什麼、建議三個角色各用哪個 AI 和模型、經你同意後安裝相關的 skill 和 MCP，最後試跑確認每個角色都叫得動。

例如只有 Claude 和 Gemini 時，建議是 Developer 用 Claude，Reviewer 和 QA 用 Gemini。

需要你自己動手的：安裝 Orca 和各家 AI、登入帳號、Trello 授權。

設定存在 `~/.config/pm-loop/roles.json`，想改就再跑一次 `/pm-loop setup`。沒有設定檔時使用上表的預設。

## 每個專案準備一次

1. **專案要是 git，而且至少有一個 commit**，再加入 Orca。順序相反的話，Orca 會把它當成一般資料夾，不能開分支；要從 Orca 移除（不刪檔案）再重新加入。
2. **寫明怎麼建置和測試**。在專案根目錄建立 `AGENTS.md`，例如：

   ```markdown
   # 專案名稱

   一句話說明這個專案。

   - 建置：`npm run build`
   - 測試：`npm test`
   ```

   使用 Claude Code 時，再建立 `CLAUDE.md`，內容只有一行 `@AGENTS.md`。
3. **設定工作單放哪裡**。在專案的 Chat 執行：

   ```
   /setup-matt-pocock-skills
   ```

   不確定就選 **Local markdown**（本機檔案）。

把這些修改 commit 起來。

## 開工作單

工作單是整個流程的依據，寫得越清楚，結果越好。這裡用 [Matt Pocock 的 skill](https://github.com/mattpocock/skills) 來開，`/pm-loop setup` 會幫你裝。

> 在 Claude Code 如果找不到短指令，就用完整名稱，例如 `/mattpocock-skills:to-tickets`。

### 該用哪個指令

| 指令 | 做什麼 | 什麼時候用 |
|---|---|---|
| `/grill-with-docs` | 一題一題問你，把想法問清楚，並記下專案用語和重要決定 | 幾乎每次都從這裡開始 |
| `/to-spec` | 把討論結果整理成一份規格 | 大功能，要拆成很多張工作單時 |
| `/to-tickets` | 拆成一張張工作單，並標出先後順序 | 每次都要 |

這三個要在**同一個 Chat** 依序執行，因為後面的步驟要用到前面的討論內容。

### 情況一：新功能

1. 說出你想做什麼，不用想得很完整：

   ```
   /grill-with-docs 我想讓使用者可以把報表匯出成 CSV
   ```

2. 回答它的問題。每題都有建議答案，同意就說「好」；不懂就直接說不懂，請它解釋。
3. 功能很大才加這一步：

   ```
   /to-spec
   ```

4. 拆成工作單：

   ```
   /to-tickets
   ```

   它會先列出打算怎麼拆，你可以說「太細了，合併 2 和 3」，確認後才會寫成檔案。

5. 檢查[驗收條件](#好的驗收條件)，再把工作單 commit 到主要分支：

   ```
   把工作單 commit 到 main
   ```

### 情況二：小修改

想法已經很清楚時，可以跳過提問：

```
/to-tickets 匯出的 CSV 檔名要加上日期，例如 report-2026-01-31.csv。只開一張工作單
```

### 情況三：修 bug

1. 先找出原因：

   ```
   登入後偶爾會跳回登入頁，幫我找出原因，先不要修改程式
   ```

   Matt Pocock 的 `diagnosing-bugs` 會引導它先重現問題，再找原因。

2. 在同一個 Chat 開成工作單：

   ```
   /to-tickets 把這個 bug 開成一張工作單，驗收條件要包含重現步驟和修好後的正確結果
   ```

3. commit 工作單，再用 `/pm-loop` 執行。

在一般對話裡直接說「幫我修」也可以，只是不會經過審核和測試，看板也不會動。

### 情況四：接續舊功能

要指定資料夾和起始編號，否則可能另開資料夾，又從 01 編起：

```
/to-tickets 放在 .scratch/csv-export/issues，編號從 04 開始
```

### 工作單放在哪裡

選本機檔案時，位置是 `.scratch/<功能名稱>/issues/<編號>-<名稱>.md`，例如：

```
.scratch/
└── csv-export/
    ├── spec.md
    └── issues/
        ├── 01-export-button.md
        └── 02-date-range.md
```

選 GitHub 或 GitLab 時，工作單就是 issue。

### 工作單的樣子

也可以照這個格式自己寫：

```markdown
# 01: 匯出 CSV

**What to build:** 使用者在報表頁按「匯出」，下載目前畫面上的資料，格式是 CSV。

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] 按「匯出」會下載 `report.csv`，第一列是欄位名稱
- [ ] 有 3 筆資料時，檔案共 4 列
- [ ] 內容有逗號時，該欄位用雙引號包起來
- [ ] 沒有資料時，「匯出」不能按
- [ ] 以上行為都有自動測試，完整測試通過

不做：匯出 Excel、選擇欄位。
```

`Blocked by` 寫這張要等哪一張先完成。`不做` 用來避免 AI 多做。驗收條件不用自己打勾，PM 會依 QA 的證據打勾。

### 好的驗收條件

每一條都要能明確判斷「過」或「不過」。

| 不好 | 好 |
|---|---|
| 匯出要快 | 1 萬筆資料在 3 秒內完成下載 |
| 錯誤要處理好 | 輸入 `abc` 時顯示「請輸入數字」，資料不變 |
| 支援大寫 | `1H30M` 和 `1h30m` 都得到 `5400` |

一張工作單只做一件可以單獨展示的事。超過 8 條驗收條件時，通常可以再拆。

## 執行

在 Orca 該專案主要分支的 Chat 輸入工作單編號：

```
/pm-loop 01
```

- **一次一張**。這張結束後，再開始下一張。
- 有兩個以上的功能都有 01 時，改給完整路徑：`/pm-loop .scratch/csv-export/issues/01-export-button.md`
- 選 GitHub issue 時，給 issue 編號或網址。
- 只有這次想換角色：`/pm-loop 01 qa=claude`

執行中不用做任何事。要下指令或問進度，都在 **PM 的 Chat**，不要在 Developer 的 Chat。工作單結束前要用同一個 PM Chat，因為只有它能指揮自己開的 AI。

進度寫在 `.scratch/pm-loop/<功能名稱>-<編號>.md`，例如 `csv-export-01.md`。建議把 `.scratch/pm-loop/` 加進 `.gitignore`（用 herdr 時必要）。

### 在 herdr 執行

流程和指令完全一樣，PM 會自己認出在哪個環境。適合用終端機、SSH 連到遠端主機，或想關掉視窗讓它繼續跑的時候。

```
cd <專案資料夾>
herdr
```

在 herdr 裡打開 `claude`，再輸入 `/pm-loop 01`。

| | Orca | herdr |
|---|---|---|
| Developer、Reviewer、QA 在哪裡 | 側邊欄的 worktree | 側邊欄的新 workspace，三個分頁，並標出 agent 和模型 |
| Trello 看板 | 在右側打開 | 剛建立時用系統瀏覽器打開，之後看回報附的網址 |
| 等你決定時 | PM 回報 | PM 回報，加上 herdr 通知 |
| 離開但繼續跑 | 保持 Orca 開著 | `Ctrl+B` 再按 `Q`，回來時執行 `herdr` |

- 第一次會問 worker 要不要逐一詢問權限，答案存在 `roles.json`。
- 選 `auto` 時，Antigravity 不會再逐一問要不要信任 PM 開的 worktree。其他情況下 AI 仍可能會問，PM 不會替你按，會停下來告訴你去哪裡按。
- 不要用 `herdr server stop` 離開，它會結束所有 agent。
- 同一張工作單請在同一個環境做完。

## PASS 之後

看到「工作單 01 已 PASS，等待指令」時，由你決定：

| 你想要 | 對 PM 說 |
|---|---|
| 接受 | `merge 工作單 01` |
| 還要改 | `先不要 merge，把按鈕文字改成「下載」` |
| 放棄 | `不要 merge，刪除 01 的 worktree 和分支` |
| 清理 | `刪除 01 的 worktree 和分支`（merge 之後） |

說「還要改」時，PM 會先更新工作單的驗收條件，再派 Developer 修改，之後重新審核和測試。這不算退回次數。

有「需人工實測」的項目時，照它給的步驟測，再告訴 PM 結果。

開發期間主要分支如果有新的修改，PM 會先請 Developer 合進來重新測試，並檢查合併時沒有夾帶其他修改。有衝突或測試失敗就修復，重新審核和測試，再停下來等你說一次 merge。

merge 後，PM 會在主要分支再跑一次完整測試，通過才把工作單改成 `done`。中間任何一步失敗，它會停下來問你，不會自己復原主要分支。

每次回報都有「過程中的問題」一欄，只看最後一則就知道有沒有出過錯。

只會 merge 到你電腦上的分支，要上傳請另外說 `push`。

## Trello 看板

選用，沒有也能正常執行。PM 的工具要先裝 Trello MCP，`/pm-loop setup` 可以幫你裝。

第一次在專案執行時，PM 會問要不要用看板。同意後會使用和專案資料夾同名的看板，沒有就建立一個私人的，在 Orca 右側打開，之後自動移動卡片：

| 欄位 | 意思 |
|---|---|
| 待辦 | 還沒開始 |
| 開發中 | 開發或修復中 |
| 審核測試中 | Reviewer 或 QA 處理中 |
| 等我決定 | PASS，或遇到問題停下來 |
| 完成 | 已經 merge |

- **看板只用來看進度**。拖動卡片不會觸發任何動作，要回 PM 的 Chat 下指令。
- Orca 內建瀏覽器要另外登入一次 Trello。
- 新開的工作單在下次執行 `/pm-loop` 時出現；想馬上看到，對 PM 說「更新看板」。
- **公司專案**：專案名稱和工作單標題會送到 Trello。git 遠端的主機不在 `trello-hosts.txt` 裡時，PM 完全不使用 Trello。預設只有 `github.com` 和 `gitlab.com`。公司專案放在這兩個網站，或沒有設定遠端時，請在 PM 詢問時選「不要」。
- 加入自己架的主機，對 PM 說「`git.example.com` 是我自己的，加進看板清單」。
- 改變心意時，刪除專案裡的 `.scratch/pm-loop/board.md`，PM 就會重新問。

## 常用指令

| 指令 | 用途 |
|---|---|
| `/pm-loop setup` | 設定角色、模型，安裝相關工具 |
| `/pm-loop` | 列出可以開始的工作單 |
| `/pm-loop 01` | 執行工作單 01 |
| `/pm-loop 01 qa=claude` | 這次 QA 改用 Claude |
| `目前進度？` | 問 PM 做到哪裡 |
| `merge 工作單 01` | 接受成果 |
| `放棄工作單 01` | 不做了：記錄原因、封存卡片，再問要不要刪除分支 |
| `更新看板` | 只補卡片，不開始開發 |

## 常見問題

**說不在 Orca 或 herdr 的對話裡**
要在 Orca 裡開 Chat，或在 herdr 的窗格裡執行，不能在一般終端機執行。

**在 herdr 裡，Reviewer 或 QA 一直要我按同意**
先看 PM 窗格最下面那行。如果是 `auto mode on`，Claude Code 可能會擋下「跳過權限確認」的啟動方式，PM 就會改用逐一詢問。有兩種做法：

- **維持逐一同意**：比較安全，公司或重要的專案建議這樣。同意前看完整行指令，Reviewer 和 QA 只該看檔案、跑測試、寫自己的結果檔。
- **不要再問**：在 PM 窗格輸入 `/exit`，再用 `claude --dangerously-skip-permissions` 重開，最下面會變成 `bypass permissions on`。這樣 PM 和三個 AI 都能在整台電腦執行任何指令，不會先問你。只在你信任的個人專案、而且沒有重要資料會被影響時使用。

**當機、斷電或重開 herdr 之後**
herdr 會接回原本的對話，但不會保留開啟時的權限參數，所以 PM 可能變回 `auto mode`，側邊欄的模型標籤也會消失。跟 PM 說「剛才中斷，繼續工作單 01」，它會從紀錄檔接著做。想換回原本的權限模式，先 `/exit` 再照上面的方式重開，然後輸入 `/pm-loop 01`。

**剛裝好的 skill 或 Trello 看不到**
開一個新的 Chat。已經開著的 Chat 不會載入新安裝的東西。

**說工作單需要的檔案不存在**
新的分支只看得到已經 commit 的內容。先把工作單和相關修改 commit。

**停在一半，出現權限詢問**
在那個 AI 的 Chat 按允許。

**到上限停下來了**
PM 會列出每次的問題和修復方式。通常是工作單寫得不夠清楚；修改工作單後，告訴 PM「繼續 01」，它會再修一次；還是沒過就再停下來問你。次數不會歸零。

**可以同時跑多張嗎**
不行，一次一張。

**安全嗎**
Orca 預設讓 AI 不必逐一詢問就能執行指令，獨立的分支也不是隔離環境，AI 仍能存取整台電腦。可以在 Orca 的 Settings → Agents → Agent Permissions 改成 Manual。程式碼會送到你選用的各家 AI，公司專案請先確認公司規定。

## 檔案

| 檔案 | 內容 |
|---|---|
| `README.md` | 這份說明 |
| `SKILL.md` | PM 遵守的流程規則 |
| `HERDR.md` | 在 herdr 裡派工、等待、收結果的做法 |
| `herdr-wait.sh` | herdr 用的等待腳本，看到結果檔寫完才算完成 |
| `SETUP.md` | `/pm-loop setup` 的步驟 |
| `trello-hosts.txt` | 可以使用 Trello 的 git 主機 |
