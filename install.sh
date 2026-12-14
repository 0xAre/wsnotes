#!/bin/sh
# Install wsnotes (Linux x86_64 / macOS arm64) from GitHub Releases.
# Usage: curl -fsSL https://raw.githubusercontent.com/0xAre/wsnotes/main/install.sh | sh

set -eu

REPO="0xAre/wsnotes"
INSTALL_DIR="${WSNOTES_INSTALL_DIR:-$HOME/.local/bin}"
BIN_NAME="${WSNOTES_BIN:-wsnotes}"
REQ_VER="${WSNOTES_VERSION:-}"

die() {
    printf '  ERROR: %s\n' "$1" >&2
    exit 1
}

step() {
    printf '  %s\n' "$1"
}

command -v curl >/dev/null 2>&1 || die "curl is required."

OS="$(uname -s)"
ARCH="$(uname -m)"
case "${OS}:${ARCH}" in
    Linux:x86_64|Linux:amd64)
        ASSET_NAME="wsnotes-x86_64-unknown-linux-gnu"
        ;;
    Darwin:arm64|Darwin:aarch64)
        ASSET_NAME="wsnotes-aarch64-apple-darwin"
        ;;
    *)
        die "Unsupported platform: ${OS} ${ARCH}. Supported: Linux x86_64, macOS arm64."
        ;;
esac

printf '\n wsnotes installer\n\n'

if [ -n "$REQ_VER" ]; then
    VER_CLEAN="$(printf '%s' "$REQ_VER" | sed 's/^v//')"
    API_URL="https://api.github.com/repos/${REPO}/releases/tags/v${VER_CLEAN}"
    step "Checking release v${VER_CLEAN}..."
else
    API_URL="https://api.github.com/repos/${REPO}/releases/latest"
    step "Checking latest release..."
fi

REL_JSON="$(curl -fsSL -H "Accept: application/vnd.github+json" -H "User-Agent: wsnotes-installer" "$API_URL")" \
    || die "Failed to query GitHub Releases."

TAG="$(printf '%s\n' "$REL_JSON" | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
[ -n "$TAG" ] || die "Could not parse release tag."
step "Version: ${TAG}"

DL_URL="https://github.com/${REPO}/releases/download/${TAG}/${ASSET_NAME}"
SUMS_URL="https://github.com/${REPO}/releases/download/${TAG}/SHA256SUMS"

mkdir -p "$INSTALL_DIR"
DEST_PATH="${INSTALL_DIR}/${BIN_NAME}"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM
TMP_BIN="${TMP_DIR}/${ASSET_NAME}"

step "Downloading ${ASSET_NAME}..."
curl -fL --progress-bar -H "User-Agent: wsnotes-installer" -o "$TMP_BIN" "$DL_URL" \
    || die "Download failed: ${DL_URL}"

if curl -fsSL -H "User-Agent: wsnotes-installer" -o "${TMP_DIR}/SHA256SUMS" "$SUMS_URL" 2>/dev/null; then
    EXPECTED="$(awk -v name="$ASSET_NAME" '{ f=$2; sub(/^\*/, "", f); if (f == name) { print tolower($1); exit } }' "${TMP_DIR}/SHA256SUMS")"
    [ -n "$EXPECTED" ] || die "Entry for '${ASSET_NAME}' missing from SHA256SUMS."
    if command -v sha256sum >/dev/null 2>&1; then
        ACTUAL="$(sha256sum "$TMP_BIN" | awk '{ print tolower($1) }')"
    elif command -v shasum >/dev/null 2>&1; then
        ACTUAL="$(shasum -a 256 "$TMP_BIN" | awk '{ print tolower($1) }')"
    else
        ACTUAL=""
    fi
    if [ -n "$ACTUAL" ]; then
        [ "$ACTUAL" = "$EXPECTED" ] || die "SHA-256 mismatch (expected ${EXPECTED}, got ${ACTUAL})."
        step "SHA-256 verified."
    fi
fi

chmod 755 "$TMP_BIN"
mv -f "$TMP_BIN" "$DEST_PATH"
step "Installed: ${DEST_PATH}"

case ":${PATH}:" in
    *":${INSTALL_DIR}:"*) ;;
    *)
        printf '\n  Add to PATH if not already configured:\n    export PATH="%s:$PATH"\n' "$INSTALL_DIR"
        ;;
esac

printf '\n Done! Run: %s\n\n' "$BIN_NAME"
