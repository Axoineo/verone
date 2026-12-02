#!/usr/bin/env python3
"""Verone's file list for the translator in Google's Android 16 QPR2 SDK image
(x86_64-36.1_r04.zip), run with the vendored extractor (vendor/ndk-extract.py, from
fogelmanjg/redroid-ndk-translation, Apache-2.0, unchanged) mounted next to it as
/tool/extract.py.

Why a QPR2 translator: Verone Phone is LineageOS 23.2, i.e. Android 16 QPR2, whose bionic
added `stack_bottom` to pthread_internal_t. The guest linker of the native bridge reads
`bionic_tls` from the host's thread record at a fixed offset: 0x2f8 in the Android 15 and
16.0 translators (a crash on Verone Phone), 0x300 in this one (docs/assumptions.md, A-32).

The vendored list matches the Android 15 image. The 36.1 image has no
system/etc/cpuinfo.arm64.txt and adds a proxy for libm; everything else, including what
is left out on purpose (the binfmt_misc registration, which would reach the host kernel
from a privileged container, and the program runner), is unchanged.
"""
import sys

sys.path.insert(0, "/tool")
import extract as E  # noqa: E402  (the vendored extractor)

E.PROFILE["files"] = [f for f in E.ARM_FILES if f != "system/etc/cpuinfo.arm64.txt"] + [
    "system/lib64/libndk_translation_proxy_libm.so"]
E.PROFILE["nombre"] = "ARM64 translation, ndk_translation (Android 16 QPR2 SDK system image)"

if __name__ == "__main__":
    E.main()
