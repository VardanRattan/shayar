#!/usr/bin/env sh

cat "${XDG_STATE_HOME:-$HOME/.local/state}/${SHAYAR_PROFILE:-shayar}"/sequences.txt 2>/dev/null

exec "$@"
