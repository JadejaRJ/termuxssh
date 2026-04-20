#!/usr/bin/env bash
# Bootstrap script — run once after cloning.
# Requires Flutter SDK to be installed and on PATH.
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== TermuxSSH Setup ==="

# 1. Verify Flutter is available
if ! command -v flutter &>/dev/null; then
    echo "ERROR: Flutter not found. Install Flutter and add it to your PATH."
    echo "       https://docs.flutter.dev/get-started/install"
    exit 1
fi

echo "Flutter: $(flutter --version --machine 2>/dev/null | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("frameworkVersion","?"))' 2>/dev/null || flutter --version | head -1)"

# 2. Create local.properties if it doesn't exist
LOCAL_PROPS="$SCRIPT_DIR/android/local.properties"
if [ ! -f "$LOCAL_PROPS" ]; then
    FLUTTER_SDK=$(flutter sdk-path 2>/dev/null || dirname "$(dirname "$(which flutter)")")
    echo "flutter.sdk=$FLUTTER_SDK" > "$LOCAL_PROPS"
    echo "sdk.dir=${ANDROID_HOME:-$HOME/Android/Sdk}" >> "$LOCAL_PROPS"
    echo "Created android/local.properties"
fi

# 3. Bootstrap missing Android scaffold from flutter create (does not overwrite existing files)
if [ ! -f "$SCRIPT_DIR/android/gradlew" ]; then
    echo "Bootstrapping Android scaffold via flutter create..."
    TMP=$(mktemp -d)
    flutter create --org com.termuxssh --project-name termuxssh --platforms android "$TMP" --quiet
    # Copy scaffold without overwriting our custom files
    cp -rn "$TMP/android/." "$SCRIPT_DIR/android/"
    rm -rf "$TMP"
    echo "Scaffold applied."
fi

# 4. Install pub dependencies
cd "$SCRIPT_DIR"
flutter pub get

echo ""
echo "=== Done! ==="
echo ""
echo "Build release APK:  flutter build apk --release"
echo "Build debug APK:    flutter build apk --debug"
echo "Install on device:  flutter install"
echo ""
echo "Before first use, run in Termux:"
echo "  echo 'allow-external-apps = true' >> ~/.termux/termux.properties"
echo "  pkg install sshpass   # optional, enables auto-password"
