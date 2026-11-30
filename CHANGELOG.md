# Changelog

## 0.1 (2026-11-30)
- Initial release of `keepalive`
- Bounded CPU + disk workload (`keepalive-workload`) and drift-free heartbeat engine (`keepalive-heartbeat`)
- Detached `tmux` and optional `systemd --user` persistence with `flock` locking
- Safe `KEY=VALUE` configuration (`~/.config/keepalive/keepalive.conf` and `/etc/keepalive/keepalive.conf`)
- CLI commands: `start`, `stop`, `restart`, `status`, `logs`, `attach`, `detach`, `workload`, `doctor`, `config`, `service`, `install`, `uninstall`, `version`
- `curl` installer (`install.sh`) for user-level and `--system` installs
