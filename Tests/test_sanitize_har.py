import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

MODULE_PATH = Path(__file__).parent.parent / "scripts" / "sanitize_har.py"
SPEC = importlib.util.spec_from_file_location("sanitize_har", MODULE_PATH)
sanitizer = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(sanitizer)

class SanitizeTests(unittest.TestCase):
    def assertSecretsAbsent(self, text, *secrets):
        for secret in secrets:
            self.assertNotIn(secret, text)

    def test_quoted_and_unquoted_password_inputs(self):
        html = '<input type="password" value="quote-secret"><input name=pppoe_pwd value=bare-secret>'
        safe, count = sanitizer.redact_html(html)
        self.assertGreaterEqual(count, 2)
        self.assertSecretsAbsent(safe, "quote-secret", "bare-secret")

    def test_recursive_nested_json_arrays(self):
        raw = '{"outer":{"pppoe_name":"isp-user","nested":[{"token":"tok","ok":"kept"}]},"list":[{"password":"pw"}]}'
        kind, safe, _ = sanitizer.classify_and_sanitize(raw, "application/json; charset=utf-8")
        self.assertEqual(kind, "json")
        self.assertSecretsAbsent(safe, "isp-user", '"tok"', '"pw"')
        self.assertIn("kept", safe)

    def test_unsupported_mime_malformed_json_and_empty_body_fail_closed(self):
        self.assertIsNone(sanitizer.classify_and_sanitize('<p>token=secret</p>', "application/javascript"))
        self.assertIsNone(sanitizer.classify_and_sanitize('{broken', "application/json"))
        self.assertIsNone(sanitizer.classify_and_sanitize('', "text/html"))

    def test_har_output_redacts_headers_cookies_and_body_secrets(self):
        secret_values = ["authorization-secret", "cookie-secret", "body-secret"]
        har = {"log": {"entries": [{"request": {"url": "https://local/status.asp", "headers": [{"name": "Authorization", "value": secret_values[0]}, {"name": "Cookie", "value": secret_values[1]}]}, "response": {"status": 200, "content": {"mimeType": "application/json", "text": json.dumps({"password": secret_values[2]})}}}]}}
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp); source = root / "input.har"; output = root / "out"
            source.write_text(json.dumps(har), encoding="utf-8")
            self.assertEqual(sanitizer.process_har(source, output), (1, 1))
            generated = "".join(p.read_text(encoding="utf-8") for p in output.iterdir())
            self.assertSecretsAbsent(generated, *secret_values)

if __name__ == "__main__": unittest.main()
