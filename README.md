# recon-project — AIエージェントのための「索敵（情報収集）」ドクトリンと検証済みスクリプト集

> AIエージェントがSNS・学術・ニュース・書籍など**全領域から情報を集める**ための、
> 設計思想（ドクトリン）と検証済みスクリプトを公開するオープンソースプロジェクトです。
>
> 2つの計画を統合:
> - **計画A: SNS壁内索敵** — V2EX / Bilibili / note / Reddit など「壁の内側」
> - **計画B: 全領域索敵** — arXiv / Google News / Open Library などSNS以外の全領域

## 基本原則

このプロジェクトは次の2つの原則に立脚します。

1. **有料サービス完全除外** — 情報収集に有料API・有料サービスは一切使わない。
   公開API・RSS・公開ページ・セッション再利用だけで「壁」を越える。
2. **最強ソリューションの設計思想をコピー応用** — 既存の優れたツール群の設計思想を
   観察・学習し、自前のスクリプトに応用する。車輪の再発明ではなく、巨人の肩の上に立つ。

「レーダー」の喩えで言えば:
- これまで = 単一レーダー（ウェブ検索）で海上しか見えていなかった
- これから = 多重レーダー網（海上・空中・水中・電子・情報戦）を構築し、管制室で統合運用する

## 特徴: 3層索敵アーキテクチャ

あらゆる情報源を、**壁の高さ**に応じて3つの層に分類し、それぞれ最適な手法で攻略します。

```
第1層: 公開網（壁なし）
  公開API・RSS・公開ページ。認証不要。まずはここを全力で使う。
  例: V2EX API / Google News RSS / arXiv API / Open Library / note RSS

第2層: セッション再利用（薄い壁）
  ログイン済みセッションをCLIツール等に再利用させ、本人操作を疑似的に再現。
  例: 認証クッキーを使ったAPIアクセス / セッション経由の検索

第3層: 直接操作（厚い壁）
  ブラウザ自動操作で実際のUIを操作。ログイン・検索・閲覧・取得まで一気通貫。
  例: BrowserClaw 等によるSNS壁内の直接閲覧

第1層で済むことを第2層・第3層でやらない。無駄な複雑さ・リスクを避けるのが設計思想。
```

### 索敵領域マップ（全8領域）

| # | 領域 | 主なチャネル | 壁 | アプローチ |
|---|---|---|---|---|
| 1 | ウェブ | 検索API / ページ取得 / クロール | なし | 第1層 |
| 2 | SNS壁内 | CLIセッション / ブラウザ操作 | 厚い | 第2・3層 |
| 3 | 学術 | arXiv API / Semantic Scholar | なし | 第1層 |
| 4 | ニュース | Google News RSS / note RSS / 各種RSS | なし | 第1層 |
| 5 | 市場・ビジネス | クロール / V2EX / GitHub | 薄い | 第1・2層 |
| 6 | 特許・技術 | Google Patents / arXiv / GitHub | 薄い | 第1・2層 |
| 7 | 書籍・出版 | Open Library / Google Books / note RSS | 薄い | 第1・2層 |
| 8 | 内部知識 | ローカルナレッジベース | 内部 | 自前管理 |

### 索敵ルーティング（要求→チャネル決定）

索敵要求を受けたら、以下の順でチャネルを選択します。

1. **内部知識** — 既に知っていることは再調査しない
2. **ウェブ検索** — 一般情報
3. **領域特化チャネル**:
   - 学術的裏付けが要る → arXiv / Semantic Scholar
   - 最新ニュース → Google News RSS
   - 技術コミュニティの生の声 → V2EX / GitHub / Bilibili
   - 日本語クリエイター → note RSS
   - 英語圏SNS → Reddit 等（第2・3層）
4. **深掘り** — ページ取得 / クロール / 字幕取得 / ブラウザ操作

## 構成

```
recon-project/
├── docs/
│   ├── sns-recon-doctrine.md    # SNS壁内索敵ドクトリン（計画A）
│   │                            #   V2EX / Bilibili / note / Reddit RSS 等
│   └── broad-recon-doctrine.md  # 全領域索敵ドクトリン（計画B）
│                                #   arXiv / Google News / Open Library 等
├── scripts/
│   ├── bilibili-search.sh       # Bilibili検索（クッキー2段方式）
│   ├── news-rss.sh              # Google News 等のRSS一括取得
│   └── recon-doctor.sh          # チャネル健全性チェック（一覧/JSON出力）
└── skills/
    └── yan-wenli-recon/
        └── SKILL.md             # 索敵ペルソナスキル「ヤン・ウェンリー」
```

