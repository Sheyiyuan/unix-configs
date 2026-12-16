#!/usr/bin/env python3
"""Generate NotoColorEmoji-NoAsciiDigits.ttf without external dependencies.

Removes bare ASCII keycap base codepoints (#, *, 0-9) from cmap format 12
subtables so browsers/Chromium do not render plain digits as full-width emoji
bases, while preserving all emoji and variation sequences.
"""

from __future__ import annotations

import argparse
import math
import os
import struct
import sys

STRIP_CODEPOINTS = frozenset({0x0023, 0x002A, *range(0x0030, 0x003A)})


def sfnt_checksum(data: bytes) -> int:
    pad = (-len(data)) % 4
    padded = data + (b"\x00" * pad)
    total = sum(struct.unpack(f">{len(padded) // 4}I", padded))
    return total & 0xFFFFFFFF


def patch_cmap_format12(subtable: bytes, strip: frozenset[int]) -> bytes:
    fmt, reserved, length, language, n_groups = struct.unpack(">HHIII", subtable[:16])
    if fmt != 12:
        raise ValueError(f"Expected cmap format 12, got {fmt}")

    new_groups: list[tuple[int, int, int]] = []
    for i in range(n_groups):
        off = 16 + i * 12
        start_c, end_c, start_gid = struct.unpack(">III", subtable[off : off + 12])
        cur_start: int | None = None
        cur_gid = 0
        for cp in range(start_c, end_c + 1):
            gid = start_gid + (cp - start_c)
            if cp in strip:
                if cur_start is not None:
                    new_groups.append((cur_start, cp - 1, cur_gid))
                    cur_start = None
            else:
                if cur_start is None:
                    cur_start = cp
                    cur_gid = gid
        if cur_start is not None:
            new_groups.append((cur_start, end_c, cur_gid))

    body = b"".join(struct.pack(">III", s, e, g) for s, e, g in new_groups)
    new_len = 16 + len(body)
    return struct.pack(">HHIII", 12, reserved, new_len, language, len(new_groups)) + body


def patch_cmap_table(cmap: bytes, strip: frozenset[int]) -> bytes:
    version, n_sub = struct.unpack(">HH", cmap[:4])
    records: list[tuple[int, int, int]] = []
    for i in range(n_sub):
        rec_off = 4 + i * 8
        pid, eid, sub_off = struct.unpack(">HHI", cmap[rec_off : rec_off + 8])
        records.append((pid, eid, sub_off))

    unique_offsets = sorted({off for _, _, off in records})
    offset_to_new: dict[int, bytes] = {}
    for idx, off in enumerate(unique_offsets):
        end = unique_offsets[idx + 1] if idx + 1 < len(unique_offsets) else len(cmap)
        raw = cmap[off:end]
        fmt = struct.unpack(">H", raw[:2])[0]
        if fmt == 12:
            sub_len = struct.unpack(">I", raw[4:8])[0]
            offset_to_new[off] = patch_cmap_format12(raw[:sub_len], strip)
        else:
            offset_to_new[off] = raw

    header_len = 4 + n_sub * 8
    new_offsets: dict[int, int] = {}
    cursor = header_len
    chunks: list[bytes] = []
    for off in unique_offsets:
        new_offsets[off] = cursor
        chunk = offset_to_new[off]
        chunks.append(chunk)
        cursor += len(chunk)

    out_records = b"".join(
        struct.pack(">HHI", pid, eid, new_offsets[off]) for pid, eid, off in records
    )
    return struct.pack(">HH", version, n_sub) + out_records + b"".join(chunks)


def patch_sfnt(src: bytes, strip: frozenset[int]) -> bytes:
    sfnt_ver, num_tables = struct.unpack(">IH", src[:6])
    tables: dict[bytes, bytes] = {}
    table_order: list[bytes] = []

    for i in range(num_tables):
        rec_off = 12 + i * 16
        tag, _csum, toff, tlen = struct.unpack(">4sIII", src[rec_off : rec_off + 16])
        tables[tag] = src[toff : toff + tlen]
        table_order.append(tag)

    if b"cmap" not in tables or b"head" not in tables:
        raise ValueError("Source font is missing required cmap or head table")

    tables[b"cmap"] = patch_cmap_table(tables[b"cmap"], strip)

    head = bytearray(tables[b"head"])
    struct.pack_into(">I", head, 8, 0)  # zero checkSumAdjustment before hashing
    tables[b"head"] = bytes(head)

    sorted_tags = sorted(table_order)
    max_pow2 = 1 << int(math.floor(math.log2(num_tables)))
    search_range = max_pow2 * 16
    entry_selector = int(math.log2(max_pow2))
    range_shift = num_tables * 16 - search_range

    header = struct.pack(
        ">IHHHH", sfnt_ver, num_tables, search_range, entry_selector, range_shift
    )

    data_offset = 12 + num_tables * 16
    records_buf = bytearray()
    table_blobs: list[bytes] = []
    head_file_offset = 0

    for tag in sorted_tags:
        blob = tables[tag]
        csum = sfnt_checksum(blob)
        pad = (-len(blob)) % 4
        if tag == b"head":
            head_file_offset = data_offset
        records_buf += struct.pack(">4sIII", tag, csum, data_offset, len(blob))
        table_blobs.append(blob + (b"\x00" * pad))
        data_offset += len(blob) + pad

    out = bytearray(header + records_buf + b"".join(table_blobs))
    whole_csum = sfnt_checksum(bytes(out))
    adjustment = (0xB1B0AFBA - whole_csum) & 0xFFFFFFFF
    struct.pack_into(">I", out, head_file_offset + 8, adjustment)
    return bytes(out)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Strip ASCII digits/#/* from NotoColorEmoji.ttf"
    )
    parser.add_argument(
        "src",
        nargs="?",
        default="/usr/share/fonts/noto/NotoColorEmoji.ttf",
        help="Path to original NotoColorEmoji.ttf",
    )
    parser.add_argument(
        "dst",
        nargs="?",
        default=os.path.expanduser(
            "~/.local/share/fonts/NotoColorEmoji-NoAsciiDigits.ttf"
        ),
        help="Destination path for patched font",
    )
    args = parser.parse_args()

    if not os.path.isfile(args.src):
        print(f"错误: 未找到源字体 {args.src}", file=sys.stderr)
        return 1

    with open(args.src, "rb") as f:
        src_data = f.read()

    patched = patch_sfnt(src_data, STRIP_CODEPOINTS)

    os.makedirs(os.path.dirname(os.path.abspath(args.dst)), exist_ok=True)
    tmp_path = args.dst + ".tmp"
    with open(tmp_path, "wb") as f:
        f.write(patched)
    os.replace(tmp_path, args.dst)

    print(f"已生成: {args.dst} (移除 {len(STRIP_CODEPOINTS)} 个 ASCII 底座码位)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
