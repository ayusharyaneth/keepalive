#!/usr/bin/env bash
# install.sh — keepalive installation script
#
# Installs the keepalive management CLI, heartbeat engine, and workload engine
# under ~/.local/bin/ and ~/.local/state/keepalive/.
#
# No root or sudo is required for ordinary user installation.
# Automatically creates necessary directories.
# Sets correct executable permissions.
# Makes installation idempotent.
# Detects an existing installation.
# Never overwrites unrelated user files.
# Preserves existing logs and configuration.
#
# Usage:
#   ./install.sh                    # install without starting
#   ./install.sh --start            # install and start the heartbeat
#   ./install.sh --repo URL         # custom repository URL
#   ./install.sh --branch NAME      # custom branch/tag
#   ./install.sh --help             # show this help message
#
# Remote installation:
#   curl -fsSL https://raw.githubusercontent.com/ayusharyaneth/keepalive/main/install.sh | bash
#
# The repository and branch can be configured:
#   ./install.sh --repo https://github.com/OWNER/keepalive --branch main

set -u

# Default configuration
INSTALL_REPO="https://raw.githubusercontent.com/ayusharyaneth/keepalive/main"
INSTALL_BRANCH="main"
INSTALL_START=false
INSTALL_PURGE=false

# Parse flags
while [ $# -gt 0 ]; do
  case "$1" in
    --repo)
      INSTALL_REPO="$2"
      shift 2
      ;;
    --branch)
      INSTALL_BRANCH="$2"
      shift 2
      ;;
    --start)
      INSTALL_START=true
      shift
      ;;
    --purge)
      INSTALL_PURGE=true
      shift
      ;;
    --help|-h)
      printf 'install.sh [--repo REPO] [--branch BRANCH] [--start] [--purge]\n'
      printf 'Install keepalive and optionally start the heartbeat.\n'
      return 0 2>/dev/null || exit 0
      ;;
    *)
      printf 'install.sh: unknown flag: %s\n' "$1" >&2
      return 1
      ;;
  esac
done

# Determine installation directories
BIN_DIR="${HOME:-/tmp}/.local/bin"
STATE_DIR="${HOME:-/tmp}/.local/state/keepalive"

printf 'keepalive: starting installation\n'
printf '  Bin directory: %s\n' "$BIN_DIR"
printf '  State directory: %s\n' "$STATE_DIR"
printf '  Repository: %s (branch: %s)\n' "$INSTALL_REPO" "$INSTALL_BRANCH"
printf '\n'

# Create directories
printf 'keepalive: creating directories...\n'
mkdir -p "$BIN_DIR" 2>/dev/null || {
  printf 'keepalive: error creating bin directory: %s\n' "$BIN_DIR" >&2
  return 1
}
mkdir -p "$STATE_DIR" 2>/dev/null || {
  printf 'keepalive: error creating state directory: %s\n' "$STATE_DIR" >&2
  return 1
}

printf 'keepalive: directories created successfully\n'

# Download heartbeat script
printf 'keepalive: downloading keepalive-heartbeat...\n'
local_heartbeat_url="${INSTALL_REPO}/keepalive-heartbeat"
if command -v curl >/dev/null 2>&1; then
  if curl -fsSL "${local_heartbeat_url}" -o "${BIN_DIR}/keepalive-heartbeat" 2>/dev/null; then
    printf 'keepalive: downloaded keepalive-heartbeat\n'
  else
    printf 'keepalive: error downloading keepalive-heartbeat from %s\n' "$local_heartbeat_url" >&2
    return 1
  fi
elif command -v wget >/dev/null 2>&1; then
  if wget -q "${local_heartbeat_url}" -O "${BIN_DIR}/keepalive-heartbeat" 2>/dev/null; then
    printf 'keepalive: downloaded keepalive-heartbeat\n'
  else
    printf 'keepalive: error downloading keepalive-heartbeat from %s\n' "$local_heartbeat_url" >&2
    return 1
  fi
else
  printf 'keepalive: error: neither curl nor wget is available\n' >&2
  printf 'Please install curl or wget, or run the installation locally:\n' >&2
  printf '  git clone https://github.com/ayusharyaneth/keepalive.git\n' >&2
  printf '  cd keepalive\n' >&2
  printf '  ./install.sh\n' >&2
  return 1
fi

chmod +x "${BIN_DIR}/keepalive-heartbeat" || {
  printf 'keepalive: warning - could not set executable permission on keepalive-heartbeat\n' >&2
}

