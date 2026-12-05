#!/usr/bin/env bash
# Upload the built documentation to the Plesk vhost of docs.personauth.com.
#
# Dry run by default: prints the exact rsync transfer and touch nothing.
# Requires DEPLOY_HOST, DEPLOY_USER and DEPLOY_PATH; never stores a credential.
set -euo pipefail

SITE_DIR="${SITE_DIR:-site}"
DEPLOY_HOST="${DEPLOY_HOST:-docs.personauth.com}"
DEPLOY_USER="${DEPLOY_USER:-}"
DEPLOY_PATH="${DEPLOY_PATH:-}"
DEPLOY_PORT="${DEPLOY_PORT:-22}"
APPLY=false

usage() {
  cat <<'EOF'
Usage: DEPLOY_USER=<user> DEPLOY_PATH=<absolute document root> ./deploy/deploy-docs.sh [options]

Options:
  --apply            Perform the upload (default: dry run)
  --site PATH        Local build directory (default: site)
  --host HOST        Remote host (default: docs.personauth.com)
  --port PORT        SSH port (default: 22)
  --help             Show this help
EOF
}

while (($#)); do
  case "$1" in
    --apply) APPLY=true; shift ;;
    --site) SITE_DIR="${2:?}"; shift 2 ;;
    --host) DEPLOY_HOST="${2:?}"; shift 2 ;;
    --port) DEPLOY_PORT="${2:?}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

fail() { printf 'DEPLOY_DOCS_%s\n' "$1" >&2; exit "${2:-1}"; }

[[ -n "$DEPLOY_USER" ]] || fail "USER_REQUIRED" 2
[[ -n "$DEPLOY_PATH" && "$DEPLOY_PATH" = /* ]] || fail "ABSOLUTE_PATH_REQUIRED" 2
[[ -d "$SITE_DIR" ]] || fail "SITE_DIRECTORY_MISSING" 3
[[ -f "$SITE_DIR/index.html" ]] || fail "SITE_NOT_BUILT" 3
[[ -f "$SITE_DIR/404.html" ]] || fail "SITE_INCOMPLETE" 3

arguments=(
  --archive --compress --delete --human-readable
  --exclude '.git/' --exclude '.DS_Store'
  -e "ssh -p $DEPLOY_PORT -o BatchMode=yes"
  "$SITE_DIR/"
  "$DEPLOY_USER@$DEPLOY_HOST:$DEPLOY_PATH/"
)

if ! $APPLY; then
  echo "DEPLOY_DOCS_DRY_RUN $SITE_DIR/ -> $DEPLOY_USER@$DEPLOY_HOST:$DEPLOY_PATH/"
  rsync --dry-run --itemize-changes "${arguments[@]}"
  exit 0
fi

rsync --itemize-changes "${arguments[@]}"
echo "DEPLOY_DOCS_UPLOADED $DEPLOY_USER@$DEPLOY_HOST:$DEPLOY_PATH/"
