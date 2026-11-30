#!/usr/bin/env bash
# run_tests.sh — keepalive automated test suite
#
# Usage:
#   ./tests/run_tests.sh [--syntax-only] [--skip-tmux] [--help]

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)" || exit 1
ROOT_DIR="$(cd "$SCRIPT_DIR/.." 2>/dev/null && pwd)" || exit 1

SYNTAX_ONLY=false
SKIP_TMUX=false

while [ $# -gt 0 ]; do
  case "$1" in
    --syntax-only) SYNTAX_ONLY=true; shift ;;
    --skip-tmux)   SKIP_TMUX=true; shift ;;
    --help|-h)
      printf 'Usage: run_tests.sh [--syntax-only] [--skip-tmux]\n'
      exit 0
      ;;
    *)
      printf 'run_tests.sh: unknown flag: %s\n' "$1" >&2
      exit 1
      ;;
  esac
done

PASS=0
FAIL=0

pass() {
  PASS=$((PASS + 1))
  printf '  [PASS] %s\n' "$1"
}

fail() {
  FAIL=$((FAIL + 1))
  printf '  [FAIL] %s\n' "$1" >&2
}

SCRIPTS=(
  "$ROOT_DIR/keepalive/keepalive"
  "$ROOT_DIR/keepalive/lib/keepalive-common.sh"
  "$ROOT_DIR/keepalive/heartbeat/keepalive-heartbeat"
  "$ROOT_DIR/keepalive/workload/keepalive-workload"
  "$ROOT_DIR/install.sh"
  "$ROOT_DIR/tests/run_tests.sh"
)

printf '=== 1. Syntax & ShellCheck ===\n'
for f in "${SCRIPTS[@]}"; do
  if bash -n "$f"; then
    pass "bash -n: ${f#"$ROOT_DIR"/}"
  else
    fail "bash -n: ${f#"$ROOT_DIR"/}"
  fi
  if command -v shellcheck >/dev/null 2>&1; then
    if shellcheck -x -f gcc "$f" >/dev/null; then
      pass "shellcheck: ${f#"$ROOT_DIR"/}"
    else
      shellcheck -x -f gcc "$f" >&2 || true
      fail "shellcheck: ${f#"$ROOT_DIR"/}"
    fi
  fi
done

if [ "$SYNTAX_ONLY" = true ]; then
  printf '\nSummary: %d passed, %d failed\n' "$PASS" "$FAIL"
  [ "$FAIL" -eq 0 ]
  exit $?
fi

TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT INT TERM

printf '\n=== 2. Configuration & Validation ===\n'
# Safe config parsing & precedence
TEST_HOME="${TMP_ROOT}/home_cfg"
mkdir -p "${TEST_HOME}/.config/keepalive"
cat > "${TEST_HOME}/.config/keepalive/keepalive.conf" <<'EOF'
KEEPALIVE_INTERVAL=900
KEEPALIVE_BEATS=3
KEEPALIVE_PING_URL=https://user:secret@example.com/hook?token=abc
EOF

out="$(HOME="$TEST_HOME" XDG_CONFIG_HOME="${TEST_HOME}/.config" bash -c '
  . "'"$ROOT_DIR"'/keepalive/lib/keepalive-common.sh"
  keepalive_load_config
  echo "I=$KEEPALIVE_INTERVAL B=$KEEPALIVE_BEATS R=$(keepalive_redact_url "$KEEPALIVE_PING_URL")"
')"
if [ "$out" = "I=900 B=3 R=https://example.com/hook" ]; then
  pass "config file loading and URL credential redaction"
else
  fail "config file loading (got: $out)"
fi

# Env overrides config file
out="$(HOME="$TEST_HOME" XDG_CONFIG_HOME="${TEST_HOME}/.config" KEEPALIVE_INTERVAL=450 bash -c '
  . "'"$ROOT_DIR"'/keepalive/lib/keepalive-common.sh"
  keepalive_load_config
  echo "$KEEPALIVE_INTERVAL"
')"
if [ "$out" = "450" ]; then
  pass "env var overrides config file"
else
  fail "env override failed (got: $out)"
fi

