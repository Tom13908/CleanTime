#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

APP_NAME="CleanTime"
BIN_NAME="CleanTime"
APP="$ROOT/dist/$APP_NAME.app"
BUILD="$ROOT/.build"
STAGE="$BUILD/bundle-stage"
SDK="$(xcrun --show-sdk-path)"
MIN_MACOS="14.0"

mkdir -p "$BUILD"

# 图标：每个尺寸按目标像素直接绘制，再用自带编码器压 PNG，最后拼 icns。
# 不用 sips / iconutil，因为它们会把已经压好的 PNG 重新编码放大。
echo "==> 生成图标"
swiftc -O -sdk "$SDK" -o "$BUILD/make-icon" \
    "$ROOT/Tools/MakeIcon/main.swift" \
    "$ROOT/Tools/PNGEncoder.swift" \
    -framework AppKit

ICON_DIR="$BUILD/icons"
/bin/rm -rf "$ICON_DIR"
mkdir -p "$ICON_DIR"

ICON_PARTS=()
for s in 16 32 64 128 256 512 1024; do
    "$BUILD/make-icon" "$ICON_DIR/icon-$s.png" "$s"
    ICON_PARTS+=("$ICON_DIR/icon-$s.png")
done

swiftc -O -sdk "$SDK" -o "$BUILD/pack-icns" "$ROOT/Tools/pack-icns.swift"
"$BUILD/pack-icns" "$BUILD/AppIcon.icns" "${ICON_PARTS[@]}"

# -Osize：优先体积；-wmo：整体模块优化，跨文件裁掉未用代码；
# -dead_strip：链接期删除不可达段；strip -x：去掉本地符号表（约省 30～50 KB）。
build_slice() {
    local arch="$1"
    echo "==> 编译 $arch"
    swiftc -Osize -wmo \
        -target "$arch-apple-macosx$MIN_MACOS" \
        -sdk "$SDK" \
        -Xlinker -dead_strip \
        -o "$BUILD/$BIN_NAME-$arch" \
        "$ROOT"/Sources/CleanTime/*.swift \
        -framework AppKit \
        -framework CoreGraphics \
        -framework ApplicationServices
    strip -x "$BUILD/$BIN_NAME-$arch"
}

build_slice arm64
build_slice x86_64

echo "==> 合并通用二进制"
lipo -create "$BUILD/$BIN_NAME-arm64" "$BUILD/$BIN_NAME-x86_64" \
    -output "$BUILD/$BIN_NAME"
/bin/rm -f "$BUILD/$BIN_NAME-arm64" "$BUILD/$BIN_NAME-x86_64"

echo "==> 组装 bundle"
/bin/rm -rf "$STAGE"
mkdir -p "$STAGE/Contents/MacOS" "$STAGE/Contents/Resources"

cp "$BUILD/$BIN_NAME" "$STAGE/Contents/MacOS/$BIN_NAME"
cp "$ROOT/Resources/Info.plist" "$STAGE/Contents/Info.plist"
cp "$BUILD/AppIcon.icns" "$STAGE/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$STAGE/Contents/PkgInfo"

codesign --force --sign - "$STAGE" >/dev/null 2>&1 || echo "    (ad-hoc 签名跳过)"

mkdir -p "$ROOT/dist"
/bin/rm -rf "$APP"
mv "$STAGE" "$APP"

echo "==> 完成"
echo "    架构：$(lipo -archs "$APP/Contents/MacOS/$BIN_NAME")"
echo "    $APP"
du -sh "$APP"
