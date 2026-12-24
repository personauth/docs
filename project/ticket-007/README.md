# Ticket 007: Correct token handling and audience rules in the public docs

- **ID**: ticket-007
- **Owner**: unresolved:human
- **Status**: IN_PROGRESS
- **Workflow state**: EDIT
- **Created**: 2026-12-24

## Goal and scope

Scope task `personauth/docs/pa-doc-01`: remove security inconsistencies from the published documentation.
Facts come from `personauth/php` at `104350a` and the public discovery document.

## Acceptance criteria

- [x] AC-01: No example prints `device_code` or a token; the strict build passes.
- [x] AC-02: The device login example works against a local stub, for approval and refusal.
- [x] AC-03: The docs say that there is no ID token and that the application must check `aud`.

## Tracking boundary

This directory contains the minimal reviewed intent. Optional participant prose
and raw command logs are not required delivery output.

<!-- ticket-radar:start -->
## Ticket Radar

Initial planned-scope estimate; advisory only, not execution or merge approval.

| Measure | Initial assessment |
| --- | --- |
| Impact score | 52/100 |
| Complexity | M |
| Estimated effort | 51 min |
| Planning budget | 30 min |
| Split recommended | yes |

Diagnostics: RADAR-ACCEPTANCE-MISSING, RADAR-BUDGET-EXCEEDED.
<!-- ticket-radar:end -->
