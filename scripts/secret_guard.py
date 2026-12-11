#!/usr/bin/env python3
"""Check tracked Phase 1 files for the configured modem password without printing it."""
import os
import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent
SECRET_PATH = "Config/modem_password.txt"


def main() -> int:
    tracked = subprocess.run(
        ["git", "ls-files", "-z"], cwd=ROOT, check=True, capture_output=True
    ).stdout.split(b"\0")
    paths = [item.decode("utf-8", "surrogateescape") for item in tracked if item]
    if SECRET_PATH in paths:
        print("Refusing to build: modem password file is tracked by git.", file=sys.stderr)
        return 1

    secret_value = os.environ.get("MODEM_PASSWORD", "")
    if not secret_value:
        password_path = ROOT / SECRET_PATH
        if password_path.is_file():
            secret_value = password_path.read_text(encoding="utf-8").rstrip("\r\n")
    secret = secret_value.encode("utf-8")
    if secret:
        for name in paths:
            path = ROOT / name
            if not path.is_file():
                continue
            try:
                contents = path.read_bytes()
            except OSError:
                continue
            if secret in contents:
                print(f"Refusing to build: configured secret found in tracked file {name}.", file=sys.stderr)
                return 1

    print(f"Secret guard passed for {len(paths)} tracked files.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
