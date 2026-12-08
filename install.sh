#!/bin/zsh -f
# 把 claude-rc 連結到 ~/.local/bin。可重複執行。
set -eu

SRC=${0:A:h}/claude-rc
BIN=$HOME/.local/bin
DEST=$BIN/claude-rc

die() { print -u2 -r -- "安裝失敗：$*"; exit 1 }

[[ $(uname) == Darwin ]] || die "只支援 macOS（使用 launchd）"
[[ -x $BIN/claude || -n ${commands[claude]:-} ]] || die "找不到 claude，請先安裝 Claude Code：https://code.claude.com/docs"
xcode-select -p >/dev/null 2>&1 && [[ -x /usr/bin/python3 ]] || die "缺少 python3，請先執行：xcode-select --install"
[[ -x /usr/bin/screen ]] || print "提醒：找不到 /usr/bin/screen，resume 和 attach 會無法使用"

mkdir -p "$BIN"
chmod +x "$SRC"
if [[ -e $DEST && ! -L $DEST ]]; then
  backup=$DEST.bak-$(date +%Y%m%d-%H%M%S)
  mv "$DEST" "$backup"
  print -r -- "原有檔案已備份：$backup"
fi
ln -sfn "$SRC" "$DEST"
print -r -- "已安裝：$DEST -> $SRC"

if (( ! ${path[(Ie)$BIN]} )); then
  print '~/.local/bin 不在 PATH，請把下面這行加進 ~/.zshrc，再重開終端機：'
  print -r -- '  export PATH="$HOME/.local/bin:$PATH"'
fi