| パス | 内容 |
|---|---|
| `docs/sns-recon-doctrine.md` | SNS壁内索敵のドクトリン。第1〜3層それぞれの手法・検証結果・運用ノウハウ |
| `docs/broad-recon-doctrine.md` | 学術・ニュース・書籍などSNS以外の全領域索敵ドクトリン |
| `scripts/bilibili-search.sh` | Bilibili検索スクリプト。クッキー2段方式（検索→詳細取得）で実装 |
| `scripts/news-rss.sh` | ニュースRSS（Google News等）を一括取得するスクリプト |
| `scripts/recon-doctor.sh` | 全チャネルの健全性を一括チェックするスクリプト。`--json` で機械可読 |
| `skills/yan-wenli-recon/SKILL.md` | 索敵に特化したエージェントペルソナスキル。高い視点・客観性・メタ認知で情報収集を行う方法論 |

## クイックスタート

検証済みのコマンド例です。実行前に `scripts/` 配下のスクリプトも合わせてご確認ください。

### V2EX（公開API・第1層）

```bash
curl -s "https://www.v2ex.com/api/topics/hot.json" | jq '.[] | {title, url}'
```

### Bilibili（クッキー2段方式・第2層）

認証クッキーは**環境変数で管理**し、リポジトリにコミットしないでください。

```bash
# クッキーは環境変数で渡す（値はドクトリン参照）
export BILI_COOKIE="..."   # 例: SESSDATA=...; bili_jct=...
./scripts/bilibili-search.sh "検索キーワード"
```

2段方式 = 「検索でヒット一覧を取得 → 各動画の詳細を取得」の2段階でデータを揃えます。
認証情報の取り扱い・設定手順は `docs/sns-recon-doctrine.md` を参照してください。

### Google News RSS（第1層）

```bash
curl -s "https://news.google.com/rss/search?q=%E5%87%BA%E7%89%88+AI&hl=ja&gl=JP&ceid=JP:ja" \
  | xmllint --format - | head -80
```

`q=` の部分を好きな検索語に差し替えるだけで使えます。

### arXiv（学術・第1層）

```bash
curl -s "http://export.arxiv.org/api/query?search_query=all:%22AI%20agent%22&start=0&max_results=5" \
  | xmllint --format -
```

### チャネル健全性チェック

```bash
./scripts/recon-doctor.sh        # 全チャネルの状態一覧
./scripts/recon-doctor.sh --json # 機械可読出力
```

## ロードマップ

- [x] 計画A: SNS壁内索敵ドクトリン策定・第1層実装（V2EX / Bilibili / note / Reddit RSS）
- [x] 計画B: 全領域索敵ドクトリン策定・API検証（arXiv / Google News RSS / Semantic Scholar）
- [x] 索敵スクリプト集整備（bilibili-search.sh / news-rss.sh / recon-doctor.sh）
- [x] 索敵ペルソナスキル整備（skills/yan-wenli-recon/）
- [ ] 第2層の拡充（SNSセッション再利用の強化）
- [ ] 定例索敵の自動化（cron運用）
- [ ] 索敵報告書フォーマットの標準化

## 成功指標

- 8領域すべてで索敵が可能（ウェブ検索単独依存の脱却）
- 壁内索敵の成功率 80%以上
- 有料サービス支出ゼロ
- 定例索敵が自律運用される

## ライセンス

MIT License

## 免責事項

- 本プロジェクトのスクリプト・手法を利用する際は、**対象サイトの利用規約（ToS）・API利用規約・robots.txt を必ず確認・遵守**してください。
- 過剰なアクセス・自動化が禁止されているサイトでの利用は行わないでください。アクセス頻度には十分な間隔を取り、サーバーに負荷をかけないよう配慮してください。
- 認証情報（クッキー等）の取り扱いは自己責任です。リポジトリへのコミット・公開は厳禁です。
- 取得した情報の利用（転載・商用利用等）は、各情報源のライセンス・著作権に従ってください。
- 本プロジェクトの利用によって生じたいかなる損害についても、作者は責任を負いません。
