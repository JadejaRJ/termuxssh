#!/usr/bin/env bash
# Install Android SDK command-line tools and required build components.
# Run this once before building the APK.
set -e

ANDROID_SDK_DIR="$HOME/Android/Sdk"
CMDLINE_TOOLS_VERSION="11076708"
CMDLINE_TOOLS_URL="https://dl.google.com/android/repository/commandlinetools-linux-${CMDLINE_TOOLS_VERSION}_latest.zip"
REQUIRED_API=34

echo "=== Android SDK Installer ==="
echo "Install path: $ANDROID_SDK_DIR"
echo ""

# ── 1. Prerequisites ──────────────────────────────────────────────────────────
for tool in curl unzip java; do
    if ! command -v "$tool" &>/dev/null; then
        echo "ERROR: '$tool' is required but not found."
        if [ "$tool" = "java" ]; then
            echo "  Install with: sudo apt install default-jdk  (or openjdk-17-jdk)"
        elif [ "$tool" = "curl" ]; then
            echo "  Install with: sudo apt install curl"
        elif [ "$tool" = "unzip" ]; then
            echo "  Install with: sudo apt install unzip"
        fi
        exit 1
    fi
done
echo "[OK] Prerequisites: curl, unzip, java"

# ── 2. Download command-line tools ────────────────────────────────────────────
CMDLINE_ZIP="/tmp/cmdline-tools.zip"
if [ ! -f "$CMDLINE_ZIP" ]; then
    echo "Downloading Android command-line tools..."
    curl -L -o "$CMDLINE_ZIP" "$CMDLINE_TOOLS_URL" --progress-bar
else
    echo "[SKIP] command-line tools zip already downloaded"
fi

# ── 3. Extract ────────────────────────────────────────────────────────────────
CMDLINE_DEST="$ANDROID_SDK_DIR/cmdline-tools/latest"
mkdir -p "$CMDLINE_DEST"
echo "Extracting to $CMDLINE_DEST..."
unzip -q -o "$CMDLINE_ZIP" -d "/tmp/cmdline-extract"
# The zip extracts to a folder called 'cmdline-tools'; move its contents to 'latest'
cp -r /tmp/cmdline-extract/cmdline-tools/. "$CMDLINE_DEST/"
rm -rf /tmp/cmdline-extract

SDKMANAGER="$CMDLINE_DEST/bin/sdkmanager"
chmod +x "$SDKMANAGER"
echo "[OK] sdkmanager ready"

# ── 4. Export ANDROID_HOME for this session ───────────────────────────────────
export ANDROID_HOME="$ANDROID_SDK_DIR"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"

# ── 5. Accept licenses ────────────────────────────────────────────────────────
echo "Accepting Android SDK licenses..."
yes | "$SDKMANAGER" --licenses >/dev/null 2>&1 || true

# ── 6. Install required components ───────────────────────────────────────────
echo "Installing SDK components (this may take a few minutes)..."
"$SDKMANAGER" \
    "platform-tools" \
    "build-tools;${REQUIRED_API}.0.0" \
    "platforms;android-${REQUIRED_API}"

echo "[OK] SDK components installed"

# ── 7. Persist env vars in shell profile ─────────────────────────────────────
PROFILE_FILE="$HOME/.bashrc"
if [ -f "$HOME/.zshrc" ]; then
    PROFILE_FILE="$HOME/.zshrc"
fi

EXPORT_BLOCK="
# Android SDK (added by TermuxSSH setup)
export ANDROID_HOME=\"$ANDROID_SDK_DIR\"
export PATH=\"\$ANDROID_HOME/cmdline-tools/latest/bin:\$ANDROID_HOME/platform-tools:\$PATH\"
"

if ! grep -q "ANDROID_HOME" "$PROFILE_FILE" 2>/dev/null; then
    echo "$EXPORT_BLOCK" >> "$PROFILE_FILE"
    echo "[OK] Added ANDROID_HOME to $PROFILE_FILE"
else
    echo "[SKIP] ANDROID_HOME already in $PROFILE_FILE"
fi

# ── 8. Update local.properties ────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_PROPS="$SCRIPT_DIR/android/local.properties"
if [ -f "$LOCAL_PROPS" ]; then
    # Update sdk.dir line
    sed -i "s|^sdk.dir=.*|sdk.dir=$ANDROID_SDK_DIR|" "$LOCAL_PROPS"
else
    FLUTTER_SDK=$(flutter sdk-path 2>/dev/null || dirname "$(dirname "$(which flutter)")")
    echo "flutter.sdk=$FLUTTER_SDK" > "$LOCAL_PROPS"
    echo "sdk.dir=$ANDROID_SDK_DIR" >> "$LOCAL_PROPS"
fi
echo "[OK] Updated android/local.properties"

# ── 9. Verify with flutter doctor ─────────────────────────────────────────────
echo ""
echo "Running flutter doctor..."
ANDROID_HOME="$ANDROID_SDK_DIR" flutter doctor --android-only 2>/dev/null || flutter doctor 2>/dev/null | grep -A3 "Android"

echo ""
echo "=== Done! Android SDK installed at $ANDROID_SDK_DIR ==="
echo ""
echo "Reload your shell or run:"
echo "  export ANDROID_HOME=\"$ANDROID_SDK_DIR\""
echo "  export PATH=\"\$ANDROID_HOME/cmdline-tools/latest/bin:\$ANDROID_HOME/platform-tools:\$PATH\""
echo ""
echo "Then build with:"
echo "  flutter build apk --release"
