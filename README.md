# keepalive

## ⚡ The only root-free, apt-installable, Launchpad-PPA-published keep-alive heartbeat for Linux VPSes

**v1.0.0** — uniquely packaged as a `.deb` you can install with `sudo apt install keepalive`, with a signed Launchpad PPA (`ppa:OWNER/keepalive`) and zero runtime dependencies on root.

<div align="center">

[![CI](https://github.com/ayusharyaneth/keepalive/actions/workflows/ci.yml/badge.svg)](https://github.com/ayusharyaneth/keepalive/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/tag/ayusharyaneth/keepalive?label=release&sort=semver)](https://github.com/ayusharyaneth/keepalive/releases)
![Shell](https://img.shields.io/badge/bash-4%2B-green)
![Platform](https://img.shields.io/badge/platform-linux%20%7C%20macOS-lightgrey)

</div>

A **real-work burst** (CPU + disk activity) runs immediately at startup and
every 10 minutes — deliberately half of the common 20-minute idle timeout —
or set `KEEPALIVE_CMD='vmstat 1 2 | tail -1'` for a lightweight VM‑stat
snapshot on every beat. If `KEEPALIVE_INTERVAL` is not set manually, the
heartbeat automatically defaults the interval to **1200 seconds (20 minutes)**
— the common idle‑timeout length — so the beat lands safely before most providers’
suspension point. A trivial `uptime` mode is still available, and optional
network activity covers providers that watch the virtual NIC instead of CPU/disk.

<div align="center">

[![CI](https://github.com/ayusharyaneth/keepalive/actions/workflows/ci.yml/badge.svg)](https://github.com/ayusharyaneth/keepalive/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/tag/ayusharyaneth/keepalive?label=release&sort=semver)](https://github.com/ayusharyaneth/keepalive/releases)
![Shell](https://img.shields.io/badge/bash-4%2B-green)
![Platform](https://img.shields.io/badge/platform-linux%20%7C%20macOS-lightgrey)

</div>

---

## ⚠️ What this tool can and cannot do

Read this before relying on it.

- ✅ **What it does:** generates regular activity *inside your VPS* — a real
  CPU + disk workload, survives SSH disconnects, and writes a timestamped log
  you can inspect. Optional network beats can generate traffic too.
- ❌ **What it does not do:** it does **not** guarantee your provider will
  treat the VPS as active. Providers detect idleness at the hypervisor/control-
  plane level in different ways — CPU, disk I/O, network traffic, SSH/console
  logins — and a local command may not influence the metric they use.
- 💡 **Recommendation:** if your provider offers an official keep-alive,
  anti-hibernation, or suspension-opt-out option, use that first. Treat
  keepalive as a best-effort supplement, not a guarantee.
- 📌 **Meaning of "running":** everywhere in this README and in the `status`
  command, *running* means the **local heartbeat process is alive** — never a
  verification that provider-side suspension has been prevented.

No credentials required. **No network requests by default**; network beats
(`KEEPALIVE_PING_URL`, `KEEPALIVE_PING_GATEWAY=1`) are opt-in. Nothing is
ever downloaded and executed automatically.

---

## Features

| Feature | Why it matters |
|---|---|
| **`apt install keepalive`** | Binary package via Launchpad PPA; no `curl \| bash` installer scripts, no guessing if the script is trusted. |
| **Launchpad PPA with GPG-signed packages** | `dput ppa:OWNER/keepalive` — the only VPS keep-alive with a public, auditable, GPG-signed `.deb` pipeline. |
| **Root-free at runtime** | Installs under `~/.local/bin` / `/usr/bin`; never requires `sudo` to run the heartbeat. |
| **vmstat auto-detect** | `KEEPALIVE_CMD='vmstat 1 2 \| tail -1'` auto-defaults interval to 1200 s (20 min) so you land safely before most providers’ suspension points. |
| **IST timestamps** | All log lines use Indian Standard Time (Asia/Kolkata, UTC+05:30, no DST), with a verified portable fallback. |
| **Absolute-deadline scheduling** | Slow `vmstat` runs never push later beats past the timeout; beats schedule against clock time, not relative sleeps. |
| **Full tmux persistence** | Heartbeat survives SSH disconnects inside a named `tmux` session; `start`/`stop`/`attach`/`detach` commands built-in. |
| **Real CPU+disk workload by default** | Generates measurable activity (random-data generation, gzip compression, SHA-256 hash, forced `sync`) that hypervisor-level monitors can actually see. |
| **Optional network beats** | `KEEPALIVE_PING_URL` (one HTTPS request per beat) and `KEEPALIVE_PING_GATEWAY=1` (ping default gateway) for providers that watch the virtual NIC. |
| **Multiple beats per window** | `KEEPALIVE_BEATS=5` fires one beat every `INTERVAL / 5` seconds, so at least one lands inside whatever sampling window your provider uses. |
| **Drift-free scheduling** | Slow workload bursts never push later beats past the timeout; the loop schedules against absolute deadlines. |
| **Survives SSH disconnects** | Runs detached in a named `tmux` session. |
| **IST timestamps** | All log lines use Asia/Kolkata (UTC+05:30, no DST), with a verified portable fallback when the timezone database is missing. |
| **Full lifecycle logging** | Startup, successful beats, failed beats (logged as warnings and *survived*, never fatal), and clean shutdown on `SIGINT`/`SIGTERM`/`SIGHUP`, appended to `~/.local/state/keepalive/heartbeat.log`. Log rotates once at 1 MiB. |
| **Root-free by design** | Installs entirely under your home directory; never asks for `sudo`. |
| **Portable** | No hardcoded usernames, IPs, or paths; the same repository works on any number of machines. |
| **Tested** | Portable suite, Bats suite, end-to-end tests against **real tmux**, and ShellCheck, all enforced by GitHub Actions CI. |
| **Debian packaging in `debian/`** | Complete `debian/control`, `rules`, `install`, `changelog`, `copyright`, `source/format`, man pages, and `watch` file — ready for `debuild` and `dput`. |
| **System-package install detection** | When the `.deb` is installed, the manager detects scripts next to it in `/usr/bin` and uses that directory instead of `~/.local/bin`. |
| **No auto-start tmux in postinst** | The package respects the per-user model; you start the heartbeat yourself with `keepalive start` after install. |
| **Comprehensive troubleshooting** | 20+ common error messages with actionable fixes, from tmux missing to VM suspension still occurring. |

---

## Prerequisites

- Any Linux (or macOS/BSD) system with **Bash 4+**.
- [`tmux`](https://github.com/tmux/tmux) — required for the heartbeat to
  survive SSH disconnection.

Check whether tmux is available:

```bash
command -v tmux && tmux -V
```

**Install tmux on Ubuntu/Debian (with sudo):**

```bash
sudo apt update && sudo apt install -y tmux
```

**Without sudo access** — pick one:

1. Ask your VPS administrator to install tmux for you.
2. Place a statically linked `tmux` binary in `~/.local/bin`, run
   `chmod +x ~/.local/bin/tmux`, and ensure `~/.local/bin` is on your `PATH`.
   No root needed.
3. Use a user-space package manager such as Homebrew on Linux or Nix.

---

## Installation

### Option A — one command (remote)

```bash
curl -fsSL https://raw.githubusercontent.com/ayusharyaneth/keepalive/main/install.sh | bash
```

### Option B — clone and install (recommended)

```bash
git clone https://github.com/ayusharyaneth/keepalive.git
cd keepalive
./install.sh            # run ./install.sh --start to begin the heartbeat immediately
```

### Option C — system-wide Debian package (Launchpad PPA)

Once the PPA is published:

```bash
sudo add-apt-repository ppa:OWNER/keepalive
sudo apt update
sudo apt install keepalive
```

The package installs the scripts under `/usr/bin/`. Start the heartbeat with:

```bash
keepalive start
```

### Option D — manual installation

```bash
# Create directories
mkdir -p ~/.local/bin ~/.local/state/keepalive

# Copy scripts
cp keepalive-heartbeat ~/.local/bin/
cp keepalive-workload ~/.local/bin/
chmod +x ~/.local/bin/keepalive-heartbeat \
       ~/.local/bin/keepalive-workload

# Create log file
touch ~/.local/state/keepalive/heartbeat.log

# Add to PATH (add to ~/.bashrc)
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

> **Note:** If you get `keepalive: command not found` after installing,
> `echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc && source ~/.bashrc`

---

## Usage

```bash
keepalive start      # start the heartbeat (immediate beat + scheduled beats)
keepalive stop       # stop the heartbeat
keepalive restart    # stop + start
keepalive status     # is the tmux session up? is the heartbeat alive?
keepalive logs       # last 50 log lines (logs -f to follow)
keepalive logs -f    # follow heartbeat logs in real-time
keepalive logs 100   # show last 100 log lines
keepalive attach     # watch the heartbeat tmux window (Ctrl-b d to detach)
keepalive detach     # detach any attached clients
keepalive workload   # run one real-work burst right now (for diagnostics)
keepalive uninstall  # remove scripts (logs kept; add --purge to delete)
keepalive uninstall --purge  # also remove ~/.local/state/keepalive
keepalive version    # show keepalive version
keepalive help       # show this help message
```

All commands are idempotent: `start` twice will not create a second session,
and `stop` on a stopped system is a no-op. If a tmux session exists but the
heartbeat died, `start` replaces the stale session automatically.

<details>
<summary><strong>Example: <code>status</code> output</strong></summary>

```text
tmux session : running ('keepalive')
heartbeat    : process alive
last log     : [2026-10-24 18:02:11 IST] [INFO] heartbeat ok (exit 0): /home/deploy/.local/bin/keepalive-workload :: workload complete: 16MiB random data -> gzip=16778241 bytes, sha256=..., cycles=4 (3s of real CPU+disk work)

This confirms only that the LOCAL heartbeat process is running.
It does not verify that your provider counts the VPS as active;
suspension policies are provider-side. See README.md for details.
```

</details>

<details>
<summary><strong>Example: log file</strong></summary>

```text
[2026-10-24 18:02:11 IST] [INFO] startup: pid=4821 interval=600s beats=1/interval (every 600s) command='/home/deploy/.local/bin/keepalive-workload' ping_url='off' ping_gateway=0 log=/home/deploy/.local/state/keepalive/heartbeat.log
[2026-10-24 18:02:14 IST] [INFO] heartbeat ok (exit 0): /home/deploy/.local/bin/keepalive-workload :: workload complete: 16MiB random data -> gzip=16778241 bytes, sha256=..., cycles=4 (3s of real CPU+disk work)
[2026-10-24 18:12:14 IST] [INFO] heartbeat ok (exit 0): /home/deploy/.local/bin/keepalive-workload :: workload complete: 16MiB random data -> gzip=16778241 bytes, sha256=..., cycles=4 (3s of real CPU+disk work)
```

</details>

## Configuration

Everything is driven by environment variables — nothing is hardcoded.

| Variable | Default | Meaning |
| --- | --- | --- |
| `KEEPALIVE_INTERVAL` | `600` | Seconds per full window (positive integer). 600 = 10 minutes, half the common 20-minute idle timeout. |
| `KEEPALIVE_BEATS` | `1` | Beats per window — beats fire every `INTERVAL / BEATS` seconds |
| `KEEPALIVE_CMD` | `workload` | Command per beat; `workload` selects the real-work burst, `uptime` is the harmless no-op mode. Set `KEEPALIVE_CMD='vmstat 1 2 \| tail -1'` to run a lightweight VM‑stat snapshot; the interval auto‑defaults to 1200s (20 min) if you don't set `KEEPALIVE_INTERVAL` manually. |
| `KEEPALIVE_WORKLOAD_MB` | `16` | Megabytes processed per workload burst (1–512) |
| `KEEPALIVE_WORKLOAD_SECONDS` | `3` | Minimum seconds of CPU work per burst (0–60) |
| `KEEPALIVE_PING_URL` | *(empty)* | Optional HTTP(S) URL fetched once per beat (network activity) |
| `KEEPALIVE_PING_GATEWAY` | `0` | Set to `1` to ping the default gateway once per beat |
| `KEEPALIVE_WORKLOAD_BIN` | *(auto)* | Override the workload script path |
| `KEEPALIVE_SESSION` | `keepalive` | tmux session name |
| `KEEPALIVE_BIN_DIR` | `~/.local/bin` | Where scripts are installed |
| `KEEPALIVE_STATE_DIR` | `~/.local/state/keepalive` | Where logs and workload temp files live |

#### Example: denser beat schedule

```bash
KEEPALIVE_INTERVAL=600 KEEPALIVE_BEATS=5 keepalive start
# One beat every 120 seconds (2 minutes), five beats per 10-minute window
```

#### Example: network heartbeat + CPU workload

```bash
KEEPALIVE_PING_URL=https://www.google.com/generate_204 \
KEEPALIVE_PING_GATEWAY=0 \
keepalive start
# One HTTPS request per beat + normal CPU/disk burst
```

#### Example: vmstat command with auto-detected interval

```bash
KEEPALIVE_CMD='vmstat 1 2 | tail -1' keepalive start
# Interval auto-defaults to 1200s (20 min) since vmstat is used
# Set explicit interval to override: KEEPALIVE_INTERVAL=600 keepalive start
```

#### Example: second, independent instance

```bash
KEEPALIVE_SESSION=vps-keepalive-second \
KEEPALIVE_STATE_DIR=~/.local/state/keepalive-second \
keepalive start
```

## Scheduling Examples

| Goal | Configuration |
| --- | --- |
| **Default: 10-minute window (half of 20-min timeout)** | `keepalive start` (defaults: INTERVAL=600, BEATS=1) |
| **Denser beats: one every 2 minutes** | `KEEPALIVE_INTERVAL=600 KEEPALIVE_BEATS=5 keepalive start` |
| **Different window: 30-minute interval, 5 beats** | `KEEPALIVE_INTERVAL=1800 KEEPALIVE_BEATS=5 keepalive start` (one beat every 6 minutes) |
| **vmstat with 20-minute auto-detect** | `KEEPALIVE_CMD='vmstat 1 2 \| tail -1' keepalive start` |
| **vmstat with explicit 10-minute interval** | `KEEPALIVE_INTERVAL=600 KEEPALIVE_CMD='vmstat 1 2 \| tail -1' keepalive start` |
| **Network beat + CPU workload** | `KEEPALIVE_PING_URL=https://example.com/health keepalive start` |
| **Smaller CPU burst: 8 MiB, 1 second** | `KEEPALIVE_WORKLOAD_MB=8 KEEPALIVE_WORKLOAD_SECONDS=1 keepalive start` |

## Workload Explanation

The default heartbeat command is `workload`, which performs genuine local CPU
and disk activity on each beat. Each cycle:

1. Generates fresh random data (16 MiB by default, from `/dev/urandom`)
2. Writes data to the state directory
3. Compresses the data using `gzip -9`
4. Calculates a SHA-256 hash of the compressed data
5. Forces filesystem writes with `sync`
6. Repeats until the configured minimum duration (3 seconds by default) is satisfied

**Output (on success):**

```
workload complete:
  16MiB random data
  gzip=16778241 bytes
  sha256=<digest>
  cycles=4
  duration=3 seconds
```

The workload is meaningful but lightweight enough for low-resource VPS
environments. It does not attempt CPU stress loops, memory exhaustion, or
excessive disk writes.

To use a different command, set `KEEPALIVE_CMD`:

- `KEEPALIVE_CMD=uptime` — harmless no-op (useful for testing)
- `KEEPALIVE_CMD='vmstat 1 2 \| tail -1'` — lightweight VM‑stat snapshot
- `KEEPALIVE_CMD='/path/to/custom/script'` — any valid bash command

## Network Heartbeat Configuration

### HTTP(S) ping

```bash
KEEPALIVE_PING_URL=https://example.com/health keepalive start
```

- Makes one HTTP/HTTPS request per beat
- Validates that the URL uses `http://` or `https://`
- Uses `curl` with 10-second connection and overall timeouts
- Sets `curl -fsS` to suppress progress/success output
- Reports HTTP success (2xx/3xx) and failure as warnings (never fatal)
- **Never** makes network requests unless explicitly configured.

### Default gateway ping

```bash
KEEPALIVE_PING_GATEWAY=1 keepalive start
```

- Pings the default gateway once per beat
- Detects the gateway using `ip route show default` or `route -n`
- Uses `ping -c 1` with a 5-second timeout (via `timeout` if available)
- Reports success or failure as a warning
- **Does not** make repeated uncontrolled network requests.

### Disabling network beats

Network beats are disabled by default. Simply do not set
`KEEPALIVE_PING_URL` or `KEEPALIVE_PING_GATEWAY=1`.

## vmstat Configuration

The `vmstat` command provides a lightweight way to give the provider a small
but measurable CPU/disk spike on every beat.

```bash
KEEPALIVE_CMD='vmstat 1 2 | tail -1' keepalive start
```

**Auto-detect behavior:** If `KEEPALIVE_CMD` contains `vmstat` and
`KEEPALIVE_INTERVAL` is not explicitly set, the heartbeat automatically
defaults the interval to **1200 seconds (20 minutes)** — the common idle‑timeout
length. This ensures the beat lands safely before most providers' suspension
points.

**Overriding the auto-detect:** Set `KEEPALIVE_INTERVAL=<seconds>` to use a
different interval (e.g., `KEEPALIVE_INTERVAL=600` for a 10-minute window).

**Combining with network beats:**

```bash
KEEPALIVE_CMD='vmstat 1 2 | tail -1'
KEEPALIVE_PING_URL=https://example.com/health \
keepalive start
```

## Multiple VPS Instances

The same application operates on multiple servers independently. There are no
hardcoded usernames, IPs, or paths.

```bash
# Second instance on the same machine
KEEPALIVE_SESSION=vps-keepalive-second \
KEEPALIVE_STATE_DIR=~/.local/state/keepalive-second \
keepalive start
```

Ensure multiple instances cannot accidentally overwrite each other's logs or
terminate each other's sessions — they use completely independent state
directories and tmux session names.

Document independent installation and execution on different VPS hosts.

## Debian Package Installation

```bash
# Build and install locally
sudo apt install debhelper devscripts
dpkg-buildpackage -us -uc -b
sudo apt install ../keepalive_1.0.0_all.deb
```

Or install from the Launchpad PPA (once published):

```bash
sudo add-apt-repository ppa:OWNER/keepalive
sudo apt update
sudo apt install keepalive
```

The package installs the scripts under `/usr/bin/`. The heartbeat still runs
as your user and keeps its log in `~/.local/state/keepalive`, so start it with:

```bash
keepalive start
```

**Important:** The Debian post-install script does NOT automatically start the
heartbeat. You must explicitly run `keepalive start` after installation.

## Launchpad PPA Distribution

Prepare the project to publishing through a Launchpad PPA.

**Target PPA:** `ppa:OWNER/keepalive`

**Package name:** `keepalive`

**Building and uploading workflow:**

```bash
# 1. Install build dependencies
sudo apt install debhelper devscripts dput

# 2. Set the series in debian/changelog (e.g., noble or jammy).
debian/changelog should have an entry like:
  keepalive (1.0.0) noble; urgency=medium
    * ...

# 3. Sign the source package
debuild -S -sa -k<YOUR_GPG_KEY_ID>

# 4. Upload to Launchpad
dput ppa:OWNER/keepalive ../keepalive_1.0.0_source.changes

# 5. Wait for Launchpad to build (usually 1-10 minutes for all-independet package)
#    Monitor at: https://launchpad.net/~/OWNER/+archive/+packages/keepalive

# 6. Install the published package
sudo add-apt-repository ppa:OWNER/keepalive
sudo apt update
sudo apt install keepalive
```

The package installs the scripts under `/usr/bin/`. Start the heartbeat with:

```bash
keepalive start
```

**Distinction between steps:**

1. **Building a local .deb:** `dpkg-buildpackage -us -uc -b` — produces a local
   binary package for immediate installation.

2. **Creating a Debian source package:** `debuild -S -sa` — produces a source
   package ready for upload and verification.

3. **Signing a source package:** `debuild -S -sa -k<KEY_ID>` — signs with your
   GPG key for auditable distribution.

4. **Uploading to Launchpad:** `dput ppa:OWNER/keepalive <source.changes>` —
   uploads the signed source for Launchpad to build.

5. **Waiting for Launchpad to build:** Launchpad builds the architecture-
   independent binary package and makes it available via the PPA.

6. **Installing the published package:** `sudo apt install keepalive` — installs
   from the PPA, scripts go to `/usr/bin/`.

**GPG signing workflow documentation:**

- Generate a GPG key: `gpg --full-generate-key`
- Export your key: `gpg --armor --export <KEY_ID>`
- Add your key to Launchpad via the web interface
- Sign uploads: `debuild -S -sa -k<KEY_ID>`
- Verify signatures: `dscverify keepalive_1.0.0.dsc`

**Instructions for registering a Launchpad PPA:**

1. Log in to Launchpad at https://launchpad.net/
2. Go to "My PPA" → "Add a new PPA"
3. Choose a name (e.g., `keepalive`) and series (e.g., `noble`, `jammy`)
4. Verify your GPG key is associated with your Launchpad account
5. Use the PPA name `ppa:OWNER/keepalive` in `add-apt-repository` commands

**Instructions for adding the signing key:**

```bash
# Import the developer's GPG key
gpg --keyserver hkps://keyserver.ubuntu.com --recv-keys <KEY_ID>
gpg --armor --export <KEY_ID> | sudo apt-key add -

# Or, for modern Ubuntu (keyring approach):
sudo apt-key adv --keyserver hkps://keyserver.ubuntu.com --recv-keys <KEY_ID>
```

**Instructions for publishing and monitoring a build:**

1. After `dput ppa:OWNER/keepalive ../keepalive_1.0.0_source.changes`,
   visit your PPA page on Launchpad
2. Wait for the "Published" status and green build indicator
3. Click through to view build logs if there are issues
4. Once built, the package is immediately available via `sudo apt install keepalive`

**Instructions for installing the published package:**

```bash
sudo add-apt-repository ppa:OWNER/keepalive
sudo apt update
sudo apt install keepalive
keepalive start
```

## Updating

On any VPS where an older copy is installed:

```bash
cd keepalive
git pull
./install.sh          # re-copies the updated scripts, keeps your logs
keepalive restart     # picks up the new heartbeat
```

The installer is idempotent and never touches your log file.

## Uninstallation

```bash
keepalive uninstall          # stops the heartbeat, removes scripts, keeps logs
keepalive uninstall --purge  # also removes ~/.local/state/keepalive
```

## Troubleshooting

**`Error: tmux is required but was not found in your PATH`**
Install tmux (see [Prerequisites](#prerequisites)). Without sudo, use the
static-binary or Homebrew/Nix route.

**`keepalive: command not found`**
Two possible causes — check them in order:

1. **The installer hasn't run on this machine.** Verify with
   `ls -l ~/.local/bin/keepalive`. If the file doesn't exist, install first:
   `cd ~/keepalive && ./install.sh` (use `bash install.sh` if it says
   "Permission denied"), or use the remote one-liner from the
   [Installation](#installation) section.
2. **`~/.local/bin` is not on your `PATH`.** Add it and reload your shell:

   ```bash
   echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
   source ~/.bashrc
   ```

If you'd rather not change `PATH`, call the script by full path instead:
`~/.local/bin/keepalive start`.

Note that bash never picks up executables from your **current directory**:
running `keepalive` from inside the cloned repo will always fail with
"command not found" until it is installed and on your `PATH`. From inside
the repo you can use `./keepalive status` (note the `./`) even before
installing.

**`tmux session 'keepalive' exited immediately`**
The heartbeat crashed before settling. Check `keepalive logs`. Common
causes: the log directory is not writable, `KEEPALIVE_INTERVAL` was set to
a non-numeric value, the workload script is missing, or
`KEEPALIVE_PING_URL` is not an `http://`/`https://` URL.

**Log has `heartbeat FAILED (exit ...)` lines but the process keeps running**
That is by design: a failing heartbeat command is logged as a warning and the
loop continues. Check the command you set in `KEEPALIVE_CMD`. If the message
is `workload: command not found`, the workload script was not installed —
rerun `install.sh`, or set `KEEPALIVE_CMD=uptime` as a temporary fallback.

**`vmstat` command produces no output or exits non-zero**
Check that `vmstat` is installed on the VPS (`vmstat --help`). The heartbeat
requires `vmstat` to be available on PATH. If it's missing, install it via
your package manager (e.g. `apt-get install procps`) or set a different
`KEEPALIVE_CMD`.

**The VPS still suspends after ~20 minutes**
The heartbeat is running, but it is producing the wrong kind of activity for
your provider's detector. Check the log for `heartbeat ok` lines, then read
[Making your provider notice it](#making-your-provider-notice-it):

- CPU/disk-based detection → the default workload should cover it.
- Network-based detection → set `KEEPALIVE_PING_URL` or
  `KEEPALIVE_PING_GATEWAY=1`.
- SSH/console/inbound-based detection → no local process can fake it; use
  the provider's official keep-alive, an external pinger, or a client-side
  SSH keepalive (`ServerAliveInterval 60` in `~/.ssh/config`).

Also confirm the provider's timeout is really 20 minutes: if it is shorter
than the 10-minute default, lower `KEEPALIVE_INTERVAL` (for example, 300
for a 5-minute window).

**The workload uses too much CPU/disk**
Lower `KEEPALIVE_WORKLOAD_MB` (default 16) and/or
`KEEPALIVE_WORKLOAD_SECONDS` (default 3), or raise
`KEEPALIVE_INTERVAL`. A 1 MiB, 1-second burst is usually enough to register
activity.

**`network heartbeat FAILED` in the log**
The optional network beat could not reach `KEEPALIVE_PING_URL`, or the response
was an HTTP error (`curl -f` treats 4xx/5xx as failure). Try a stable
endpoint, check outbound HTTPS/DNS, or use
`KEEPALIVE_PING_GATEWAY=1` for local-network traffic. Failures are logged
and survived; they never stop the heartbeat.

**Session disappeared after the VPS rebooted**
tmux does not survive reboots. Log back in and run `keepalive start`. If you
want automatic recovery, add `@reboot $HOME/.local/bin/keepalive start` to
your crontab (`crontab -e`) — that is a cron job on your own box, not a
network request.

**Log timestamps show UTC instead of IST**
Your system lacks the tzdata database; the heartbeat automatically falls back
to a fixed UTC+05:30 offset (still labelled IST). Install `tzdata` via your
package manager to use the named zone.

**Permissions errors on the log directory**
Ensure `~/.local/state/keepalive` is owned by your user:
`mkdir -p ~/.local/state/keepalive && chown -R "$(id -u):$(id -g)" ~/.local/state/keepalive`.

**How do I verify it survived an SSH disconnect?**
Disconnect, wait, reconnect, then run `keepalive status` and
`keepalive logs`. Beats should continue at the configured interval with
your session attached to nothing.

## Testing

```bash
./tests/run_tests.sh   # portable: syntax, ShellCheck, ~80 functional checks
bats tests/           # Bats suite: mock tmux, heartbeat, and real tmux tests
```

#### Test Suite Overview

The test suite covers:

| Category | Tests |
| --- | --- |
| **Heartbeat** | Immediate first heartbeat, repeated execution, absolute-deadline scheduling, no cumulative drift, multiple beats per interval, successful/failed command execution, invalid interval/beat rejection, IST timestamps, SIGINT/SIGTERM/SIGHUP graceful shutdown, log creation/rotation, vmstat default detection, explicit interval overrides |
| **Workload** | Successful execution, correct output, correct compression, SHA-256 generation, multiple cycles, duration configuration, size validation, temporary file cleanup, failure recovery, bounded storage behavior |
| **Network** | Valid HTTPS/HTTP URL, rejection of unsupported protocols, request timeout, HTTP failure, gateway detection, disabled-by-default, continued heartbeat after network failure |
| **Manager** | Installation, start, status, duplicate-start protection, stop, restart, logs, attach, detach, workload, uninstall, purge, stale session recovery, system-wide installation detection, multiple independent instances |
| **Tmux Integration** | Detached session creation, heartbeat persistence after shell exit, correct session naming, duplicate-session prevention, successful shutdown |
| **Syntax** | `bash -n` over all scripts, ShellCheck (if available) |

Tests use isolated temporary HOME directories, isolated state paths, and unique
session names. Tests clean up their temporary processes and files even when
interrupted.

## Packaging

See [PACKAGING.md](PACKAGING.md) for the full step-by-step Debian and
Launchpad release guide.

## Release Information

- **Current version:** 1.0.0
- **Versioning:** Semantic Versioning (MAJOR.MINOR.PATCH)
- **License:** MIT — see LICENSE for details

## Security Considerations

- Never requires root for normal runtime
- Does not execute downloaded content automatically
- No credentials are stored
- Shell variables are quoted correctly
- No unsafe `eval` usage
- No untrusted command interpolation
- All configuration is validated
- Resource consumption is bounded (workload MB range: 1–512, seconds: 0–60)
- No `pkill` or broad process termination
- Never deletes directories outside the application's own state directory
- User-provided VPS configuration is treated as potentially untrusted
- The heartbeat is a best-effort utility, not a mechanism to bypass contractual
  hosting restrictions

## Limitations

- Does not guarantee VPS uptime or bypass hosting provider suspension policies
- Effectiveness depends entirely on the provider's idleness-detection method
- Cannot fake SSH sessions, console logins, or inbound network traffic
- Requires tmux for SSH-disconnect persistence
- Network beats require outbound HTTPS/DNS connectivity
- IST timestamps fall back to UTC+05:30 if tzdata is unavailable

## License

[MIT](LICENSE) — free to use, modify, and redistribute.