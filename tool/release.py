#!/usr/bin/env python3
"""Checks public release configuration, builds signed AABs and inspects native ELF64 alignment."""
import argparse
import hashlib
import ipaddress
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
from urllib.parse import urlparse, urljoin
from urllib.request import urlopen, Request
from urllib.error import HTTPError
import zipfile

ROOT = Path(__file__).resolve().parent.parent
APPS = ('user', 'store', 'delivery')
JAVA_BIN = Path('/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin')


def env_values(path):
    values = {}
    for row in path.read_text().splitlines():
        row = row.strip()
        if row and not row.startswith('#') and '=' in row:
            key, value = row.split('=', 1)
            values[key.strip()] = value.strip().strip('\"\'')
    return values


def public_https(value):
    try:
        u = urlparse(value)
        host = (u.hostname or '').lower()
        if u.scheme != 'https' or not host or u.username or u.password:
            return False
        if host == 'localhost' or host.endswith(('.localhost', '.local', '.invalid', '.test', '.example')):
            return False
        if host in ('example.com', 'example.org', 'example.net'):
            return False
        try:
            return ipaddress.ip_address(host).is_global
        except ValueError:
            return '.' in host
    except ValueError:
        return False


def check(name, online=False):
    root = ROOT / name
    values = env_values(root / '.env')
    errors = []
    api = values.get('API_URL', '')
    site = values.get('SITE_URL') or re.sub(r'/api/?$', '/', api)
    for key, value in [('API_URL', api), ('SITE_URL', site)]:
        if not public_https(value):
            errors.append(f'{key}: configura el dominio HTTPS público de tu hosting')
    for key, value in values.items():
        if key.endswith('_URL') and key not in ('API_URL', 'SITE_URL') and value and not public_https(value):
            errors.append(f'{key}: usa HTTPS público')
        if re.search(r'PRIVATE|SECRET|PASSWORD|REST_API|ACCESS_TOKEN', key, re.I) and value:
            errors.append(f'{key}: una clave privada no debe incluirse en los assets móviles')
    email = values.get('PRIVACY_CONTACT_EMAIL', '')
    if not re.fullmatch(r'[^\s@]+@[^\s@]+\.[^\s@]+', email) or email.endswith(('.invalid', '.example', '.test')):
        errors.append('PRIVACY_CONTACT_EMAIL: indica el correo real de soporte/privacidad')
    if not values.get('PRIVACY_CONTROLLER_NAME', '').strip():
        errors.append('PRIVACY_CONTROLLER_NAME: falta el responsable del tratamiento')
    if not values.get('GOOGLE_MAPS_API_KEY') or values.get('GOOGLE_MAPS_API_KEY', '').startswith('TU_'):
        errors.append('GOOGLE_MAPS_API_KEY: falta la clave pública restringida para esta app')
    if values.get('ONESIGNAL_APP_ID') and not re.fullmatch(r'[a-fA-F0-9-]{36}', values['ONESIGNAL_APP_ID']):
        errors.append('ONESIGNAL_APP_ID: el ID público no es válido')
    spec = (root / 'pubspec.yaml').read_text()
    match = re.search(r'^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$', spec, re.M)
    if not match or int(match[2]) < 1:
        errors.append('pubspec.yaml: usa version semántica y versionCode positivo')
    gradle = (root / 'android/app/build.gradle.kts').read_text()
    if not re.search(r'targetSdk\s*=\s*36\b', gradle):
        errors.append('targetSdk: debe revisarse el nivel requerido por Google Play; configurado para API 36')
    if 'getByName("debug")' in gradle:
        errors.append('La compilación release no puede usar la firma debug')
    signing_path = root / 'android/key.properties'
    if not signing_path.exists():
        errors.append('android/key.properties: falta configurar firma release')
    else:
        signing = env_values(signing_path)
        for key in ('storeFile', 'keyAlias', 'storePassword', 'keyPassword'):
            if not signing.get(key) or signing.get(key, '').startswith(('TU_', 'CAMBIAR')):
                errors.append(f'Firma: falta {key}')
        key_file = root / 'android/app' / signing.get('storeFile', '__missing__')
        if not key_file.is_file():
            errors.append('Firma: no se encuentra el archivo de clave de subida')
    if online and not errors:
        for key, fallback in [('PRIVACY_PATH', 'privacy-policy'), ('TERMS_PATH', 'terms'), ('ACCOUNT_DELETION_PATH', 'account-deletion')]:
            url = urljoin(site.rstrip('/')+'/', values.get(key, fallback))
            if not public_https(url):
                errors.append(f'{key}: el enlace debe ser HTTPS público')
                continue
            try:
                with urlopen(Request(url, headers={'User-Agent': 'Dtodo-Release-Check/1.0'}), timeout=20) as r:
                    if r.status != 200 or not public_https(r.url):
                        errors.append(f'{key}: el enlace público no está disponible con HTTPS')
            except Exception as e:
                errors.append(f'{key}: no se pudo verificar ({type(e).__name__})')
    if online and not errors:
        prefix = {'user': '', 'store': values.get('STORE_API_PATH', 'store/'),
                  'delivery': values.get('DELIVERY_API_PATH', 'dboy/')}[name]
        url = urljoin(api.rstrip('/')+'/', prefix+'account-deletion')
        # No account is modified: a deployed endpoint must reject this anonymous request.
        try:
            request = Request(url, data=b'{"confirm":false}', method='POST',
                              headers={'Content-Type': 'application/json', 'Accept': 'application/json'})
            with urlopen(request, timeout=20):
                errors.append('account-deletion: el servidor debe rechazar solicitudes sin sesión')
        except HTTPError as error:
            if error.code != 401:
                errors.append(f'account-deletion: no se confirmó el endpoint protegido (HTTP {error.code})')
        except Exception as error:
            errors.append(f'account-deletion: no se pudo comprobar ({type(error).__name__})')
    return errors


