#!/usr/bin/env bash
# keepalive-common.sh — shared configuration, validation, and logging helpers
#
# Sourced by keepalive, keepalive-heartbeat, and keepalive-workload.
# Must not exit on its own unless a sourced helper explicitly returns non-zero.

export KEEPALIVE_VERSION="0.1"

keepalive_banner() {
  cat <<'EOF'
╭──────────────────────────────────────────────────────────────────────────────────╮
│  ██   ██  ███████  ███████  ██████    █████   ██       ██████  ██    ██  ███████ │
│  ██  ██   ██       ██       ██   ██  ██   ██  ██         ██    ██    ██  ██      │
│  █████    █████    █████    ██████   ███████  ██         ██    ██    ██  █████   │
│  ██  ██   ██       ██       ██       ██   ██  ██         ██     ██  ██   ██      │
│  ██   ██  ███████  ███████  ██       ██   ██  ███████  ██████    ████    ███████ │
│                                                                                  │
│                                                                                  │
│                                                                                  │
│                                                   █▀▄ █ █   ▄▀▄ █ █ █ █ ▄▀▀ █ █  │
│                                                ▄▄ █▀▄  ▀█   █▀█  ▀█ █ █  ▀▄ █▀█  │
│                                                   ▀▀   ▀    ▀ ▀  ▀  ▀▀▀ ▀▀  ▀ ▀  │
╰──────────────────────────────────────────────────────────────────────────────────╯
EOF
}

# Resolve default directories without hardcoding /home/<user>.
keepalive_init_paths() {
  local home_dir="${HOME:-}"
  if [ -z "$home_dir" ] && command -v id >/dev/null 2>&1; then
    home_dir="$(getent passwd "$(id -u)" 2>/dev/null | cut -d: -f6)" || home_dir=""
  fi
  home_dir="${home_dir:-/tmp}"

  export KEEPALIVE_USER_HOME="$home_dir"
  KEEPALIVE_CONFIG_HOME="${XDG_CONFIG_HOME:-${home_dir}/.config}/keepalive"
  KEEPALIVE_STATE_HOME="${XDG_STATE_HOME:-${home_dir}/.local/state}/keepalive"
  KEEPALIVE_BIN_HOME="${home_dir}/.local/bin"
  export KEEPALIVE_LIB_HOME="${home_dir}/.local/lib/keepalive"

  KEEPALIVE_STATE_DIR="${KEEPALIVE_STATE_DIR:-$KEEPALIVE_STATE_HOME}"
  KEEPALIVE_LOG_FILE="${KEEPALIVE_STATE_DIR}/heartbeat.log"
  KEEPALIVE_SYSTEM_CONFIG="/etc/keepalive/keepalive.conf"
  KEEPALIVE_USER_CONFIG="${KEEPALIVE_CONFIG_HOME}/keepalive.conf"
}

# Safely parse a KEY=VALUE config file without executing arbitrary shell code.
# Only recognized KEEPALIVE_* keys are accepted; explicit environment variables
# already set in the caller's environment are preserved.
keepalive_parse_config_file() {
  local cfg_file="$1"
  local line key val
  [ -f "$cfg_file" ] && [ -r "$cfg_file" ] || return 0

  while IFS= read -r line || [ -n "$line" ]; do
    # Strip carriage returns and leading/trailing whitespace
    line="${line//$'\r'/}"
    case "$line" in
      ''|\#*) continue ;;
    esac
    # Trim leading spaces
    line="${line#"${line%%[![:space:]]*}"}"
    case "$line" in
      ''|\#*) continue ;;
    esac
    # Must contain '='
    case "$line" in
      *=*) ;;
      *) continue ;;
    esac

    key="${line%%=*}"
    val="${line#*=}"
    # Trim whitespace around key
    key="${key%"${key##*[![:space:]]}"}"
    # Trim leading whitespace on value
    val="${val#"${val%%[![:space:]]*}"}"
    # Strip matching surrounding single or double quotes
    case "$val" in
      \"*\")
        val="${val#\"}"
        val="${val%\"}"
        ;;
      \'*\')
        val="${val#\'}"
        val="${val%\'}"
        ;;
    esac

    case "$key" in
      KEEPALIVE_INTERVAL|\
      KEEPALIVE_BEATS|\
      KEEPALIVE_CMD|\
      KEEPALIVE_CMD_TIMEOUT|\
      KEEPALIVE_WORKLOAD_MB|\
      KEEPALIVE_WORKLOAD_SECONDS|\
      KEEPALIVE_PING_URL|\
      KEEPALIVE_PING_GATEWAY|\
      KEEPALIVE_SESSION|\
      KEEPALIVE_LOG_LEVEL|\
      KEEPALIVE_LOG_MAX_BYTES|\
      KEEPALIVE_STATE_DIR|\
      KEEPALIVE_BIN_DIR)
        # Only set if not already set in the process environment
        if [ -z "${!key+x}" ]; then
          printf -v "$key" '%s' "$val"
          export "${key?}"
        fi
        ;;
      *)
        printf 'keepalive: warning: ignoring unknown config key "%s" in %s\n' "$key" "$cfg_file" >&2
        ;;
    esac
  done < "$cfg_file"
}

