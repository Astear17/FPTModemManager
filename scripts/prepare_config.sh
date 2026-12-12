#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
password_file=Config/modem_password.txt
python3 scripts/secret_guard.py
if ! git check-ignore -q "$password_file"; then
  echo 'Refusing to build: modem_password.txt is not gitignored.' >&2
  exit 1
fi
