#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source Scripts/build-env.sh
export CLASHBAR_PASSIVE_TEST_ROOT="$(mktemp -d "$CLASHBAR_BUILD_DIR/PassiveTests.XXXXXX")"
uv run --no-project Tests/Integration/passive-latency-server.py > "$CLASHBAR_PASSIVE_TEST_ROOT/server.log" 2>&1 &
task_server=$!
trap 'kill "$task_server" 2>/dev/null || true' EXIT
for attempt in {1..100}; do
    [[ -f "$CLASHBAR_PASSIVE_TEST_ROOT/port" ]] && break
    sleep 0.1
done
[[ -f "$CLASHBAR_PASSIVE_TEST_ROOT/port" ]]
xcrun swiftc -swift-version 5 -D APP_STORE -parse-as-library -target "$(uname -m)-apple-macosx13.0" \
    -module-cache-path "$CLASHBAR_BUILD_DIR/ModuleCache" Sources/Core/*.swift \
    Sources/App/AppModel.swift Sources/App/Preferences.swift Sources/App/HistoryModel.swift \
    Tests/Integration/PassiveAppTests.swift -o "$CLASHBAR_PASSIVE_TEST_ROOT/passive-app-tests"
if [[ "${1:-}" == --sandbox ]]; then
    APP="$CLASHBAR_PASSIVE_TEST_ROOT/PassiveTests.app"
    mkdir -p "$APP/Contents/MacOS"
    cp "$CLASHBAR_PASSIVE_TEST_ROOT/passive-app-tests" "$APP/Contents/MacOS/PassiveTests"
    plutil -create xml1 "$APP/Contents/Info.plist"
    plutil -insert CFBundleIdentifier -string org.clashbar.PassiveTests "$APP/Contents/Info.plist"
    plutil -insert CFBundleExecutable -string PassiveTests "$APP/Contents/Info.plist"
    plutil -insert CFBundlePackageType -string APPL "$APP/Contents/Info.plist"
    codesign --force --sign "${TEST_SIGN_IDENTITY:--}" --entitlements Resources/AppStore.entitlements "$APP"
    codesign --verify --strict "$APP"
    CLASHBAR_TEST_PORT="$(cat "$CLASHBAR_PASSIVE_TEST_ROOT/port")" "$APP/Contents/MacOS/PassiveTests"
    [[ "$(wc -l < "$CLASHBAR_PASSIVE_TEST_ROOT/requests.jsonl")" -eq 10 ]]
    if rg -q 'delay|healthcheck' "$CLASHBAR_PASSIVE_TEST_ROOT/requests.jsonl"; then exit 1; fi
    echo "✓ 沙盒容器、出站请求、运行统计和历史写入通过"
else
    "$CLASHBAR_PASSIVE_TEST_ROOT/passive-app-tests"
fi
