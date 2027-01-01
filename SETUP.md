# pm-loop 設定精靈

帶使用者完成一次性的設定。一次只問一件事，每題先給建議，讓使用者可以直接說「好」。
安裝、改設定之前先列出要執行的指令，使用者同意才執行。登入由使用者自己完成；密碼、token 不進對話，也不寫進任何檔案。
可以重複執行：已經裝好、設定好的項目保留，只處理缺少的和使用者想改的。

**Orca CLI**：用環境變數 `ORCA_CLI_COMMAND` 的值；沒有時，Linux 用 `orca-ide`，macOS 和 Windows 用 `orca`。Linux 的 `orca` 可能是螢幕閱讀器，所以只用 `orca-ide`。以下寫成 `<orca>`。

## 1. 檢查

只讀不改，查完用一張表回報「已有／缺少」。每個指令都設 20 秒上限，互不相關的同時跑；逾時就標「查不到」並繼續，不重試：

| 項目 | 怎麼查 |
|---|---|
| 執行環境 | Orca：`<orca> status`；herdr：`herdr status`。有一個就夠。都沒有就給 https://orca.dev/download 和 https://herdr.dev ，建議 Orca，裝好打開後再繼續 |
| 可用的 agent | `<orca> agent installed --json`；只有 herdr 時，用 `command -v claude codex agy` |
| herdr 整合（用 herdr 才查） | `herdr integration status`，看 `claude`、`codex`、`antigravity-cli` |
| 登入狀態 | Claude：`claude auth status`；Codex：`codex login status`；Antigravity：`agy models` 列得出模型。只回報有沒有登入，不顯示帳號 |
| Orca skill（用 Orca 才查） | 你自己有沒有 `orchestration` 和 `orca-cli` skill |
| Matt Pocock skill | 你自己有沒有 `to-tickets`；Developer 的工具有沒有 `tdd`；Reviewer 的工具有沒有 `code-review`。Claude Code：`claude plugin list`；Codex：看 `~/.codex/config.toml` 有沒有 `mattpocock-skills@`（`codex plugin list` 可能卡住不結束，所以不用）；Antigravity：看 `~/.gemini/config/skills` |
| Trello（選用） | 你自己有沒有 Trello 工具 |
| 目前的設定 | `~/.config/pm-loop/roles.json` |

Gemini 在 Orca 是透過 Antigravity（agent id 是 `antigravity`，指令是 `agy`）。

完成條件：每一列都有結果。

## 2. 角色

PM 就是使用者開的這個 Chat，agent 和模型在開 Chat 時選，這裡不設定。只設定另外三個角色。

依使用者有的 agent 建議：

| 使用者有 | Developer | Reviewer | QA |
|---|---|---|---|
| Claude、Gemini、Codex | `claude` | `antigravity` | `codex` |
| Claude、Gemini | `claude` | `antigravity` | `antigravity` |
| Claude、Codex | `claude` | `codex` | `codex` |
| Gemini、Codex | `codex` | `antigravity` | `antigravity` |
| 只有一種 | 同一個 | 同一個 | 同一個 |

原則是寫程式的和檢查的用不同家的模型，比較容易互相抓錯。看的是模型，不是工具：Antigravity 也能選 Claude 的模型。使用者選成同一家時提醒一次，仍尊重他的選擇。Reviewer 和 QA 用同一個 agent 沒關係，它們是各自獨立的 worker。

完成條件：使用者確認三個角色。

## 3. 模型

先問使用者要全部用預設，還是逐一選。建議用預設，因為會跟著各工具更新。

要選時，用 `<orca> agent models --agent <id>` 列出目前可用的模型，只從這份清單選。只有 herdr 時，Antigravity 用 `agy models`；其他的請使用者在該工具的 `/model` 查看。清單太長就挑幾個說明。省額度時，優先把 QA 換成較小的模型，Developer 和 Reviewer 保留較強的。

要指定 effort 的角色，模型也要寫明，不能是 `null`：Orca 的 `--effort` 必須和 `--model` 一起用。使用者只想改 effort 時，填該工具目前的預設模型，並說明以後預設模型更新時不會自動跟著換。

完成條件：每個角色都有模型 id，或確定用預設；有 effort 的角色都有模型 id。

