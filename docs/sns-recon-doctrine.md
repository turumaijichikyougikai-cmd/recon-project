# SNS壁内索敵ドクトリン（SNS Inner-Wall Reconnaissance Doctrine）

> 制定: 2026-08-01 ／ 制定者: ヤン・ウェンリー（索敵係）／ 承認: ラインハルト様（絶対命令）
> 原則: **有料サービス完全除外**。既存の最強ソリューションの設計思想を研究し、自前で再現・応用する。

---

## 0. 基本原則（ドクトリンの憲法）

1. **一銭も払わない** — 有料API・有料データサービス・有料プロキシは一切使わない。無料で達成できる方法のみ採用する。
2. **最強を盗む** — 有料/高性能ツールの「設計思想」を研究し、その仕組みを自前で再現する。具体的には:
   - **OpenCLI 方式**（最強）: ブラウザ拡張 → ローカルAPI → CLI の3段構成で、ログイン済みブラウザのセッションを無料再利用して壁の内側を読む
   - **twitter-cli 方式**: クッキーを環境変数に保持し、プライベートエンドポイントを叩く + リトライチェーンで耐障害性を確保
   - **agent-reach 方式**: doctor（健全性チェック）→ 多バックエンドルーティング → リトライチェーン の運用体系
3. **リスクは事前に数える** — アカウント停止・レート制限・クッキー漏洩。壁の内側に入るには必ず代償が伴う。防御策を先に敷く。
4. **読むだけで書かない** — リサーチは原則リードオンリー。書き込み（投稿・コメント・いいね）は行わない。

---

## 1. 壁の分類と無料アクセス経路マップ

| プラットフォーム | 壁の厚さ | 無料アクセス経路（優先順） | 認証 | 状態(5号機) |
|---|---|---|---|---|
| **V2EX** | なし | 公式公開API | 不要 | ✅ 稼働 |
| **GitHub** | なし | gh CLI / 公開API | トークン | ✅ 稼働 |
| **YouTube** | なし | yt-dlp（字幕・情報） | 不要 | ✅ 稼働 |
| **Bilibili** | 薄い | ①公開検索API(curl) ②bili-cli（詳細） | ①不要 ②任意 | ⚠️ 検索のみ |
| **note** | 薄い | ①公式RSS ②BrowserClaw(ログイン済) | 不要/セッション | ⚠️ 要設定 |
| **Reddit** | 中 | ①公式RSS(/r/sub/.rss) ②OpenCLI ③rdt-cli+Cookie | ①不要 ②セッション | ❌ 未整備 |
| **X/Twitter** | 厚い | ①twitter-cli+Cookie ②OpenCLI ③BrowserClaw | セッション | ❌ 未整備 |
| **Facebook** | 厚い | OpenCLI（Chromeセッション再利用） | セッション | ❌ 未整備 |
| **Instagram** | 厚い | OpenCLI | セッション | ❌ 未整備 |
| **小红书** | 厚い | ①OpenCLI ②xhs-cli（旧式） | セッション | ❌ 未整備 |
| **雪球** | 中 | Cookie導入手動構成 | セッション | ❌ 未整備 |
| **LinkedIn** | 厚い | linkedin-scraper | セッション | ❌ 未整備 |

**分類の読み方**: 壁が厚いほど価値が高い（＝ウェブ検索が絶対に届かない情報）。厚い壁こそ索敵の主戦場。

---

## 2. 三層索敵アーキテクチャ