# Load configuration hierarchy:
#   1. Process environment (highest precedence)
#   2. User config (~/.config/keepalive/keepalive.conf)
#   3. System config (/etc/keepalive/keepalive.conf)
#   4. Built-in defaults
keepalive_load_config() {
  keepalive_init_paths

  # Track whether interval was explicitly provided before applying vmstat rule.
  KEEPALIVE_INTERVAL_EXPLICIT=0
  if [ -n "${KEEPALIVE_INTERVAL+x}" ] && [ -n "${KEEPALIVE_INTERVAL}" ]; then
    KEEPALIVE_INTERVAL_EXPLICIT=1
  fi

  keepalive_parse_config_file "$KEEPALIVE_USER_CONFIG"
  keepalive_parse_config_file "$KEEPALIVE_SYSTEM_CONFIG"

  # Re-init paths in case config file set KEEPALIVE_STATE_DIR
  KEEPALIVE_STATE_DIR="${KEEPALIVE_STATE_DIR:-$KEEPALIVE_STATE_HOME}"
  KEEPALIVE_LOG_FILE="${KEEPALIVE_STATE_DIR}/heartbeat.log"

  if [ -n "${KEEPALIVE_INTERVAL+x}" ] && [ -n "${KEEPALIVE_INTERVAL}" ]; then
    KEEPALIVE_INTERVAL_EXPLICIT=1
  fi

  KEEPALIVE_CMD="${KEEPALIVE_CMD:-workload}"
  if [ "$KEEPALIVE_INTERVAL_EXPLICIT" -eq 0 ]; then
    case "$KEEPALIVE_CMD" in
      *vmstat*) KEEPALIVE_INTERVAL=1200 ;;
      *)        KEEPALIVE_INTERVAL=600 ;;
    esac
  fi

  KEEPALIVE_BEATS="${KEEPALIVE_BEATS:-1}"
  KEEPALIVE_CMD_TIMEOUT="${KEEPALIVE_CMD_TIMEOUT:-120}"
  KEEPALIVE_WORKLOAD_MB="${KEEPALIVE_WORKLOAD_MB:-16}"
  KEEPALIVE_WORKLOAD_SECONDS="${KEEPALIVE_WORKLOAD_SECONDS:-${KEEPALIVE_WORKLOAD_SECS:-3}}"
  KEEPALIVE_PING_URL="${KEEPALIVE_PING_URL:-}"
  KEEPALIVE_PING_GATEWAY="${KEEPALIVE_PING_GATEWAY:-0}"
  KEEPALIVE_SESSION="${KEEPALIVE_SESSION:-keepalive}"
  KEEPALIVE_LOG_LEVEL="${KEEPALIVE_LOG_LEVEL:-INFO}"
  KEEPALIVE_LOG_MAX_BYTES="${KEEPALIVE_LOG_MAX_BYTES:-1048576}"
}

# Validate positive integer within optional [min, max] bounds.
keepalive_validate_int() {
  local name="$1" val="$2" min="${3:-1}" max="${4:-}"
  case "$val" in
    ''|*[!0-9]*)
      printf 'keepalive: %s must be an integer (got "%s")\n' "$name" "$val" >&2
      return 1
      ;;
  esac
  if [ "$val" -lt "$min" ]; then
    printf 'keepalive: %s must be at least %s (got %s)\n' "$name" "$min" "$val" >&2
    return 1
  fi
  if [ -n "$max" ] && [ "$val" -gt "$max" ]; then
    printf 'keepalive: %s must be at most %s (got %s)\n' "$name" "$max" "$val" >&2
    return 1
  fi
  return 0
}