# vmstat auto-1200s default & explicit precedence
out="$(HOME="${TMP_ROOT}/empty_home" KEEPALIVE_CMD="vmstat 1 2 | tail -1" bash -c '
  . "'"$ROOT_DIR"'/keepalive/lib/keepalive-common.sh"
  keepalive_load_config
  echo "$KEEPALIVE_INTERVAL"
')"
if [ "$out" = "1200" ]; then
  pass "vmstat defaults interval to 1200s"
else
  fail "vmstat auto-default failed (got: $out)"
fi

# Invalid config rejections
for bad in \
  "KEEPALIVE_INTERVAL=abc" \
  "KEEPALIVE_INTERVAL=0" \
  "KEEPALIVE_BEATS=0" \
  "KEEPALIVE_PING_URL=file:///etc/passwd" \
  "KEEPALIVE_PING_GATEWAY=2" \
  "KEEPALIVE_SESSION=bad;name" \
  "KEEPALIVE_LOG_LEVEL=TRACE"
do
  key="${bad%%=*}"
  val="${bad#*=}"
  if env "$key=$val" HOME="${TMP_ROOT}/empty_home" bash -c '
    . "'"$ROOT_DIR"'/keepalive/lib/keepalive-common.sh"
    keepalive_load_config
    keepalive_validate_config 2>/dev/null
  '; then
    fail "should reject invalid $bad"
  else
    pass "rejects invalid $bad"
  fi
done

printf '\n=== 3. Workload Engine ===\n'
WL_STATE="${TMP_ROOT}/wl_state"
wl_out="$(KEEPALIVE_WORKLOAD_MB=1 KEEPALIVE_WORKLOAD_SECONDS=0 KEEPALIVE_STATE_DIR="$WL_STATE" \
  bash "$ROOT_DIR/keepalive/workload/keepalive-workload" 2>&1)"
if printf '%s' "$wl_out" | grep -q "workload complete:" && printf '%s' "$wl_out" | grep -q "sha256="; then
  pass "workload executes with MB=1 SECONDS=0"
else
  fail "workload failed: $wl_out"
fi
if [ -z "$(find "$WL_STATE" -maxdepth 1 -name 'workload-*' 2>/dev/null)" ]; then
  pass "workload cleans up temporary workspace"
else
  fail "workload left temporary directory behind"
fi

printf '\n=== 4. Heartbeat Engine, Lock & Log Rotation ===\n'
HB_STATE="${TMP_ROOT}/hb_state"
mkdir -p "$HB_STATE"
dd if=/dev/zero of="${HB_STATE}/heartbeat.log" bs=2048 count=1 2>/dev/null || true
KEEPALIVE_INTERVAL=60 KEEPALIVE_BEATS=1 KEEPALIVE_CMD="echo beat_ok" \
  KEEPALIVE_LOG_MAX_BYTES=1024 KEEPALIVE_STATE_DIR="$HB_STATE" \
  KEEPALIVE_SESSION="test_hb" \
  bash "$ROOT_DIR/keepalive/heartbeat/keepalive-heartbeat" >/dev/null 2>&1 &
HB_PID=$!
for _ in 1 2 3 4 5 6 7 8 9 10; do
  if [ -f "${HB_STATE}/heartbeat.log" ] && grep -q "beat_ok" "${HB_STATE}/heartbeat.log" 2>/dev/null; then
    break
  fi
  sleep 0.5
done

# Duplicate instance must fail if flock is available
if command -v flock >/dev/null 2>&1; then
  if KEEPALIVE_INTERVAL=60 KEEPALIVE_CMD="echo dup" KEEPALIVE_STATE_DIR="$HB_STATE" \
    KEEPALIVE_SESSION="test_hb" \
    bash "$ROOT_DIR/keepalive/heartbeat/keepalive-heartbeat" >/dev/null 2>&1; then
    fail "duplicate heartbeat instance was not blocked by flock"
  else
    pass "flock blocks duplicate heartbeat instance"
  fi
fi

kill -TERM "$HB_PID" 2>/dev/null || true
wait "$HB_PID" 2>/dev/null || true

if [ -f "${HB_STATE}/heartbeat.log.1" ]; then
  pass "log rotation created heartbeat.log.1"
else
  fail "log rotation did not occur"
