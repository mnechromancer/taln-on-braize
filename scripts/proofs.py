#!/usr/bin/env python3
"""Before and after pictures for the /shots pane. Standard library only, read-only on the repo.

  proofs.py snap  --repo PATH --dir OUT_DIR [--store DIR]   keep the pictures now in OUT_DIR as "before"
  proofs.py pairs --repo PATH [--store DIR] [--thumb 480]   print JSON: every picture that changed

A pair comes from one of two places:
  shot  a picture written into a snapped folder since the snap (before = the snapped copy)
  git   a picture git reports modified or untracked (before = the HEAD version)

Each side gets a small PNG thumbnail (the pane may hold 2 MiB of pictures at most) and the pair gets the share
of thumbnail pixels that differ. Thumbnails are only made for plain 8-bit PNGs; anything else is listed with
its file path alone.
"""
import argparse
import hashlib
import json
import os
import shutil
import struct
import subprocess
import sys
import time
import zlib
from pathlib import Path

sys.dont_write_bytecode = True
IMAGES = {".png", ".jpg", ".jpeg", ".webp"}
MAX_FILES = 200
MAX_BYTES = 16 * 1024 * 1024
MAX_PIXELS = 4096 * 2304
MAX_PAIRS = 24
BUDGET_S = 90  # thumbnails stop being made after this long; later pairs are listed without
CHANNELS = {0: 1, 2: 3, 4: 2, 6: 4}


def low_priority():
    try:
        if os.name == "nt":
            import ctypes
            from ctypes import wintypes
            k = ctypes.WinDLL("kernel32", use_last_error=True)
            k.GetCurrentProcess.restype = wintypes.HANDLE
            k.SetPriorityClass.argtypes = [wintypes.HANDLE, wintypes.DWORD]
            k.SetPriorityClass(k.GetCurrentProcess(), 0x00004000)  # BELOW_NORMAL
        else:
            os.nice(10)
    except Exception:
        pass


def git(repo, *args, binary=False):
    try:
        run = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, stdin=subprocess.DEVNULL, timeout=20)
    except (OSError, subprocess.SubprocessError):
        return None
    if run.returncode != 0:
        return None
    return run.stdout if binary else run.stdout.decode("utf-8", "replace")


def toplevel(path):
    top = git(path, "rev-parse", "--show-toplevel")
    return Path(top.strip()) if top and top.strip() else Path(path)


def default_store():
    data = os.environ.get("CLAUDE_PLUGIN_DATA")
    return str(Path(data) / "proofs") if data else str(Path.home() / ".claude" / "plugins" / "data" / "gametools-proofs")


def tidy(store, days=14):
    """Old thumbnails and HEAD copies go; the snapped "before" pictures stay until the next snap."""
    cutoff = time.time() - days * 86400
    for sub in ("thumb", "git"):
        folder = Path(store) / sub
        if not folder.is_dir():
            continue
        for f in folder.iterdir():
            try:
                if f.is_file() and f.stat().st_mtime < cutoff:
                    f.unlink()
            except OSError:
                pass


def key(text):
    return hashlib.sha1(str(text).lower().replace("\\", "/").encode()).hexdigest()[:12]


# ---- PNG ----------------------------------------------------------------------------------------------------

def png_read(data):
    """(width, height, channels, rows) of a plain 8-bit PNG, rows being bytes of width*channels; else None."""
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    pos, idat, head = 8, [], None
    while pos + 8 <= len(data):
        size, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + size]
        pos += 12 + size
        if kind == b"IHDR":
            head = struct.unpack(">IIBBBBB", body)
        elif kind == b"IDAT":
            idat.append(body)
        elif kind == b"IEND":
            break
    if not head:
        return None
    w, h, depth, colour, _, _, interlace = head
    if depth != 8 or colour not in CHANNELS or interlace or w * h > MAX_PIXELS or not w or not h:
        return None
    n = CHANNELS[colour]
    stride = w * n
    raw = zlib.decompress(b"".join(idat))
    if len(raw) < (stride + 1) * h:
        return None
    rows, prev = [], bytearray(stride)
    for y in range(h):
        at = y * (stride + 1)
        kind = raw[at]
        line = bytearray(raw[at + 1:at + 1 + stride])
        if kind == 1:
            for i in range(n, stride):
                line[i] = (line[i] + line[i - n]) & 255
        elif kind == 2:
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 255
        elif kind == 3:
            for i in range(n):
                line[i] = (line[i] + (prev[i] >> 1)) & 255
            for i in range(n, stride):
                line[i] = (line[i] + ((line[i - n] + prev[i]) >> 1)) & 255
        elif kind == 4:
            for i in range(n):
                line[i] = (line[i] + prev[i]) & 255
            for i in range(n, stride):
                a, b, c = line[i - n], prev[i], prev[i - n]
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        elif kind != 0:
            return None
        rows.append(line)
        prev = line
    return w, h, n, rows


