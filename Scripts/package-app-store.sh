#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${SIGN_IDENTITY:?需要 Mac App Distribution 或 Apple Distribution 应用签名身份}"
: "${INSTALLER_SIGN_IDENTITY:?需要 Mac Installer Distribution 安装包签名身份}"
: "${APP_STORE_PROFILE:?需要商店分发 provisioning profile 路径}"
case "$INSTALLER_SIGN_IDENTITY" in
    "3rd Party Mac Developer Installer:"*|"Mac Installer Distribution:"*) ;;
    *) echo '错误：安装包需要 Mac Installer Distribution 证书，不能使用 Developer ID Installer。' >&2; exit 1 ;;
esac
export CLASHBAR_DISTRIBUTION=app-store
source Scripts/build-env.sh
bash Scripts/build.sh --universal
bash Scripts/check-app-store.sh --submission
APP="$CLASHBAR_BUILD_DIR/AppStore/ClashBar.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")"
BUILD_NUMBER="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist")"
PACKAGE="$CLASHBAR_BUILD_DIR/AppStore/ClashBar-$VERSION-$BUILD_NUMBER.pkg"
[[ ! -e "$PACKAGE" ]] || { echo '错误：安装包已存在，请增加构建号后重新打包。' >&2; exit 1; }
productbuild --component "$APP" /Applications --sign "$INSTALLER_SIGN_IDENTITY" "$PACKAGE"
pkgutil --check-signature "$PACKAGE"
echo "✓ 商店提交候选包：$PACKAGE"
echo '尚未上传；请使用 Transporter 验证并上传，随后在 App Store Connect 提交审核。'
