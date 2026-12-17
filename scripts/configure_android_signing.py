"""Write ignored signing inputs from CI secrets without printing their values."""
import base64
import os
from pathlib import Path


def java_property(value):
    data = value.encode('utf-16-be')
    return ''.join('\\u%04x' % int.from_bytes(data[i:i + 2], 'big')
                   for i in range(0, len(data), 2))


def configure(root=Path('android')):
    names = ['KEYSTORE_BASE64', 'STORE_PASSWORD', 'KEY_ALIAS', 'KEY_PASSWORD']
    if any(not os.environ.get(k) for k in names):
        raise SystemExit('Android signing secrets are missing. See docs/android-updates.md. '
                         'Refusing to publish an incompatible debug-signed APK.')
    content = base64.b64decode(os.environ['KEYSTORE_BASE64'], validate=True)
    if not content:
        raise SystemExit('Android signing keystore is empty.')
    key = root / 'release.keystore'
    key.touch(mode=0o600)
    key.chmod(0o600)
    key.write_bytes(content)
    props = root / 'key.properties'
    props.touch(mode=0o600)
    props.chmod(0o600)
    props.write_text('storeFile=release.keystore\n' + '\n'.join(
        k + '=' + java_property(os.environ[v]) for k, v in [
            ('storePassword', 'STORE_PASSWORD'), ('keyAlias', 'KEY_ALIAS'),
            ('keyPassword', 'KEY_PASSWORD')]) + '\n', encoding='ascii')


if __name__ == '__main__':
    configure()
