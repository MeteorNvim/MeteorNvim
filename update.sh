#!/bin/sh
# Updates MeteorNvim's core files while keeping your personal config
# (lua/userconfig/ and settings.json are never touched).
#
# Usage: ./update.sh [path-to-nvim-config] [-y]
set -eu

REPO_URL="https://github.com/MeteorNvim/MeteorNvim.git"
NVIM_CONFIG_PATH="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
ASSUME_YES=no

for arg in "$@"; do
    case "$arg" in
        -y|--yes) ASSUME_YES=yes ;;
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

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM

echo "Downloading latest MeteorNvim..."
git clone --quiet --depth 1 "$REPO_URL" "$TMP_DIR/MeteorNvim"

BACKUP_DIR="$NVIM_CONFIG_PATH/.meteor-backup/$(date +%Y%m%d-%H%M%S)"
echo "Backing up current core files to $BACKUP_DIR..."
mkdir -p "$BACKUP_DIR/lua"
[ -f "$NVIM_CONFIG_PATH/init.lua" ] && cp "$NVIM_CONFIG_PATH/init.lua" "$BACKUP_DIR/"
for dir in core plugins; do
    [ -d "$NVIM_CONFIG_PATH/lua/$dir" ] && cp -r "$NVIM_CONFIG_PATH/lua/$dir" "$BACKUP_DIR/lua/"
done

echo "Installing new core files..."
mkdir -p "$NVIM_CONFIG_PATH/lua"
cp "$TMP_DIR/MeteorNvim/init.lua" "$NVIM_CONFIG_PATH/"
for dir in core plugins; do
    # Replace (not merge) so files removed upstream don't linger
    rm -rf "${NVIM_CONFIG_PATH:?}/lua/$dir"
    cp -r "$TMP_DIR/MeteorNvim/lua/$dir" "$NVIM_CONFIG_PATH/lua/"
done
[ -f "$NVIM_CONFIG_PATH/settings.json" ] || cp "$TMP_DIR/MeteorNvim/settings.json" "$NVIM_CONFIG_PATH/"

echo "Syncing plugins..."
nvim --headless "+Lazy! sync" +qa

echo "Finished updating MeteorNvim! Backup saved in $BACKUP_DIR"