```
┌─────────────────────────────────────────────────┐
│ 第1層: 公開網（0円・認証不要・常時稼働）           │
│   RSS / V2EX API / Bilibili API / YouTube字幕    │
│   GitHub検索 / Jina Reader / web_search(5API)    │
│   → 広く浅く。レーダーの基本波。                  │
├─────────────────────────────────────────────────┤
│ 第2層: セッション再利用（0円・要ログイン態）       │
│   OpenCLI（Chrome/BrowserClaw拡張）              │
│   twitter-cli / rdt-cli（クッキー環境変数）       │
│   → 壁の内側へ。狙った深度の情報を直接読む。       │
├─────────────────────────────────────────────────┤
│ 第3層: 直接操作（0円・最強・要注意）               │
│   BrowserClaw（ログイン済みブラウザ直接操作）      │
│   → 全プラットフォームの壁内をUIレベルで閲覧。     │
│     最も確実だが最も遅く、最も目立つ。             │
└─────────────────────────────────────────────────┘
第4層（統合）: 取得した情報は gbrain / wiki / fabric に蓄積し、次回以降の索敵を高速化する。
```

**運用原則**: 第1層で広く当たりをつけ、第2層で深掘りし、第3層は確実性が最優先のときだけ使う。3層すべてが同一セッション内でフォールバック可能。

---

## 3. プラットフォーム別戦術

### 3.1 V2EX（公開API・無料・即時）
```bash
# ホットトピック（匿名でOK）
curl -s "https://www.v2ex.com/api/topics/hot.json" -H "User-Agent: agent-reach/1.0"
# ノード別トピック
curl -s "https://www.v2ex.com/api/topics/show.json?node_name=programmer"
```
→ 技術コミュニティの生の声。日本語エンジニアのトレンド把握に最適。

### 3.2 GitHub（gh CLI・無料）
```bash
gh search repos "query" --sort stars --limit 10
gh search code "query" --limit 10
gh issue list --repo owner/repo --search "query"
```
→ オープンソースの動向・新技術の浸透度を測る。

### 3.3 YouTube（yt-dlp・無料）
```bash
# 字幕取得（トーク内容の分析に）
yt-dlp --write-sub --skip-download --sub-langs ja -o "/tmp/%(id)s" "URL"
# 検索（限定的）
yt-dlp "ytsearch5:クエリ" --get-title --get-id
```
→ 動画コンテンツの内容まで読める。Podcast/講演の文字起こし代替。

### 3.4 Bilibili（公開API・クッキー2段方式）
```bash
# 検索（クッキー2段方式: 先にセッション確立、その後検索。直接curlは412で弾かれる）
UA="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 Chrome/126.0 Safari/537.36"
curl -s -c /tmp/bili_ck.txt -o /dev/null -A "$UA" "https://www.bilibili.com/"
curl -s -b /tmp/bili_ck.txt -A "$UA" -e "https://www.bilibili.com/" \
  "https://api.bilibili.com/x/web-interface/search/all/v2?keyword=QUERY&page=1"
# 詳細・人気・ランキングは bilibili-cli（pipx install bilibili-cli、Python3.12以下推奨）
```
→ 中国圏のトレンド・技術動向。英語圏検索が届かない領域をカバー。✅ 2026-08-01 実装済み（動作確認済み: AIエージェント検索20件）

### 3.5 note（公式RSS・無料）✅ 実装済み
```bash
# ユーザー別RSS（noteの標準機能）
curl -s "https://note.com/keity717/rss"  # 動作確認済み 2026-08-01
# マガジンRSS
curl -s "https://note.com/ユーザーID/m/マガジンID/rss"
```
→ 日本語クリエイター経済圏の定点観測。出版業界の動向把握に有効。

### 3.6 Reddit（RSS→OpenCLI）✅ RSS実装済み
```bash
# 公式RSS（認証不要・無料・最速）✅ 動作確認済み
curl -s "https://www.reddit.com/r/サブレディット/.rss" -H "User-Agent: recon-agent/1.0"
curl -s "https://www.reddit.com/r/サブレディット/search.rss?q=クエリ&restrict_sr=1"
# 壁内（ログイン態が必要な領域）はOpenCLI
opencli reddit search "クエリ" -f yaml
```
→ RSS が壁の隙間。ログイン必須の深部は OpenCLI で。

