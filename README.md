# dotfiles

## Setup

### PowerShell (Windows)

**管理者権限 PowerShell で** 実行してください。シンボリックリンク作成のために elevation が必要です。

```powershell
cd C:\path\to\dotfiles
.\PowerShell\setup.ps1
```

これで以下が行われます:

- `winget` 経由で zoxide / fzf / ripgrep / bat / Starship をインストール
- Terminal-Icons モジュールをインストール
- `$PROFILE` を `PowerShell\profile.ps1` へのシンボリックリンクに差し替え
- `~\.config\starship.toml` を `.config\starship.toml` へのシンボリックリンクに差し替え

#### 任意: 管理者権限なしで symlink を作れるようにする

Windows の **Developer Mode** を有効にすると、以降 symlink 作成が通常ユーザー権限で可能になります。日常的に symlink を扱うなら便利です。

```
設定 > システム > 開発者向け > 開発者モード: ON
```

ただし、法人管理PCでは無効化されている場合があります。その場合は上記のとおり admin 実行で問題ありません。

## 定期タスク（Windows）

`PowerShell\setup.ps1` の最後に `PowerShell\tasks\register-tasks.ps1` が流れ、タスク スケジューラの `\dotfiles\` に次のタスクを登録します。登録だけをやり直すときは、`register-tasks.ps1` を単独で流します（管理者権限は不要）。

| タスク | いつ | すること |
|---|---|---|
| `cleanup-headless-browsers` | ログオン時と1時間ごと | 残ったヘッドレスのブラウザ（Edge・Chrome）を片付ける |

`cleanup-headless-browsers` が片付けるのは、次のすべてに当たるものだけです。いつもの Edge・Chrome・WebView2 には触れません。

- `--headless` を付けて起動している
- `--user-data-dir` が `%TEMP%` の中にある
- 起動したプロセスがもう終わっている
- 起動から 30 分以上たっている

片付けたときは、Windows の通知を出し、`%LOCALAPPDATA%\cleanup-headless-browsers\cleanup.log` に書きます。

止めるとき：`Disable-ScheduledTask -TaskPath '\dotfiles\' -TaskName cleanup-headless-browsers`
