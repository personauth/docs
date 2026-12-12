# Session service: share the session, not the credentials

personauth and the twin stack can hand a consumer a **ready browser session**
instead of a cookie jar. The consumer gets three references — a session, a grant
and an artifact — and never a secret value.

## The three references

| Reference | Meaning | Produced by |
| --- | --- | --- |
| `session://browser/<id>` | a running twin: Docker + noVNC + Chrome, already signed in | `proc://taskand.dev/browser/session/v1` |
| `grant://browser/<id>` | single-use, TTL-bounded access to that session, bound to a scope | `proc://taskand.dev/browser/grant/v1` |
| `artifact:agy-token@sha256:…` | the agent token, held in the CAS — the value never travels | `proc://taskand.dev/connector/agy/token/v1` |

Every reference is content addressable and auditable; none of them is a secret.

## Scope: `[domain]/[organization]/[project]`

Access is qualified by a scope, not by a rewritten URI:

```
scope://lockerless/heyasa/tellmesh
scope://personauth/heyasa/prod
scope://personauth/heyasa/prod/team-a
scope://personauth/heyasa/prod/team-a/tom
```

The same scope appears on the selection, the session grant, the vault entry and
the receipt, so custody (lockerless), identity (personauth) and delivery
(tellmesh) can prove they are talking about **the same project**.

## Scope on the lease (shipped)

`scope://` is not decoration: the vault validates it and records it on the request
that mints the lease.

```js
const lease = await vault.lease({
  entryId,
  origin: "chatgpt.com",
  field: "password",
  actor: "clonerd/clonerd-proto",
  purpose: "session handoff",
  scope: "scope://lockerless/heyasa/tellmesh",
});
```

The scope is optional, but if you send one it must match
`^scope://<domain>/<organization>/<project>[/<workspace>[/<user>]]$` — otherwise the client refuses with
`vault_lease_scope_invalid` before any request leaves the process. With the scope
on the lease, the vault and the receipt can name **which project** the custody
belonged to, not just which origin was touched, and a lease minted for one project
cannot be quietly reused while presenting another.

Implemented in `lockerless/credential-vault` (`VaultLeaseClient.lease`), covered by
the package suite (`node --test`, 25 tests) that runs on every change.

## `service://` — the same grammar for a running service

Status: **partly shipped.** The vocabulary and the plumbing exist; what does not
exist yet is an endpoint that answers a reference.

| Where | What exists |
| --- | --- |
| `twinerd/prepanel` | `service://` is parsed and validated against the same segment constraint as a lease scope; a declared-service catalog resolves it, over the DSL (`service.list`, `service.inspect`) and over MCP (`list_services`, `inspect_service`) |
| `wellmanifest/taskand` | a browser grant may carry an optional `service` reference at mint, echoed by mint, redeem and status |
| — | **no endpoint answers it**: nothing yet turns a reference into a connection, a port or a grant redemption |

| Reference | Answers the question |
| --- | --- |
| `scope://personauth/heyasa/prod` | **where** authority applies — project tier (3 segments) |
| `scope://personauth/heyasa/prod/team-a` | one workspace inside that project (4 segments) |
| `scope://personauth/heyasa/prod/team-a/tom` | one user inside that workspace (5 segments) |
| `service://personauth/heyasa/prod/docs` | **which running unit** — a scope URI plus exactly one `<service>` segment (4-6 segments) |
| `session://browser/s-4f2a` | which published twin session, by id |

A grant can therefore already say “this consumer may reach this unit for ten
minutes” instead of “here is a port number”:

```json
{"action": "mint", "sessionId": "session://browser/s-test",
 "scope": "scope://lockerless/heyasa/tellmesh",
 "service": "service://personauth/heyasa/prod/docs", "ttl": 900}
```

Three properties hold at this stage: the reference is an address, the scope is the
boundary, and the value behind the reference never travels — a grant echoes the
reference and never the token material.

### Resolving one

The panel ships a catalog (`config/service-catalog.json`), so the reference can be
turned into the endpoint a consumer actually needs:

