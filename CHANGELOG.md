# Changelog

All notable changes to the keepalive project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## Unreleased

### Added
- Initial release with core heartbeat engine
- Real CPU + disk workload generation
- IST timestamp formatting with timezone fallback
- Absolute-deadline scheduling
- Multiple beats per interval configuration
- Optional HTTP(S) network heartbeat
- Optional default gateway ping
- tmux-based persistent execution
- Full management CLI (start, stop, restart, status, logs, attach, detach, workload, install, uninstall, version, help)
- Root-free installation under ~/.local/bin/
- Configurable environment variables (KEEPALIVE_ prefix)
- Log rotation at ~1 MiB with one backup
- vmstat auto-detect for 20-minute interval default
- Debian packaging (architecture-independent .deb)
- Launchpad PPA distribution workflow
- Comprehensive test suite (~80 checks)
- GitHub Actions CI workflow

### Changed
- None

### Deprecated
- None

### Removed
- None

## 1.0.0 - 2026-11-29

### Added
- Initial public release of keepalive
- All core features as described in the project specification