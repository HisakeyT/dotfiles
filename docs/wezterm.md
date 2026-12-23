# WezTermの備忘録（時間を溶かさないため）

## Space を切り替えずに WezTerm を使う

複数のデスクトップ（Space）を利用している場合、WezTerm をアクティブにすると WezTerm が存在する Space に移動してしまう。

以下の設定を行うことで、現在の Space を維持したまま WezTerm を利用できる。

1. Dock の WezTerm アイコンを右クリック
2. `Options` → `Assign To` → `All Desktops`

> WezTerm の設定ではなく macOS の設定。

## ワークスペースの保存・復元（PC 再起動後も戻す）

プラグイン [resurrect.wezterm](https://github.com/MLFlexer/resurrect.wezterm) を使っている。設定は `config/wezterm/workspace_resurrect.lua`。

### キー

| キー | 動作 |
|---|---|
| `Alt+W` | 開いている**全ワークスペース**を保存（Shift なし。画面には何も出ない） |
| `Alt+R` | 保存済みワークスペースを一覧から選んで復元し、そこへ切り替える |
| `Alt+S` | ワークスペース切り替え（`LEADER+s` と同じ用途） |

### 動き

- **自動保存はしない。** 保存は `Alt+W` を押したときだけ。
- WezTerm を起動すると、最後に `Alt+W` した時点の全ワークスペースが**自動で**復元される（`gui-startup`）。最後に表示していたワークスペースが前面になる。
- 戻るもの: ウィンドウ・タブ・ペイン分割、各ペインのディレクトリ、画面の文字（見た目だけ）。
- 戻らないもの: 実行中のプロセス、ssh 接続、未保存の編集内容。nvim など全画面アプリのペインは、同じコマンドが再実行される。
- 起動中に新しいウィンドウを開いたときや、設定の再読み込みでは復元されない。

> **再起動の前、ワークスペースを足したり閉じたりした後は `Alt+W` を押す。** 押し忘れると前回保存した状態に戻る。

### 保存先

- `~/.local/state/wezterm/resurrect/`（dotfiles の外。PC ごとに別で、同期されない）
  - `workspace/<名前>.json`: ワークスペースごとの状態
  - `open_workspaces`: 起動時に戻す一覧（1 行目が前面にするワークスペース）
- **平文の JSON で、画面の内容も含まれる。** 機密情報が残りうる点に注意。

保存できたかの確認:

```sh
ls -l ~/.local/state/wezterm/resurrect/workspace/
cat ~/.local/state/wezterm/resurrect/open_workspaces
```

### 別の PC で使い始めるとき

pull しただけでは動かない。`workspace_resurrect.lua` のリンクを 1 回張る（`setup_dotfiles.sh` にも入っている）:

```sh
ln -sf ~/github/dotfiles/config/wezterm/workspace_resurrect.lua ~/.config/wezterm/workspace_resurrect.lua
```

- リンクの前に WezTerm が設定を読み直すと「`workspace_resurrect` が見つからない」というエラーになる。リンクを張れば直る。
- プラグインは初回の読み込み時に自動で取得される（ネット接続が必要）。
- その PC で一度も `Alt+W` していなければ、起動時は普通のウィンドウが 1 つ開くだけ。

### うまく動かないとき

```sh
grep -i resurrect ~/.local/share/wezterm/wezterm-gui-log-*.txt
```

- ファイル名を `resurrect.lua` にしないこと（プラグイン内部の `require("resurrect")` と衝突する）。
- 保存ファイルが大きい（`scrollback_lines = 100000` のため）。遅く感じたら `resurrect.state_manager.set_max_nlines(2000)` などで行数を減らす。
