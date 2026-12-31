#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -f ../scripts/xcode-env.sh && "${CLASHBAR_ENV_READY:-}" != 1 ]]; then
    MACAPPS_APP_NAME=ClashBar
    MACAPPS_APP_ROOT="$PWD"
    MACAPPS_REQUIRE_XCODE=1
    source ../scripts/xcode-env.sh
    export CLASHBAR_BUILD_DIR="$MACAPPS_BUILD_DIR" CLASHBAR_ENV_READY=1
else
    source Scripts/build-env.sh
fi
[[ "${CLASHBAR_DISTRIBUTION:-direct}" == direct && "${CLASHBAR_UPDATE_TEST:-0}" == 0 ]] || exit 1
unset SIGN_IDENTITY CLASHBAR_CREATE_UPDATE_KEY
export CLASHBAR_SIGNING_KEY_FILE="${CLASHBAR_SIGNING_KEY_FILE:-$HOME/Library/Application Support/ClashBar/UpdateSigning/ed25519.privatekey}"
[[ -f "$CLASHBAR_SIGNING_KEY_FILE" ]] || { echo "缺少已有更新密钥。"; exit 1; }
[[ "$(xcrun swift Scripts/update-key.swift)" == "$(cat Resources/UpdatePublicKey.txt)" ]] || { echo "更新密钥不匹配。"; exit 1; }
VERSION="$(plutil -extract CFBundleShortVersionString raw -o - Resources/Info.plist)"
BUILD_NUMBER="$(plutil -extract CFBundleVersion raw -o - Resources/Info.plist)"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-(alpha|beta|rc)\.[0-9]+)?$ && "$BUILD_NUMBER" =~ ^[1-9][0-9]*$ ]] || exit 1
WORK="${CLASHBAR_XCODE_WORK:-$CLASHBAR_BUILD_DIR/Notary/$VERSION-$BUILD_NUMBER}"
ARCHIVE="$WORK/Direct.xcarchive"
STAGED="$ARCHIVE/Products/Applications/ClashBar.app"
OPTIONS="$WORK/developer-id-upload.plist"
export CLASHBAR_RELEASE_DIR="$CLASHBAR_BUILD_DIR/releases/$VERSION-$BUILD_NUMBER"

verify_bundle() {
    local info="$1/Contents/Info.plist"
    [[ "$(plutil -extract CFBundleIdentifier raw -o - "$info")" == org.clashbar.ClashBar ]]
    [[ "$(plutil -extract CFBundleShortVersionString raw -o - "$info")" == "$VERSION" ]]
    [[ "$(plutil -extract CFBundleVersion raw -o - "$info")" == "$BUILD_NUMBER" ]]
    [[ "$(plutil -extract SUPublicEDKey raw -o - "$info")" == "$(cat Resources/UpdatePublicKey.txt)" ]]
    [[ "$(plutil -extract SUFeedURL raw -o - "$info")" == "https://raw.githubusercontent.com/fangxuanxin/ClashBar/main/appcast.xml" ]]
    [[ "$(plutil -extract SURequireSignedFeed raw -o - "$info")" == true ]]
    [[ "$(plutil -extract SUVerifyUpdateBeforeExtraction raw -o - "$info")" == true ]]
    if plutil -extract ClashBarUpdateTest raw -o - "$info" >/dev/null 2>&1; then exit 1; fi
    lipo "$1/Contents/MacOS/ClashBar" -verify_arch arm64 x86_64
    codesign --verify --strict --deep "$1"
}

