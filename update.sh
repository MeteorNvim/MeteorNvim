#!/bin/sh
# Updates MeteorNvim's core files while keeping your personal config
# (lua/userconfig/ and settings.json are never touched).
#
# Usage: ./update.sh [path-to-nvim-config] [-y] [--from <downloaded-release-dir>]
set -eu

REPO_URL="https://github.com/MeteorNvim/MeteorNvim.git"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
NVIM_CONFIG_PATH="$CONFIG_HOME/${NVIM_APPNAME:-nvim}"
ASSUME_YES=no
FROM_DIR=""

while [ $# -gt 0 ]; do
    arg="$1"
    shift
    case "$arg" in
        -y|--yes) ASSUME_YES=yes ;;
        --from) FROM_DIR="$1"; shift ;;
        -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
        *) NVIM_CONFIG_PATH="$arg" ;;
    esac
done

if [ ! -d "$NVIM_CONFIG_PATH" ]; then
    echo "Config directory not found: $NVIM_CONFIG_PATH"
    exit 1
fi

if [ "$ASSUME_YES" != yes ]; then
    printf "Update MeteorNvim in %s? [y/N] " "$NVIM_CONFIG_PATH"
    read -r answer
    case "$answer" in
        y|Y|yes|YES) ;;
        *) echo "Aborted."; exit 0 ;;
    esac
fi

if [ -n "$FROM_DIR" ]; then
    # Already downloaded (:MeteorUpdate clones the release and runs its own update.sh)
    SRC="$FROM_DIR"
else
    TMP_DIR="$(mktemp -d)"
    trap 'rm -rf "$TMP_DIR"' EXIT INT TERM
    # Newest release tag, or main when there are none
    LATEST="$(git ls-remote --tags --refs "$REPO_URL" 'v*' | sed 's|.*refs/tags/||' | sort -V | tail -n 1)"
    echo "Downloading MeteorNvim ${LATEST:-main}..."
    if [ -n "$LATEST" ]; then
        git clone --quiet --depth 1 --branch "$LATEST" "$REPO_URL" "$TMP_DIR/MeteorNvim"
    else
        git clone --quiet --depth 1 "$REPO_URL" "$TMP_DIR/MeteorNvim"
    fi
    SRC="$TMP_DIR/MeteorNvim"
fi

# Everything MeteorNvim owns; lua/userconfig/ and settings.json stay yours
CORE_DIRS="core plugins meteor"

BACKUP_DIR="$NVIM_CONFIG_PATH/.meteor-backup/$(date +%Y%m%d-%H%M%S)"
echo "Backing up current core files to $BACKUP_DIR..."
mkdir -p "$BACKUP_DIR/lua"
for file in init.lua update.sh CHANGELOG.md; do
    [ -f "$NVIM_CONFIG_PATH/$file" ] && cp "$NVIM_CONFIG_PATH/$file" "$BACKUP_DIR/"
done
for dir in $CORE_DIRS; do
    [ -d "$NVIM_CONFIG_PATH/lua/$dir" ] && cp -r "$NVIM_CONFIG_PATH/lua/$dir" "$BACKUP_DIR/lua/"
done

echo "Installing new core files..."
mkdir -p "$NVIM_CONFIG_PATH/lua"
for file in init.lua CHANGELOG.md; do
    [ -f "$SRC/$file" ] && cp "$SRC/$file" "$NVIM_CONFIG_PATH/"
done
# This script may be the one running: write a new file and rename it over, never edit it in place
cp "$SRC/update.sh" "$NVIM_CONFIG_PATH/.update.sh.new" && mv "$NVIM_CONFIG_PATH/.update.sh.new" "$NVIM_CONFIG_PATH/update.sh"
for dir in $CORE_DIRS; do
    # Replace (not merge) so files removed upstream don't linger
    rm -rf "${NVIM_CONFIG_PATH:?}/lua/$dir"
    [ -d "$SRC/lua/$dir" ] && cp -r "$SRC/lua/$dir" "$NVIM_CONFIG_PATH/lua/"
done
[ -f "$NVIM_CONFIG_PATH/settings.json" ] || cp "$SRC/settings.json" "$NVIM_CONFIG_PATH/"

# Sync the plugins of the config just updated: Neovim finds it through NVIM_APPNAME
CONFIG_REAL="$(cd "$NVIM_CONFIG_PATH" && pwd -P)"
case "$CONFIG_REAL" in
    "$(cd "$CONFIG_HOME" 2>/dev/null && pwd -P)"/*) APPNAME="${CONFIG_REAL##*/}" ;;
    *) APPNAME="" ;;
esac
if [ "$(cd "$CONFIG_HOME/${NVIM_APPNAME:-nvim}" 2>/dev/null && pwd -P)" = "$CONFIG_REAL" ]; then
    APPNAME="${NVIM_APPNAME:-nvim}"
fi
if [ -n "$APPNAME" ] && command -v nvim >/dev/null 2>&1; then
    echo "Syncing plugins..."
    NVIM_APPNAME="$APPNAME" nvim --headless "+Lazy! sync" +qa
else
    echo "Open Neovim with this config and run :Lazy sync to update the plugins."
fi

echo "Finished updating MeteorNvim! Backup saved in $BACKUP_DIR"
