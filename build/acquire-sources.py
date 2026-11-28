#!/usr/bin/env python3
"""Fetch locked upstream archives; never infer trust from the download itself."""
import argparse
import hashlib
import json
import pathlib
import re
import shutil
import tarfile
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

def main():
    p = argparse.ArgumentParser()
    p.add_argument("lock", type=pathlib.Path)
    p.add_argument("destination", type=pathlib.Path)
    args = p.parse_args()
    entries = json.loads(args.lock.read_text())["sources"]
    if not entries:
        raise SystemExit("Source lock is empty")
    dest = args.destination.resolve()
    dest.mkdir(parents=True, exist_ok=True)
    seen = set()
    for item in entries:
        name, url, digest = (item[k] for k in ("name", "url", "sha256"))
        urls = [url, *item.get("mirrors", [])]
        if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9_-]*", name) or name in seen:
            raise ValueError("Invalid or duplicate source name")
        seen.add(name)
        if not urls or any(urllib.parse.urlsplit(candidate).scheme != "https" for candidate in urls) or not re.fullmatch(r"[0-9a-f]{64}", digest):
            raise ValueError("HTTPS and verified SHA-256 required")
        target = dest / name
        if target.exists() or target.is_symlink():
            raise FileExistsError(target)
        with tempfile.TemporaryDirectory(dir=dest) as tmp:
            tmp = pathlib.Path(tmp)
            archive = tmp / "source.tar"
            downloaded = False
            last_error = None
            for attempt in range(3):
                for candidate in urls:
                    try:
                        with urllib.request.urlopen(candidate, timeout=120) as response, archive.open("wb") as out:
                            if urllib.parse.urlsplit(response.geturl()).scheme != "https":
                                raise ValueError("Insecure redirect")
                            shutil.copyfileobj(response, out)
                        downloaded = True
                        break
                    except (urllib.error.URLError, TimeoutError, ConnectionError) as exc:
                        last_error = exc
                        print(f"Download failed for {name} from {candidate}: {exc}; trying next source", flush=True)
                if downloaded:
                    break
                time.sleep(2 ** (attempt + 1))
            if not downloaded:
                raise last_error
            with archive.open("rb") as f:
                actual = hashlib.file_digest(f, "sha256").hexdigest()
            if actual != digest:
                raise ValueError(f"Hash mismatch: {name}")
            unpack = tmp / "unpack"
            unpack.mkdir()
            with tarfile.open(archive, "r:*") as tar:
                tar.extractall(unpack, filter="data")
            children = list(unpack.iterdir())
            if len(children) != 1 or not children[0].is_dir() or children[0].is_symlink():
                raise ValueError("Expected one upstream source directory")
            children[0].rename(target)
        print(f"Verified and extracted {name}")

if __name__ == "__main__":
    main()
