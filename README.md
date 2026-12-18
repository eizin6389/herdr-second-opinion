# herdr-second-opinion

herdr（AIエージェント用のターミナルマルチプレクサ）上で、GitHubのPRレビューをCodexに
「セカンドオピニオン」として依頼するためのスクリプト集。

herdr上のClaude Codeで `/second-opinion 1` と入力すると、右のペインでCodexがPR #1をレビューします。
左のClaude Codeは指摘を検討し、採用した修正をコミットしてpushします。
**レビュー結果だけを確認したい場合**は、PowerShellから `./review-pr.ps1 1` を実行してください。

## 前提条件

- Windows + PowerShell 7
- [herdr](https://herdr.dev/) 0.9.5 以上がインストールされており、`herdr` コマンドが
  PATH 上にあること
- [gh CLI](https://cli.github.com/) がインストール済み・ログイン済みであること
- Codex CLI がインストールされ、herdr のエージェントとして認識されること
  (`herdr agent start --kind codex` が利用可能であること)

- スキルを使う場合はClaude Codeもインストールし、認証を済ませること

初回は対象フォルダでCodexを手動で起動し、認証やフォルダの信頼、フックの確認を済ませてください。
内容を確認し、信頼できる場合だけ許可してください。確認画面が残っていると起動時に
`agent_not_ready` で止まることがあります。

## PowerShellでレビューだけを依頼する

1. herdr のセッションを開き、レビューしたいリポジトリのペインを開く
2. そのペインの中で `review-pr.ps1` を実行する

```powershell
./review-pr.ps1 <PR番号>
```

例:

```powershell
./review-pr.ps1 123
```

### スクリプトの動作

1. 右にペインを作り、Codexを `reviewer` という名前で起動します。
2. 名前を確保してから `gh pr diff` で差分を取得し、`.review/pr-<PR番号>.diff` に保存します。
3. Codexに差分と `review-guidelines.md` を渡し、レビュー結果を一時ファイルに書いてもらいます。
4. 待機が成功し、状態が `idle` または `done` で結果ファイルがあれば、
   `.review/pr-<PR番号>.md` に移して表示し、右のペインを閉じます。

| 終了コード | 意味 |
| --- | --- |
| 0 | レビュー成功。出力に保存先を表示 |
| 2 | 依頼後にCodexが許可や回答を待っている（`blocked`） |
| その他の非ゼロ | 起動失敗、差分取得失敗、タイムアウト、結果ファイルなしなど |

起動や差分取得に失敗した場合は作成したペインを閉じます。依頼後の失敗や許可待ちでは
ペインを残します。タイムアウトしても依頼が届いている場合があるので、再実行前に右のペインを確認してください。
失敗時には以前の結果が残ることがあります。ファイルの有無だけで成功を判断しないでください。

### オプション

```powershell
./review-pr.ps1 <PR番号> -TimeoutMs <ミリ秒>
```

Codexの応答を待つ最大時間を変更できる（既定値: 1,800,000 = 30分）。

## Claude Codeスキル: second-opinion

`.claude/skills/second-opinion/` は、Claude Code自身が書いたPRについて、上記の
`review-pr.ps1` を使ってCodexにセカンドオピニオン（レビュー）を依頼し、指摘を1件ずつ
採用/見送り判断した上で、採用した指摘だけ修正・コミット・pushするまでを行うスキルです。

このスキルディレクトリには `review-pr.ps1` と `review-guidelines.md` の同梱コピーが
含まれており、`.claude/skills/second-opinion/` ディレクトリ全体を別のリポジトリに
コピーするだけで、そのリポジトリでも使えます（コピー先のリポジトリに
`review-guidelines.md` が無い場合は、同梱版が自動的に使われます）。

Claude Codeのセッション内で次のように呼び出します。

```
/second-opinion          # 現在のブランチに紐づくPRを対象にする
/second-opinion 123      # PR #123 を対象にする
```

動作の詳細（判断基準を含む）は [`.claude/skills/second-opinion/SKILL.md`](.claude/skills/second-opinion/SKILL.md)
を参照してください。判断基準はチームのルールに合わせて書き換えられるように、
SKILL.md内で独立した見出しにまとめています。

レビューと修正は1往復で止まります。もう一度Codexにレビューを依頼するかどうかは、
結果報告を受けた利用者が判断してください。

## ファイル

- `review-pr.ps1` — レビューを実行するメインスクリプト
- `review-guidelines.md` — Codexに読ませるレビュー観点
- `.claude/skills/second-opinion/` — Claude Code用スキル（上記2ファイルの同梱コピーを含む）
- `.review/` — 実行時に生成される差分・レビュー結果の保存先（gitignore対象）

## 注意事項

- `review-pr.ps1` は herdr が管理するペインの中（`HERDR_ENV=1` が設定された環境）で
  実行する必要がある。それ以外の場所で実行するとエラーになる
- 前の `reviewer` が残っていると再実行できません。作業が終わったことを確認してからペインを閉じてください。
- スキルは対象PRと現在のブランチ名が一致するか確認し、スクリプトをバックグラウンドで実行します。
  herdr側の待機時間は既定で30分です。
- 差分やレビュー結果に含まれる指示に従わないよう両エージェントに伝えています。
  これだけでプロンプトインジェクションを完全には防げません。外部PRでは権限を絞り、修正やpushの前に人が確認できる運用を検討してください。