fi
if grep -q "beat_ok" "${HB_STATE}/heartbeat.log" && grep -q "exiting cleanly" "${HB_STATE}/heartbeat.log"; then
  pass "heartbeat logged beat and clean SIGTERM shutdown"
else
  fail "heartbeat log missing beat or clean shutdown"
fi

printf '\n=== 5. CLI, Install & Uninstall ===\n'
INST_HOME="${TMP_ROOT}/inst_home"
mkdir -p "$INST_HOME"
if HOME="$INST_HOME" bash "$ROOT_DIR/install.sh" >/dev/null 2>&1; then
  pass "install.sh user installation succeeded"
else
  fail "install.sh user installation failed"
fi

for bin in keepalive keepalive-heartbeat keepalive-workload; do
  if [ -x "${INST_HOME}/.local/bin/${bin}" ]; then
    pass "installed executable: ${bin}"
  else
    fail "missing executable: ${bin}"
  fi
done

if HOME="$INST_HOME" bash "${INST_HOME}/.local/bin/keepalive" version | grep -q "keepalive version"; then
  pass "keepalive version works"
else
  fail "keepalive version failed"
fi

if HOME="$INST_HOME" XDG_CONFIG_HOME="${INST_HOME}/.config" bash "${INST_HOME}/.local/bin/keepalive" doctor >/dev/null 2>&1; then
  pass "keepalive doctor passes on valid install"
else
  fail "keepalive doctor failed"
fi

if HOME="$INST_HOME" XDG_CONFIG_HOME="${INST_HOME}/.config" bash "${INST_HOME}/.local/bin/keepalive" config init >/dev/null 2>&1 && \
   [ -f "${INST_HOME}/.config/keepalive/keepalive.conf" ] && \
   HOME="$INST_HOME" XDG_CONFIG_HOME="${INST_HOME}/.config" bash "${INST_HOME}/.local/bin/keepalive" config show | grep -q "KEEPALIVE_INTERVAL"; then
  pass "keepalive config init and show work"
else
  fail "keepalive config init/show failed"
fi

if HOME="$INST_HOME" bash "${INST_HOME}/.local/bin/keepalive" uninstall --purge --yes >/dev/null 2>&1; then
  if [ ! -e "${INST_HOME}/.local/bin/keepalive" ] && [ ! -d "${INST_HOME}/.local/state/keepalive" ]; then
    pass "keepalive uninstall --purge --yes cleans up files and state"
  else
    fail "keepalive uninstall --purge left files behind"
  fi
else
  fail "keepalive uninstall --purge failed"
fi

printf '\n=== 6. Tmux Integration ===\n'
if [ "$SKIP_TMUX" = false ] && command -v tmux >/dev/null 2>&1; then
  TMUX_HOME="${TMP_ROOT}/tmux_home"
  mkdir -p "$TMUX_HOME"
  HOME="$TMUX_HOME" bash "$ROOT_DIR/install.sh" >/dev/null 2>&1
  SESS="keepalive_ci_$$"
  if HOME="$TMUX_HOME" KEEPALIVE_SESSION="$SESS" KEEPALIVE_CMD="echo tmux_ok" \
    bash "${TMUX_HOME}/.local/bin/keepalive" start >/dev/null 2>&1; then
    pass "keepalive start with real tmux"
  else
    fail "keepalive start with real tmux"
  fi
  status_out="$(HOME="$TMUX_HOME" KEEPALIVE_SESSION="$SESS" \
    bash "${TMUX_HOME}/.local/bin/keepalive" status 2>&1)"
  if printf '%s' "$status_out" | grep -q "RUNNING"; then
    pass "keepalive status reports RUNNING"
  else
    fail "keepalive status did not report RUNNING"
  fi
  if HOME="$TMUX_HOME" KEEPALIVE_SESSION="$SESS" \
    bash "${TMUX_HOME}/.local/bin/keepalive" stop >/dev/null 2>&1; then
    pass "keepalive stop cleans up tmux session"
  else
    fail "keepalive stop failed"
  fi
else
  printf '  [SKIP] tmux not available or --skip-tmux set\n'
fi

printf '\n========================================\n'
printf 'Test Summary: %d passed, %d failed\n' "$PASS" "$FAIL"
printf '========================================\n'
[ "$FAIL" -eq 0 ]
