#!/usr/bin/env bash
set -euo pipefail

if ! command -v steam >/dev/null 2>&1; then
  printf 'Steam was not found. Run this launcher from Steam Deck Desktop Mode.\n' >&2
  exit 127
fi

exec steam steam://rungameid/2141910
