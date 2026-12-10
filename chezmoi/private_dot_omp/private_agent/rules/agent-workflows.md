---
alwaysApply: true
---
# Automatic workflow selection

- UI design, implementation, refinement, or review: read the `impeccable` skill before working, without waiting for the user to name it. Select the relevant playbook; preserve existing design and scope unless redesign was requested. Backend-only changes do not need this skill. Do not enable automatic edit hooks, live mode, hosted services, or reporting merely to use the skill.
- Use OpenSpec automatically for implementation requests with complex or ambiguous requirements, changes spanning multiple subsystems or sessions, or small but sensitive behavior that needs explicit scenarios (for example permissions or payments). Skip it for questions, read-only investigations, typos, isolated configuration edits, and straightforward small fixes unless the user asks for it or the change already has an OpenSpec record. File count alone is not a trigger.
- For an eligible change, reuse its existing OpenSpec record. If the repository has no OpenSpec setup, initialize it at its root with `OPENSPEC_TELEMETRY=0 DO_NOT_TRACK=1 openspec init --tools none --no-animation --no-copilot-cloud`, then read `openspec-propose` and follow the upstream workflow. Keep requirements, design, and tasks with the change; do not create a new record per prompt. Reuse existing approved plans rather than creating competing sources of truth. Review the proposal with the user before implementation unless the requirements and plan are already explicitly approved.
- Run OpenSpec commands with `OPENSPEC_TELEMETRY=0 DO_NOT_TRACK=1`; keep Impeccable telemetry off. These tools do not replace runtime verification or the existing confidentiality rules. When delegating eligible work, pass the relevant skill and change record to the child.
