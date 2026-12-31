#!/usr/bin/env python3
"""
Redmi 10X 5G (atom) Android Boot Image v2 无损重打包脚本（零外部依赖，支持 macOS / Linux）

作用：
  基于纯净原厂 stock_boot.img，仅替换其中的 kernel (Image.gz)，
  完整保留原厂 ramdisk、dtb、加载地址、cmdline 与 header v2 结构，
  并重新计算 Android Boot Header 的 SHA1 校验和，产出可直接 `fastboot flash boot` 的镜像。

用法：
  python3 scripts/repack_boot.py \
      --stock backup/partitions/stock_boot.img \
      --kernel path/to/Image.gz \
      --output out/atom_sukisu_boot.img
"""

import argparse
import hashlib
import os
import struct
import sys


BOOT_MAGIC = b"ANDROID!"
GZIP_MAGIC = b"\x1f\x8b"


def align_up(value: int, page_size: int) -> int:
    return ((value + page_size - 1) // page_size) * page_size


def pad_to_page(blob: bytes, page_size: int) -> bytes:
    rem = len(blob) % page_size
    return blob if rem == 0 else blob + b"\x00" * (page_size - rem)


def parse_boot_v2(data: bytes) -> dict:
    if len(data) < 1660 or data[:8] != BOOT_MAGIC:
        raise ValueError("Invalid Android boot image (missing ANDROID! magic)")

    (
        ksize,
        kaddr,
        rsize,
        raddr,
        ssize,
        saddr,
        tags_addr,
        page_size,
        header_version,
        os_version,
    ) = struct.unpack("<10I", data[8:48])

    if header_version != 2:
        raise ValueError(f"Expected boot header_version=2, got {header_version}")

    rec_dtbo_size, rec_dtbo_off, header_size = struct.unpack("<IQI", data[1632:1648])
    dtb_size, dtb_addr = struct.unpack("<IQ", data[1648:1660])

    k_off = page_size
    r_off = k_off + align_up(ksize, page_size)
    s_off = r_off + align_up(rsize, page_size)
    dtbo_off = s_off + align_up(ssize, page_size)
    dtb_off = dtbo_off + align_up(rec_dtbo_size, page_size)
    payload_end = dtb_off + align_up(dtb_size, page_size)

    if payload_end > len(data):
        raise ValueError(f"Truncated boot image: payload_end={payload_end} > len={len(data)}")

    return {
        "header_raw": bytearray(data[:page_size]),
        "ksize": ksize,
        "kaddr": kaddr,
        "rsize": rsize,
        "raddr": raddr,
        "ssize": ssize,
        "saddr": saddr,
        "tags_addr": tags_addr,
        "page_size": page_size,
        "header_version": header_version,
        "os_version": os_version,
        "rec_dtbo_size": rec_dtbo_size,
        "rec_dtbo_off": rec_dtbo_off,
        "header_size": header_size,
        "dtb_size": dtb_size,
        "dtb_addr": dtb_addr,
        "kernel": data[k_off : k_off + ksize],
        "ramdisk": data[r_off : r_off + rsize],
        "second": data[s_off : s_off + ssize],
        "rec_dtbo": data[dtbo_off : dtbo_off + rec_dtbo_size],
        "dtb": data[dtb_off : dtb_off + dtb_size],
        "payload_end": payload_end,
    }


def compute_boot_v2_id(
    kernel: bytes, ramdisk: bytes, second: bytes, rec_dtbo: bytes, dtb: bytes
) -> bytes:
    h = hashlib.sha1()
    for blob in (kernel, ramdisk, second, rec_dtbo, dtb):
        h.update(blob)
        h.update(struct.pack("<I", len(blob)))
    return h.digest().ljust(32, b"\x00")


def repack_boot_v2(stock_data: bytes, new_kernel: bytes, max_size: int) -> bytes:
    info = parse_boot_v2(stock_data)
    psize = info["page_size"]

    if new_kernel[:2] != GZIP_MAGIC:
        print(
            "Warning: new kernel does not start with gzip magic (0x1f 0x8b). "
            "Redmi 10X 5G expects compressed Image.gz.",
            file=sys.stderr,
        )

    hdr = info["header_raw"]
    # Update kernel_size (bytes 8..12)
    struct.pack_into("<I", hdr, 8, len(new_kernel))
    # Recompute header ID (bytes 576..608)
    new_id = compute_boot_v2_id(
        new_kernel, info["ramdisk"], info["second"], info["rec_dtbo"], info["dtb"]
    )
    hdr[576:608] = new_id

    out = b"".join(
        [
            bytes(hdr),
            pad_to_page(new_kernel, psize),
            pad_to_page(info["ramdisk"], psize),
            pad_to_page(info["second"], psize),
            pad_to_page(info["rec_dtbo"], psize),
            pad_to_page(info["dtb"], psize),
        ]
    )

    if len(out) > max_size:
        raise ValueError(
            f"Repacked boot image ({len(out)} bytes) exceeds boot partition size ({max_size} bytes)!"
        )

    return out


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Repack Redmi 10X 5G (atom) boot.img (header v2) with a new Image.gz"
    )
    parser.add_argument(
        "--stock",
        default="backup/partitions/stock_boot.img",
        help="Path to clean stock boot.img (default: backup/partitions/stock_boot.img)",
    )
    parser.add_argument(
        "--kernel",
        required=True,
        help="Path to newly compiled Image.gz",
    )
    parser.add_argument(
        "--output",
        default="out/atom_sukisu_boot.img",
        help="Output boot image path (default: out/atom_sukisu_boot.img)",
    )
    args = parser.parse_args()

    with open(args.stock, "rb") as f:
        stock_data = f.read()
    with open(args.kernel, "rb") as f:
        new_kernel = f.read()

    # Use stock image size (64MB) as partition ceiling when available
    max_partition_size = max(len(stock_data), 64 * 1024 * 1024)
    repacked = repack_boot_v2(stock_data, new_kernel, max_partition_size)

    out_dir = os.path.dirname(os.path.abspath(args.output))
    os.makedirs(out_dir, exist_ok=True)
    with open(args.output, "wb") as f:
        f.write(repacked)

    sha256 = hashlib.sha256(repacked).hexdigest()
    print(f"[+] Stock boot:  {args.stock}")
    print(f"[+] New kernel:  {args.kernel} ({len(new_kernel) / 1024 / 1024:.2f} MB)")
    print(f"[+] Output boot: {args.output} ({len(repacked) / 1024 / 1024:.2f} MB)")
    print(f"[+] SHA256:      {sha256}")
    print(f"\nFlash command:\n  fastboot flash boot {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