```console
$ prepanel 'service.inspect ref=service://personauth/heyasa/prod/docs'
✓ znaleziono service://personauth/heyasa/prod/docs
{
  "reference": "service://personauth/heyasa/prod/docs",
  "kind": "http",
  "endpoint": "https://docs.personauth.com/",
  "attributes": { "owner": "personauth", "tier": "public" }
}
```

`service.list` answers the whole catalog, optionally narrowed with
`scope=scope://<domain>/<organization>/<project>`. The same two reads are exposed
over MCP as `list_services` and `inspect_service`, so an agent does not have to
shell out to the panel.

Two failure codes are worth knowing before wiring this up:

| Code | Means |
| --- | --- |
| `catalog_unavailable` | there is no catalog to read — a deployment problem |
| `service_not_found` | the catalog exists, the reference is not declared — a declaration problem |

A resolver that collapses them into one error will hide a broken deployment behind
what looks like a missing entry.

Until an endpoint implements answering, treat `service://` as naming plus
resolution, not as a callable connection. The segment rule is the same one the
vault enforces on a lease scope, so a reference accepted at mint time cannot be
unparsable inside the panel.

## Flow

```
inventory (metadata only)          scan: llm-account-inventory, twinerd-browser-vault
      │
      ▼
selection (twinerd.twin-selection/v1 + scope)
      │
      ▼
lease per origin (ZeroTrustSessionVault, agent_id = clonerd/<instance>)
      │
      ├── inject   CDP Network.setCookie / Target.createTarget      (values in memory only)
      └── publish  session:// + grant:// + artifact:                (references only)
      │
      ▼
close → Storage.clearDataForOrigin (page session) + revoke lease + rm workspace
```

Two transports serve the same model:

- **injection (S2)** — a fresh twin receives the selected cookies over CDP, then
  `close` wipes them. Implemented in `twinerd-architectures/session_vault`.
- **handoff (S1)** — an already signed-in twin is published as a session service
  with a grant; the consumer drives it over noVNC or CDP. Implemented in
  `wellmanifest/taskand` (`browser/session` + `browser/grant`).

## What a consumer does

```bash
# 1. pick what to share (no values leave the vault)
twin-session select --inventory inventory.json --twin clonerd-proto \
  --scope scope://lockerless/heyasa/tellmesh --hosts chatgpt.com --out selection.json

# 2. open the session (lease per origin, CDP injection)
twin-session open --selection selection.json --instance clonerd-proto --cdp-port 9284

# 3. mint the agent token for that session (returns a CAS reference)
echo '{"action":"mint","sessionId":"session://browser/s-4f2a",
       "scope":"scope://lockerless/heyasa/tellmesh"}' |
  node proc/connector/agy/token/taskand.dev/v1/bin.mjs

# 4. wipe
twin-session close --receipt receipt.json --instance clonerd-proto --cdp-port 9284
```

## Security invariants (enforced, not documented only)

| Invariant | How |
| --- | --- |
| a consumer never receives a cookie, token or password | `credential: neverInJson` — any secret key in the contract exits `2` |
| a token is an address, not a value | the connector rejects an adapter that returns a raw token instead of `artifact:<name>@sha256:<digest>` |
| a second twin cannot reuse the first lease | the lease is bound to `agent_id = clonerd/<instance>` (`instance_mismatch`) |
| nothing survives the session | `close` clears the origin **inside a page session** and removes the workspace recorded in the receipt |
| CDP is local only | the transport refuses any endpoint that is not loopback (`cdp_loopback_required`) |

## Proof

The live canary starts a real headless Chrome, injects one cookie through the CDP
transport, reads it back from the browser, closes the session and asserts the
cookie is gone and the workspace removed. It runs as
`tests/test_canary_live_chrome.py` (skipped when no browser exists) and is part of
the suite that gates every change to the stack.

## Why not browser extensions

An extension that types passwords or copies cookies into a page is a permanent
attack surface with no audit trail. CDP + a broker keeps the value inside the
custody boundary, and the grant/artifact chain gives an auditable record of who
used which session, for which project, and how long.
