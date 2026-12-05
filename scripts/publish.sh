#!/usr/bin/env bash
# Publish docs.personauth.com.
#
#   DOCS_OWNER=personauth.com_q84skh7dtn8 \
#   DOCS_ROOT=/var/www/vhosts/personauth.com/docs.personauth.com \
#   DOCS_DOMAIN=docs.personauth.com \
#   ./scripts/publish.sh
#
# This site is written by hand from the provider implementation, so there is no contract check.
# DocumentRoot for this host is the domain directory itself (not httpdocs) — see README.
set -euo pipefail

HOST="${DOCS_HOST:-root@217.160.250.222}"
ROOT="${DOCS_ROOT:?set DOCS_ROOT, e.g. /var/www/vhosts/personauth.com/docs.personauth.com}"
OWNER="${DOCS_OWNER:?set DOCS_OWNER, e.g. personauth.com_q84skh7dtn8}"
DOMAIN="${DOCS_DOMAIN:?set DOCS_DOMAIN, e.g. docs.personauth.com}"
cd "$(dirname "$0")/.."

rsync -az --delete --exclude README.md --exclude scripts --exclude .git ./ "$HOST:$ROOT/"
# rsync -a keeps the local uid, so the vhost owner is restored explicitly.
ssh "$HOST" "chown -R $OWNER:psacln '$ROOT/index.html' '$ROOT/assets' '$ROOT/docs'
  find '$ROOT/assets' '$ROOT/docs' -type d -exec chmod 755 {} +
  find '$ROOT/assets' '$ROOT/docs' -type f -exec chmod 644 {} +
  chmod 644 '$ROOT/index.html'"

curl -sS -o /dev/null -w "https://$DOMAIN/ -> %{http_code}\n" "https://$DOMAIN/"
