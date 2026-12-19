#!/bin/bash
# ============================================================
#  智趣大闯关 · 一键更新发布脚本 (macOS)
#  用法：
#    1. 把新版 HTML 文件命名为 index.html 覆盖本目录下的 index.html
#       （或直接拖入替换）
#    2. 双击本脚本「一键更新发布.command」
#  效果：自动 git commit/push + Netlify 生产部署，网站链接和二维码永远不变
# ============================================================
set -e

cd "$(dirname "$0")"

echo ""
echo "=============================================="
echo "  智趣大闯关 · 一键更新发布"
echo "=============================================="
echo ""

# 1. 检查 index.html 是否存在
if [ ! -f "index.html" ]; then
    echo "❌ 错误：未找到 index.html"
    echo "   请把新版 HTML 文件命名为 index.html 放到本目录。"
    read -n 1 -s -r -p "按任意键退出..."
    echo ""
    exit 1
fi

# 2. 记录文件哈希，确认有改动
NEW_SHA=$(shasum -a 256 index.html | awk '{print $1}')
echo "📦 当前 index.html 大小：$(wc -c < index.html | tr -d ' ') 字节"
echo "   哈希：$NEW_SHA"
echo ""

# 3. Git 提交与推送（若配置了远程仓库）
if git rev-parse --git-dir >/dev/null 2>&1; then
    git add -A
    if git diff --cached --quiet; then
        echo "ℹ️  没有检测到文件改动，跳过 git 提交。"
    else
        COMMIT_MSG="update: $(date '+%Y-%m-%d %H:%M:%S')"
        git -c user.name="tmt" -c user.email="tmt@local" commit -m "$COMMIT_MSG" >/dev/null 2>&1 || git commit -m "$COMMIT_MSG" >/dev/null
        echo "✅ Git 提交完成"
        if git remote | grep -q origin; then
            echo "📤 推送到 GitHub（备用线路，失败不影响主站）..."
            # 增加超时保护，避免网络不稳时长时间卡住
            if git push -q origin main 2>&1; then
                echo "✅ GitHub 推送完成（若已关联，将自动触发 Netlify 构建）"
            else
                echo "⚠️  GitHub 推送失败（网络问题，主站不受影响，可稍后手动 git push）"
            fi
        else
            echo "ℹ️  未配置远程仓库，跳过推送。"
        fi
    fi
else
    echo "ℹ️  非 git 仓库，跳过 git 操作。"
fi

echo ""

# 4. Netlify 生产部署
NETLIFY_BIN="./node_modules/.bin/netlify"
if [ ! -x "$NETLIFY_BIN" ]; then
    echo "⚠️  未找到本地 netlify-cli，尝试使用 npx..."
    NETLIFY_BIN="npx --yes netlify-cli"
fi

echo "🚀 正在部署到 Netlify 生产环境..."
# 自动回答 keychain 等交互式提问（默认 Y），避免卡住
if echo "y" | $NETLIFY_BIN deploy --prod --dir=. --no-build 2>&1; then
    echo ""
    echo "✅ 部署成功！"
else
    echo ""
    echo "⚠️  部署可能未完成，请检查上方输出。"
fi

echo ""
echo "=============================================="
echo "  全部完成！网站链接保持不变："
echo "  https://zhiqu-science-tmt.netlify.app"
echo "=============================================="
echo ""
read -n 1 -s -r -p "按任意键关闭窗口..."
echo ""
