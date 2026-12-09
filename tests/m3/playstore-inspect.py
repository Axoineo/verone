#!/usr/bin/env python3
"""D-028: what Google's emulator image with Google Play holds, read without unpacking it.

Runs inside a throwaway Alpine container (python3, e2fsprogs-extra, erofs-utils) with:
  /in/sdk.zip    the image the owner approved (read-only),
  /tool/extract.py  the vendored extractor (tests/m3/vendor/ndk-extract.py), for its GPT
                 and LP metadata readers,
  /work          scratch space on the computer's disk,
  /out           results: listing.txt, and the apps named in WANT under /out/apps.

system.img in the ZIP is a GPT disk whose "super" partition holds system, system_ext,
product and vendor (LP metadata). The GPT and the LP metadata are read from the first
64 MiB; then each wanted partition in turn is copied straight out of the ZIP stream, so
the 4.5 GB system.img is never written out and only one partition is on disk at a time.
Each partition is read with debugfs (ext4) or dump.erofs/fsck.erofs (EROFS). Nothing is
downloaded and nothing leaves /out.
"""
import os, subprocess, sys, zipfile

sys.path.insert(0, "/tool")
import extract as E  # noqa: E402  (the vendored extractor's gpt_partitions and lp_extents)

ZIP, WORK, OUT = "/in/sdk.zip", "/work", "/out"
PARTS = ["system", "system_ext", "product"]
# Folders to list, per partition (the system partition's root holds /system).
LIST = {
    "system": ["/system/priv-app", "/system/app", "/system/framework", "/system/etc/permissions",
               "/system/etc/sysconfig", "/system/etc/default-permissions", "/system/lib64",
               "/system/bin"],
    "system_ext": ["/priv-app", "/app", "/etc/permissions", "/etc/sysconfig", "/framework"],
    "product": ["/priv-app", "/app", "/etc/permissions", "/etc/sysconfig",
                "/etc/default-permissions", "/framework", "/overlay"],
}
# App folders to copy out for signature checks, if present in any partition.
WANT = {"Phonesky", "PrebuiltGmsCore", "PrebuiltGmsCoreVic", "PrebuiltGmsCoreSc",
        "GmsCore", "GoogleServicesFramework", "SetupWizard", "GoogleRestore"}


def head(name, nbytes):
    """The first nbytes of system.img, for the GPT and LP readers."""
    path = os.path.join(WORK, "head.img")
    with zipfile.ZipFile(ZIP) as z, z.open(name) as src, open(path, "wb") as dst:
        dst.write(src.read(nbytes))
    return path


def copy_partition(name, super_base, extents, raw):
    """Writes one partition to raw, reading the ZIP stream forward only (one partition at a
    time keeps the disk space needed to the largest partition)."""
    jobs, pos = [], 0  # (byte offset in system.img, bytes, offset in the partition)
    for sector, count in extents:
        jobs.append((super_base + sector * 512, count * 512, pos))
        pos += count * 512
    jobs.sort()
    with zipfile.ZipFile(ZIP) as z, z.open(name) as src, open(raw, "wb") as dst:
        at = 0
        for off, size, at_part in jobs:
            if off < at:
                sys.exit("extents overlap: not an image this tool was written for")
            while at < off:  # skip forward
                skipped = len(src.read(min(off - at, 1 << 22)))
                if not skipped:
                    sys.exit("system.img ended early")
                at += skipped
            dst.seek(at_part)
            left = size
            while left:
                chunk = src.read(min(left, 1 << 22))
                if not chunk:
                    sys.exit("system.img ended early")
                dst.write(chunk)
                left -= len(chunk)
                at += len(chunk)


def fs_type(raw):
    with open(raw, "rb") as f:
        f.seek(1024)
        if f.read(4) == bytes.fromhex("e2e1f5e0"):
            return "erofs"
        f.seek(1080)
        if f.read(2) == bytes.fromhex("53ef"):
            return "ext4"
    return "unknown"


def ls(raw, kind, path):
    """(name, size, is_dir) entries of a folder."""
    if kind == "ext4":
        r = subprocess.run(["debugfs", "-R", f"ls -p {path}", raw], capture_output=True, text=True)
        out = []
        for line in r.stdout.splitlines():  # /inode/mode/uid/gid/name/size/ (size empty for folders)
            f = line.split("/")
            if len(f) >= 7 and f[5] not in (".", ".."):
                out.append((f[5], int(f[6] or 0), f[2].startswith("04")))
        return out
    r = subprocess.run(["dump.erofs", "--ls", f"--path={path}", raw], capture_output=True, text=True)
    out = []
    for line in r.stdout.splitlines()[1:]:  # NID TYPE FILENAME
        f = line.split()
        if len(f) >= 3 and f[2] not in (".", ".."):
            out.append((f[2], 0, f[1] == "2"))
    return out


def copy_dir(raw, kind, path, dest):
    os.makedirs(dest, exist_ok=True)
    if kind == "ext4":
        subprocess.run(["debugfs", "-R", f"rdump {path} {dest}", raw],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    else:  # EROFS: whole partition once, then pick (fsck.erofs has no path filter)
        full = raw + ".d"
        if not os.path.isdir(full):
            subprocess.check_call(["fsck.erofs", f"--extract={full}", raw], stdout=subprocess.DEVNULL)
        subprocess.check_call(["cp", "-r", full + path, dest])


def main():
    os.makedirs(WORK, exist_ok=True)
    with zipfile.ZipFile(ZIP) as z:
        name = next(n for n in z.namelist() if n.endswith("/system.img"))
    img = head(name, 64 << 20)
    super_base, lp = None, None
    for start, _size in E.gpt_partitions(img):
        lp = E.lp_extents(img, start)
        if lp:
            super_base = start
            break
    os.remove(img)
    if not lp:
        sys.exit("no super partition (LP metadata) in the first 64 MiB of system.img")
    print("partitions in the super:", ", ".join(f"{p} ({sum(c for _, c in e) * 512 >> 20} MiB)"
                                                for p, e in sorted(lp.items())), flush=True)
    os.makedirs(os.path.join(OUT, "apps"), exist_ok=True)
    with open(os.path.join(OUT, "listing.txt"), "w") as listing:
        for part in PARTS:
            if part not in lp:
                listing.write(f"== {part}: not in the super\n")
                continue
            raw = os.path.join(WORK, part + ".img")
            copy_partition(name, super_base, lp[part], raw)
            kind = fs_type(raw)
            print(f"{part}: {kind}", flush=True)
            listing.write(f"== {part} ({kind})\n")
            for folder in LIST[part]:
                entries = ls(raw, kind, folder)
                listing.write(f"-- {folder}: {len(entries)} entries\n")
                for n, size, is_dir in sorted(entries):
                    listing.write(f"   {n}{'/' if is_dir else ''} {'' if is_dir else size}\n")
                    if is_dir and n in WANT and folder.rsplit("/", 1)[-1] in ("priv-app", "app"):
                        copy_dir(raw, kind, f"{folder}/{n}", os.path.join(OUT, "apps", part))
            os.remove(raw)
            if os.path.isdir(raw + ".d"):
                subprocess.check_call(["rm", "-rf", raw + ".d"])
    print("done", flush=True)


if __name__ == "__main__":
    main()
