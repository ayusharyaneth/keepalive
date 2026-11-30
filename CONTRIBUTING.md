# Contributing to keepalive

Contributions are welcome! Please follow these guidelines before opening a pull request:

1. **Code Style:** Write portable Bash (4.0+), quote all variable expansions, and avoid `eval` or unnecessary external dependencies.
2. **Naming:** Keep all operational names, environment variables (`KEEPALIVE_*`), and documentation consistent with `keepalive`.
3. **Testing & Linting:** Run the full test suite and ShellCheck locally before submitting:
   ```bash
   ./tests/run_tests.sh
   ```
   All syntax checks, ShellCheck checks, and functional tests must pass.
4. **Documentation:** Update `README.md`, `CHANGELOG.md`, and `debian/manpages/keepalive.1` when adding or changing CLI commands or `KEEPALIVE_*` options.
