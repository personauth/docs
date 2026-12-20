# PERSONAUTHDOCS-TICKET-REQUIRED: Brak poprawnego identyfikatora ticketu lub nieznany tryb

## Error DSL

```log-error-dsl
{"category":"CONTRACT","causes":["Pominięto `--ticket ticket-NNN` w trybie `cert`.","Podano wartość `--mode` spoza zbioru `cert|rsync`."],"code":"PERSONAUTHDOCS-TICKET-REQUIRED","doNot":["Nie omijaj powiązania certyfikatu SSH z ticketem."],"meaning":"Skrypt `deploy/deploy-docs.sh` odrzucił argumenty przed wydaniem certyfikatu lub transferem.","owner":"service:personauth-docs","relatedEventTypes":["validation_failed","error_raised"],"remediation":["Podaj `--ticket ticket-NNN` (co najmniej 3 cyfry) oraz poprawny tryb `--mode cert|rsync`."],"schema":"wellmanifest.logs/error/v1","severity":"ERROR","title":"Brak poprawnego identyfikatora ticketu lub nieznany tryb","verification":["Uruchom `deploy/deploy-docs.sh --ticket ticket-001` w trybie dry-run (exit 0)."],"version":1}
```

## Situation

`DEPLOY_DOCS_TICKET_REQUIRED` / `DEPLOY_DOCS_UNKNOWN_MODE` — [źródło](../../deploy/deploy-docs.sh).

## Meaning

Skrypt `deploy/deploy-docs.sh` odrzucił argumenty przed wydaniem certyfikatu lub transferem.

## Safe resolution

1. Podaj `--ticket ticket-NNN` (co najmniej 3 cyfry).
2. Wybierz poprawny tryb `--mode cert` lub `--mode rsync`.

## Verification

- Uruchom `deploy/deploy-docs.sh --ticket ticket-001` w trybie dry-run (exit 0).

## Do not

- Nie omijaj powiązania certyfikatu SSH z ticketem.

## Related events

`validation_failed`, `error_raised`
