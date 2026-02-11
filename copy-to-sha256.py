#!/usr/bin/env python3

import os
import logging
import stat
import argparse
import hashlib
import shutil
import tarfile
import sys

HASH_LENGTH = 8


def hash_file(filename) -> str:
    with open(filename, "rb", buffering=0) as f:
        return hash_fileobj(f)


def hash_fileobj(f) -> str:
    h = hashlib.sha256()
    for b in iter(lambda: f.read(128 * 1024), b""):
        h.update(b)
    return h.hexdigest()


def main():
    logging.basicConfig(format="%(message)s")
    logger = logging.getLogger("copy")
    logger.setLevel(logging.DEBUG)

    parser = argparse.ArgumentParser(
        description="Copy files into sha256-named blobs (optionally zstd compressed)",
        formatter_class=argparse.RawTextHelpFormatter,
    )
    parser.add_argument("from_path", metavar="from", help="Source directory or tar file")
    parser.add_argument("to_path", metavar="to", help="Destination directory")
    parser.add_argument("--zstd", action="store_true", help="Use Zstandard compression")

    args = parser.parse_args()

    from_path = os.path.normpath(args.from_path)
    to_path = os.path.normpath(args.to_path)

    os.makedirs(to_path, exist_ok=True)

    # Always use external zstandard package
    zstd_module = None
    if args.zstd:
        try:
            import zstandard as zstd
            zstd_module = zstd
        except ImportError:
            print("Error: zstandard module required when using --zstd flag")
            print("Install with: pip install zstandard")
            sys.exit(1)

    if os.path.isfile(from_path):
        with tarfile.open(from_path, "r") as tar:
            handle_tar(logger, tar, to_path, args.zstd, zstd_module)
    else:
        handle_dir(logger, from_path, to_path, args.zstd, zstd_module)


def handle_dir(logger, from_path: str, to_path: str, use_compression: bool, zstd_module):
    def onerror(oserror):
        logger.warning(oserror)

    for dirpath, dirnames, filenames in os.walk(from_path, onerror=onerror):
        for filename in filenames:
            absname = os.path.join(dirpath, filename)
            st = os.lstat(absname)
            mode = st.st_mode

            if (
                stat.S_ISLNK(mode)
                or stat.S_ISCHR(mode)
                or stat.S_ISBLK(mode)
                or stat.S_ISFIFO(mode)
                or stat.S_ISSOCK(mode)
            ):
                continue

            file_hash = hash_file(absname)
            out_name = file_hash[:HASH_LENGTH] + (".bin.zst" if use_compression else ".bin")
            to_abs = os.path.join(to_path, out_name)

            if os.path.exists(to_abs):
                logger.info(f"Exists, skipped {to_abs} ({absname})")
                continue

            if use_compression:
                logger.info(f"Compressing {absname} -> {to_abs}")
                cctx = zstd_module.ZstdCompressor(level=19)
                with open(absname, "rb") as src, open(to_abs, "wb") as dst:
                    cctx.copy_stream(src, dst)
            else:
                logger.info(f"cp {absname} {to_abs}")
                shutil.copyfile(absname, to_abs)


def handle_tar(logger, tar, to_path: str, use_compression: bool, zstd_module):
    for member in tar.getmembers():
        if not (member.isfile() or member.islnk()):
            continue

        f = tar.extractfile(member)
        if f is None:
            continue

        file_hash = hash_fileobj(f)
        out_name = file_hash[:HASH_LENGTH] + (".bin.zst" if use_compression else ".bin")
        to_abs = os.path.join(to_path, out_name)

        if os.path.exists(to_abs):
            logger.info(f"Exists, skipped {to_abs} ({member.name})")
            f.close()
            continue

        f.seek(0)

        if use_compression:
            logger.info(f"Extracted and compressing {to_abs} ({member.name})")
            cctx = zstd_module.ZstdCompressor(level=19)
            with open(to_abs, "wb") as dst:
                cctx.copy_stream(f, dst)
        else:
            logger.info(f"Extracted {to_abs} ({member.name})")
            with open(to_abs, "wb") as dst:
                shutil.copyfileobj(f, dst)

        f.close()


if __name__ == "__main__":
    main()

