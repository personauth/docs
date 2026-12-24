# JavaScript client

There is no JavaScript package to install: a browser app uses the platform `fetch`
and WebCrypto APIs. personauth issues no ID token, so the identity comes from
`/oauth/userinfo`. The snippets below are a complete authorization-code-with-PKCE implementation.

!!! note "Public client"
    A browser app cannot keep a secret. Register it as a public client
    (`token_endpoint_auth_method=none`) and rely on PKCE `S256` plus the exact
    `redirect_uri` allow-list.

## Start the login

```js
const ISSUER = 'https://personauth.com';
const CLIENT_ID = 'lockerless-com';
const REDIRECT_URI = 'https://lockerless.com/auth/callback';

function base64url(bytes) {
  return btoa(String.fromCharCode(...new Uint8Array(bytes)))
    .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function beginLogin(scope = 'openid email') {
  const verifier = base64url(crypto.getRandomValues(new Uint8Array(48)));
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(verifier));
  const state = base64url(crypto.getRandomValues(new Uint8Array(16)));

  sessionStorage.setItem('pa_state', state);
  sessionStorage.setItem('pa_verifier', verifier);

  const url = new URL(`${ISSUER}/oauth/authorize`);
  url.search = new URLSearchParams({
    response_type: 'code',
    client_id: CLIENT_ID,
    redirect_uri: REDIRECT_URI,
    scope,
    state,
    code_challenge: base64url(digest),
    code_challenge_method: 'S256',
  }).toString();

  location.assign(url.toString());
}
```

## Finish the login

```js
async function finishLogin() {
  const params = new URLSearchParams(location.search);
  const expectedState = sessionStorage.getItem('pa_state');
  const verifier = sessionStorage.getItem('pa_verifier');

  if (!expectedState || params.get('state') !== expectedState) throw new Error('invalid_state');
  if (params.has('error')) throw new Error(`${params.get('error')}: ${params.get('error_description')}`);
  if (params.has('iss') && params.get('iss') !== ISSUER) throw new Error('invalid_issuer');

  const response = await fetch(`${ISSUER}/oauth/token`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'authorization_code',
      code: params.get('code'),
      redirect_uri: REDIRECT_URI,
      client_id: CLIENT_ID,
      code_verifier: verifier,
    }),
  });
  if (!response.ok) throw new Error((await response.json()).error);

  const { access_token } = await response.json();
  sessionStorage.removeItem('pa_state');
  sessionStorage.removeItem('pa_verifier');

  const reply = await fetch(`${ISSUER}/oauth/userinfo`, {
    headers: { Authorization: `Bearer ${access_token}` },
  });
  if (!reply.ok) throw new Error('invalid_token');
  const who = await reply.json();
  if (who.iss !== ISSUER || who.aud !== CLIENT_ID) throw new Error('invalid_audience');
  // { iss, sub, aud, tenant, email, email_verified, client_id, scope, exp }
  return who;
}
```

## Rules that matter

| Rule | Why |
| --- | --- |
| Compare `state` before exchanging the code | blocks login CSRF |
| Keep the `verifier` in `sessionStorage`, never in the URL | PKCE secret stays in the tab |
| Reject a response whose `iss` differs | prevents an issuer mix-up |
| Reject an identity whose `aud` is not your `client_id` | userinfo also answers for tokens of other applications |
| Send `redirect_uri` again at `/oauth/token` | it must match the authorized request byte for byte |
| Never cache the access token in `localStorage` | it is a bearer credential; keep it in memory or the app session |

## What you get

| Artifact | Lifetime |
| --- | --- |
| Access token | 3 600 s |
| Authorization code | 120 s, single use |

There is no refresh token: when the token expires, run the login again. The
session at personauth.com usually still exists, so the user is redirected back
without another e-mail code.
