#!/usr/bin/env bash
# install.sh — keepalive installation script
#
# Installs keepalive for the current user (~/.local/bin, ~/.local/lib/keepalive,
# ~/.config/keepalive, ~/.local/state/keepalive) or system-wide (--system).
#
# Usage:
#   ./install.sh                    # user install (default)
#   ./install.sh --system           # system-wide install (requires root)
#   ./install.sh --start            # install and start heartbeat
#   ./install.sh --repo URL         # custom raw GitHub base URL
#   ./install.sh --help             # show help

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)" || SCRIPT_DIR=""
INSTALL_REPO="https://raw.githubusercontent.com/ayusharyaneth/keepalive/main"
INSTALL_START=false
INSTALL_SYSTEM=false

while [ $# -gt 0 ]; do
  case "$1" in
    --repo)
      [ $# -ge 2 ] || { printf 'install.sh: --repo requires a URL\n' >&2; exit 1; }
      INSTALL_REPO="$2"
      shift 2
      ;;
    --branch)
      [ $# -ge 2 ] || { printf 'install.sh: --branch requires a name\n' >&2; exit 1; }
      shift 2
      ;;
    --system)
      INSTALL_SYSTEM=true
      shift
      ;;
    --start)
      INSTALL_START=true
      shift
      ;;
    --help|-h)
      cat <<'EOF'
Usage: install.sh [--system] [--start] [--repo URL] [--help]

Options:
  --system    Install system-wide to /usr/bin, /usr/lib/keepalive, /etc/keepalive
  --start     Start keepalive after installation
  --repo URL  Raw repository base URL for remote downloads
  --help      Show this help message
EOF
      exit 0
      ;;
    *)
      printf 'install.sh: unknown flag: %s\n' "$1" >&2
      exit 1
      ;;
  esac
done

HOME_DIR="${HOME:-/tmp}"
if [ "$INSTALL_SYSTEM" = true ]; then
  if [ "$(id -u 2>/dev/null || echo 1)" -ne 0 ]; then
    printf 'install.sh: --system requires root privileges (use sudo)\n' >&2
    exit 1
  fi
  BIN_DIR="/usr/bin"
  LIB_DIR="/usr/lib/keepalive"
  CONF_DIR="/etc/keepalive"
  STATE_DIR="${HOME_DIR}/.local/state/keepalive"
else
  BIN_DIR="${KEEPALIVE_BIN_DIR:-${HOME_DIR}/.local/bin}"
  LIB_DIR="${KEEPALIVE_LIB_DIR:-${HOME_DIR}/.local/lib/keepalive}"
  CONF_DIR="${XDG_CONFIG_HOME:-${HOME_DIR}/.config}/keepalive"
  STATE_DIR="${KEEPALIVE_STATE_DIR:-${HOME_DIR}/.local/state/keepalive}"
fi

mkdir -p "$BIN_DIR" "$LIB_DIR" "$CONF_DIR" "$STATE_DIR" 2>/dev/null || {
  printf 'install.sh: failed to create required directories\n' >&2
  exit 1
}

install_asset() {
  local rel_path="$1" dest="$2" mode="$3"
  local local_src="${SCRIPT_DIR}/${rel_path}"

  if [ -n "$SCRIPT_DIR" ] && [ -f "$local_src" ]; then
    cp -f "$local_src" "$dest" || return 1
  else
    local url="${INSTALL_REPO}/${rel_path}"
    if command -v curl >/dev/null 2>&1; then
      curl -fsSL "$url" -o "$dest" || return 1
    elif command -v wget >/dev/null 2>&1; then
      wget -q "$url" -O "$dest" || return 1
    else
      printf 'install.sh: neither curl nor wget is available for remote install\n' >&2
      return 1
    fi
  fi
  chmod "$mode" "$dest" || return 1
}

