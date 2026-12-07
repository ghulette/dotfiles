#!/usr/bin/env zsh
# Popup window-rename helper for tmux (bound to prefix + ,).
# Pre-fills the name of the git repo the pane is in (its top-level directory),
# or the current window name outside a repo, with `vared` so it can be edited
# in place, then applies it. Bailing out (empty name / Ctrl-C) leaves the name
# unchanged.
# Force the emacs keymap: with a vi-based $EDITOR, ZLE starts vared in vi
# insert mode, where backspace won't delete the pre-filled name.
bindkey -e
dir=$(tmux display-message -p '#{pane_current_path}')
if top=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null); then
  name=${top:t}
else
  name=$(tmux display-message -p '#W')
fi
vared -p '❯ ' name || exit 0
[[ -n $name ]] && tmux rename-window -- "$name"
