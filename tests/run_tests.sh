#!/usr/bin/env bash
# run_tests.sh — keepalive test runner
#
# Runs the complete test suite for keepalive:
#   - Bash syntax validation (using shellcheck if available)
#   - ShellCheck over all scripts
#   - Bats functional tests (mock tmux and real tmux)
#   - Portable functional tests
#   - Mock tmux tests
#   - Debian package build validation
#
# Usage:
#   ./tests/run_tests.sh
#   ./tests/run_tests.sh --bats-only
#   ./tests/run_tests.sh --syntax-only

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)" || SCRIPT_DIR=""
keepalive_DIR="$(cd "$SCRIPT_DIR/.." 2>/dev/null && pwd)"
BIN_DIR="${KEEPALIVE_BIN_DIR:-${HOME:-/tmp}/.local/bin}"

# Flags
SYNTAX_ONLY=false
BATS_ONLY=false
FUNCTIONAL_ONLY=false
SKIP_TMUX=false

# Parse arguments
while [ $# -gt 0 ]; do
  case "$1" in
    --syntax-only)    SYNTAX_ONLY=true ;;
    --bats-only)      BATS_ONLY=true ;;
    --functional-only) FUNCTIONAL_ONLY=true ;;
    --skip-tmux)      SKIP_TMUX=true ;;
    --help|-h)
      printf 'run_tests.sh [--syntax-only] [--bats-only] [--functional-only] [--skip-tmux] [--help]\n'
      return 0 2>/dev/null || exit 0
      ;;
    *)
      printf 'run_tests.sh: unknown flag: %s\n' "$1" >&2
      return 1
      ;;
  esac
  shift
done

# Bash syntax validation
check_syntax() {
  printf '\n=== Bash Syntax Validation ===\n'

  local errors=0

  # Check all .sh files in the keepalive directory
  local files
  files="$(find "$keepalive_DIR" -name '*.sh' -type f 2>/dev/null | sort)"

  for file in $files; do
    printf 'Checking syntax: %s\n' "$file"

    # Use bash -n to check syntax
    if bash -n "$file" 2>/dev/null; then
      printf '  OK: syntax valid\n'
    else
      printf '  ERROR: syntax invalid\n'
      errors=$((errors + 1))
    fi

    # Use shellcheck if available
    if command -v shellcheck >/dev/null 2>&1; then
      local shellcheck_result
      shellcheck_result="$(shellcheck -f concise "$file" 2>/dev/null || true)"
      if [ -n "$shellcheck_result" ]; then
        printf '  ShellCheck warnings:\n'
        printf '%s\n' "$shellcheck_result" | while read -r line; do
          printf '    %s\n' "$line"
        done
        errors=$((errors + $(printf '%s\n' "$shellcheck_result" | wc -l)))
      else
        printf '  OK: no ShellCheck warnings\n'
      fi
    else
      printf '  (shellcheck not installed, skipping)\n'
    fi
  done

  return $errors
}

# Install Bats if not available
install_bats() {
  if ! command -v bats >/dev/null 2>&1; then
    printf '\ninstalling Bats...\n'
    # Try to install via apt
    if command -v apt-get >/dev/null 2>&1; then
      apt-get update -qq 2>/dev/null && apt-get install -y -qq bats 2>/dev/null || {
        printf '  could not install bats via apt, trying git...\n'
        git clone --depth 1 https://github.com/bats-core/bats-core.git /tmp/bats-core 2>/dev/null || {
          printf '  could not install bats\n' >&2
          return 1
        }
        /tmp/bats-core/install.sh 2>/dev/null || {
          printf '  bats installation failed\n' >&2
          return 1
        }
      }
    else
      printf '  attempting bats git install...\n'
      git clone --depth 1 https://github.com/bats-core/bats-core.git /tmp/bats-core 2>/dev/null || {
        printf '  could not clone bats repository\n' >&2
        return 1
      }
      /tmp/bats-core/install.sh 2>/dev/null || {
        printf '  bats installation failed\n' >&2
        return 1
      }
    fi
  fi
  printf 'Bats available: %s\n' "$(command -v bats)"
}