if [ -n "$SCRIPT_DIR" ] && [ -r "${SCRIPT_DIR}/keepalive/lib/keepalive-common.sh" ]; then
  # shellcheck disable=SC1091
  . "${SCRIPT_DIR}/keepalive/lib/keepalive-common.sh"
  keepalive_banner
else
  cat <<'EOF'
╭──────────────────────────────────────────────────────────────────────────────────╮
│  ██   ██  ███████  ███████  ██████    █████   ██       ██████  ██    ██  ███████ │
│  ██  ██   ██       ██       ██   ██  ██   ██  ██         ██    ██    ██  ██      │
│  █████    █████    █████    ██████   ███████  ██         ██    ██    ██  █████   │
│  ██  ██   ██       ██       ██       ██   ██  ██         ██     ██  ██   ██      │
│  ██   ██  ███████  ███████  ██       ██   ██  ███████  ██████    ████    ███████ │
│                                                                                  │
│                                                   █▀▄ █ █   ▄▀▄ █ █ █ █ ▄▀▀ █ █  │
│                                                ▄▄ █▀▄  ▀█   █▀█  ▀█ █ █  ▀▄ █▀█  │
│                                                   ▀▀   ▀    ▀ ▀  ▀  ▀▀▀ ▀▀  ▀ ▀  │
╰──────────────────────────────────────────────────────────────────────────────────╯
EOF
fi

printf 'keepalive: installing to %s\n' "$BIN_DIR"
install_asset "keepalive/lib/keepalive-common.sh" "${LIB_DIR}/keepalive-common.sh" 644 || {
  printf 'install.sh: failed to install keepalive-common.sh\n' >&2
  exit 1
}
install_asset "keepalive/keepalive" "${BIN_DIR}/keepalive" 755 || {
  printf 'install.sh: failed to install keepalive CLI\n' >&2
  exit 1
}
install_asset "keepalive/heartbeat/keepalive-heartbeat" "${BIN_DIR}/keepalive-heartbeat" 755 || {
  printf 'install.sh: failed to install keepalive-heartbeat\n' >&2
  exit 1
}
install_asset "keepalive/workload/keepalive-workload" "${BIN_DIR}/keepalive-workload" 755 || {
  printf 'install.sh: failed to install keepalive-workload\n' >&2
  exit 1
}

# Preserve existing user/system configuration on upgrades.
if [ ! -e "${CONF_DIR}/keepalive.conf" ]; then
  if [ -n "$SCRIPT_DIR" ] && [ -f "${SCRIPT_DIR}/config/keepalive.conf.example" ]; then
    cp "${SCRIPT_DIR}/config/keepalive.conf.example" "${CONF_DIR}/keepalive.conf" 2>/dev/null || true
    chmod 644 "${CONF_DIR}/keepalive.conf" 2>/dev/null || true
  fi
fi

touch "${STATE_DIR}/heartbeat.log" 2>/dev/null || true

if [ "$INSTALL_SYSTEM" = false ]; then
  case ":${PATH}:" in
    *":${BIN_DIR}:"*) ;;
    *)
      printf '\nWARNING: %s is not in your PATH.\n' "$BIN_DIR" >&2
      # shellcheck disable=SC2016
      printf 'Add it to ~/.bashrc:  export PATH="%s:$PATH"\n' "$BIN_DIR" >&2
      ;;
  esac
fi

printf 'keepalive: installation complete\n'
printf '  CLI       : %s/keepalive\n' "$BIN_DIR"
printf '  Heartbeat : %s/keepalive-heartbeat\n' "$BIN_DIR"
printf '  Workload  : %s/keepalive-workload\n' "$BIN_DIR"
printf '  Library   : %s/keepalive-common.sh\n' "$LIB_DIR"
printf '  Config    : %s/keepalive.conf\n' "$CONF_DIR"
printf '  Logs      : %s/heartbeat.log\n' "$STATE_DIR"

if [ "$INSTALL_START" = true ]; then
  "${BIN_DIR}/keepalive" start
fi