def inspect_bundle(path):
    libraries = []
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        if not ('META-INF/MANIFEST.MF' in names
                and any(n.startswith('META-INF/') and n.endswith('.SF') for n in names)
                and any(n.startswith('META-INF/') and n.endswith(('.RSA', '.DSA', '.EC')) for n in names)):
            raise RuntimeError('El AAB no contiene una firma completa')
        for name in z.namelist():
            if not name.endswith('.so'):
                continue
            data = z.read(name)
            if data[:4] != b'\x7fELF' or data[4] != 2:
                continue
            endian = '<' if data[5] == 1 else '>'
            offset = struct.unpack_from(endian+'Q', data, 32)[0]
            entry_size, count = struct.unpack_from(endian+'HH', data, 54)
            segments = []
            for i in range(count):
                fields = struct.unpack_from(endian+'IIQQQQQQ', data, offset+i*entry_size)
                if fields[0] == 1:
                    # ELF requires congruent offsets and virtual addresses as well as p_align.
                    segments.append(fields[-1] >= 16384 and (fields[3]-fields[2]) % 16384 == 0)
            libraries.append({'library': name, 'elf_16kb': bool(segments) and all(segments)})
    if not libraries or not all(row['elf_16kb'] for row in libraries):
        raise RuntimeError('Hay bibliotecas ELF64 sin alineación compatible con 16 KB')
    jarsigner = JAVA_BIN/'jarsigner'
    result = subprocess.run([str(jarsigner), '-verify', '-strict', str(path)], capture_output=True, text=True)
    # Exit 4 is expected for a new self-signed upload certificate. Reject unsigned
    # entries (bit 16), signature errors and the other strict verification failures.
    if result.returncode not in (0, 4):
        raise RuntimeError('No se pudo verificar íntegramente la firma del AAB')
    sha = hashlib.sha256()
    with path.open('rb') as file:
        for chunk in iter(lambda: file.read(1024*1024), b''):
            sha.update(chunk)
    return {'artifact': path.name, 'sha256': sha.hexdigest(), 'signature_verified': True, 'elf64_libraries': libraries,
            'note': 'La prueba de 16 KB en dispositivo y el resultado de Play Console se verifican por separado.'}


def build(name):
    root = ROOT/name
    # Environment is intentionally read at build time; changing .env requires recompiling.
    for command in ([['dart', 'run', 'tool/configure_env.dart']] if (root/'tool/configure_env.dart').exists() else []):
        subprocess.run(command, cwd=root, check=True)
    subprocess.run(['flutter', 'build', 'appbundle', '--release'], cwd=root, check=True)
    source = root/'build/app/outputs/bundle/release/app-release.aab'
    report = inspect_bundle(source)
    output = ROOT/'dist'/name
    output.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, output/f'dtodo-{name}.aab')
    (output/'verification.json').write_text(json.dumps(report, indent=2)+'\n')
    print(f'{name}: AAB firmado verificado en {output}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['check', 'build', 'inspect'])
    parser.add_argument('app', nargs='?', choices=APPS)
    parser.add_argument('--online', action='store_true')
    parser.add_argument('--artifact', type=Path)
    args = parser.parse_args()
    if args.action == 'inspect':
        if not args.artifact:
            parser.error('inspect requiere --artifact')
        print(json.dumps(inspect_bundle(args.artifact), indent=2))
        return
    apps = [args.app] if args.app else APPS
    failed = False
    for name in apps:
        errors = check(name, args.online)
        if errors:
            failed = True
            print(f'{name}: configuración pendiente')
            for error in errors:
                print(f'  - {error}')
        else:
            print(f'{name}: comprobaciones locales de publicación correctas')
    if failed:
        sys.exit(1)
    if args.action == 'build':
        for name in apps:
            build(name)


if __name__ == '__main__':
    main()