# Validate all loaded configuration values.
keepalive_validate_config() {
  keepalive_validate_int "KEEPALIVE_INTERVAL" "$KEEPALIVE_INTERVAL" 1 86400 || return 1
  keepalive_validate_int "KEEPALIVE_BEATS" "$KEEPALIVE_BEATS" 1 1000 || return 1
  keepalive_validate_int "KEEPALIVE_CMD_TIMEOUT" "$KEEPALIVE_CMD_TIMEOUT" 1 3600 || return 1
  keepalive_validate_int "KEEPALIVE_WORKLOAD_MB" "$KEEPALIVE_WORKLOAD_MB" 1 512 || return 1
  keepalive_validate_int "KEEPALIVE_WORKLOAD_SECONDS" "$KEEPALIVE_WORKLOAD_SECONDS" 0 60 || return 1
  keepalive_validate_int "KEEPALIVE_LOG_MAX_BYTES" "$KEEPALIVE_LOG_MAX_BYTES" 1024 104857600 || return 1

  case "$KEEPALIVE_PING_GATEWAY" in
    0|1) ;;
    *)
      printf 'keepalive: KEEPALIVE_PING_GATEWAY must be 0 or 1 (got "%s")\n' "$KEEPALIVE_PING_GATEWAY" >&2
      return 1
      ;;
  esac

  case "$KEEPALIVE_PING_URL" in
    ''|http://*|https://*) ;;
    *)
      printf 'keepalive: KEEPALIVE_PING_URL must start with http:// or https:// (got "%s")\n' "$KEEPALIVE_PING_URL" >&2
      return 1
      ;;
  esac

  case "$KEEPALIVE_LOG_LEVEL" in
    DEBUG|INFO|WARN|ERROR) ;;
    *)
      printf 'keepalive: KEEPALIVE_LOG_LEVEL must be DEBUG, INFO, WARN, or ERROR (got "%s")\n' "$KEEPALIVE_LOG_LEVEL" >&2
      return 1
      ;;
  esac

  # Session name must be safe for tmux and filenames
  case "$KEEPALIVE_SESSION" in
    ''|*[!A-Za-z0-9_-]*)
      printf 'keepalive: KEEPALIVE_SESSION must contain only [A-Za-z0-9_-] (got "%s")\n' "$KEEPALIVE_SESSION" >&2
      return 1
      ;;
  esac

  return 0
}

# Current time formatted for Asia/Kolkata (IST, UTC+05:30, no DST) with
# verified POSIX TZ fallback and UTC fallback.
keepalive_ist_now() {
  local ts off
  ts="$(TZ=Asia/Kolkata date '+%Y-%m-%d %H:%M:%S %Z' 2>/dev/null)" || ts=""
  off="$(TZ=Asia/Kolkata date '+%z' 2>/dev/null)" || off=""
  if [ "$off" = "+0530" ] && [ -n "$ts" ]; then
    printf '%s' "$ts"
    return 0
  fi
  ts="$(TZ=IST-5:30 date '+%Y-%m-%d %H:%M:%S IST' 2>/dev/null)" || ts=""
  off="$(TZ=IST-5:30 date '+%z' 2>/dev/null)" || off=""
  if [ "$off" = "+0530" ] && [ -n "$ts" ]; then
    printf '%s' "$ts"
    return 0
  fi
  date -u '+%Y-%m-%d %H:%M:%S UTC' 2>/dev/null || printf '%s' "unknown-time"
}

keepalive_level_num() {
  case "$1" in
    DEBUG) echo 0 ;;
    INFO)  echo 1 ;;
    WARN)  echo 2 ;;
    ERROR) echo 3 ;;
    *)     echo 1 ;;
  esac
}

# Rotate log file if it exceeds KEEPALIVE_LOG_MAX_BYTES.
keepalive_rotate_log() {
  local log_file="$1" max_bytes="${2:-1048576}" bytes
  [ -f "$log_file" ] || return 0
  bytes="$(wc -c <"$log_file" 2>/dev/null || printf '0')"
  case "$bytes" in
    ''|*[!0-9]*) bytes=0 ;;
  esac
  if [ "$bytes" -gt "$max_bytes" ]; then
    mv -f "$log_file" "${log_file}.1" 2>/dev/null || true
  fi
}

# Append a log line safely with level filtering and automatic rotation.
keepalive_log() {
  local level="$1" msg="$2"
  local cur_num msg_num
  cur_num="$(keepalive_level_num "${KEEPALIVE_LOG_LEVEL:-INFO}")"
  msg_num="$(keepalive_level_num "$level")"
  [ "$msg_num" -lt "$cur_num" ] && return 0

  keepalive_rotate_log "$KEEPALIVE_LOG_FILE" "${KEEPALIVE_LOG_MAX_BYTES:-1048576}"
  printf '[%s] [%s] %s\n' "$(keepalive_ist_now)" "$level" "$msg" >>"$KEEPALIVE_LOG_FILE" 2>/dev/null || true
}

# Redact query strings / credentials from URLs before logging.
keepalive_redact_url() {
  local url="$1"
  # Strip userinfo (user:pass@) and query string (?token=...)
  local scheme="${url%%://*}"
  local rest="${url#*://}"
  case "$rest" in
    *@*) rest="${rest#*@}" ;;
  esac
  rest="${rest%%\?*}"
  rest="${rest%%#*}"
  printf '%s://%s' "$scheme" "$rest"
}

# Resolve companion script or library path across system, user, or source tree.
keepalive_resolve_bin() {
  local name="$1" caller_dir="${2:-}"
  local candidate
  for candidate in \
    "${KEEPALIVE_BIN_DIR:+${KEEPALIVE_BIN_DIR}/${name}}" \
    "/usr/bin/${name}" \
    "${KEEPALIVE_BIN_HOME}/${name}" \
    "${caller_dir:+${caller_dir}/${name}}" \
    "${caller_dir:+${caller_dir}/heartbeat/${name}}" \
    "${caller_dir:+${caller_dir}/workload/${name}}"
  do
    if [ -n "$candidate" ] && [ -x "$candidate" ]; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  return 1
}