## 4. 安裝缺少的項目

把第 1 步缺少的列成清單，逐項說明用途和指令，使用者同意後才執行。裝到實際會用的工具就好。

**Orca skill**（用 Orca 時，PM 必要）
```
<orca> skills install --skill orca-cli --skill orchestration
```

**herdr 整合**（用 herdr 時；只裝角色會用到的）。讓 herdr 正確顯示 agent 的狀態。裝好後 Codex 可能會問要不要信任這個 hook，由使用者確認：
```
herdr integration install claude
herdr integration install codex
herdr integration install antigravity-cli
```

**Matt Pocock skill**（PM、Developer、Reviewer 的工具都要；來源 https://github.com/mattpocock/skills ，MIT）。每個工具只選一種裝法，否則 skill 會重複。

Claude Code：
```
claude plugin install mattpocock-skills@claude-plugins-official
```
Codex：
```
codex plugin marketplace add mattpocock/skills
codex plugin add mattpocock-skills@mattpocock
```
Antigravity 沒有官方裝法，用複製的。會覆蓋同名資料夾，所以先列出 `~/.gemini/config/skills` 裡同名的給使用者確認。不會自動更新，更新時重跑：
```bash
tmp=$(mktemp -d)
git clone --depth 1 https://github.com/mattpocock/skills.git "$tmp/skills"
mkdir -p ~/.gemini/config/skills
for d in "$tmp"/skills/skills/engineering/*/ "$tmp"/skills/skills/productivity/*/; do
  [ -f "$d/SKILL.md" ] || continue
  cp -r "${d%/}" ~/.gemini/config/skills/
  f=~/.gemini/config/skills/"$(basename "$d")"/SKILL.md
  sed -i.bak '/^disable-model-invocation: true$/d' "$f" && rm "$f.bak"
done
```

**Trello**（選用，只裝在 PM 的工具）。先說明：專案名稱和工作單標題會送到 Trello，AI 看得到該帳號的所有看板，建議用個人帳號。

Claude Code：
```
claude mcp add --transport http --scope user trello https://mcp.trello.com/v1
claude mcp login trello
```
Codex：
```
codex mcp add trello --url https://mcp.trello.com/v1
codex mcp login trello
```
Antigravity：`agy mcp add trello https://mcp.trello.com/v1`，授權方式依 Antigravity 當時的說明。

某一項裝失敗時，告訴使用者錯誤訊息，繼續其他項目。

完成條件：清單上每一項都是「已裝好」「使用者不要」或「失敗，原因是…」。

## 5. 儲存

寫入 `~/.config/pm-loop/roles.json`。這是每台電腦各自的設定。`model`、`effort` 用預設時填 `null`；`effort` 有值時，`model` 也要有值。檔案裡原有的其他欄位（例如 `herdr_permission`）保留：

```json
{
  "developer": {"agent": "claude", "model": null, "effort": null},
  "reviewer": {"agent": "antigravity", "model": null, "effort": null},
  "qa": {"agent": "codex", "model": null, "effort": null}
}
```

## 6. 試跑

問使用者要不要試跑，會用到一點額度。你要在 Orca 的 Chat 裡，而且目前資料夾是 Orca 裡的 git 專案；或在 herdr 的窗格裡，而且目前資料夾是 git 專案。不符合就略過，說明原因。

Orca 載入 `orchestration` skill，herdr 讀 [HERDR.md](HERDR.md)（在目前的 workspace 開分頁，不建 worktree）。照設定替每個角色在目前的 worktree 各開一個 worker，任務是：「只回報 READY 和你有沒有 `<該角色需要的 skill>`，不要讀寫任何檔案。」herdr 的結果檔除外。Developer 需要 `tdd`，Reviewer 需要 `code-review`，QA 不需要。

完成條件：三個角色都回報 READY，或列出哪個失敗和原因。

## 7. 回報

用一張表列出三個角色的 agent、模型、試跑結果，再列出使用者還要自己做的事。剛安裝的 skill 和 MCP 要開新的 Chat 才看得到。最後告訴使用者下一步：在專案裡開工作單，做法見 [README.md](README.md) 的「開工作單」。
