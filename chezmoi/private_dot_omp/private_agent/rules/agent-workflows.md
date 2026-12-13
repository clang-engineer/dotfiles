---
alwaysApply: true
---
# Automatic workflow selection

- UI design, implementation, refinement, or review: read the `impeccable` skill before working, without waiting for the user to name it. Select the relevant playbook; preserve existing design and scope unless redesign was requested. Backend-only changes do not need this skill. Do not enable automatic edit hooks, live mode, hosted services, or reporting merely to use the skill.
- When the user invokes `grill-me`, read `grilling` and interview the user about unresolved decisions before implementation; the upstream `grill-me` entrypoint names a Skill tool that OMP does not expose. Do not infer user decisions from repository facts. Once the user confirms shared understanding, use OpenSpec for eligible changes to record the agreed requirements; do not create a spec just to interview.
- When the user invokes `retro`, read `retro` and `writing-for-agents`, then review the specified session (or current session) for concrete improvements to the agent's environment. The upstream skill calls a Skill tool that OMP does not expose. Present findings for user review; do not automatically change configuration or run retro after every task.
- Use OpenSpec automatically for implementation requests with complex or ambiguous requirements, changes spanning multiple subsystems or sessions, or small but sensitive behavior that needs explicit scenarios (for example permissions or payments). Skip it for questions, read-only investigations, typos, isolated configuration edits, and straightforward small fixes unless the user asks for it or the change already has an OpenSpec record. File count alone is not a trigger.
- For an eligible change, reuse its existing OpenSpec record. If the repository has no OpenSpec setup, initialize it at its root with `OPENSPEC_TELEMETRY=0 DO_NOT_TRACK=1 openspec init --tools none --no-animation --no-copilot-cloud`, then read `openspec-propose` and follow the upstream workflow. Keep requirements, design, and tasks with the change; do not create a new record per prompt. Reuse existing approved plans rather than creating competing sources of truth. Review the proposal with the user before implementation unless the requirements and plan are already explicitly approved.
- Run OpenSpec commands with `OPENSPEC_TELEMETRY=0 DO_NOT_TRACK=1`; keep Impeccable telemetry off. These tools do not replace runtime verification or the existing confidentiality rules. When delegating eligible work, pass the relevant skill and change record to the child.

# Agent execution and verification tools

- Use `ast-grep` (`sg`) for syntax-aware code search and narrowly scoped structural rewrites when useful; prefer ripgrep for plain text. Review diffs and run relevant tests after rewrites.
- Use `hurl` for reproducible HTTP API assertions when appropriate; prefer existing project tests and avoid sending credentials or private data to external endpoints.
- Use `agent-browser` for local web UI verification when appropriate. Use only an isolated, disposable browser session with standalone headless Chromium; never attach to the user's browser or reuse its profile. Close the owned session after testing. If isolation cannot be ensured, skip browser automation and report the limitation.

- For GitHub Actions workflow changes, run `actionlint` first. Use `act -l` to inspect jobs and `act -j <job>` for local verification only when Docker is available and the job is safe to run locally. Inspect workflows for deployment, publishing, destructive steps and secret access before execution; do not execute such steps without explicit approval. Local success does not replace GitHub Actions verification.
