"""Local/CI-only checks. Never print, return or upload credential bytes."""
import argparse, base64, hmac, os, plistlib, re, stat, sys, zipfile
from pathlib import Path
from cryptography import x509
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat, pkcs7

NAMES = ('certificate.p7b', 'leaf.cer', 'private.x963')
ENV = ('MFI_CHAIN_B64', 'MFI_LEAF_B64', 'MFI_KEY_B64')
APP = 'Payload/Axilane.app/'
MAX = 65536
VERSION = re.compile(r'(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)')

def check_identity(data):
    try:
        chain, leaf, key = [data[n] for n in NAMES]
        if not all(0 < len(v) <= MAX for v in (chain, leaf, key)): raise ValueError()
        cert = x509.load_der_x509_certificate(leaf)
        certs = pkcs7.load_der_pkcs7_certificates(chain)
        if not certs: raise ValueError()
        if len(key) != 97 or key[0] != 4: raise ValueError()
        private = ec.derive_private_key(int.from_bytes(key[65:], 'big'), ec.SECP256R1())
        public = private.public_key().public_bytes(Encoding.X962, PublicFormat.UncompressedPoint)
        leaf_public = cert.public_key()
        if not isinstance(leaf_public, ec.EllipticCurvePublicKey) or not isinstance(leaf_public.curve, ec.SECP256R1): raise ValueError()
        if not hmac.compare_digest(public, key[:65]) or not hmac.compare_digest(public, leaf_public.public_bytes(Encoding.X962, PublicFormat.UncompressedPoint)): raise ValueError()
    except Exception:
        raise ValueError('MFI identity format or certificate/key match failed') from None
    return {'format_ok': True, 'key_matches_leaf': True, 'pkcs7_parsed': True, 'apple_trust_or_hardware_verified': False}

def read_directory(directory):
    directory = Path(directory)
    data = {}
    for name in NAMES:
        p = directory / name
        if p.is_symlink() or not p.is_file() or not 0 < p.stat().st_size <= MAX: raise ValueError('Missing or invalid MFI identity file')
        data[name] = p.read_bytes()
    return data

def restore(directory):
    directory = Path(directory)
    if directory.is_symlink() or not directory.is_dir(): raise ValueError('Invalid staging directory')
    data = {}
    try:
        for name, env in zip(NAMES, ENV):
            value = os.environ.pop(env, '')
            if not value or len(value) > 100000: raise ValueError()
            data[name] = base64.b64decode(''.join(value.split()), validate=True)
    except Exception:
        raise ValueError('Missing, empty or invalid base64 MFI Secret') from None
    check_identity(data)
    made = []
    try:
        for name in NAMES:
            p = directory / name
            fd = os.open(p, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600)
            made.append(p)
            with os.fdopen(fd, 'wb') as f: f.write(data[name])
    except Exception:
        for p in made: p.unlink(missing_ok=True)
        raise ValueError('Cannot safely stage MFI files') from None

def inspect_ipa(path, version, build, mode='mfi', identity_dir=None):
    if not VERSION.fullmatch(version) or not re.fullmatch(r'[1-9][0-9]*', build): raise ValueError('Invalid version/build')
    expected_name = f'Axilane-{version}-'+('local-only.ipa' if mode=='mfi' else 'unsigned.ipa')
    if Path(path).name != expected_name: raise ValueError('IPA filename mismatch')
    with zipfile.ZipFile(path) as z:
        names=z.namelist()
        if len(names)!=len(set(names)) or any(stat.S_ISLNK(i.external_attr>>16) for i in z.infolist()): raise ValueError('Duplicate or symlink ZIP entry')
        def bounded(name, limit):
            info=z.getinfo(name)
            if not 0 < info.file_size <= limit: raise ValueError('Invalid ZIP entry size')
            return z.read(info)
        info=plistlib.loads(bounded(APP+'Info.plist', 1024*1024))
        widget=plistlib.loads(bounded(APP+'PlugIns/ProjectionWidget.appex/Info.plist',1024*1024))
        for p, ident in ((info,'com.hanlinlin.axilane'),(widget,'com.hanlinlin.axilane.ProjectionWidget')):
            if p.get('CFBundleIdentifier')!=ident or p.get('CFBundleShortVersionString')!=version or str(p.get('CFBundleVersion'))!=build: raise ValueError('App or Widget identity/version mismatch')
        if info.get('CWReleaseVersion') != version: raise ValueError('CWReleaseVersion mismatch')
        identity_entries=[n for n in names if n.rsplit('/',1)[-1].lower() in NAMES]
        if mode=='mfi':
            if set(identity_entries)!={APP+n for n in NAMES}: raise ValueError('MFI entries missing or misplaced')
            data={n:bounded(APP+n,MAX) for n in NAMES}
            result=check_identity(data)
            if identity_dir is not None:
                original=read_directory(identity_dir)
                if not all(hmac.compare_digest(data[n],original[n]) for n in NAMES): raise ValueError('Packaged identity differs from staged secrets')
        elif mode=='public':
            if identity_entries: raise ValueError('Public IPA contains identity')
            result={'identity_absent':True}
        else: raise ValueError('Invalid IPA mode')
    return result | {'version':version,'build':build,'package_identity_ok':True,'source_bytes_compared':identity_dir is not None and mode=='mfi'}

def main():
    p=argparse.ArgumentParser(); sub=p.add_subparsers(dest='cmd',required=True)
    r=sub.add_parser('restore'); r.add_argument('directory')
    v=sub.add_parser('ipa'); v.add_argument('path'); v.add_argument('version'); v.add_argument('build'); v.add_argument('--identity-dir'); v.add_argument('--mode',choices=['mfi','public'],default='mfi')
    a=p.parse_args()
    try:
        if a.cmd=='restore': restore(a.directory)
        else: inspect_ipa(a.path,a.version,a.build,a.mode,a.identity_dir)
    except Exception:
        print('MFI/package verification failed; credential contents suppressed.',file=sys.stderr); return 1
    print('Requested identity/package checks passed; no credential material printed.'); return 0
if __name__=='__main__': sys.exit(main())
