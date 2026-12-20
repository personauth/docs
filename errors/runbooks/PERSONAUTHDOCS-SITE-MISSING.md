# PERSONAUTHDOCS-SITE-MISSING: Zbudowana witryna `site/` jest nieobecna lub niekompletna

## Error DSL

```log-error-dsl
{"category":"DEPENDENCY","causes":["Nie uruchomiono `make build` przed wywołaniem `deploy/deploy-docs.sh`.","Przekazano błędną ścieżkę w `--site` lub `SITE_DIR`."],"code":"PERSONAUTHDOCS-SITE-MISSING","doNot":["Nie kopiuj niekompletnego katalogu ręcznie na serwer."],"meaning":"Skrypt `deploy/deploy-docs.sh` nie znalazł katalogu `site/`, `index.html` albo `404.html`.","owner":"service:personauth-docs","relatedEventTypes":["validation_failed","error_raised"],"remediation":["Uruchom `make build` w głównym katalogu repozytorium lub wskaż kompletny katalog `--site`."],"schema":"wellmanifest.logs/error/v1","severity":"ERROR","title":"Zbudowana witryna site/ jest nieobecna lub niekompletna","verification":["Sprawdź obecność `site/index.html` i `site/404.html`, a następnie ponów dry-run `deploy/deploy-docs.sh --ticket ticket-NNN`."],"version":1}
```

## Situation

`DEPLOY_DOCS_SITE_DIRECTORY_MISSING` / `DEPLOY_DOCS_SITE_NOT_BUILT` / `DEPLOY_DOCS_SITE_INCOMPLETE` — [źródło](../../deploy/deploy-docs.sh).

## Meaning

Skrypt `deploy/deploy-docs.sh` nie znalazł katalogu `site/`, `index.html` albo `404.html`.

## Safe resolution

1. Uruchom `make build` w głównym katalogu repozytorium.
2. Wskaż kompletny katalog za pomocą `--site` lub `SITE_DIR`.

## Verification

- Sprawdź obecność `site/index.html` i `site/404.html`, a następnie ponów dry-run `deploy/deploy-docs.sh --ticket ticket-NNN`.

## Do not

- Nie kopiuj niekompletnego katalogu ręcznie na serwer.

## Related events

`validation_failed`, `error_raised`
