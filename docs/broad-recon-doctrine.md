# 全領域索敵ドクトリン（Broad Recon Doctrine）— 計画B

> 制定: 2026-08-01 ／ 制定者: ヤン・ウェンリー（索敵係）／ 承認: ラインハルト様
> 対象: SNS壁内以外のすべての索敵領域（ウェブ・学術・ニュース・市場・特許・書籍・地域・内部知識）
> 原則: **有料サービス完全除外**・公開API・公式RSS・自前スクリプト

---

## 0. ドクトリンの位置づけ

計画A（SNS壁内索敵）が「壁の内側」を狙うのに対し、本ドクトリン（計画B）は「壁の外側と空の上」— つまり**公開情報を最大限活用する索敵**を体系化する。壁の内側より情報量は多いが、ノイズも多い。**取捨選択と信頼性評価が勝負**になる。

## 1. 索敵領域と無料チャネル一覧

| 領域 | チャネル | 認証 | 検証状態 |
|---|---|---|---|
| ウェブ検索 | web_search（Serper/Tavily/Exa/Firecrawl/TinyFish + キーレス） | APIキー済 | ✅ 稼働 |
| ウェブ取得 | web_fetch / web_crawl / web_screenshot / Jina Reader | 不要 | ✅ 稼働 |
| 学術プレプリント | arXiv API（https://export.arxiv.org/api/query） | 不要 | ✅ 検証済 |
| 学術メタ | Semantic Scholar（web_search自動発火経由。直接はレート制限429） | 不要 | ⚠️ 間接利用 |
| ニュース | Google News RSS（https://news.google.com/rss/search?q=...&hl=ja&gl=JP&ceid=JP:ja） | 不要 | ✅ 検証済 |
| 技術コミュニティ | V2EX API / GitHub(gh CLI) / Bilibili(クッキー2段) | 不要/一部 | ✅ 稼働 |
| 日本語クリエイター | note RSS（https://note.com/ユーザーID/rss） | 不要 | ✅ 稼働 |
| 動画・講演 | yt-dlp（字幕・メタデータ） | 不要 | ✅ 稼働 |
| 書籍メタデータ | Open Library API（https://openlibrary.org/search.json?q=...）✅ ／ Google Books API（日本語制限あり） | 不要 | ✅ 検証済 |
| 特許 | Google Patents（公開ページ web_fetch） | 不要 | 🔶 未検証 |
| 天気・地域 | Open-Meteo（https://api.open-meteo.com/v1/forecast?...）✅ | 不要 | ✅ 検証済 |
| 内部知識 | gbrain / wiki / fabric | 内部 | ✅ 稼働 |

## 2. 検証済みコマンド集

### 2.1 学術（arXiv）
```bash
# 検索（タイトル・要約・著者を取得）
curl -s --max-time 15 "https://export.arxiv.org/api/query?search_query=all:AI+agent&max_results=5" -H "User-Agent: recon/1.0"
# 分野指定（cs.AI の最新）
curl -s --max-time 15 "https://export.arxiv.org/api/query?search_query=cat:cs.AI&sortBy=submittedDate&sortOrder=descending&max_results=5"
```
→ 最先端の研究動向を追う。技術トレンドの一次情報源。

### 2.2 ニュース（Google News RSS）
```bash
# 日本語ニュース検索
curl -s "https://news.google.com/rss/search?q=クエリ&hl=ja&gl=JP&ceid=JP:ja"
# トピック別（出版業界の例）
curl -s "https://news.google.com/rss/search?q=出版+電子書籍&hl=ja&gl=JP&ceid=JP:ja"
```
→ 業界動向の定点観測。feedparser でパースして要約に使う。

### 2.3 書籍メタデータ（Open Library API・無料）✅ 検証済
```bash
# 書籍検索（日本語書籍もヒット）
curl -s "https://openlibrary.org/search.json?q=銀河英雄伝説&limit=5"
# 著者検索
curl -s "https://openlibrary.org/search.json?author=田中芳樹&limit=5"
```
→ 出版計画・書誌調査・競合書籍の把握に有効。
※ Google Books API は日本語書籍の検索に制限があるため、Open Library を優先する。

### 2.4 特許（Google Patents）
```bash
# web_fetch で検索ページを取得
# https://patents.google.com/?q=AI+エージェント&country=JP
```
→ 技術の特許動向・先行技術調査。

### 2.5 天気・地域（Open-Meteo・無料・キー不要）
```bash
curl -s "https://api.open-meteo.com/v1/forecast?latitude=34.69&longitude=135.79&daily=temperature_2m_max&timezone=Asia%2FTokyo"
```

## 3. 信頼性評価の規律（計画Bの生命線）

公開情報はノイズが多い。以下の規律を守る:

1. **一次情報優先**: 公式ドキュメント > 解説ブログ > SNS > まとめサイト
2. **日付確認**: 情報の鮮度。古い情報を新しいと誤認するな
3. **複数ソース**: 重要な主張は2以上の独立ソースで裏付け
4. **確信度4段階**: 確定 / 学術的コンセンサス / 議論中 / 推測
5. **対立見解**: 意図的に反対意見を探す
6. **レート制限を尊重**: 無料APIは制限が厳しい（Semantic Scholar 429等）。間引いて使う

## 4. 学術・ニュースの索敵フロー

```
調査要求
  ↓
① gbrain で既知情報を確認（内部知識）
  ↓ 足りない
② arXiv / Google News RSS / ウェブ検索 で当たりをつける
  ↓ 候補が見つかる
③ web_fetch / web_crawl で一次情報を取得
  ↓
④ 信頼性評価（日付・出典・確信度）→ 報告
  ↓
⑤ 重要情報は gbrain にタグ recon で記録
```

## 5. 実装メモ

- [x] arXiv API 検証済み（2026-08-01）
- [x] Google News RSS 検証済み（2026-08-01）
- [x] Open-Meteo 検証済み（2026-08-01）
- [x] Open Library API 検証済み（2026-08-01、日本語書籍5件ヒット）
- [ ] 定例索敵スクリプト（recon-cron）作成

---

*公開情報の海で溺れないために、私は羅針盤ではなく「読み」を磨く。*
*—— ヤン・ウェンリー*

---

## 6. 運用知見（実戦で得た罠と回避策）— 2026-08-02 追記

### Open Library API
- **`q` パラメータは3文字以上必須**。`q=AI` は 422 エラーになる。3文字未満の検索は `title=AI` 等のフィールド指定で回避する
- 日本語クエリは動作するが、索引に無い語は0件（例: 「人工知能」→ 英語表記 "artificial intelligence" 推奨）
- **ISBN エンドポイントは存在しない ISBN でも HTTP 200 + `{}` を返す**。空オブジェクト判定が必須

### YouTube 字幕（yt-dlp）
- デフォルト設定では字幕取得不可（PO Token 検証に引っかかる）
- **回避策**: `--write-auto-subs --extractor-args "youtube:player_client=android_vr"` で安定取得（検証済み）
- 429 レート制限は待機で回復する

### 一般
- 無料APIは必ずレート制限がある。間引いて使う
- 健全性チェックは `scripts/recon-doctor.sh` で定期実行する（5チャネル・HTTP 200確認）
