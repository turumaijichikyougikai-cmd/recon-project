#!/bin/bash
# =============================================================================
# news-rss.sh — Google News RSS 検索スクリプト（日本語）
# =============================================================================
# 【概要】
#   Google News の RSS 検索結果を日本語（hl=ja, gl=JP）で取得し、
#   記事タイトル・リンク・公開日付を一覧表示する。
#   出版・電子書籍など、艦隊の関心領域のニュース収集に使う。
#
# 【使い方】
#   bash news-rss.sh "出版 電子書籍"
#   （実行可能ビットは付けていないので、bash 経由で実行すること）
#
# 【依存ツール】
#   - curl     : RSS 取得用
#   - python3  : feedparser でパース（無い場合は標準ライブラリで代替）
#
# 【注意】
#   秘密情報は一切含まない。API キー等は不要の公開 RSS である。
# =============================================================================

set -uo pipefail   # 未定義変数エラー・パイプライン失敗を検知する

# --- 0. 定数定義 -------------------------------------------------------------
UA="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"

# Google News RSS の検索エンドポイント
# パラメータ: q=検索語 / hl=言語(ja) / gl=国(JP) / ceid=地域(JP:ja)
BASE_URL="https://news.google.com/rss/search"

# 表示件数（多い場合はここを変更）
MAX_ITEMS=20

# --- 1. 引数チェック ---------------------------------------------------------
if [ $# -ne 1 ]; then
    echo "使用方法: $0 \"検索キーワード\"" >&2
    echo "例      : $0 \"出版 電子書籍\"" >&2
    exit 1
fi
QUERY="$1"

# --- 2. RSS の取得 ------------------------------------------------------------
# q パラメータは URL エンコードが必須。--data-urlencode + -G で自動エンコード
echo "▶ Google News RSS を取得中: \"$QUERY\""
RSS=$(curl -s -A "$UA" \
    -G "$BASE_URL" \
    --data-urlencode "q=$QUERY" \
    --data "hl=ja" \
    --data "gl=JP" \
    --data "ceid=JP:ja" \
    --connect-timeout 20)

# 取得失敗チェック（空レスポンスはネットワーク起因の可能性が高い）
if [ -z "$RSS" ]; then
    echo "✗ RSS の取得に失敗しました（ネットワーク接続を確認してください）" >&2
    exit 1
fi

# --- 3. パースと表示 ----------------------------------------------------------
echo ""
echo "=== Google News 検索結果: \"$QUERY\" ==="

if python3 -c 'import feedparser' 2>/dev/null; then
    # --- feedparser が使える場合（推奨） ---
    # 標準入力から RSS を流し込み、タイトル・リンク・日付を表示する
    echo "$RSS" | MAX_ITEMS="$MAX_ITEMS" python3 -c '
import feedparser, sys, os

max_items = int(os.environ.get("MAX_ITEMS", "20"))
feed = feedparser.parse(sys.stdin.read())

if not feed.entries:
    print("(記事が見つかりませんでした)")
    sys.exit(0)

print(f"▶ ヒット {len(feed.entries)} 件（先頭 {max_items} 件を表示）")
print("")
for entry in feed.entries[:max_items]:
    print("■ " + entry.get("title", "(タイトルなし)"))
    print("  リンク: " + entry.get("link", "(リンクなし)"))
    print("  日付  : " + entry.get("published", entry.get("updated", "(日付不明)")))
    print("")
'
else
    # --- feedparser が無い場合のフォールバック ---
    # 標準ライブラリ xml.etree で RSS 2.0 の item 要素を直接パースする
    echo "$RSS" | MAX_ITEMS="$MAX_ITEMS" python3 -c '
import sys, os
import xml.etree.ElementTree as ET

max_items = int(os.environ.get("MAX_ITEMS", "20"))
root = ET.fromstring(sys.stdin.read())

# RSS 2.0 の channel > item 構造をたどる
items = []
for item in root.iter("item"):
    title = item.findtext("title") or "(タイトルなし)"
    link = item.findtext("link") or "(リンクなし)"
    pub_date = item.findtext("pubDate") or "(日付不明)"
    items.append((title, link, pub_date))

if not items:
    print("(記事が見つかりませんでした)")
    sys.exit(0)

print(f"▶ ヒット {len(items)} 件（先頭 {max_items} 件を表示）")
print("")
for title, link, pub_date in items[:max_items]:
    print("■ " + title)
    print("  リンク: " + link)
    print("  日付  : " + pub_date)
    print("")
'
fi

echo "✓ 完了"
