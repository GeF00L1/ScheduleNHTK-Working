import base64
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from configure_android_signing import configure, java_property


class SigningTest(unittest.TestCase):
    def test_missing_secrets_fail_without_writing(self):
        with tempfile.TemporaryDirectory() as d, patch.dict(os.environ, {}, clear=True):
            with self.assertRaises(SystemExit):
                configure(Path(d))
            self.assertEqual(list(Path(d).iterdir()), [])

    def test_writes_private_files_with_correct_property_lines(self):
        env = dict(KEYSTORE_BASE64=base64.b64encode(b'test-only').decode(),
                   STORE_PASSWORD=' a:=\\\nпароль', KEY_ALIAS='release', KEY_PASSWORD='p')
        with tempfile.TemporaryDirectory() as d, patch.dict(os.environ, env, clear=True):
            root = Path(d)
            configure(root)
            self.assertEqual((root / 'release.keystore').read_bytes(), b'test-only')
            lines = (root / 'key.properties').read_text().splitlines()
            self.assertEqual(len(lines), 4)
            self.assertEqual(lines[0], 'storeFile=release.keystore')
            self.assertEqual(lines[1], 'storePassword=' + java_property(env['STORE_PASSWORD']))
            self.assertEqual((root / 'release.keystore').stat().st_mode & 0o777, 0o600)

    def test_unicode_and_emoji_are_valid_java_utf16_escapes(self):
        self.assertEqual(java_property('a😀'), r'\u0061\ud83d\ude00')


if __name__ == '__main__':
    unittest.main()
