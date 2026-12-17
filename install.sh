#!/usr/bin/env bash
#
# Install nmClean.
#
#   ./install.sh               install to ~/.local/bin (no sudo)
#   ./install.sh /usr/local/bin
#   ./install.sh --uninstall [DIR]
#
# Or without cloning:
#   curl -fsSL https://raw.githubusercontent.com/iamabrom/nmclean/main/install.sh | bash

set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/iamabrom/nmclean/main"
DEST="$HOME/.local/bin"
UNINSTALL=0

for arg in "$@"; do
  case "$arg" in
    --uninstall) UNINSTALL=1 ;;
    -h|--help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) DEST="$arg" ;;
  esac
done

if [ "$UNINSTALL" -eq 1 ]; then
  rm -f "$DEST/nmclean" && echo "Removed $DEST/nmclean"
  exit 0
fi

mkdir -p "$DEST"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
if [ -n "$HERE" ] && [ -f "$HERE/bin/nmclean" ]; then
  cp "$HERE/bin/nmclean" "$DEST/nmclean"
else
  curl -fsSL "$REPO_RAW/bin/nmclean" -o "$DEST/nmclean"
fi
chmod +x "$DEST/nmclean"

echo "Installed $("$DEST/nmclean" --version) to $DEST/nmclean"

case ":$PATH:" in
  *":$DEST:"*) ;;
  *)
    echo
    echo "$DEST is not on your PATH. Add it with:"
    echo "  echo 'export PATH=\"$DEST:\$PATH\"' >> ~/.zshrc && source ~/.zshrc"
    ;;
esac