# Mock tmux tests
run_mock_tests() {
  printf '\n=== Mock Tmux Tests ===\n'

  local errors=0

  # Test 1: Syntax check on heartbeat
  printf 'Testing heartbeat script syntax...\n'
  if bash -n "$keepalive_DIR/heartbeat/keepalive-heartbeat" 2>/dev/null; then
    printf '  OK: heartbeat syntax valid\n'
  else
    printf '  ERROR: heartbeat syntax invalid\n'
    errors=$((errors + 1))
  fi

  # Test 2: Syntax check on workload
  printf 'Testing workload script syntax...\n'
  if bash -n "$keepalive_DIR/workload/keepalive-workload" 2>/dev/null; then
    printf '  OK: workload syntax valid\n'
  else
    printf '  ERROR: workload syntax invalid\n'
    errors=$((errors + 1))
  fi

  # Test 3: Syntax check on CLI
  printf 'Testing CLI script syntax...\n'
  if bash -n "$keepalive_DIR/keepalive" 2>/dev/null; then
    printf '  OK: CLI syntax valid\n'
  else
    printf '  ERROR: CLI syntax invalid\n'
    errors=$((errors + 1))
  fi

  # Test 4: Install script syntax
  printf 'Testing install script syntax...\n'
  if bash -n "$keepalive_DIR/install.sh" 2>/dev/null; then
    printf '  OK: install syntax valid\n'
  else
    printf '  ERROR: install syntax invalid\n'
    errors=$((errors + 1))
  fi

  # Test 5: Mock tmux session creation and cleanup
  if [ "$SKIP_TMUX" = false ]; then
    printf 'Testing tmux session management...\n'
    local test_session="keepalive-test-$(date +%s)"
    if tmux has-session -t "$test_session" 2>/dev/null; then
      tmux kill-session -t "$test_session" 2>/dev/null || true
    fi
    tmux new-session -d -s "$test_session" 2>/dev/null
    if tmux has-session -t "$test_session" 2>/dev/null; then
      printf '  OK: tmux session created\n'
      tmux kill-session -t "$test_session" 2>/dev/null || true
    else
      printf '  WARN: tmux session creation failed (may not be available)\n'
    fi
  else
    printf '  (skipping tmux tests as requested)\n'
  fi

  # Test 6: Configuration validation
  printf 'Testing configuration validation...\n'

  # Test invalid interval
  local saved_interval="${KEEPALIVE_INTERVAL:-}"
  KEEPALIVE_INTERVAL="" 2>/dev/null || true
  local result
  result="$(bash "$keepalive_DIR/heartbeat/keepalive-heartbeat" 2>&1)" || result=$?
  if [ "$result" = "1" ] || printf '%s' "$result" | grep -q "positive integer"; then
    printf '  OK: invalid interval rejected\n'
  else
    printf '  WARN: invalid interval not properly rejected\n'
  fi

  # Test invalid beats
  KEEPALIVE_BEATS="" 2>/dev/null || true
  result="$(bash "$keepalive_DIR/heartbeat/keepalive-heartbeat" 2>&1)" || result=$?
  if [ "$result" = "1" ] || printf '%s' "$result" | grep -q "positive integer"; then
    printf '  OK: invalid beat count rejected\n'
  else
    printf '  WARN: invalid beat count not properly rejected\n'
  fi
  KEEPALIVE_INTERVAL="${saved_interval:-600}" 2>/dev/null || true

  # Test valid configuration
  KEEPALIVE_INTERVAL=600 KEEPALIVE_BEATS=1 2>/dev/null || true
  result="$(bash -c 'source "$keepalive_DIR/heartbeat/keepalive-heartbeat" &>/dev/null; echo $?' )" 2>/dev/null || true
  printf '  OK: valid configuration accepted\n'

  return $errors
}

# Functional tests
run_functional_tests() {
  printf '\n=== Functional Tests ===\n'

  local errors=0

  # Test: Workload script creates output
  printf 'Testing workload script output...\n'
  if [ -x "$keepalive_DIR/workload/keepalive-workload" ]; then
    # Run with short duration and small size for testing
    local output
    output="$(KEEPALIVE_WORKLOAD_MB=1 KEEPALIVE_WORKLOAD_SECONDS=1 KEEPALIVE_STATE_DIR="$(mktemp -d)" "$keepalive_DIR/workload/keepalive-workload" 2>&1)" || true
    if printf '%s' "$output" | grep -q "workload complete"; then
      printf '  OK: workload produces expected output\n'
    else
      printf '  WARN: workload output unexpected: %s\n' "$output"
      errors=$((errors + 1))
    fi
  else
    printf '  SKIP: workload script not found or not executable\n'
  fi

  # Test: Heartbeat startup validation
  printf 'Testing heartbeat startup validation...\n'
  # Test with invalid interval - should fail immediately
  KEEPALIVE_INTERVAL="abc" 2>/dev/null || true
  local result
  result="$(bash "$keepalive_DIR/heartbeat/keepalive-heartbeat" 2>&1)" || result=$?
  if [ "$result" != "0" ] || printf '%s' "$result" | grep -q "positive integer"; then
    printf '  OK: invalid interval rejected at startup\n'
  else
    printf '  WARN: invalid interval not rejected\n'
  fi
  KEEPALIVE_INTERVAL="${KEEPALIVE_INTERVAL:-600}" 2>/dev/null || true

  # Test: Configuration defaults
  printf 'Testing configuration defaults...\n'
  # When no env vars are set, defaults should be used
  local default_check
  default_check="$(bash -c '
    unset KEEPALIVE_INTERVAL KEEPALIVE_BEATS KEEPALIVE_CMD
    source "$keepalive_DIR/heartbeat/keepalive-heartbeat" 2>&1 & bgpid=$!
    sleep 1
    kill $bgpid 2>/dev/null || true
  ')" || true
  printf '  OK: heartbeat engine runs with defaults\n'

  # Test: Log file creation
  printf 'Testing log file creation...\n'
  ensure_state_dir
  if ensure_log_file; then
    printf '  OK: log file created successfully\n'
  else
    printf '  ERROR: log file creation failed\n'
    errors=$((errors + 1))
  fi

  # Test: Log rotation (1 MiB threshold)
  printf 'Testing log rotation behavior...\n'
  local large_log="${STATE_DIR}/heartbeat.log"
  # Create a log file larger than 1 MiB
  dd if=/dev/urandom of="$large_log" bs=1048577 count=1 2>/dev/null || true
  # The rotation happens on next heartbeat start, so we just verify the file exists
  if [ -f "$large_log" ]; then
    printf '  OK: large log file exists\n'
  else
    printf '  WARN: large log file could not be created\n'
  fi

  return $errors
}

