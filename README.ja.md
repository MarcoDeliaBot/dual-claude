# Dual Claude · Claude デスクトップ版：Windows で 2 つ以上のアカウントを同時に使う

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · **日本語** · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time)

*この翻訳は AI で作成しました。修正は pull request で歓迎します。*

Windows で、メインのアプリと同時に、**別のアカウントで 2 つ目（または 3 つ目……）の Claude デスクトップアプリ**を使えます。追加のアプリには、それぞれ専用のデータフォルダー、専用のタスク バーのボタン、専用の色のアイコンがあります。仮想マシンも、2 人目の Windows ユーザーも必要ありません。

> 非公式のコミュニティによる回避策です。Anthropic とは無関係で、Anthropic の承認も受けていません。アプリの非公開の挙動に依存しているため、Claude のアップデートで動かなくなる可能性があります。

![PC は 1 台。 Claude は 2 つ。](docs/images/overview.ja.webp)

## バージョン 2.5 の新機能

- **アカウント画面**。ショートカット *Dual Claude* で、この PC の全アカウントを表示します。開く、サインインする、オプションを変える、削除する、のどれもここでできます。
- **ボード画面**。ショートカット *Claude Board* で、メモを 3 列で表示します。メモを書く、全体を検索する、作業を未着手に戻す、といった操作ができます。
- **Claude Code が新しいメモを知らせます**。チェックを入れると、セッションの開始時に知らせます。途中で止まった作業は 2 時間後に再び空き、終わった作業を別の AI に確認してもらうこともできます。
- **ボードを複数の PC で使えます**。どの PC からも見えるフォルダーに置いてください。
- **2 つ目の ChatGPT アプリ**を別のアカウントで使えます（`-App ChatGPT`）。
- Claude の**更新後に開き直す**機能と、メインのアカウントの **Claude Code のチャットを別のアカウントへコピー**する機能。
- オプションで **[background-pills](https://github.com/MarcoDeliaBot/claude-code-background-pills)** を追加できます。Claude Code の 1 行に、バックグラウンドの作業を表示します。PC に Git があれば wrong-once はプラグインとして入り、Claude を止めることもできます。
- **macOS と Linux** に試験的に対応しました。[macOS と Linux](#mac-linux) をご覧ください。

## バージョン 2.4 の新機能

- **インストール画面**：`Setup.cmd` をダブルクリックし、使いたいものにチェックを入れて「インストール」を押します。もう一度開けば、オンとオフを切り替えられます。このガイドの 9 言語に対応しています。
- **ほかの AI もボードを使えます**：許可すれば、PC 上の ChatGPT (Codex) や Cursor などの AI もメモを読み書きできます。[共有ボード](#board)を参照してください。
- **任意のスキル 2 つ**（全アカウント共通）：プロジェクトで起きた間違いを記録する [wrong-once](https://github.com/MarcoDeliaBot/wrong-once) と、ページで答える [reply-as-page](https://github.com/MarcoDeliaBot/reply-as-page)。既定では無効です。

## バージョン 2.3 の新機能

- **共有ボード（任意）**：PC 上の Claude アカウント同士でアイデアや作業を受け渡せます。`-Board` で有効にします。[共有ボード](#board)を参照してください。
- **スクリプトの場所が `%USERPROFILE%\ClaudeProfiles\app` に変わりました**（AppData の外）。以前は、Claude の中からインストールを実行すると、ショートカットが古いスクリプトを使い続けることがありました。

## バージョン 2.2 の新機能

- **色付きの枠（任意）** をプロファイルのウィンドウの周囲に表示し、小さなタブに名前を表示します。どのアカウントで入力しているかがひと目で分かります。`-Frame` で有効にします。

## バージョン 2.1 の新機能

- **アクセント付き文字や日本語などを含むユーザー名でも動作します。** 以前は、そのような PC ではショートカットが何も起動しませんでした。
- **プロファイル 2 がプロファイル 20～29 と混同されなくなりました。**
- **より安全なサインイン。** 待ち受ける転送ツールは常に 1 つだけで、古いリンクは無視されます。
- **Claude Code の設定、メモリ、履歴をプロファイルごとに分離**できます（任意、`-SeparateCode`）。
- **Claude を起動できないときはエラーメッセージを表示します。** 以前は何も表示されませんでした。Windows がアプリの直接起動を拒否した場合は、エイリアス `claude-desktop.exe` を使います。

アップデートするには、新しいバージョンをダウンロードし、同じオプションで `Install.ps1` をもう一度実行してください。サインインしたままです。

## バージョン 2 の新機能

- **追加のアプリで拡張機能が使えます。** データフォルダーは AppData の外の `%USERPROFILE%\ClaudeProfiles\claude-2` になりました。バージョン 1 のフォルダーは AppData の中にあり、Windows-MCP や Filesystem などの拡張機能をインストールできませんでした。
- **番号付きプロファイル。** `-Number 3` で 3 つ目のアカウント、`-Number 4` で 4 つ目のアカウントを用意できます。
- **プロファイルごとに専用のタスク バーのボタンとアイコンの色**：2 は青、3 は緑、4 は紫、5 以降はグレー。メインのアプリはオレンジのアイコンのままです。
- **`Move-ClaudeProfile.ps1`** はバージョン 1 のプロファイルを新しいフォルダーにコピーするので、サインインしたままになります。[バージョン 1 からのアップデート](#upgrade)を参照してください。

## 問題

2 つ目のインスタンスを開くのは簡単で、あちこちで紹介されています：

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Claude デスクトップ版が MSIX パッケージとして（Microsoft Store または MSIX インストーラーから）インストールされている場合、そのあと 3 つの問題が起きます。

### 1. サインインできない

Google でサインインすると、ブラウザーは `claude://login/...` リンクを通じて結果をアプリに返します。

1. Windows はそのリンクを**パッケージのプロトコル登録**経由で開きます。この経路は `HKCU\Software\Classes\claude` を無視するため、レジストリを編集しても効果はありません。しかも Claude は起動のたびにこのキーを書き換えます。
2. そのため、リンクは常に `--user-data-dir` **なしで** Claude を起動し、**メイン**インスタンスに届きます。メインインスタンスはそれを破棄します。
3. さらに、ブラウザーがすでに claude.ai にサインインしていると、サインインページはアプリに何も返しません。

結果として、2 つ目のウィンドウはいつまでもサインイン画面のままになります。

### 2. 拡張機能をインストールできない

パッケージ化されたアプリが AppData に書き込むファイルを、Windows は `%LOCALAPPDATA%\Packages\Claude_...\LocalCache` の専用コピーにリダイレクトします。データフォルダーが AppData にあると、Windows-MCP や Filesystem などの拡張機能を 2 つ目のアプリにインストールできません。考えられる原因：Claude の拡張機能インストーラーは作業フォルダーの実際の場所を確認し、別の場所にあると拒否します。AppData の外のデータフォルダーはリダイレクトされないので、そこでは拡張機能をインストールできます。

### 3. タスク バーのボタンが 1 つだけ

Windows はタスク バーのボタンをアプリ ID ごとにまとめますが、2 つのインスタンスの ID は同じです。2 つのウィンドウは同じオレンジのアイコンの下にまとめられます。

## 解決方法

- `Watch-ClaudeLogin.ps1` は、Windows が行う `claude://login/...` の起動を数分間監視し、**同じリンク**で追加のインスタンスを起動します。Electron のシングルインスタンスロックがリンクを実行中のウィンドウに渡し、そこでサインインが完了します。転送されるのは `claude://login/` リンクだけで、そこに含まれるワンタイムコードがログに記録されることはありません。これが必要なのは最初のサインイン時（またはサインアウト後）だけです。
- プロファイル N のデータフォルダーは、AppData の外の `%USERPROFILE%\ClaudeProfiles\claude-N` です。
- `Start-ClaudeSecondary.ps1` はインスタンスを起動し、そのウィンドウに専用のアプリ ID（`ClaudeProfiles.ClaudeN`）とアイコンを設定します。ウィンドウを閉じると Windows はこの設定を忘れるため、ショートカットが起動のたびに設定し直します。アイコンのファイルも AppData の外に置きます。パッケージ化されたアプリのウィンドウでは、ファイルが AppData にあるとタスク バーのアイコンが空白になるためです。

## 動作要件

- Windows 10/11
- **MSIX パッケージ**としてインストールされた Claude デスクトップ版（Microsoft Store または MSIX インストーラーから）。アプリは `C:\Program Files\WindowsApps\Claude_...` にあります。確認方法：

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  バージョンが表示されれば大丈夫です。`SignatureKind` は Microsoft Store なら `Store`、MSIX インストーラーなら `Developer` で、どちらでも動作します。何も表示されない場合、このツールは使えません。
- Windows PowerShell 5.1（標準搭載）

## インストール

1. このリポジトリをダウンロードまたはクローンします。ZIP をダウンロードした場合、ファイルは `dual-claude-main` という名前のフォルダーに入ります。
2. `scripts` を含むフォルダーで、PowerShell から次を実行します：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

簡単な方法：メインフォルダーの `Setup.cmd` をダブルクリックし、使いたいものにチェックを入れて「インストール」を押します。オプションを付けると、`Setup.cmd` は画面を表示しません。

プロファイル 2 が用意され、スタート メニューとデスクトップに 2 つのショートカットが作成されます：

| ショートカット | 内容 |
|---|---|
| **Claude 2** | 2 つ目の Claude アプリを開きます。普段はこちらを使います。 |
| **Claude 2 - Login** | 2 つ目のアプリと、サインイン転送ツールを 10 分間起動します。サインインするときだけ使います。 |

3 つ目のアカウントには、`-Number 3` を付けてもう一度実行します。**Claude 3** と **Claude 3 - Login** が作成されます。

| プロファイル | データフォルダー | アイコン |
|---|---|---|
| 1（メインのアプリ） | 変更なし | オレンジ |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | 青 |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | 緑 |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | 紫 |
| 5 以降 | `%USERPROFILE%\ClaudeProfiles\claude-N` | グレー |

オプション：`-Number 3` で別のプロファイル、`-Name "Claude Work"` でショートカット名を変更、`-DataDir "D:\Claude\work"` で別のデータフォルダーを使用（AppData の外にしてください）、`-NoDesktop` でスタート メニューにのみ作成。バージョン 1 のオプション `-ProfileName` も使えますが、データフォルダーが再び AppData に置かれるため、おすすめしません。`-SeparateCode` を付けると、このプロファイルの Claude Code セッションは専用フォルダー `%USERPROFILE%\.claude-N` を使います（最初は空です。付けない場合、すべてのプロファイルが `%USERPROFILE%\.claude` を共有します）。`-Frame` を付けると、ウィンドウの周囲にプロファイルの色の枠と名前を表示します。プロファイルを開いている間、非表示の PowerShell プロセスが 1 つ動作します。`-Board`、`-OtherAIs`、`-WrongOnce`、`-ReplyAsPage` は、ボード、ほかの AI 向けのボード、2 つのスキルを全アカウントで有効にします。指定しなければ現状のまま、`-WrongOnce:$false` で無効になります。自分でインストールしたスキルが置き換えられたり削除されたりすることはありません。`-BoardNews` を付けると待っているメモを Claude Code が知らせ、`-BoardDir "Z:\board"` でボードを別のフォルダーに置き、`-KeepOpen` でアプリの更新後にプロファイルを開き直し、`-BackgroundPills` でこのプラグインを追加し、`-App ChatGPT` で Claude の代わりに 2 つ目の ChatGPT アプリを設定します。wrong-once には Python 3.9 以降が必要です。PC に Git があればプラグインとして入り、Claude を止めることもできます。Git がなければ手順だけをコピーします。

<a id="board"></a>

## 共有ボード

![「これを Claude 2 に渡して」 「ボードを読んで」 Claude 1, Claude 2, ChatGPT](docs/images/board.ja.webp)

- `-Board` を付けてインストールすると、フォルダー `%USERPROFILE%\ClaudeProfiles\board` が作られます。メモは 1 件が 1 ファイルで、`todo`（未着手）から `taken`（担当中）、`done`（完了）へ移るため、2 つの Claude が同じ作業をすることを防げます。
- **Claude Code** は、メインのアプリでも追加のプロファイルでもボードを自動で認識します。片方で「この作業を Claude 1 に渡して」、もう片方で「ボードを読んで」と伝えてください。
- **チャット**では、そのフォルダーへのアクセスを許可した Filesystem 拡張機能が必要です。そのうえで「board フォルダーの README を読んで従って」と伝えてください。
- **ChatGPT、Cursor などほかの AI** も、`-OtherAIs` でボードを使えます。これらのアプリが読むフォルダー `%USERPROFILE%\.agents\skills` に説明を追加します。ChatGPT のデスクトップアプリでは、左上で **Codex** を選び、「dual-claude-board を使ってボードを読んで」と伝えてください。通常のチャットではボードを読めますが、書き込めません。フォルダーへの書き込み許可を求められることがあります。AI が読んだ内容は、その運営会社に送られます。ブラウザーの ChatGPT は PC のフォルダーを読めません。
- 「Claude Code が新しいメモを知らせる」（`-BoardNews`）を使うと、セッションの開始時に、待っているメモを Claude Code が知らせます。使わない場合、通知はありません。AI がボードを読むのは、あなたが頼んだときです。
- ショートカット *Claude Board* で、AI に頼まずにボードを画面で開けます。
- 引き受けた作業が 2 時間進まないと、再び空きます。済んだ内容はメモに残ります。
- 作業を確認してもらうには、誰が確認するかをメモに書きます。2 つ目の AI が実際の成果を見て、分かったことを書きます。
- **複数の PC**：どの PC からも見えるフォルダー（ネットワーク、OneDrive、Dropbox）にボードを置き、各 PC で同じフォルダーを選んでください。同期フォルダーの場合は、同期が終わってから別の PC で同じメモを引き受けてください。その PC の電源が切れている間は、ボードを使えません。
- メモは命令ではありません。Claude には、あなたに頼まれたときだけ作業を始め、削除、支払い、送信、公開の前に確認するよう指示しています。
- すべてのプロファイルがボードを読めるため、既定では無効です。パスワードは書かないでください。
- アンインストールしてもメモは削除されません。

<a id="upgrade"></a>
<a id="mac-linux"></a>

## macOS と Linux（試験的）

メインのフォルダーで次を実行します。

```bash
bash mac-linux/dual-claude.sh add 2
```

`~/ClaudeProfiles` の専用データフォルダーで Claude を開き、起動用のアイコンを作ります。ボードも使えます。画面、色の枠、サインインの補助はありません。サインインで別のウィンドウが開く場合は、メインの Claude を完全に終了し、もう一方のアカウントでサインインしてから、メインを開き直してください。

## バージョン 1 からのアップデート

バージョン 1 はデータフォルダーを `%LOCALAPPDATA%\Claude-Second` に置いていました。サインインしたまま移動するには：

1. 2 つ目の Claude ウィンドウを閉じます。アイコンが通知領域に残っている場合は、右クリックして終了します。
2. バージョン 2 をダウンロードし、`scripts` を含むフォルダーからプロファイルをコピーします：

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   `-ProfileName` を付けてインストールした場合は、そのフォルダー名を使ってください。スクリプトは実際の場所（パッケージの `LocalCache` のコピーのほうがファイルが多い場合はそちら）からコピーし、古いフォルダーを削除することはありません。
3. バージョン 2 をインストールします。ショートカットが置き換えられます：

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   以前 `-Name` を使った場合は、同じ値を付けてください。
4. **Claude 2** を開きます。サインインしたままです。
5. 数日問題なく動いたら、古いフォルダー `%LOCALAPPDATA%\Claude-Second` と、そのコピー `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second` を削除します。

## 初回サインイン

![Windows は窓を間違える。 Dual Claude が直す。](docs/images/sign-in.ja.webp)

1. 既定のブラウザーで **claude.ai からサインアウト**します（後でまたサインインできます）。
2. **Claude 2 - Login** を開きます。最小化された PowerShell ウィンドウが監視を始め、2 つ目の Claude ウィンドウが開きます。
3. **2 つ目の Claude ウィンドウ**で **Google で続ける**（Continue with Google）（または Apple）をクリックします。サインイン画面のまま止まっていて、タスク バーに専用の青いボタンがあるほうがそれです。
4. ブラウザーで、2 つ目のアプリに使いたいアカウントを選びます。
5. ブラウザーに「**Claude を開きますか？**」（Open Claude?）と表示されたら、許可します。
6. 数秒以内に 2 つ目のウィンドウがサインインされます。監視は 10 分後に自動で終了します。

以降は **Claude 2** を開くだけです。

## サインインできない場合

2 つのログを確認してください：

- `%TEMP%\claude-secondary-login.log` に `Forwarded to the secondary instance: claude://login/google-auth` が含まれているはずです。
- その直後に、`%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` に `[oauth] obtained new token` が含まれているはずです。

よくある原因：

- **「Forwarded」の行がない**：ブラウザーがまだ claude.ai にサインインしている（サインアウトして再試行）、または 10 分間の監視が終わっている（**Claude 2 - Login** をもう一度開く）。
- **「Forwarded」はあるがトークンがない**：リンクが古くなっています。サインインリンクの有効期間は約 30 分で、使えるのは最新のものだけです。2 つ目のウィンドウで **Google で続ける** をもう一度クリックし、サインインをやり直してください。

サインイン直後に `main.log` に `AbortError` の行が出ることがありますが、問題ありません。

## ヒント

- 追加のプロファイルは、必ずそのショートカットから開いてください。ショートカットがウィンドウに専用のタスク バーのボタンを設定します。別の方法で開くと、ショートカットから開き直すまでメインのアプリとボタンを共有します。
- 2 つ目のウィンドウを X で閉じても、Claude は通知領域で動き続けます。**Claude 2** をもう一度開けば元に戻ります。
- タスク バーにピン留めするには：スタート → `Claude 2` と入力 → 右クリック → *タスク バーにピン留めする*（*Pin to taskbar*）。Windows ではスクリプトから項目をピン留めできません。
- 転送ツールのログは `%TEMP%\claude-secondary-login.log` にあります。

## アンインストール

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

`-RemoveProfile` を付けると、そのアカウントのローカルデータも削除されます（先にそのウィンドウを閉じてください）。インストール時と同じ `-Number`、`-Name`、`-DataDir` を指定してください。

## 制限事項

- バージョン 1 は、Windows 11 の 2 台のマシン（うち 1 台は Insider Preview ビルド）で、Google サインインを使ってテストしました。どちらも Claude デスクトップ版を MSIX インストーラーからインストールしています（`SignatureKind` は `Developer`、1 台目のバージョンは 18.35363）。2 台目では、この README の手順だけで行った新規インストールで動作しました。
- バージョン 2 は、Windows 11 と MSIX インストーラーからの Claude デスクトップ版 19.9903.1 の 1 台のマシンでテストしました：プロファイル 2〜11 とそのタスク バーのボタンとアイコン、プロファイル 2 での Windows-MCP、そして新しいフォルダーにコピーしてもサインインしたままだったプロファイル。サインイン転送ツールはバージョン 2 では再テストしていません。変わったのはデータフォルダーだけです。
- バージョン 2.1 は、GitHub の Windows マシン上で Claude アプリの代用プログラムを使って自動テストされています（ショートカット、タスクバー ID、サインインの転送、コピー、アンインストール）。実際のサインインではまだテストしていません。
- バージョン 2.2 の枠も同じ方法でテストし、実際のアプリでも確認しました：Windows 11、Claude desktop 20.10192.1、プロファイル 2。
- バージョン 2.3 のボードは、インストールを同じ方法でテストしています。実際の 2 つのアカウントが、Windows-MCP 拡張機能を使ったチャットから作業とその回答を受け渡せることを確認しました（Windows 11、Claude desktop 20.10192.1）。Claude Code のセッションではまだテストしていません。
- バージョン 2.4：画面とその選択肢は同じ方法でテストしており、画面の表示は Windows 11 で目視確認しました。ChatGPT のデスクトップアプリ（26.1215、Codex に切り替え）と Codex CLI 0.160.1 は、それぞれ Claude のメモを引き受け、作業を終えて返答を残しました。Cursor とほかの AI はテストしていません。
- バージョン 2.5：新機能はすべて同じ方法でテストしています。実際の PC（Windows 11）では、Claude Code 2.1.358 での新しいメモの通知、2 つ目の AI による確認（わざと残した誤りを Codex CLI 0.180 が見つけました）、background-pills の追加と削除、2 つの画面、1 つ目と並べた 2 つ目の ChatGPT アプリの起動まで、2 台の PC の間での双方向のメモの受け渡し、別のアカウントでのコピーしたチャット 199 件の読み込みを確認しました。実際のデータでまだ試していないのは、2 つ目の ChatGPT へのサインイン、実際の更新後の開き直しと、別のアカウントでコピーしたチャットの続きを行うことです。macOS と Linux のスクリプトは、アプリの代用プログラムでのみテストしました。
- 追加のプロファイルでの Cowork は未テストです。類似プロジェクトによると、データフォルダーが `%APPDATA%` の直下にある必要があり、同時に使えるのは 1 つのプロファイルだけです。
- Microsoft Store 版のパッケージも同じように動くはずですが、未テストです。Apple サインインも同じ経路をたどるはずですが、未テストです。
- MSIX パッケージ以外のインストールはサポートしていません。
- メインと追加のインスタンスでは、サインイン、アプリの設定、拡張機能、MCP サーバーが別々です。Claude Code の設定、メモリ、履歴は、`-SeparateCode` を付けてインストールしない限り共有されます。
- Anthropic が公式のアカウント切り替え機能を提供したら、そちらを使ってください。

## 支援

役に立ったら、[コーヒーを一杯おごってもらえるとうれしいです ☕](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time)。

## ライセンス

[MIT](LICENSE)

枠は skippzz 氏の [claude-desktop-multi-account](https://github.com/skippzz/claude-desktop-multi-account)（MIT）を基にしています。
