# Device login (RFC 8628)

CLIs and agents cannot open a browser for the redirect flow. They use the OAuth
2.0 device authorization grant: the terminal shows a short code and the human
approves it once at `https://personauth.com/device`.

## Flow

```mermaid
sequenceDiagram
    participant CLI as CLI / agent
    participant PA as personauth.com
    participant H as Human
    CLI->>PA: POST /oauth/device (client_id, scope)
    PA-->>CLI: device_code, user_code, verification_uri, interval, expires_in
    CLI->>H: show user_code, wait
    H->>PA: open /device, enter code, approve
    loop every interval seconds
        CLI->>PA: POST /oauth/token (grant_type=urn:ietf:params:oauth:grant-type:device_code)
        PA-->>CLI: authorization_pending / slow_down / access_token
    end
```

## Step 1 — request a user code

```http
POST /oauth/device
Content-Type: application/x-www-form-urlencoded

client_id=lockerless-cli&scope=openid%20email
```

```json
{
  "device_code": "<opaque code for polling>",
  "user_code": "BCDF-GHJK",
  "verification_uri": "https://personauth.com/device",
  "verification_uri_complete": "https://personauth.com/device?user_code=BCDF-GHJK",
  "expires_in": 600,
  "interval": 5
}
```

`verification_uri_complete` already contains the code, so a terminal can offer a
single clickable link instead of asking the human to retype it.

## Step 2 — the human approves

Open `https://personauth.com/device`, enter the `user_code` and approve. The
approval page signs the person in with an e-mail code first if needed.

A device code moves through `pending` → `approved` or `denied` → `consumed`.
The device code is stored only as a hash, the user code is single use, and a
denied code is consumed so it cannot be retried.

## Step 3 — poll the token endpoint

```http
POST /oauth/token
Content-Type: application/x-www-form-urlencoded

grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Adevice_code
&device_code=<device code>
&client_id=lockerless-cli
```

| Situation | Response |
| --- | --- |
| Not approved yet | `400` with `{"error": "authorization_pending"}` |
| Polling too fast | `400` with `{"error": "slow_down"}` |
| Approved | `access_token`, `token_type`, `expires_in` (2 592 000 s), `scope`, `sub`, `email`; no `id_token` |
| Denied | `400` with `{"error": "access_denied"}`, once |
| Expired | `400` with `{"error": "expired_token"}` |
| Unknown, already used, or another client's code | `400` with `{"error": "invalid_grant"}` |

Poll no faster than `interval` (5 s). The device code lives **600 s**.

## Limits

| Limit | Value |
| --- | --- |
| Device code lifetime | **600 s** |
| Poll interval | **5 s** |
| Device flows per client IP per hour | **10** |
| User code alphabet | `BCDFGHJKLMNPQRSTVWXZ23456789` — no `0/O`, `1/I`, no vowels, so codes stay unambiguous and cannot spell words |
| Client authentication | `none` (public client), no client secret |

The resulting access token is a normal bearer token: send it to
`/oauth/userinfo` exactly like a web token. Because it is long-lived, store it in
the platform keychain or credential file with owner-only permissions and provide
a `logout` that calls `/oauth/revoke`.

!!! danger "The `device_code` is a secret"
    Until the login ends, whoever holds the `device_code` can collect the access
    token. Show the human only `user_code` and `verification_uri`. Never print or log
    the whole reply, and never put the `device_code` or the token on a command line,
    where other users of the computer can see it.

## Minimal shell example

It needs `curl` and `jq`, shows only the user code, and stores the token in a file
that only its owner can read.

```bash
set -eu
umask 077
client=lockerless-cli
issuer=https://personauth.com

start=$(curl -sS "$issuer/oauth/device" -d "client_id=$client" -d 'scope=openid email')
printf '%s' "$start" | jq -r '"Open \(.verification_uri) and enter \(.user_code)"'
interval=$(printf '%s' "$start" | jq -r '.interval')

while :; do
  sleep "$interval"
  reply=$(printf '%s' "$start" | jq -j '.device_code' |
    curl -sS "$issuer/oauth/token" --data-urlencode 'device_code@-' \
      -d 'grant_type=urn:ietf:params:oauth:grant-type:device_code' \
      -d "client_id=$client")
  case $(printf '%s' "$reply" | jq -r '.error // "ok"') in
    ok) break ;;
    authorization_pending) ;;
    slow_down) interval=$((interval + 5)) ;;
    *) printf '%s' "$reply" | jq -r '"Login failed: \(.error)"' >&2; exit 1 ;;
  esac
done

printf '%s' "$reply" | jq -j '.access_token' > "$HOME/.$client.token"
echo "Signed in."
```
