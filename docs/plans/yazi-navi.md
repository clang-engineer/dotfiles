# Yazi and navi improvement plan

Status: planned; implementation deferred.

## Yazi
- Review existing configuration and plugins against Radar rankings, maintenance and version compatibility.
- Evaluate official plugins first: Git status, diff, permissions, archive browsing and navigation. Avoid duplicating built-in features.
- Preserve Vim-style keymaps and check conflicts.
- Evaluate native themes with Tinty fallback.
- Evaluate XXH deployment of matching yazi/ya Linux binaries and shared configuration, with lightweight remote previews and existing dependencies.

## navi
- Add to existing package manifests where supported.
- Use official Fish widget; check keybinding conflicts and prefer inserting commands for review before execution.
- Reuse fzf and its theme. Review community cheatsheets and tldr integration; keep personal cheatsheets minimal and managed by chezmoi.
- Evaluate XXH deployment through existing prerun-tools, including offline cheatsheets and compatible Linux binaries.
- Note upstream maintenance mode: https://github.com/denisidoro/navi

## Principles and validation
- Reuse existing chezmoi and XXH structures; avoid unnecessary scripts and duplicate configuration.
- Review third-party command templates before use; never include credentials.
- Before implementation, verify package availability, plugin compatibility, keybindings, remote transfer size and smoke tests.
- No configuration or package changes are authorized by this planning document alone.
