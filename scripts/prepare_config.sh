#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
password_file=Config/modem_password.txt
if [[ -n "${MODEM_PASSWORD:-}" ]]; then
  if [[ -n "${GITHUB_ACTIONS:-}" ]]; then
    printf '::add-mask::%s\n' "$MODEM_PASSWORD"
  fi
  printf '%s' "$MODEM_PASSWORD" > "$password_file"
elif [[ ! -f "$password_file" ]]; then
  : > "$password_file"
  echo 'WARNING: MODEM_PASSWORD is unset; the app will ask for a password at first launch.' >&2
fi
if git ls-files --error-unmatch "$password_file" >/dev/null 2>&1; then
  echo 'Refusing to build: modem_password.txt is tracked by git.' >&2
  exit 1
fi
if ! git check-ignore -q "$password_file"; then
  echo 'Refusing to build: modem_password.txt is not gitignored.' >&2
  exit 1
fi
