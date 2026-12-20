# Ticket 006: Sync docs with live OIDC claims, OpenAPI endpoints, and Python client

- **ID**: ticket-006
- **Owner**: agent:antigravity
- **Status**: IN_PROGRESS
- **Workflow state**: EDIT
- **Created**: 2026-12-20

## Goal and scope

Sync `docs/index.md`, `docs/oidc.md`, and `docs/clients/python.md` with the live `https://personauth.com/.well-known/openid-configuration` claims, `https://api.personauth.com/openapi.json` and portal/UriBus endpoints, and the shipped `personauth/python` (`0.1.0`) package.

## Acceptance criteria

- [x] AC-01: `mkdocs build --strict` exits 0, `wellmanifest/docs` standard check reports `ok: true`, and `./project/governance-check.sh --no-cache` passes with 0 errors and 0 warnings.

## Tracking boundary

This directory contains the minimal reviewed intent. Optional participant prose
and raw command logs are not required delivery output.

<!-- ticket-radar:start -->
## Ticket Radar

Initial planned-scope estimate; advisory only, not execution or merge approval.

| Measure | Initial assessment |
| --- | --- |
| Impact score | 56/100 |
| Complexity | M |
| Estimated effort | 50 min |
| Planning budget | 30 min |
| Split recommended | yes |

Diagnostics: RADAR-ACCEPTANCE-MISSING, RADAR-BUDGET-EXCEEDED.
<!-- ticket-radar:end -->
