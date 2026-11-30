<div align="center">

# ⚡ keepalive v0.1

### Lightweight, Root-Free VPS Keep-Alive Heartbeat in Pure Bash

<p align="center">
  <a href="https://github.com/ayusharyaneth/keepalive/stargazers"><img src="https://img.shields.io/github/stars/ayusharyaneth/keepalive?style=for-the-badge&logo=github&color=yellow" alt="Stars"/></a>
  <a href="https://github.com/ayusharyaneth/keepalive/forks"><img src="https://img.shields.io/github/forks/ayusharyaneth/keepalive?style=for-the-badge&logo=github&color=blue" alt="Forks"/></a>
  <a href="https://github.com/ayusharyaneth/keepalive/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/ayusharyaneth/keepalive/ci.yml?style=for-the-badge&logo=githubactions&logoColor=white&label=CI" alt="CI"/></a>
  <img src="https://img.shields.io/badge/Bash-4%2B-4EAA25?style=for-the-badge&logo=gnubash&logoColor=white" alt="Bash 4+"/>
  <img src="https://img.shields.io/badge/Platform-Linux-E95420?style=for-the-badge&logo=linux&logoColor=white" alt="Linux"/>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-00b894?style=for-the-badge" alt="MIT License"/></a>
</p>

<p align="center">
  <b>keepalive</b> runs bounded, drift-free CPU, disk, and optional network activity inside your VPS.<br>
  Zero root required at runtime — built by <a href="https://github.com/ayusharyaneth">@ayusharyaneth</a>.
</p>

</div>

---

## ⚡ What is keepalive?

`keepalive` fires an immediate beat at startup and schedules subsequent beats against **absolute deadlines** (`$SECONDS`), persisting across SSH disconnects via a detached **`tmux`** session or an optional **`systemd --user`** service.

> **⚠️ Limitation:** Local activity inside a VPS does **not** guarantee that a provider will not suspend an idle instance. Providers monitor different hypervisor signals (CPU, disk I/O, network traffic, or inbound SSH). Use an official provider keep-alive option when available. In `keepalive status`, *running* means the local heartbeat process is alive.

---

## ✨ Features

| Category | Capability |
|---|---|
| 🪶 **Root-Free Runtime** | Runs as an unprivileged user; never requires `sudo` to start, stop, or log |
| 🚀 **1-Line `curl` Install** | Installs cleanly to `~/.local/bin/` (or `/usr/bin/` with `--system`) |
| 🔥 **Bounded Workload** | Generates random data, `gzip`-compresses, hashes (`sha256sum`), and flushes writes (`1`–`512` MiB, `0`–`60` s) with `0700` temp cleanup |
| ⏱️ **Drift-Free Scheduling** | Absolute-deadline loop (`$SECONDS`) prevents slow bursts from drifting past idle timeouts |
| 🌐 **Optional Network Beats** | Opt-in `KEEPALIVE_PING_URL` (HTTP/HTTPS with credential redaction) & `KEEPALIVE_PING_GATEWAY=1` |
| 🖥️ **Dual Persistence** | Detached `tmux` session (default) or `systemd --user` service (`keepalive service`), protected by `flock` |
| 🔒 **Safe Configuration** | Strict `KEY=VALUE` config parser (`~/.config/keepalive/keepalive.conf` & `/etc/keepalive/keepalive.conf`)—never executes arbitrary shell code |
| 🩺 **Diagnostics & Logs** | Built-in `keepalive doctor`, `Asia/Kolkata` (IST) timestamps with POSIX/UTC fallback, and `1 MiB` auto-rotation |

---

## 📦 Installation

### 💻 User Install (No Root Required)
```bash
curl -fsSL https://raw.githubusercontent.com/ayusharyaneth/keepalive/main/install.sh | bash
```

### 🛡️ System-Wide Install (With `sudo`)
```bash
curl -fsSL https://raw.githubusercontent.com/ayusharyaneth/keepalive/main/install.sh | sudo bash -s -- --system
```

<details>
<summary>📁 Installed file paths &amp; source install instructions</summary>

- **Executables:** `~/.local/bin/` (`keepalive`, `keepalive-heartbeat`, `keepalive-workload`)
- **Shared library:** `~/.local/lib/keepalive/keepalive-common.sh`
- **Configuration:** `~/.config/keepalive/keepalive.conf`
- **State & logs:** `~/.local/state/keepalive/heartbeat.log`

If `~/.local/bin` is not in your `PATH`, add `export PATH="$HOME/.local/bin:$PATH"` to `~/.bashrc`.

**From source:**
```bash
git clone https://github.com/ayusharyaneth/keepalive.git
cd keepalive
bash install.sh       # or: sudo bash install.sh --system
```
</details>

---

## 🎮 Quick Start & CLI Command Center

```bash
keepalive doctor      # check dependencies, permissions, and config
keepalive start       # run an immediate beat and start detached tmux session
keepalive status      # view running state, beat stats, interval, and last log
keepalive logs -f     # stream heartbeat logs in real time
keepalive stop        # stop cleanly and clean up session/lock files
```

| Command | Action |
|---|---|
| `keepalive start` | Start the heartbeat in a detached `tmux` session |
| `keepalive stop` | Stop the heartbeat and clean up session/PID/lock files |
| `keepalive restart` | Stop and restart the heartbeat |
| `keepalive status` | Show session state, PID, config, beat stats (`ok`/`failed`), and last log |
| `keepalive logs [-f] [N]` | Show last `N` log lines (default `50`) or follow live with `-f` |
| `keepalive attach` | Attach to the running `tmux` session (`Ctrl-b d` to detach) |
| `keepalive detach` | Detach clients from the `tmux` session |
| `keepalive workload` | Run one bounded CPU + disk burst immediately |
| `keepalive doctor` | Run read-only diagnostics on dependencies, permissions, and config |
| `keepalive config <show\|init>` | Print active resolved config or create `~/.config/keepalive/keepalive.conf` |
| `keepalive service <action>` | Manage optional `systemd --user` service (`install\|start\|stop\|status\|uninstall`) |
| `keepalive install [options]` | Install or repair `keepalive` scripts (`--system`, `--start`) |
| `keepalive uninstall [--purge]` | Remove user scripts (`--purge` also deletes logs and user config) |
| `keepalive version` | Show version, OS, and architecture |
| `keepalive help` | Show CLI usage and environment variables |

