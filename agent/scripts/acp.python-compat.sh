#!/usr/bin/env bash
# acp.python-compat.sh — make python3 output usable by Bash on Windows
# Sourced helper library for scripts that read python3 output; it sets no shell options.

# Python on Windows writes CRLF and cannot print every UTF-8 character. Bash would
# read "HIGH\r" and match nothing.
case "${OSTYPE:-}" in
  msys*|cygwin*)
    if command -v python3 >/dev/null 2>&1; then
      python3() { ( set -o pipefail; PYTHONUTF8=1 command python3 "$@" | tr -d '\r' ); }
    fi
    ;;
esac

# Windows looks in System32 first, and the bash there is WSL. Python starts "$ACP_BASH", the one that runs this script.
if command -v cygpath >/dev/null 2>&1; then
  ACP_BASH="${BASH%.exe}"; [ ! -f "${ACP_BASH}.exe" ] || ACP_BASH="${ACP_BASH}.exe"
  ACP_BASH="$(cygpath -w "${ACP_BASH}")"; export ACP_BASH
fi

# Git Bash converts paths in arguments and variables for native programs, but not on stdin.
# Pipe a list of paths through this before Python reads it.
acp_native_paths() {
  if command -v cygpath >/dev/null 2>&1; then cygpath -m -f -; else cat; fi
}
