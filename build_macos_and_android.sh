#!/bin/bash
# =============================================================================
# 倒数日 - macOS + Android 构建脚本
# =============================================================================
set -e

cd "$(dirname "$0")"
PROJECT_ROOT="$(pwd)"
DIST_DIR="$PROJECT_ROOT/dist"

echo "=========================================="
echo " Building Android APK (Release)"
echo "=========================================="
flutter build apk --release --obfuscate --split-debug-info=symbols --target-platform android-arm64
if [ $? -ne 0 ]; then
    echo "[ERROR] Android build failed!"
    exit 1
fi

mkdir -p "$DIST_DIR"
cp "$PROJECT_ROOT/build/app/outputs/flutter-apk/app-release.apk" "$DIST_DIR/countdown_app_android.apk"
echo "[OK] Android APK: $DIST_DIR/countdown_app_android.apk"

echo ""
echo "=========================================="
echo " Building macOS (Release)"
echo "=========================================="
flutter build macos --release
if [ $? -ne 0 ]; then
    echo "[ERROR] macOS build failed!"
    exit 1
fi

MACOS_APP="$PROJECT_ROOT/build/macos/Build/Products/Release/倒数日.app"
if [ ! -d "$MACOS_APP" ]; then
    # 有时候应用名是英文
    MACOS_APP=$(find "$PROJECT_ROOT/build/macos/Build/Products/Release" -name "*.app" -maxdepth 1 | head -1)
fi

if [ -d "$MACOS_APP" ]; then
    # 创建 DMG
    APP_NAME=$(basename "$MACOS_APP" .app)
    hdiutil create -volname "$APP_NAME" -srcfolder "$MACOS_APP" -ov -format UDZO "$DIST_DIR/countdown_app_macos.dmg" 2>/dev/null || {
        # 如果 DMG 创建失败，直接复制 .app
        cp -R "$MACOS_APP" "$DIST_DIR/"
        echo "[OK] macOS App: $DIST_DIR/$(basename "$MACOS_APP")"
    }
    if [ -f "$DIST_DIR/countdown_app_macos.dmg" ]; then
        echo "[OK] macOS DMG: $DIST_DIR/countdown_app_macos.dmg"
    fi
else
    echo "[WARN] macOS .app not found, skipping packaging"
fi

echo ""
echo "=========================================="
echo " All builds completed!"
echo "=========================================="
echo " Output directory: $DIST_DIR/"
ls -lh "$DIST_DIR/" 2>/dev/null
echo "=========================================="
