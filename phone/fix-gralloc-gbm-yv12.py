#!/usr/bin/env python3
"""Fixes YV12 video buffers in redroid's prebuilt gralloc.gbm.so (x86_64).

    python3 -I fix-gralloc-gbm-yv12.py <path to gralloc.gbm.so>

redroid ships gralloc.gbm.so (gbm_gralloc, MIT licence) as a prebuilt in
device/redroid-prebuilts. For YV12 buffers it reports the image width as the luma pitch
instead of the buffer's real stride, so the software video decoders (Codec2, which
Verone Phone uses since it became 64-bit only) write every row slightly shifted and video
shows green stripes (Intel/Mesa) or fails to import (AMD). Root cause and these three
same-length binary changes: redroid-doc issue #942 by fogelmanjg; source fix proposed as
remote-android/gbm_gralloc#2. Verified on Verone Phone 16 on 2026-12-01 (YouTube).

The script checks every original byte and the context before each change, does nothing
if the file is already fixed, and refuses any other file.
"""
import sys

PATCHES = [
    # gralloc_gbm_bo_create, YV12: bo width = ALIGN(w, 512) / 2
    (0x5673, "817c241859563132751b",
     "4989f64489e0c1e81f4401e0d1f84489ead1ea4101d54189c4eb03",
     "4989f64181c4ff01000041c1ec0941c1e4084489ead1ea4101d590"),
    # gralloc_gbm_handle_register, YV12: importer width = stride / 2
    (0x54f0, "4181f8595631327510",
     "d1e9894c241089f9d1e901f9894c2414",
     "8b4828d1e9894c2410d1ef017c241490"),
    # gralloc_gbm_bo_lock_ycbcr, YV12: ystride = the handle's stride (0x28), not width (0x18)
    (0x5b33, "31c04883c4105bc348634b", "18", "28"),
]


def main(path: str) -> int:
    data = bytearray(open(path, "rb").read())
    state = []
    for off, ctx, orig, new in PATCHES:
        o, n, c = bytes.fromhex(orig), bytes.fromhex(new), bytes.fromhex(ctx)
        if c not in data[max(0, off - len(c) - 16):off]:
            print(f"{path}: context not found before {off:#x}; not this file, nothing changed")
            return 1
        here = bytes(data[off:off + len(o)])
        state.append("orig" if here == o else "fixed" if here == n else "other")
    if all(s == "fixed" for s in state):
        print(f"{path}: already fixed")
        return 0
    if any(s != "orig" for s in state):
        print(f"{path}: unexpected bytes {state}; nothing changed")
        return 1
    for off, _, orig, new in PATCHES:
        data[off:off + len(bytes.fromhex(new))] = bytes.fromhex(new)
    open(path, "wb").write(data)
    print(f"{path}: YV12 fix applied")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
