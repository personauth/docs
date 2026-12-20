# PERSONAUTHDOCS-CERT-MISSING: Brak narzędzia `personauth-ssh-cert`

## Error DSL

```log-error-dsl
{"category":"DEPENDENCY","causes":["Narzędzie `personauth-ssh-cert` nie jest zainstalowane w `PATH` na hoście operatorskim."],"code":"PERSONAUTHDOCS-CERT-MISSING","doNot":["Nie zastępuj certyfikatu krótkotrwałego długotrwałym kluczem `root`."],"meaning":"Tryb `cert` wymaga lokalnego generatora krótkotrwałych certyfikatów SSH.","owner":"service:personauth-docs","relatedEventTypes":["validation_failed","error_raised"],"remediation":["Zainstaluj `personauth-ssh-cert` zgodnie z `deploy/ssh-ca.md` lub sprawdź `PATH`."],"schema":"wellmanifest.logs/error/v1","severity":"ERROR","title":"Brak narzędzia personauth-ssh-cert","verification":["Sprawdź `command -v personauth-ssh-cert` i uruchom dry-run `deploy/deploy-docs.sh --ticket ticket-001`."],"version":1}
```

## Situation

`DEPLOY_DOCS_CERT_TOOL_MISSING` — [źródło](../../deploy/deploy-docs.sh).

## Meaning

Tryb `cert` wymaga lokalnego generatora krótkotrwałych certyfikatów SSH.

## Safe resolution

1. Zainstaluj `personauth-ssh-cert` zgodnie z `deploy/ssh-ca.md`.
2. Upewnij się, że binarny plik znajduje się w `PATH`.

## Verification

- Sprawdź `command -v personauth-ssh-cert` i uruchom dry-run `deploy/deploy-docs.sh --ticket ticket-001`.

## Do not

- Nie zastępuj certyfikatu krótkotrwałego długotrwałym kluczem `root`.

## Related events

`validation_failed`, `error_raised`