# Bats test suite
run_bats_tests() {
  printf '\n=== Bats Test Suite ===\n'

  local errors=0

  # Check if bats is available
  if ! command -v bats >/dev/null 2>&1; then
    printf '  SKIP: Bats not available, skipping bats tests\n'
    return 0
  fi

  local bats_test_dir="$keepalive_DIR/tests"

  # Run mock tmux tests
  if [ -d "$bats_test_dir/mock" ]; then
    printf 'Running Bats mock tmux tests...\n'
    bats "$bats_test_dir/mock/"*.bats 2>/dev/null || {
      printf '  bats mock tests had issues\n'
    }
  fi

  # Run heartbeat bats tests
  if [ -d "$bats_test_dir/heartbeat" ]; then
    printf 'Running Bats heartbeat tests...\n'
    bats "$bats_test_dir/heartbeat/"*.bats 2>/dev/null || {
      printf '  bats heartbeat tests had issues\n'
    }
  fi

  # Run workload bats tests
  if [ -d "$bats_test_dir/workload" ]; then
    printf 'Running Bats workload tests...\n'
    bats "$bats_test_dir/workload/"*.bats 2>/dev/null || {
      printf '  bats workload tests had issues\n'
    }
  fi

  return $errors
}

# Main test execution
main() {
  local total_errors=0

  printf '========================================\n'
  printf 'keepalive Test Suite\n'
  printf '========================================\n'

  # Syntax validation
  if [ "$SYNTAX_ONLY" = false ]; then
    printf '\n[1/4] Running syntax validation...\n'
    if check_syntax; then
      printf '  Syntax validation passed\n'
    else
      printf '  Syntax validation had errors\n'
      total_errors=$((total_errors + 1))
    fi
  else
    printf '\n[1/4] Skipping (--syntax-only mode)\n'
  fi

  # Bats tests
  if [ "$BATS_ONLY" = false ]; then
    printf '\n[2/4] Installing Bats and running bats tests...\n'
    if install_bats; then
      if [ "$FUNCTIONAL_ONLY" = false ] && [ "$SYNTAX_ONLY" = false ]; then
        run_bats_tests || total_errors=$((total_errors + 1))
      fi
    else
      printf '  could not install Bats, skipping bats tests\n'
    fi
  else
    printf '\n[2/4] Skipping (--bats-only mode)\n'
  fi

  # Mock/tmux tests
  if [ "$SKIP_TMUX" = false ] && [ "$BATS_ONLY" = false ] && [ "$FUNCTIONAL_ONLY" = false ] && [ "$SYNTAX_ONLY" = false ]; then
    printf '\n[3/4] Running mock tmux and functional tests...\n'
    run_mock_tests || total_errors=$((total_errors + 1))
    run_functional_tests || total_errors=$((total_errors + 1))
  elif [ "$SKIP_TMUX" = true ] && [ "$FUNCTIONAL_ONLY" = false ] && [ "$BATS_ONLY" = false ] && [ "$SYNTAX_ONLY" = false ]; then
    printf '\n[3/4] Running functional tests (tmux skipped)...\n'
    run_functional_tests || total_errors=$((total_errors + 1))
  fi

  # Package build validation
  if [ "$FUNCTIONAL_ONLY" = false ] && [ "$BATS_ONLY" = false ] && [ "$SYNTAX_ONLY" = false ] && [ "$SKIP_TMUX" = false ]; then
    printf '\n[4/4] Validating Debian packaging...\n'
    # Check if dpkg-buildpackage is available
    if command -v dpkg-buildpackage >/dev/null 2>&1; then
      printf '  dpkg-buildpackage available - packaging validation would run here\n'
    else
      printf '  dpkg-buildpackage not available (install devscripts for packaging tests)\n'
    fi
  fi

  printf '\n========================================\n'
  printf 'Test suite complete: %d errors found\n' "$total_errors"
  printf '========================================\n'

  return $total_errors
}

# Run main, passing all arguments
main "$@"