case "${1:-}" in
    prepare)
        [[ ! -e "$ARCHIVE" ]] || { echo "已有归档，保留原文件。"; exit 1; }
        Scripts/build.sh --universal
        mkdir -p "$ARCHIVE/Products/Applications"
        ditto "$CLASHBAR_BUILD_DIR/ClashBar.app" "$STAGED"
        codesign --force --options runtime --sign "${DEVELOPMENT_SIGN_IDENTITY:-Apple Development}" "$STAGED"
        verify_bundle "$STAGED"
        TEAM="$(codesign -dv --verbose=4 "$STAGED" 2>&1 | sed -n 's/^TeamIdentifier=//p')"
        IDENTITY="$(codesign -dv --verbose=4 "$STAGED" 2>&1 | sed -n 's/^Authority=\(Apple Development:.*\)/\1/p')"
        [[ "$TEAM" =~ ^[A-Z0-9]{10}$ && -n "$IDENTITY" ]]
        META="$ARCHIVE/Info.plist"
        plutil -create xml1 "$META"
        plutil -insert ArchiveVersion -integer 2 "$META"
        plutil -insert Name -string ClashBar "$META"
        plutil -insert SchemeName -string ClashBar "$META"
        plutil -insert CreationDate -date "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$META"
        plutil -insert ApplicationProperties -dictionary "$META"
        plutil -insert ApplicationProperties.ApplicationPath -string Applications/ClashBar.app "$META"
        plutil -insert ApplicationProperties.CFBundleIdentifier -string org.clashbar.ClashBar "$META"
        plutil -insert ApplicationProperties.CFBundleShortVersionString -string "$VERSION" "$META"
        plutil -insert ApplicationProperties.CFBundleVersion -string "$BUILD_NUMBER" "$META"
        plutil -insert ApplicationProperties.Architectures -json '["arm64","x86_64"]' "$META"
        plutil -insert ApplicationProperties.SigningIdentity -string "$IDENTITY" "$META"
        plutil -insert ApplicationProperties.Team -string "$TEAM" "$META"
        plutil -create xml1 "$OPTIONS"
        plutil -insert method -string developer-id "$OPTIONS"
        plutil -insert destination -string upload "$OPTIONS"
        plutil -insert signingStyle -string automatic "$OPTIONS"
        plutil -insert teamID -string "$TEAM" "$OPTIONS"
        plutil -insert manageAppVersionAndBuildNumber -bool false "$OPTIONS"
        echo "已准备直装版归档 $ARCHIVE"
        ;;
    submit)
        verify_bundle "$STAGED"
        [[ ! -e "$ARCHIVE/Submissions" ]] || { echo "已有提交，请运行 finish。"; exit 1; }
        [[ "$(plutil -extract method raw -o - "$OPTIONS")" == developer-id ]]
        [[ "$(plutil -extract destination raw -o - "$OPTIONS")" == upload ]]
        [[ "$(plutil -extract teamID raw -o - "$OPTIONS")" == "$(plutil -extract ApplicationProperties.Team raw -o - "$ARCHIVE/Info.plist")" ]]
        xcrun xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$OPTIONS" \
            -exportPath "$WORK/developer-id-upload" -allowProvisioningUpdates
        ;;
    finish|wait)
        verify_bundle "$STAGED"
        [[ ! -e "$CLASHBAR_RELEASE_DIR" ]] || { echo "已有同版本产物，保留原文件。"; exit 1; }
        export CLASHBAR_RELEASE_APP="$WORK/Notarized/ClashBar.app"
        if [[ ! -d "$CLASHBAR_RELEASE_APP" ]]; then
            [[ -d "$ARCHIVE/Submissions" ]] || { echo "归档尚未提交公证。"; exit 1; }
            deadline=$((SECONDS + 172800))
            delay=60
            while true; do
                if xcrun xcodebuild -exportNotarizedApp -archivePath "$ARCHIVE" -exportPath "$WORK/Notarized" > "$WORK/export-status.log" 2>&1; then
                    break
                fi
                if [[ "$1" != wait || "$SECONDS" -ge "$deadline" ]] || ! grep -Eq 'processing and not ready|Code=-(1001|1003|1005|1009|1200)([^0-9]|$)' "$WORK/export-status.log"; then
                    echo "未能导出，请检查 $WORK/export-status.log"
                    exit 1
                fi
                echo "$(date '+%F %T') 尚未取得公证结果，${delay} 秒后重新查询。"
                sleep "$delay"
                if [[ "$delay" -lt 900 ]]; then delay=$((delay * 2 > 900 ? 900 : delay * 2)); fi
            done
        fi
        verify_bundle "$CLASHBAR_RELEASE_APP"
        codesign --verify -R='anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' "$CLASHBAR_RELEASE_APP"
        codesign -dv --verbose=4 "$CLASHBAR_RELEASE_APP" 2>&1 | grep -Fx "TeamIdentifier=$(plutil -extract ApplicationProperties.Team raw -o - "$ARCHIVE/Info.plist")" >/dev/null
        xcrun stapler validate "$CLASHBAR_RELEASE_APP"
        spctl --assess --type execute "$CLASHBAR_RELEASE_APP"
        mkdir -p "$CLASHBAR_BUILD_DIR/releases"
        FINAL_DIR="$CLASHBAR_RELEASE_DIR"
        CLASHBAR_RELEASE_DIR="$(mktemp -d "$CLASHBAR_BUILD_DIR/releases/.candidate.XXXXXX")"
        ditto -c -k --sequesterRsrc --keepParent "$CLASHBAR_RELEASE_APP" "$CLASHBAR_RELEASE_DIR/ClashBar.zip"
        uv run --no-project Scripts/release-feed.py
        (cd "$CLASHBAR_RELEASE_DIR" && shasum -a 256 -c SHA256SUMS)
        CHECK="$(mktemp -d "$WORK/Check.XXXXXX")"
        ditto -x -k "$CLASHBAR_RELEASE_DIR/ClashBar.zip" "$CHECK"
        diff -qr "$CLASHBAR_RELEASE_APP" "$CHECK/ClashBar.app"
        verify_bundle "$CHECK/ClashBar.app"
        xcrun stapler validate "$CHECK/ClashBar.app"
        spctl --assess --type execute "$CHECK/ClashBar.app"
        [[ ! -e "$FINAL_DIR" ]]
        mv "$CLASHBAR_RELEASE_DIR" "$FINAL_DIR"
        echo "已生成候选，未公开发布 $FINAL_DIR"
        ;;
    *) echo "用法：Scripts/release-xcode.sh prepare | submit | finish | wait"; exit 2 ;;
esac
