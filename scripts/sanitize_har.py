#!/usr/bin/env python3
"""Extract 200 HTML HAR responses after conservative in-memory redaction."""
import argparse
import base64
import json
import ipaddress
import re
from pathlib import Path

REDACTED = "[REDACTED]"
ASSIGNMENT = re.compile(r"(?P<head>\b(?P<key>[A-Za-z_$][\w$]*)\s*=\s*)(?:(?P<q>['\"])(?P<value>(?:\\.|(?!\3).)*)(?P=q)|(?P<raw>[^;,\r\n]+))", re.DOTALL)
MAC = re.compile(r"(?<![\w])(?:[0-9a-fA-F]{2}[:-]){5}[0-9a-fA-F]{2}(?![\w])")
IPV4 = re.compile(r"\b(?:\d{1,3}\.){3}\d{1,3}\b")
IPV6 = re.compile(r"(?<![0-9a-fA-F:])(?:[0-9A-Fa-f]{1,4}:){2,7}[0-9A-Fa-f]{0,4}(?![0-9a-fA-F:])")
SERIAL = re.compile(r"\b(?:serial(?:_number)?|gpon_sn|sn)\b", re.I)
HOST = re.compile(r"(?:hostname|host_name|client_name|device_name)", re.I)
USER = re.compile(r"\b(?:pppoe_name|username|user_name|account)\b", re.I)
SENSITIVE = re.compile(r"pwd|password|psk|passphrase|secret|token|orgpwd|pppoe_pwd|ddnspwd|sambapwd|psw|(?:wifi|wireless|crypto|wlan).*key", re.I)


def sensitive_name(key: str) -> bool:
    return bool(SENSITIVE.search(key) or SERIAL.search(key) or HOST.search(key) or USER.search(key) or "ssid" in key.lower() or "mac" in key.lower())


def redact(html: str) -> tuple[str, int]:
    count = 0

    def assignment(match: re.Match[str]) -> str:
        nonlocal count
        key = match.group("key")
        if sensitive_name(key):
            count += 1
            q = match.group("q")
            return f"{match.group('head')}{q}{REDACTED}{q}" if q else f"{match.group('head')}{REDACTED}"
        return match.group(0)

    result = ASSIGNMENT.sub(assignment, html)

    # Redact any form control whose name/id identifies sensitive data.
    def redact_input(match: re.Match[str]) -> str:
        nonlocal count
        tag = match.group(0)
        key_match = re.search(r"\b(?:name|id)\s*=\s*(['\"])(.*?)\1", tag, re.I | re.S)
        key = key_match.group(2) if key_match else ""
        password_type = re.search(r"\btype\s*=\s*['\"]?password\b", tag, re.I) is not None
        if not password_type and not sensitive_name(key):
            return tag
        masked, n = re.subn(r"(\bvalue\s*=\s*)(['\"])(.*?)(\2)", lambda value: f"{value.group(1)}{value.group(2)}{REDACTED}{value.group(4)}", tag, count=1, flags=re.I | re.S)
        count += n
        return masked
    result = re.sub(r"<input\b[^>]*>", redact_input, result, flags=re.I | re.S)
    result = MAC.sub(REDACTED, result)
    def redact_public_ip(match: re.Match[str]) -> str:
        try:
            return REDACTED if ipaddress.ip_address(match.group(0)).is_global else match.group(0)
        except ValueError:
            return REDACTED
    result = IPV4.sub(redact_public_ip, result)
    result = IPV6.sub(redact_public_ip, result)
    return result, count


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("har", type=Path, help="Local HAR input; contents are never copied or printed")
    parser.add_argument("output", type=Path, help="Output directory for redacted synthetic fixtures")
    args = parser.parse_args()
    data = json.loads(args.har.read_text(encoding="utf-8"))
    entries = data.get("log", {}).get("entries", [])
    args.output.mkdir(parents=True, exist_ok=True)
    written = 0
    total_redacted = 0
    for entry in entries:
        response = entry.get("response", {})
        content = response.get("content", {})
        if response.get("status") != 200 or not content.get("text"):
            continue
        body = content["text"]
        mime = content.get("mimeType", "")
        charset = "utf-8"
        if "charset=" in mime.lower():
            charset = mime.lower().split("charset=", 1)[1].split(";", 1)[0].strip()
        if content.get("encoding") == "base64":
            try:
                raw = base64.b64decode("".join(body.split()), validate=True)
            except ValueError:
                continue
            try:
                html = raw.decode(charset, errors="replace")
            except LookupError:
                html = raw.decode("utf-8", errors="replace")
        else:
            html = body
        safe, count = redact(html)
        name = Path(entry.get("request", {}).get("url", "page").split("?", 1)[0]).stem or "page"
        target = args.output / f"{name}.html"
        index = 2
        while target.exists():
            target = args.output / f"{name}-{index}.html"
            index += 1
        target.write_text(safe, encoding="utf-8")
        written += 1
        total_redacted += count
    print(f"Wrote {written} redacted HTML fixtures; masked {total_redacted} sensitive-key values.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
