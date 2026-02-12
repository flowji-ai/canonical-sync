# Changelog

All notable changes to Canonical Sync will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [v0.1.0] - 2026-02-12

### Added

- Initial release with skills-only sync
- Core sync script (`canonical-sync.sh`) with rsync-based copying
- Deployment script (`deploy_new_repo.sh`) with auto-discovery of existing agents
- Team member init script (`init_from_repo.sh`) for post-clone setup
- Global command installation (`install_global_command.sh`) for Claude Code, OpenCode, and Codex
- Manifest tracking (`.canonical-sync-manifest.json`) to distinguish managed skills from manual skills
- `--prune` flag to remove stale skills from agent directories
- `--verbose` flag for detailed output
- Support for 6 agents: Claude Code, Codex CLI, OpenCode, Gemini CLI, GitHub Copilot, Qwen
- Configuration file (`.canonical/sync-config.json`) with per-agent enable/disable
- Automatic AGENTS.md managed block generation
- .gitignore managed block for future exclusions
- Complete documentation (README, INSTALL, AGENTS.md)

### Architecture

- Copy-based sync (not symlinks) for maximum agent compatibility
- Per-project deployment model (each repo is self-contained)
- Skills-only for v1 (commands deferred to future version)
- Idempotent operations throughout
- Non-destructive by default (`--prune` is opt-in)

[v0.1.0]: https://github.com/flowji-ai/canonical-sync/releases/tag/v0.1.0
