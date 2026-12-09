#!/usr/bin/env python3
"""Verify APK Signature Scheme v2/v3 signatures and print each APK's signing certificate.

    python3 -I tests/m3/apk-certs.py APK...
    python3 -I tests/m3/apk-certs.py --tsv APK...   (status, full SHA-256, path, subject)

For every APK: finds the APK Signing Block, checks the signer's signature over its signed
data with the certificate's public key, recomputes the content digest (1 MiB chunks over
the entries, the central directory and the end of central directory) and compares it with
the signed digest, then prints the SHA-256 of the signing certificate and its subject.
Used in M3-02 to check that the Google apps in a third-party package are signed by Google.
Only SHA-256 digests (algorithm IDs 0x0103, 0x0104, 0x0201, 0x0202, 0x0301) are handled.
"""
import hashlib, struct, sys
from cryptography import x509
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import ec, padding, rsa

V2, V3 = 0x7109871A, 0xF05368C0
ALGS = {  # id: (kind, digest name)
    0x0103: ("rsa-pkcs1", "sha256"), 0x0104: ("rsa-pkcs1", "sha512"),
    0x0101: ("rsa-pss", "sha256"), 0x0102: ("rsa-pss", "sha512"),
    0x0201: ("ecdsa", "sha256"), 0x0202: ("ecdsa", "sha512"),
    0x0301: ("dsa", "sha256"),
}

def lp(buf, off):
    n = struct.unpack_from("<I", buf, off)[0]
    return buf[off + 4: off + 4 + n], off + 4 + n

def seq(buf):
    off, out = 0, []
    while off < len(buf):
        item, off = lp(buf, off)
        out.append(item)
    return out

def find_block(data):
    eocd = data.rfind(b"PK\x05\x06")
    cd_size, cd_off = struct.unpack_from("<II", data, eocd + 12)
    if data[cd_off - 16: cd_off] != b"APK Sig Block 42":
        return None, eocd, cd_off
    size = struct.unpack_from("<Q", data, cd_off - 24)[0]
    start = cd_off - size - 8
    pairs, off, end = {}, start + 8, cd_off - 24
    while off < end:
        plen = struct.unpack_from("<Q", data, off)[0]
        pid = struct.unpack_from("<I", data, off + 8)[0]
        pairs[pid] = data[off + 12: off + 8 + plen]
        off += 8 + plen
    return (pairs, start), eocd, cd_off

def content_digest(data, block_start, cd_off, eocd, algo):
    eocd_b = bytearray(data[eocd:])
    struct.pack_into("<I", eocd_b, 16, block_start)  # CD offset as if no signing block
    chunks = []
    for part in (data[:block_start], data[cd_off:eocd], bytes(eocd_b)):
        for i in range(0, len(part), 1 << 20):
            c = part[i: i + (1 << 20)]
            chunks.append(hashlib.new(algo, b"\xa5" + struct.pack("<I", len(c)) + c).digest())
    return hashlib.new(algo, b"\x5a" + struct.pack("<I", len(chunks)) + b"".join(chunks)).digest()

def verify(path):
    data = open(path, "rb").read()
    found, eocd, cd_off = find_block(data)
    if not found:
        return "NO v2/v3 SIGNATURE", None
    pairs, block_start = found
    scheme = V3 if V3 in pairs else V2 if V2 in pairs else None
    if scheme is None:
        return "NO v2/v3 SIGNATURE", None
    signer = seq(lp(pairs[scheme], 0)[0])[0]
    signed_data, off = lp(signer, 0)
    if scheme == V3:
        off += 8  # minSdk, maxSdk
    sigs = seq(lp(signer, off)[0]); off = off + 4 + struct.unpack_from("<I", signer, off)[0]
    pubkey_der, _ = lp(signer, off)
    digests = {struct.unpack_from("<I", d)[0]: lp(d, 4)[0] for d in seq(lp(signed_data, 0)[0])}
    certs = seq(lp(signed_data, 4 + struct.unpack_from("<I", signed_data, 0)[0])[0])
    cert = x509.load_der_x509_certificate(certs[0])
    key = cert.public_key()
    ok_sig = False
    for s in sigs:
        alg = struct.unpack_from("<I", s)[0]
        sig, _ = lp(s, 4)
        kind, dname = ALGS.get(alg, (None, None))
        h = hashes.SHA256() if dname == "sha256" else hashes.SHA512()
        try:
            if kind == "rsa-pkcs1":
                key.verify(sig, signed_data, padding.PKCS1v15(), h)
            elif kind == "rsa-pss":
                key.verify(sig, signed_data, padding.PSS(padding.MGF1(h), h.digest_size), h)
            elif kind == "ecdsa":
                key.verify(sig, signed_data, ec.ECDSA(h))
            elif kind == "dsa":
                key.verify(sig, signed_data, h)
            else:
                continue
            ok_sig = True
            want = digests.get(alg)
            got = content_digest(data, block_start, cd_off, eocd, dname)
            if want != got:
                return "CONTENT DIGEST MISMATCH", cert
            break
        except Exception as e:  # signature does not verify
            return f"SIGNATURE INVALID ({type(e).__name__})", cert
    if not ok_sig:
        return "NO SUPPORTED ALGORITHM", cert
    if pubkey_der != cert.public_key().public_bytes(
            __import__("cryptography.hazmat.primitives.serialization", fromlist=["x"]).Encoding.DER,
            __import__("cryptography.hazmat.primitives.serialization", fromlist=["x"]).PublicFormat.SubjectPublicKeyInfo):
        return "PUBLIC KEY MISMATCH", cert
    return f"ok (v{3 if scheme == V3 else 2})", cert

tsv = sys.argv[1:2] == ["--tsv"]  # for scripts such as phone/check-image.sh
for apk in sys.argv[1 + tsv:]:
    try:
        status, cert = verify(apk)
    except Exception as e:  # not a ZIP file, truncated, unreadable
        status, cert = f"UNREADABLE ({type(e).__name__})", None
    fp = cert.fingerprint(hashes.SHA256()).hex() if cert else "-"
    subj = cert.subject.rfc4514_string() if cert else "-"
    if tsv:
        print(f"{status}\t{fp}\t{apk}\t{subj}")
    else:
        print(f"{status:24} {fp[:16]}…{fp[-8:]}  {apk.split('/')[-1]:34} {subj[:70]}")
