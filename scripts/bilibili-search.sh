#!/bin/bash
# =============================================================================
# bilibili-search.sh — Bilibili 動画検索スクリプト（クッキー2段方式）
# =============================================================================
# 【概要】
#   Bilibili（ビリビリ）の動画検索 API を叩き、ヒットした動画の
#   タイトルと URL を一覧表示する。
#   「クッキー2段方式」: まず TOP ページにアクセスしてクッキーを取得し
#   （第1段）、そのクッキーを使って検索 API を呼び出す（第2段）。
#   Bilibili は未認証の API アクセスを弾くことがあるため、この2段構えで
#   成功率を高めている。
#
# 【使い方】
#   bash bilibili-search.sh "AIエージェント"
#   （実行可能ビットは付けていないので、bash 経由で実行すること）
#
# 【依存ツール】
#   - curl               : HTTP 通信用
#   - jq または python3  : JSON パース用（どちらか一方があれば動作）
#
# 【注意】
#   秘密情報（クッキー・キー等）は一切含まない。クッキーは実行時に
#   一時ファイルへ取得し、終了時に自動削除する。
# =============================================================================

set -uo pipefail   # 未定義変数エラー・パイプライン失敗を検知する

# --- 0. 定数定義 -------------------------------------------------------------
# ブラウザの User-Agent（Bilibili はボット的な UA を拒否することがあるため必須）
UA="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"

# 一時クッキーファイル（$$ = プロセスID を付けて並行実行時の衝突を回避）
COOKIE_FILE="/tmp/bilibili_cookies_$$.txt"

# クッキー取得用の TOP ページ（第1段）
TOP_URL="https://www.bilibili.com/"

# 検索 API 本体（第2段）。Referer ヘッダー必須
API_URL="https://api.bilibili.com/x/web-interface/search/all/v2"

# スクリプト終了時に一時クッキーファイルを必ず削除する
trap 'rm -f "$COOKIE_FILE"' EXIT

# --- 1. 引数チェック ---------------------------------------------------------
if [ $# -ne 1 ]; then
    echo "使用方法: $0 \"検索キーワード\"" >&2
    echo "例      : $0 \"AIエージェント\"" >&2
    exit 1
fi
QUERY="$1"

# --- 2. クッキー取得（第1段）--------------------------------------------------
# TOP ページにアクセスしてサーバー発行のクッキーをファイルに保存する
echo "▶ クッキー取得中: $TOP_URL"
if ! curl -s -c "$COOKIE_FILE" \
        -A "$UA" \
        -o /dev/null \
        --connect-timeout 15 \
        "$TOP_URL"; then
    echo "✗ クッキー取得に失敗しました（ネットワーク接続を確認してください）" >&2
    exit 1
fi

# クッキーが本当に取得できたか確認（空ファイルなら中断）
if [ ! -s "$COOKIE_FILE" ]; then
    echo "✗ クッキーを取得できませんでした（TOP ページが応答していない可能性）" >&2
    exit 1
fi
echo "✓ クッキー取得成功"

# --- 3. 検索 API 呼び出し（第2段）---------------------------------------------
# keyword は URL エンコードが必要。python3 で確実にエンコードする
if command -v python3 >/dev/null 2>&1; then
    ENCODED_QUERY=$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$QUERY")
else
    # python3 が無い場合は curl の --data-urlencode に頼る（下記 -G 方式）
    ENCODED_QUERY=""
fi

echo "▶ 検索実行: \"$QUERY\""

if [ -n "$ENCODED_QUERY" ]; then
    # python3 でエンコード済みの場合: URL を直接組み立てる
    RESPONSE=$(curl -s -b "$COOKIE_FILE" \
        -A "$UA" \
        -H "Referer: https://www.bilibili.com/" \
        -H "Accept: application/json, text/plain, */*" \
        --connect-timeout 15 \
        "${API_URL}?keyword=${ENCODED_QUERY}&page=1")
else
    # python3 が無い場合: -G と --data-urlencode で自動エンコードさせる
    RESPONSE=$(curl -s -b "$COOKIE_FILE" \
        -A "$UA" \
        -H "Referer: https://www.bilibili.com/" \
        -H "Accept: application/json, text/plain, */*" \
        -G "$API_URL" \
        --data-urlencode "keyword=$QUERY" \
        --data "page=1" \
        --connect-timeout 15)
fi

# --- 4. エラーチェック --------------------------------------------------------
if [ -z "$RESPONSE" ]; then
    echo "✗ 検索 API が応答しませんでした（一時的な制限の可能性）" >&2
    exit 1
fi

# API のビジネスコードを確認（0 以外は API 側のエラー）
if command -v python3 >/dev/null 2>&1; then
    CODE=$(echo "$RESPONSE" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("code", -999))' 2>/dev/null || echo "parse_error")
    if [ "$CODE" != "0" ]; then
        echo "✗ 検索 API がエラーを返しました (code=$CODE)" >&2
        echo "  原因例: リクエスト過多・地域制限・クッキー失効" >&2
        exit 1
    fi
fi

# --- 5. 結果のパースと表示 -----------------------------------------------------
# jq があれば jq で、無ければ python3 でパースする（HTML タグも除去する）
echo ""
echo "=== 検索結果: \"$QUERY\" ==="

if command -v jq >/dev/null 2>&1; then
    # jq 版: result_type=video のブロックだけを抜き出し、タイトル・URL を表示
    echo "$RESPONSE" | jq -r '
        .data.result[]
        | select(.result_type == "video")
        | .data[]
        | "■ \(.title | gsub("<[^>]*>"; ""))\n   URL: \(.arcurl)"
    ' 2>/dev/null || {
        echo "(動画検索結果が見つかりませんでした)"
    }
else
    # python3 版（jq が無い環境向けフォールバック）
    echo "$RESPONSE" | python3 -c '
import json, sys, re

try:
    data = json.load(sys.stdin)
except Exception:
    print("(レスポンスの JSON を解析できませんでした)")
    sys.exit(0)

results = data.get("data", {}).get("result", [])
found = False
for block in results:
    if block.get("result_type") != "video":
        continue
    for item in block.get("data", []):
        # タイトル内の <em class="keyword"> 等の HTML タグを除去
        title = re.sub(r"<[^>]*>", "", item.get("title", ""))
        url = item.get("arcurl", "")
        print("■ " + title)
        print("   URL: " + url)
        found = True

if not found:
    print("(動画検索結果が見つかりませんでした)")
' || echo "(パースに失敗しました)"
fi

echo ""
echo "✓ 完了"
