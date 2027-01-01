#!/bin/bash
# 打包 MiniClipboard.app 并安装到 /Applications（可用参数指定其他目录）
set -euo pipefail

cd "$(dirname "$0")/.."
APP_NAME="MiniClipboard"
BUNDLE="$APP_NAME.app"
INSTALL_DIR="${1:-/Applications}"

echo "==> 编译 release 二进制"
swift build -c release

STAGE="$(mktemp -d)/$BUNDLE"
mkdir -p "$STAGE/Contents/MacOS" "$STAGE/Contents/Resources"

echo "==> 组装 .app 包"
cp ".build/release/$APP_NAME" "$STAGE/Contents/MacOS/"
cp Packaging/Info.plist "$STAGE/Contents/Info.plist"
printf 'APPL????' > "$STAGE/Contents/PkgInfo"
if [[ -f "Assets/AppIcon.icns" ]]; then
    cp Assets/AppIcon.icns "$STAGE/Contents/Resources/"
fi

echo "==> 代码签名（优先使用稳定本地证书，辅助功能授权不因更新失效）"
if ! codesign --force --sign "MiniClipboard Local" "$STAGE" 2>/dev/null; then
    echo "    （未找到本地证书，回退 ad-hoc 签名）"
    codesign --force --sign - "$STAGE"
fi

TARGET="$INSTALL_DIR/$BUNDLE"
if [[ -d "$TARGET" ]]; then
    echo "==> 已存在旧版本，替换之"
    if pgrep -x "$APP_NAME" > /dev/null; then
        pkill -x "$APP_NAME" || true
        sleep 1
    fi
    rm -rf "$TARGET"
fi

echo "==> 安装到 $TARGET"
cp -R "$STAGE" "$TARGET"

echo "==> 完成：$TARGET"
