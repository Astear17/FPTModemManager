#!/usr/bin/env python3
"""High-confidence guard for tracked credential files and obvious literals."""
import subprocess
import sys
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FORBIDDEN = {"config/modem_password.txt"}
REAL_PREFIX = "tests/modemcoretests/fixtures/real/"

def main() -> int:
    result = subprocess.run(["git", "ls-files", "-z"], cwd=ROOT, check=True, capture_output=True)
    paths = [p.decode("utf-8", "surrogateescape") for p in result.stdout.split(b"\0") if p]
    lowered = [p.lower().replace("\\", "/") for p in paths]
    if any(p in FORBIDDEN for p in lowered) or any(p.startswith(REAL_PREFIX) for p in lowered):
        print("Refusing to build: forbidden credential or real fixture is tracked by git.", file=sys.stderr)
        return 1
    suspicious = re.compile(r"(?i)(?:mode[m_]?password|password|psw|uid|sessionid)\s*=\s*[A-Za-z0-9+/]{12,}")
    for name in paths:
        path = ROOT / name
        if path.is_file() and suspicious.search(path.read_text(encoding="utf-8", errors="ignore")):
            print(f"Refusing to build: high-confidence credential literal found in tracked file {name}.", file=sys.stderr)
            return 1
    print(f"Secret guard passed for {len(paths)} tracked files.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
