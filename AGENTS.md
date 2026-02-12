# AI Agent Skills

This is the canonical-sync source repository. It does not use canonical-sync itself (that would be circular), but it serves as the source for deploying canonical-sync to other projects.

## About This Repository

This repository contains:
- The canonical-sync tool (under `.flowji/tools/canonical-sync/`)
- Documentation and templates
- This is the source you deploy FROM, not deploy TO

## Deploying canonical-sync to Other Projects

See [INSTALL.md](INSTALL.md) for complete instructions.

Quick start:
```bash
bash .flowji/tools/canonical-sync/deploy_new_repo.sh /path/to/target/repo
```

Or install the global command:
```bash
bash .flowji/tools/canonical-sync/install_global_command.sh
```

Then use `/canonical-sync` from within any project in your AI agent.

## Development

When modifying canonical-sync tool files:

1. Make changes in `.flowji/tools/canonical-sync/`
2. Test by deploying to a test project
3. Update VERSION and CHANGELOG.md
4. Commit and push
5. Existing deployments can be updated by running `deploy_new_repo.sh` again (it will preserve existing configs and skills)
