#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source Scripts/build-env.sh
APP="$CLASHBAR_BUILD_DIR/AppStore/ClashBar.app"
[[ -d "$APP" ]] || { echo '请先构建商店版。' >&2; exit 1; }
codesign --verify --strict "$APP"
codesign -d --entitlements :- "$APP" > "$CLASHBAR_BUILD_DIR/AppStore/checked-entitlements.plist" 2>/dev/null
[[ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.app-sandbox' "$CLASHBAR_BUILD_DIR/AppStore/checked-entitlements.plist")" == true ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.network.client' "$CLASHBAR_BUILD_DIR/AppStore/checked-entitlements.plist")" == true ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.files.user-selected.read-write' "$CLASHBAR_BUILD_DIR/AppStore/checked-entitlements.plist")" == true ]]
for key in CFBundleIdentifier CFBundleShortVersionString CFBundleVersion; do
    [[ "$(plutil -extract "$key" raw -o - "$APP/Contents/Info.plist")" == "$(plutil -extract "$key" raw -o - Resources/Info.plist)" ]] || { echo "错误：商店版 $key 与直装版不一致。"; exit 1; }
done
plutil -lint "$APP/Contents/Info.plist" "$APP/Contents/Resources/PrivacyInfo.xcprivacy"
[[ -s "$APP/Contents/Resources/PrivacyPolicy.txt" ]]
[[ -s "$APP/Contents/Resources/AppIcon.icns" ]]
if /usr/libexec/PlistBuddy -c Print "$APP/Contents/Info.plist" | rg -q 'SUFeedURL|SUPublicEDKey|SUEnable'; then
    echo '错误：商店版仍含自动更新配置。' >&2; exit 1
fi
if otool -L "$APP/Contents/MacOS/ClashBar" | rg -q 'Sparkle'; then
    echo '错误：商店版仍依赖 Sparkle。' >&2; exit 1
fi
[[ ! -d "$APP/Contents/Frameworks/Sparkle.framework" ]]
ARCHS="$(lipo -archs "$APP/Contents/MacOS/ClashBar")"
[[ "$ARCHS" == *arm64* && "$ARCHS" == *x86_64* ]]
if [[ "${1:-}" == --submission ]]; then
    [[ -s "$APP/Contents/embedded.provisionprofile" ]]
    codesign --verify -R='anchor apple generic' "$APP"
    VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")"
    [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
    BUILD_NUMBER="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist")"
    [[ "$BUILD_NUMBER" =~ ^[0-9]+$ ]]
fi
echo '✓ 商店包静态检查通过；沙盒运行、签名资格和 Apple 上传验证仍需分别完成。'
