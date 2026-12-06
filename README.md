# herdr-second-opinion

herdr（AIエージェント用のターミナルマルチプレクサ）上で、GitHubのPRレビューをCodexに
「セカンドオピニオン」として依頼するためのスクリプト集。

## 前提条件

- Windows + PowerShell 7
- [herdr](https://herdr.dev/) 0.9.5 以上がインストールされており、`herdr` コマンドが
  PATH 上にあること
- [gh CLI](https://cli.github.com/) がインストール済み・ログイン済みであること
- Codex CLI がインストールされ、herdr のエージェントとして認識されること
  (`herdr agent start --kind codex` が利用可能であること)

## 使い方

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

1. 対象PRの差分を `gh pr diff` で取得し、`.review/pr-<PR番号>.diff` に保存する
2. 現在のペインの右に新しいペインを作成し、Codexを `reviewer` という名前のエージェント
   として起動する
3. `review-guidelines.md`（レビュー観点）と差分ファイルを読んでレビューするよう
   Codexに依頼し、結果を `.review/pr-<PR番号>.md` に書き出させる
4. Codexの応答を待ち、完了したらレビュー結果をターミナルに表示する

Codexが途中でコマンド実行などの許可待ち（`blocked` 状態）になった場合は、スクリプトは
その旨を表示して終了する。表示されたペインを確認し、必要な承認操作を行ったうえで、
`herdr agent prompt reviewer "続けてください" --wait` のように手動で再開できる。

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
- レビューが正常終了した場合はペイン・エージェントを自動的に片付けるが、`blocked`状態や
  失敗で止まった場合は確認用にペインを残す。この状態でエージェント名 `reviewer` が既に
  使用中だとスクリプトはエラーで終了するため、既存のペインを閉じるか、エージェントの名前を
  変更してから再実行すること