def png_write(w, h, n, rows):
    colour = {1: 0, 3: 2, 2: 4, 4: 6}[n]

    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

    raw = b"".join(b"\x00" + bytes(r) for r in rows)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, colour, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def shrink(w, h, n, rows, limit):
    """Nearest-neighbour copy at most `limit` pixels wide."""
    if w <= limit:
        return w, h, n, rows
    tw = limit
    th = max(1, round(h * tw / w))
    xs = [min(w - 1, int((x + 0.5) * w / tw)) * n for x in range(tw)]
    out = []
    for y in range(th):
        src = rows[min(h - 1, int((y + 0.5) * h / th))]
        line = bytearray(tw * n)
        for i, x in enumerate(xs):
            line[i * n:i * n + n] = src[x:x + n]
        out.append(line)
    return tw, th, n, out


def changed_share(a, b):
    """Percent of pixels that differ by more than a hair, or None when the two are not the same shape."""
    if not a or not b or a[:3] != b[:3]:
        return None
    w, h, n, ra = a
    rb = b[3]
    differ = 0
    for y in range(h):
        la, lb = ra[y], rb[y]
        if la == lb:
            continue
        for x in range(0, w * n, n):
            for c in range(n):
                if abs(la[x + c] - lb[x + c]) > 8:
                    differ += 1
                    break
    return round(100.0 * differ / (w * h), 2)


class Thumbs:
    def __init__(self, store, limit):
        self.dir = Path(store) / "thumb"
        self.limit = limit
        self.deadline = time.time() + BUDGET_S

    def side(self, path):
        """What the pane needs to know about one picture file, with its thumbnail when one could be made."""
        path = Path(path)
        try:
            data = path.read_bytes() if path.stat().st_size <= MAX_BYTES else None
        except OSError:
            return None, None
        info = {"file": str(path), "bytes": path.stat().st_size, "thumb": None, "w": None, "h": None}
        if data is None:
            return info, None
        info["sha"] = hashlib.sha1(data).hexdigest()
        if data[:8] == b"\x89PNG\r\n\x1a\n" and len(data) >= 24:
            info["w"], info["h"] = struct.unpack(">II", data[16:24])
        small = None
        if path.suffix.lower() == ".png" and time.time() < self.deadline:
            try:
                full = png_read(data)
                if full:
                    small = shrink(*full, self.limit)
                    self.dir.mkdir(parents=True, exist_ok=True)
                    thumb = self.dir / f"{info['sha'][:16]}-{self.limit}.png"
                    if not thumb.exists():
                        thumb.write_bytes(png_write(*small))
                    info["thumb"] = str(thumb)
                    info["tw"], info["th"] = small[0], small[1]
            except (zlib.error, struct.error, OSError, ValueError, IndexError) as err:
                print(f"proofs: no thumbnail for {path.name}: {err}", file=sys.stderr)
        return info, small


# ---- commands -----------------------------------------------------------------------------------------------

def pictures(folder):
    found = []
    for p in sorted(Path(folder).rglob("*")):
        if p.suffix.lower() in IMAGES and p.is_file():
            found.append(p)
            if len(found) >= MAX_FILES:
                break
    return found