### 3.7 X/Twitter（twitter-cli・要Cookie）
```bash
pipx install twitter-cli
# 認証: Cookie-Editor で x.com の Cookie をヘッダー文字列としてエクスポート
export TWITTER_AUTH_TOKEN="..." TWITTER_CT0="..."
# 検索（失敗時はリトライチェーン）
twitter search "クエリ" -n 10
# 安定系コマンド
twitter feed -n 20          # タイムライン
twitter user-posts @id -n 20 # ユーザー投稿
twitter user @id             # プロフィール
```
**リトライチェーン**: ①再試行 → ②pipx upgrade → ③OpenCLI に切替 → ④BrowserClaw直接操作。
**注意**: 検索は GraphQL エンドポイント変更で頻繁に壊れる。feed/user-posts は安定。

### 3.8 Facebook / Instagram / 小红书（OpenCLI・要拡張）
```bash
# OpenCLI は Chrome 拡張を介してログイン態を再利用（無料・最強方式）
opencli facebook search "クエリ" -f yaml
opencli instagram user ユーザー名 -f yaml
opencli xiaohongshu search "クエリ" -f yaml
opencli xiaohongshu note "NOTE_URL" -f yaml
```
→ 厚い壁の主戦場。セットアップ: ブラウザに OpenCLI 拡張を1回インストール + 対象サイトにログイン済みであること。

### 3.9 雪球（Cookie手動構成）
```bash
agent-reach configure --from-browser chrome --platform xueqiu
```

---

## 4. リスク管理（壁内に入る代償）

| リスク | 対策 |
|---|---|
| **アカウント停止**（非ブラウザAPI検知） | リサーチ専用サブアカウントを使用。メインアカウントは使わない |
| **レート制限・CAPTCHA** | 操作間隔2〜3秒。バッチは間引く。小紅書は特に厳格 |
| **クッキー漏洩** | クッキーは環境変数か設定ファイルのみ。ログには出さない |
| **エンドポイント変更** | 各CLIのリトライチェーンを遵守。壊れたら alternative backend に切替 |
| **データセンターIP検知** | 5号機（自宅IP）で運用。VPSからの高頻度アクセスは禁止 |
| **監視・痕跡** | リードオンリー徹底。書き込み系コマンドは実行しない |

---

## 5. 実装ロードマップ

### Phase 1（即時・本日）✅ 実施済み
- [x] Bilibili 公開検索API（クッキー2段方式）— 動作確認済み（AIエージェント検索20件）
- [x] feedparser 6.0.12 導入済み（RSS 処理の基盤）
- [x] note RSS（keity717）動作確認済み
- [x] Reddit RSS 動作確認済み（r/programming）
- [x] V2EX / GitHub / YouTube の戦術を SKILL.md に組み込み
- [ ] bilibili-cli（詳細・ランキング用、Python3.12指定で再試行）

### Phase 2（ユーザー操作1回必要）
- [ ] twitter-cli 導入 + Cookie-Editor で認証（ラインハルト様操作: x.com で Cookie エクスポート）
- [ ] OpenCLI 拡張をブラウザにインストール（ラインハルト様操作: 拡張1回）
- [ ] Reddit / Facebook / Instagram / 小红书 の壁内アクセス解禁

### Phase 3（運用確立）
- [ ] 索敵結果の gbrain 蓄積ルール（タグ: recon）
- [ ] 定例索敵（週次: 出版業界・技術トレンド・競合監視）の自動化
- [ ] 索敵報告書フォーマットの標準化

---

## 6. 評価指標（ドクトリンの成功基準）

- ウェブ検索では到達できない情報（壁内）を週に X 件以上取得できる
- 壁内索敵の成功率（エラーなく情報取得）が 80% 以上
- アカウント停止・警告ゼロ
- 有料サービス支出ゼロ（完全無料運用の維持）

---

*「戦場を知り己を知れば、百戦して殆うからず」— 孫子。ただし私は戦わずに知りたい。*
*—— ヤン・ウェンリー*