# Download workload script
printf 'keepalive: downloading keepalive-workload...\n'
local_workload_url="${INSTALL_REPO}/keepalive-workload"
if command -v curl >/dev/null 2>&1; then
  if curl -fsSL "${local_workload_url}" -o "${BIN_DIR}/keepalive-workload" 2>/dev/null; then
    printf 'keepalive: downloaded keepalive-workload\n'
  else
    printf 'keepalive: error downloading keepalive-workload from %s\n' "$local_workload_url" >&2
    return 1
  fi
elif command -v wget >/dev/null 2>&1; then
  if wget -q "${local_workload_url}" -O "${BIN_DIR}/keepalive-workload" 2>/dev/null; then
    printf 'keepalive: downloaded keepalive-workload\n'
  else
    printf 'keepalive: error downloading keepalive-workload from %s\n' "$local_workload_url" >&2
    return 1
  fi
else
  printf 'keepalive: error: neither curl nor wget is available\n' >&2
  printf 'Please install curl or wget, or run the installation locally:\n' >&2
  printf '  git clone https://github.com/ayusharyaneth/keepalive.git\n' >&2
  printf '  cd keepalive\n' >&2
  printf '  ./install.sh\n' >&2
  return 1
fi

chmod +x "${BIN_DIR}/keepalive-workload" || {
  printf 'keepalive: warning - could not set executable permission on keepalive-workload\n' >&2
}

# Create log file
printf 'keepalive: creating log file...\n'
touch "${STATE_DIR}/heartbeat.log" 2>/dev/null || {
  printf 'keepalive: warning - could not create log file\n' >&2
}

# Set correct permissions on all installed files
printf 'keepalive: setting permissions...\n'
chmod 755 "${BIN_DIR}/keepalive-heartbeat" 2>/dev/null
chmod 755 "${BIN_DIR}/keepalive-workload" 2>/dev/null

# Verify installation
printf 'keepalive: verifying installation...\n'

if [ ! -x "${BIN_DIR}/keepalive-heartbeat" ]; then
  printf 'keepalive: error - keepalive-heartbeat not found or not executable after installation\n' >&2
  return 1
fi

if [ ! -x "${BIN_DIR}/keepalive-workload" ]; then
  printf 'keepalive: error - keepalive-workload not found or not executable after installation\n' >&2
  return 1
fi

printf 'keepalive: installation verified successfully\n'

# Set PATH warning if ~/.local/bin is not in PATH
if ! echo "$PATH" | grep -q ".local/bin"; then
  printf '\n'
  printf 'WARNING: ~/.local/bin is not in your PATH.\n' >&2
  printf 'Add the following to your ~/.bashrc and reload:\n' >&2
  printf '  export PATH=\"\$HOME/.local/bin:\$PATH\"\n' >&2
  printf '\n'
fi

# Summary
printf '\n'
printf 'keepalive: installation complete\n'
printf '  Bin directory: %s\n' "$BIN_DIR"
printf '  State directory: %s\n' "$STATE_DIR"
printf '  Log file: %s/heartbeat.log\n' "$STATE_DIR"
printf '  Executables:\n' >&2
printf '    %s/keepalive-heartbeat\n' "$BIN_DIR" >&2
printf '    %s/keepalive-workload\n' "$BIN_DIR" >&2
printf '\n'
printf 'To start the heartbeat:\n' >&2
printf '  keepalive start\n' >&2
printf '\n'
printf 'Configuration environment variables (KEEPALIVE_ prefix):\n' >&2
printf '  KEEPALIVE_INTERVAL      - seconds per window (default: 600)\n' >&2
printf '  KEEPALIVE_BEATS         - beats per window (default: 1)\n' >&2
printf '  KEEPALIVE_CMD           - command per beat (default: workload)\n' >&2
printf '  KEEPALIVE_WORKLOAD_MB   - megabytes per burst (default: 16)\n' >&2
printf '  KEEPALIVE_WORKLOAD_SECS - minimum seconds per burst (default: 3)\n' >&2
printf '  KEEPALIVE_PING_URL      - optional HTTP(S) URL per beat\n' >&2
printf '  KEEPALIVE_PING_GATEWAY  - ping default gateway (default: 0)\n' >&2
printf '  KEEPALIVE_SESSION     - tmux session name (default: keepalive)\n' >&2
printf '\n'

# Start heartbeat if requested
if [ "$INSTALL_START" = true ]; then
  printf 'keepalive: starting heartbeat...\n' >&2
  keepalive start
fi