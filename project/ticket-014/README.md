# Ticket 014: split r62-readback criterion evidence into single-task envelopes for pa-doc-01 and pa-doc-02

- **ID**: ticket-014
- **Owner**: agent:antigravity
- **Status**: IN_PROGRESS
- **Workflow state**: PUBLICATION
- **Created**: 2026-12-29
- **Authorization**: SESSION_EXECUTION_AUTHORIZATION

## Goal and scope

Split `docs/evidence/r62-readback.json` into single-task `wellmanifest.urg/criterion-evidence-record/v1alpha1` envelopes so each file binds exactly one `task_ref` to its own independently reviewed merged PR and fixture blob SHA-256 digests:

- `docs/evidence/r62-readback.json`: `personauth/docs/pa-doc-01` (PR #20, `merge_commit: 623093dcded7e593abdd5b0d4181146d46835728`, 5 fixture files)
- `docs/evidence/r62-readback-padoc02.json`: `personauth/docs/pa-doc-02` (PR #18, `merge_commit: 58b6705a6b340ee1bb8fe74fb3c53e8461c94872`, 4 fixture files)

Preserves `authority: false`, `acceptance_granted: false`, and `production_gate: "HOLD"`.

## Acceptance criteria

- [x] AC-01: `docs/evidence/r62-readback.json` contains only `personauth/docs/pa-doc-01` and `docs/evidence/r62-readback-padoc02.json` contains only `personauth/docs/pa-doc-02`, with exact at-merge fixture blob SHA-256 pins verified against Git and passing URG/VA criterion audits plus `./project/governance-check.sh`.

## Tracking boundary

This directory contains the minimal reviewed intent. Optional participant prose
and raw command logs are not required delivery output.
