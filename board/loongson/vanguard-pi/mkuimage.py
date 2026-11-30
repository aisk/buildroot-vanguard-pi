#!/usr/bin/env python3
"""Wrap a gzip compressed kernel into a legacy U-Boot image (uImage).

Upstream mkimage has no LoongArch architecture. The vendor U-Boot of the
Loongson 2K0300 uses architecture number 27 for it, and stores load address
and entry point truncated to 32 bits.
"""

import argparse
import os
import struct
import time
import zlib

IH_MAGIC = 0x27051956
IH_OS_LINUX = 5
IH_ARCH_LOONGARCH = 27
IH_TYPE_KERNEL = 2
IH_COMP_GZIP = 1


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("-a", dest="load", type=lambda s: int(s, 0), required=True)
    p.add_argument("-e", dest="entry", type=lambda s: int(s, 0), required=True)
    p.add_argument("-n", dest="name", default="Linux")
    p.add_argument("data")
    p.add_argument("output")
    args = p.parse_args()

    with open(args.data, "rb") as f:
        data = f.read()
    stamp = int(os.environ.get("SOURCE_DATE_EPOCH", time.time()))
    name = args.name.encode()[:31].ljust(32, b"\0")

    def header(hcrc):
        return struct.pack(">7I4B32s", IH_MAGIC, hcrc, stamp, len(data),
                           args.load & 0xffffffff, args.entry & 0xffffffff,
                           zlib.crc32(data), IH_OS_LINUX, IH_ARCH_LOONGARCH,
                           IH_TYPE_KERNEL, IH_COMP_GZIP, name)

    with open(args.output, "wb") as f:
        f.write(header(zlib.crc32(header(0))))
        f.write(data)


if __name__ == "__main__":
    main()