def snap(args):
    root = toplevel(args.repo)
    out = (root / args.dir).resolve()
    store = Path(args.store)
    keep = store / "before" / key(out)
    shutil.rmtree(keep, ignore_errors=True)
    kept = 0
    for p in pictures(out) if out.is_dir() else []:
        try:
            if p.stat().st_size > MAX_BYTES:
                continue
            dest = keep / p.relative_to(out)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(p, dest)
            kept += 1
        except OSError:
            continue
    snaps_file = store / "snaps.json"
    try:
        snaps = json.loads(snaps_file.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        snaps = {}
    snaps[key(out)] = {"dir": str(out), "repo": str(root), "at": time.time() - 1}
    store.mkdir(parents=True, exist_ok=True)
    snaps_file.write_text(json.dumps(snaps, indent=1), encoding="utf-8")
    print(json.dumps({"kept": kept, "dir": str(out)}))


def pairs(args):
    root = toplevel(args.repo)
    store = Path(args.store)
    tidy(store)
    thumbs = Thumbs(store, args.thumb)
    found, seen = [], set()

    def add(source, shown, after_path, before_path):
        if len(found) >= MAX_PAIRS or str(after_path) in seen:
            return
        seen.add(str(after_path))
        after, after_small = thumbs.side(after_path)
        if not after:
            return
        before, before_small = thumbs.side(before_path) if before_path else (None, None)
        if before and before.get("sha") and before.get("sha") == after.get("sha"):
            state, share = "same", 0.0
        elif not before:
            state, share = "new", None
        else:
            share = changed_share(before_small, after_small)
            state = "resized" if (before["w"], before["h"]) != (after["w"], after["h"]) and before["w"] else "changed"
        found.append({"path": shown, "source": source, "state": state, "changed": share, "before": before,
                      "after": after, "at": Path(after_path).stat().st_mtime})

    try:
        snaps = json.loads((store / "snaps.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        snaps = {}
    for k, s in snaps.items():
        out = Path(s.get("dir", ""))
        if not out.is_dir() or Path(s.get("repo", "")) != root:
            continue
        fresh = [p for p in pictures(out) if p.stat().st_mtime >= s.get("at", 0)]
        for p in sorted(fresh, key=lambda p: -p.stat().st_mtime):
            old = store / "before" / k / p.relative_to(out)
            try:
                shown = str(p.relative_to(root)).replace("\\", "/")
            except ValueError:
                shown = str(p)
            add("shot", shown, p, old if old.is_file() else None)

    status = git(root, "status", "--porcelain", "-z", "--untracked-files=all") or ""
    for entry in status.split("\0"):
        if len(entry) < 4 or Path(entry[3:]).suffix.lower() not in IMAGES:
            continue
        code, rel = entry[:2], entry[3:]
        path = root / rel
        if not path.is_file() or "D" in code:
            continue
        old = None
        if code != "??" and "A" not in code:
            blob = git(root, "show", f"HEAD:{rel}", binary=True)
            if blob and len(blob) <= MAX_BYTES:
                old = store / "git" / f"{key(root / rel)}-{hashlib.sha1(blob).hexdigest()[:12]}{path.suffix.lower()}"
                old.parent.mkdir(parents=True, exist_ok=True)
                if not old.exists():
                    old.write_bytes(blob)
        add("git", rel, path, old)

    found.sort(key=lambda x: (x["state"] == "same", -x["at"]))
    print(json.dumps({"at": time.time(), "repo": str(root), "os": os.name, "pairs": found}))


def main():
    ap = argparse.ArgumentParser(description="before/after pictures for the /shots pane")
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("snap")
    s.add_argument("--dir", required=True)
    p = sub.add_parser("pairs")
    p.add_argument("--thumb", type=int, default=480)
    for x in (s, p):
        x.add_argument("--repo", default=".")
        x.add_argument("--store", default=default_store())
    args = ap.parse_args()
    low_priority()
    try:
        (snap if args.cmd == "snap" else pairs)(args)
    except Exception as err:  # never break the session: say why, in the shape the pane reads
        print(json.dumps({"error": f"{type(err).__name__}: {err}", "pairs": []}))


if __name__ == "__main__":
    main()