---

## ⚙️ Configuration

Precedence (highest to lowest): **Environment variables** → **`~/.config/keepalive/keepalive.conf`** → **`/etc/keepalive/keepalive.conf`** → **Built-in defaults**.
See [`config/keepalive.conf.example`](config/keepalive.conf.example) or run `keepalive config init`.

| Variable | Default | Valid Range | Description |
|---|---|---|---|
| `KEEPALIVE_INTERVAL` | `600` (`1200` for `vmstat`) | `1`–`86400` | Window length in seconds |
| `KEEPALIVE_BEATS` | `1` | `1`–`1000` | Beats per window (`STEP = INTERVAL / BEATS`) |
| `KEEPALIVE_CMD` | `workload` | `workload` or shell cmd | Beat command (e.g. `vmstat 1 2 \| tail -1`, `uptime`) |
| `KEEPALIVE_CMD_TIMEOUT` | `120` | `1`–`3600` | Max seconds before a beat command is terminated |
| `KEEPALIVE_WORKLOAD_MB` | `16` | `1`–`512` | Random data MiB per burst |
| `KEEPALIVE_WORKLOAD_SECONDS` | `3` | `0`–`60` | Minimum burst duration in seconds (`0` = 1 cycle) |
| `KEEPALIVE_PING_URL` | *(empty)* | `http://` or `https://` | Optional HTTP(S) request per beat |
| `KEEPALIVE_PING_GATEWAY` | `0` | `0` or `1` | Ping the default gateway per beat |
| `KEEPALIVE_SESSION` | `keepalive` | `[A-Za-z0-9_-]` | `tmux` session name |
| `KEEPALIVE_LOG_LEVEL` | `INFO` | `DEBUG\|INFO\|WARN\|ERROR` | Minimum log level |
| `KEEPALIVE_LOG_MAX_BYTES` | `1048576` | `1024`–`104857600` | Log rotation threshold in bytes (keeps one `.1` backup) |

<details>
<summary>💡 Common Example Setups &amp; systemd User Service</summary>

```bash
# Low-memory VPS (512 MiB RAM)
KEEPALIVE_WORKLOAD_MB=2 KEEPALIVE_WORKLOAD_SECONDS=1 keepalive start

# 5 beats per 10-minute window (one beat every 2 minutes)
KEEPALIVE_INTERVAL=600 KEEPALIVE_BEATS=5 keepalive start

# Lightweight vmstat mode (auto-defaults interval to 1200s / 20 min)
KEEPALIVE_CMD='vmstat 1 2 | tail -1' keepalive start

# CPU/disk workload + optional network beat
KEEPALIVE_PING_URL="https://example.com/health" KEEPALIVE_PING_GATEWAY=1 keepalive start
```

**Optional `systemd --user` persistence (no root required):**
```bash
keepalive service install
keepalive service start
keepalive service status
```
*(Stop any active `tmux` session with `keepalive stop` before starting the systemd service.)*
</details>

---

## 🔄 Upgrade & Uninstall

- **Upgrade:** Re-run the `curl` install command *(preserves existing configs and logs)*.
- **Uninstall:** `keepalive uninstall` *(keeps logs/config)* or `keepalive uninstall --purge --yes` *(deletes logs and user config too)*.
- **Systemd service:** `keepalive service uninstall`

---

## 🛠️ Troubleshooting

<details>
<summary>Click to expand common issues &amp; fixes</summary>

- **`tmux is required but was not found in PATH`:** Install tmux (`sudo apt install tmux`) or switch to `keepalive service install && keepalive service start`.
- **`keepalive: command not found`:** Add `export PATH="$HOME/.local/bin:$PATH"` to `~/.bashrc` and run `source ~/.bashrc`.
- **Stale session in `keepalive status`:** Run `keepalive restart` or `keepalive stop` to clean up dead panes and PID/lock files.
- **Duplicate instance error (`flock`):** Another `keepalive-heartbeat` process is active for the same `KEEPALIVE_SESSION`. Check `keepalive status` or set a different `KEEPALIVE_SESSION`.
- **VPS still suspends:** Check `keepalive logs` to confirm beats are firing. Try enabling `KEEPALIVE_PING_URL` or `KEEPALIVE_PING_GATEWAY=1` if your provider monitors network traffic, or use your provider's official keep-alive option if they require inbound SSH/console sessions.

</details>

---

## 🔒 Security & Testing

- **Security:** `keepalive.conf` only accepts known `KEEPALIVE_*` `KEY=VALUE` entries. Custom `KEEPALIVE_CMD` values run via `bash -c` under `KEEPALIVE_CMD_TIMEOUT` and must be treated as trusted operator input. `KEEPALIVE_PING_URL` redacts userinfo and query strings before logging. See [SECURITY.md](SECURITY.md).
- **Tests:** Run `./tests/run_tests.sh`.
- **Docs:** [CHANGELOG.md](CHANGELOG.md) · [CONTRIBUTING.md](CONTRIBUTING.md)

## 📄 License

[MIT](LICENSE) — Ayush (`ayusharyaneth@gmail.com`)
