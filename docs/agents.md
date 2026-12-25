# Access for agents

An agent signs in as a person, with its own client. personauth says **who** approved the
agent. The application decides **what** the agent may do. A personauth token alone gives no
access to a project, a ticket or a file.

## Who decides what

| Question | Answer comes from |
| --- | --- |
| Which person approved the agent? | `sub` from `/oauth/userinfo` |
| Which agent is it? | `aud`, the client ID of the agent |
| Which project may it use? | the application, for example a [`scope://` address](https://github.com/wellmanifest/scope) in its grants |
| Which operations may it use there? | the application |
| Until when? | `exp` of the token, or an earlier end set by the application |

```mermaid
sequenceDiagram
    participant A as Agent
    participant PA as personauth.com
    participant H as Person
    participant App as Application
    A->>PA: device login with its own client_id
    H->>PA: approves the code once
    PA-->>A: access token
    A->>App: request with the token
    App->>PA: GET /oauth/userinfo
    PA-->>App: sub, aud, exp
    App->>App: is this sub and aud granted this project and operation?
    App-->>A: result, or 403
```

The application refuses the request when the token is missing, revoked or expired (`401`), was
issued to a client it does not accept (`401`), or when no grant covers the project and the
operation (`403`).

## Status of each capability

Checked on **2026-12-25** against the live
[discovery document](https://personauth.com/.well-known/openid-configuration) and the current source.

- **Live**: personauth.com advertises it.
- **Source only**: merged, but not confirmed on personauth.com. Do not rely on it yet.
- **Not available**: personauth.com does not advertise it.

| Capability | Status | Notes |
| --- | --- | --- |
| [Device login](device-grant.md) (RFC 8628) | Live | one approval per login; the token lives up to 30 days |
| [Revocation](security.md#revocation) | Live | `/oauth/revoke` ends a token at once |
| List of connected agents in the account, with a button to cut one off | Source only | until then, only the holder of the token can end its access |
| No e-mail address for a token without the `email` scope | Source only | until then, treat the address as visible to every agent |
| Approval on a second device ([CIBA](https://openid.net/specs/openid-client-initiated-backchannel-authentication-core-1_0.html)) | Not available | planned after the device login pilot |
| Token for one resource ([RFC 8707](https://www.rfc-editor.org/rfc/rfc8707)) | Not available | the application must check `aud` itself |
| Delegation by token exchange ([RFC 8693](https://www.rfc-editor.org/rfc/rfc8693)) | Not available | |
| Self-registration of clients ([RFC 7591](https://www.rfc-editor.org/rfc/rfc7591)) | Not available | the operator registers each agent |

personauth is therefore not a ready authorization server for remote
[MCP](https://modelcontextprotocol.io/specification/) clients that expect a token for one
resource or register themselves.

## Example: Taskinity

[Taskinity](https://github.com/taskinity/python/blob/main/docs/INTEGRATION-GUIDE.md) keeps
tickets. Its local server, `taskinity rest --require-auth`, accepts a personauth token only when
the operator's grants file lists the client, the person, the project and the operation. The file
is read for every request, so removing a grant works at once.

| Step | Status |
| --- | --- |
| Device login, one read-only project, refusal and revocation | tested on one computer with a local copy of the portal: 20 of 20 checks |
| The client `taskinity-agent` on personauth.com | not registered; the server answers `invalid_client` |
| Login of a hosted cloud agent | not tested |

## Rules for an agent

- Use your own `client_id`, never the one of another tool or a person's browser session.
- Ask only for `openid`. Add `email` only if the application needs the address.
- Keep the token in the keychain or in a file that only its owner can read. Never put it in a
  prompt, a log or a command line.
- After a `403`, ask the person for the missing grant. Do not try another project or client.
- Call `/oauth/revoke` when the work ends.
