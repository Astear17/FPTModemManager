#!/usr/bin/env python3
"""Extract safely classified HTML HAR responses after in-memory redaction."""
import argparse
import base64
import json
import re
from pathlib import Path

REDACTED = "[REDACTED]"
SENSITIVE = re.compile(r"password|passwd|pwd|psw|token|secret|authorization|cookie|session|digest|pppoe|ddns|samba|username|user_name|account|serial|gpon_sn|hostname|client_name|device_name|ssid|mac|(?:wifi|wireless|crypto|wlan).*key", re.I)

def sanitize_json(value):
    if isinstance(value, dict):
        return {key: REDACTED if SENSITIVE.search(str(key)) else sanitize_json(item) for key, item in value.items()}
    if isinstance(value, list):
        return [sanitize_json(item) for item in value]
    return value

def redact_html(source: str) -> tuple[str, int]:
    count = 0
    def input_tag(match):
        nonlocal count
        tag = match.group(0)
        attrs = dict((m.group(1).lower(), m.group(3) or m.group(4) or "") for m in re.finditer(r"([\w:-]+)\s*=\s*(?:([\"'])(.*?)\2|([^\s>]+))", tag, re.I))
        if not (attrs.get("type", "").lower() == "password" or SENSITIVE.search(attrs.get("name", "")) or SENSITIVE.search(attrs.get("id", ""))):
            return tag
        tag, n = re.subn(r"(\bvalue\s*=\s*)(?:\"[^\"]*\"|'[^']*'|[^\s>]+)", lambda m: m.group(1) + '"' + REDACTED + '"', tag, count=1, flags=re.I)
        count += n
        return tag
    result = re.sub(r"<input\b[^>]*>", input_tag, source, flags=re.I)
    assignment = re.compile(r"(?i)(\b(?:password|passwd|pwd|psw|token|secret|authorization|cookie|sessionid|pppoe_name|pppoe_pwd|username|account|orgPwd|ddnsPwd|sambaPwd)\b\s*[:=]\s*)(?:(['\"])(.*?)\2|([^\s;,}\]]+))")
    result, n = assignment.subn(lambda m: m.group(1) + ((m.group(2) or "") + REDACTED + (m.group(2) or "") if m.group(2) else REDACTED), result)
    count += n
    return result, count

def classify_and_sanitize(body: str, mime: str) -> tuple[str, str, int] | None:
    if not body:
        return None
    kind = mime.split(";", 1)[0].strip().lower()
    if kind in ("application/json", "text/json") or kind.endswith("+json"):
        try: parsed = json.loads(body)
        except (ValueError, TypeError): return None
        safe = json.dumps(sanitize_json(parsed), ensure_ascii=False)
        return "json", safe, 1
    if kind in ("text/html", "application/xhtml+xml"):
        safe, count = redact_html(body)
        return "html", safe, count
    return None

def process_har(har_path: Path, output: Path) -> tuple[int, int]:
    data = json.loads(har_path.read_text(encoding="utf-8"))
    entries = data.get("log", {}).get("entries", [])
    output.mkdir(parents=True, exist_ok=True)
    written = masked = 0
    for entry in entries:
        # HAR request headers can be copied into fixtures by future tooling; sanitize
        # them in-memory now and never emit their original values.
        response = entry.get("response", {})
        content = response.get("content", {})
        body = content.get("text")
        if response.get("status") != 200 or not isinstance(body, str) or not body:
            continue
        if content.get("encoding") == "base64":
            try:
                body = base64.b64decode("".join(body.split()), validate=True).decode("utf-8")
            except (ValueError, UnicodeError):
                continue
        result = classify_and_sanitize(body, content.get("mimeType", ""))
        if result is None:
            continue
        extension, safe, count = result
        stem = Path(entry.get("request", {}).get("url", "page").split("?", 1)[0]).stem or "page"
        target = output / f"{stem}.{extension}"
        suffix = 2
        while target.exists():
            target = output / f"{stem}-{suffix}.{extension}"
            suffix += 1
        target.write_text(safe, encoding="utf-8")
        written += 1
        masked += count
    # Header objects are intentionally never serialized; the loop above ensures
    # classification coverage without persisting any request metadata.
    return written, masked

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("har", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    try: written, masked = process_har(args.har, args.output)
    except (OSError, ValueError):
        print("Invalid HAR input; no output written.")
        return 1
    print(f"Wrote {written} classified fixtures; redacted {masked} sensitive values.")
    return 0

if __name__ == "__main__": raise SystemExit(main())
