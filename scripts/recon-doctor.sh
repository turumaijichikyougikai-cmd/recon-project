#!/bin/bash
# =============================================================================
# recon-doctor.sh — 索敵チャネル健全性チェック（Doctor）
# =============================================================================
# 【概要】
#   索敵グランドプロジェクトで使用する各情報チャネルの健全性を
#   一括チェックするスクリプト。agent-reach の doctor 思想を応用したもの。
#   各チャネルに HTTP リクエストを投げ、200 が返るかで ✅/❌ を判定し、
#   最後にサマリーを表示する。
#
# 【使い方】
#   bash recon-doctor.sh     # 引数不要。実行すると結果一覧が表示される
#   （実行可能ビットは付けていないので、bash 経由で実行すること）
#
# 【チェック対象チャネル】
#   1. V2EX API        : https://www.v2ex.com/api/topics/hot.json
#   2. note RSS(ダミー) : https://note.com/example/rss   ※ダミー例（example アカウント）
#   3. Reddit RSS      : https://www.reddit.com/r/programming/.rss
#   4. arXiv API       : https://export.arxiv.org/api/query?search_query=all:electron&max_results=1
#   5. Google News RSS : https://news.google.com/rss/search?q=AI&hl=ja&gl=JP&ceid=JP:ja
#
# 【注意】
#   秘密情報は一切含まない。外部 API キー等は不要の公開エンドポイントのみ。
# =============================================================================

set -uo pipefail   # 未定義変数エラー・パイプライン失敗を検知する

# --- 0. 定数定義 -------------------------------------------------------------
# ブラウザ UA（Reddit 等はボット UA を拒否することがあるため必須）
UA="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"

# 集計用カウンタ
PASS=0
FAIL=0

# --- 1. 事前チェック（curl の存在確認）----------------------------------------
if ! command -v curl >/dev/null 2>&1; then
    echo "✗ curl が見つかりません。インストールしてください" >&2
    exit 1
fi

# --- 2. チャネルチェック関数 --------------------------------------------------
# 使い方: check_channel "表示名" "URL"
# HTTP ステータスコードが 200 なら ✅、それ以外は ❌ を表示する
check_channel() {
    local name="$1"
    local url="$2"
    local code

    # -s サイレント / -o /dev/null 本文破棄 / -w ステータスのみ出力
    # -L リダイレクト追従 / --max-time 20 秒でタイムアウト防止
    code=$(curl -s -o /dev/null -w "%{http_code}" \
        -A "$UA" \
        -L \
        --max-time 20 \
        "$url" 2>/dev/null)

    if [ "$code" = "200" ]; then
        echo "✅ $name  : HTTP 200（正常）"
        PASS=$((PASS + 1))
    else
        echo "❌ $name  : HTTP ${code:-接続失敗}（異常）"
        FAIL=$((FAIL + 1))
    fi
}

# --- 3. 全チャネルのチェック実行 ----------------------------------------------
echo "=============================================="
echo " 索敵チャネル健全性チェック（recon-doctor）"
echo "=============================================="
echo ""

# ① V2EX API（ホットトピック一覧）
check_channel "V2EX API" "https://www.v2ex.com/api/topics/hot.json"

# ② note RSS（ダミー例: example アカウント。実アカウント keity717 は公開しない）
check_channel "note RSS(ダミー)" "https://note.com/example/rss"

# ③ Reddit RSS（r/programming の最新投稿）
check_channel "Reddit RSS" "https://www.reddit.com/r/programming/.rss"

# ④ arXiv API（学術論文検索。最大1件の最小リクエストで疎通確認）
check_channel "arXiv API" "https://export.arxiv.org/api/query?search_query=all:electron&max_results=1"

# ⑤ Google News RSS（日本語設定のニュース検索）
check_channel "Google News RSS" "https://news.google.com/rss/search?q=AI&hl=ja&gl=JP&ceid=JP:ja"

# --- 4. サマリー表示 ----------------------------------------------------------
TOTAL=$((PASS + FAIL))
echo ""
echo "=============================================="
echo " サマリー"
echo "=============================================="
echo "合格: $PASS / 失敗: $FAIL / 合計: $TOTAL"

if [ "$FAIL" -eq 0 ]; then
    echo "🎉 全チャネル健全です"
    exit 0
else
    echo "⚠️  $FAIL チャネルに異常があります。要確認"
    echo "    ※ note RSS はダミー（example アカウント）を使用している。"
    echo "      実アカウントへ差し替える場合は recon-doctor.sh の URL を編集すること"
    exit 1
fi
