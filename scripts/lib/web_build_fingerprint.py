#!/usr/bin/env python3
"""Content fingerprints for the local Web build (never committed as artifacts)."""
import hashlib
import json
from pathlib import Path
import shutil
import sys
from urllib.parse import unquote, urlparse


def fingerprint(paths):
    digest = hashlib.sha256()
    for path in sorted(set(paths)):
        digest.update(str(path).encode())
        digest.update(path.read_bytes() if path.is_file() else b'<missing>')
    return digest.hexdigest()


sdk = Path(shutil.which('flutter')).resolve().parent.parent
sdk_files = [sdk / 'bin/cache/flutter.version.json', sdk / 'bin/cache/dart-sdk/version']
dep_files = [Path(name) for name in ('pubspec.yaml', 'pubspec.lock', 'pubspec_overrides.yaml')]
mode = sys.argv[1]
if mode == 'dependencies':
    print(fingerprint(dep_files + sdk_files))
elif mode == 'packages-valid':
    config = Path('.dart_tool/package_config.json')
    try:
        packages = json.loads(config.read_text())['packages']
        for package in packages:
            uri = urlparse(package['rootUri'])
            root = Path(unquote(uri.path))
            if not uri.scheme:
                root = config.parent / root
            if not root.is_dir():
                sys.exit(1)
    except (OSError, ValueError, KeyError):
        sys.exit(1)
elif mode == 'sources':
    paths = dep_files + sdk_files + [Path('.dart_tool/package_config.json'), Path('l10n.yaml'), Path(__file__), Path('scripts/build_web_with_public_home.sh')]
    for directory in ('lib', 'assets', 'web'):
        paths.extend(path for path in Path(directory).rglob('*') if path.is_file())
    # Include local path dependencies, whose source may change without a lock update.
    config = Path('.dart_tool/package_config.json')
    for package in json.loads(config.read_text())['packages']:
        uri = urlparse(package['rootUri'])
        if not uri.scheme:
            root = (config.parent / unquote(uri.path)).resolve()
            if root != Path.cwd():
                paths.extend(p for p in (root / 'lib').rglob('*') if p.is_file())
                paths.append(root / 'pubspec.yaml')
    print(fingerprint(paths + [Path('pubspec.yaml')]))
elif mode == 'outputs':
    print(fingerprint(p for p in Path('build/web').rglob('*') if p.is_file()))
else:
    sys.exit('Unknown fingerprint mode')
