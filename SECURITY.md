# Security Policy

## Reporting a Vulnerability

If you discover a security vulnerability in **keepalive**, please report it responsibly by opening a private security advisory on GitHub (`Security → Advisories → Report a vulnerability`) or emailing `ayusharyaneth@gmail.com`.

## Security Model & Trust Boundaries

1. **Least Privilege:** Keepalive is designed to run as an unprivileged user. Runtime operation never requires `root` or `sudo`.
2. **Configuration Files:** `keepalive.conf` files are parsed as strict `KEY=VALUE` pairs for recognized `KEEPALIVE_*` variables only; arbitrary shell code in config files is never sourced or executed.
3. **Custom Commands (`KEEPALIVE_CMD`):** By default, `keepalive` runs its bounded `keepalive-workload` binary directly without a shell. If an operator sets a custom `KEEPALIVE_CMD` (such as `vmstat 1 2 | tail -1`), it is executed via `bash -c` under a bounded `KEEPALIVE_CMD_TIMEOUT` and must be treated as a trusted operator configuration.
4. **Network Activity:** Network beats (`KEEPALIVE_PING_URL`, `KEEPALIVE_PING_GATEWAY`) are disabled by default. Only `http://` and `https://` URLs are accepted, and any embedded credentials or query strings are redacted before writing to logs.
5. **Temporary Files & Locking:** Temporary workload files are created via `mktemp -d` with `0700` permissions inside `KEEPALIVE_STATE_DIR` and cleaned up on `EXIT`/`INT`/`TERM`. Duplicate heartbeat instances are prevented using `flock`.
