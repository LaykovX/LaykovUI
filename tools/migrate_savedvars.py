#!/usr/bin/env python3
"""LaykovUI settings split (run ONCE, with the game CLOSED).

LaykovUI is now three addons: LaykovUI, Laykov_Frames (Compact Raid Frames) and Laykov_Sarena (sArena Reloaded). Saved variables
files are named after the addon, so the settings of the old addons / of the short-lived merged LaykovUI must be copied over:

  sArena_ReloadedDB, sArena_ErrLog   (account)   -> WTF/Account/<acc>/SavedVariables/Laykov_Sarena.lua
  CompactRaidFrameDB                (character) -> WTF/Account/<acc>/<realm>/<char>/SavedVariables/Laykov_Frames.lua

Sources, per folder: LaykovUI.lua (merged version), sArena_Reloaded.lua / LaykovUI_Compact.lua and their *.migrated copies.
The variables are cut out of LaykovUI.lua (a backup is kept as LaykovUI.lua.presplit). A target file that already exists is
never overwritten.

Usage:  python migrate_savedvars.py "C:\\World of Warcraft\\World of Warcraft 3.3.5a\\WTF"
"""
import os
import re
import shutil
import sys

DEFAULT_WTF = r"C:\World of Warcraft\World of Warcraft 3.3.5a\WTF"

# variable -> target file
TARGET = {
    "sArena_ReloadedDB": "Laykov_Sarena.lua",
    "sArena_ErrLog": "Laykov_Sarena.lua",
    "CompactRaidFrameDB": "Laykov_Frames.lua",
}
SOURCES = ("sArena_Reloaded.lua.migrated", "LaykovUI_Compact.lua.migrated", "sArena_Reloaded.lua", "LaykovUI_Compact.lua",
           "LaykovUI.lua")  # oldest first: the last one found wins
START = re.compile(r"^([A-Za-z_]\w*)\s*=")


def blocks(text):
    """Split a saved variables file into [(name, text)], one entry per top level assignment."""
    out = []
    name, buf = None, []
    for line in text.splitlines(keepends=True):
        m = START.match(line)
        if m:
            if name is not None:
                out.append((name, "".join(buf)))
            name, buf = m.group(1), [line]
        elif name is not None:
            buf.append(line)
    if name is not None:
        out.append((name, "".join(buf)))
    return out


def read(path):
    with open(path, encoding="utf8", errors="replace", newline="") as f:
        return f.read()


def main():
    wtf = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_WTF
    acc_root = os.path.join(wtf, "Account")
    if not os.path.isdir(acc_root):
        print("WTF/Account not found:", acc_root)
        return 1
    done = 0
    for root, _dirs, files in os.walk(acc_root):
        if os.path.basename(root) != "SavedVariables":
            continue
        found = {}  # variable -> text (the last one found wins)
        for src in SOURCES:
            if src in files:
                for name, txt in blocks(read(os.path.join(root, src))):
                    if name in TARGET and txt.strip():
                        found[name] = txt
        per_target = {}
        for name, txt in found.items():
            per_target.setdefault(TARGET[name], []).append(txt if txt.endswith("\n") else txt + "\n")
        for tfile, parts in per_target.items():
            tpath = os.path.join(root, tfile)
            if os.path.exists(tpath):
                print("skip (exists):", tpath)
                continue
            with open(tpath, "w", encoding="utf8", newline="") as f:
                f.write("".join(parts))
            print("wrote", tpath)
            done += 1
        # cut the variables out of the merged LaykovUI.lua
        merged = os.path.join(root, "LaykovUI.lua")
        if os.path.exists(merged) and found:
            keep = [txt for name, txt in blocks(read(merged)) if name not in TARGET]
            if not os.path.exists(merged + ".presplit"):
                shutil.copy2(merged, merged + ".presplit")
            with open(merged, "w", encoding="utf8", newline="") as f:
                f.write("".join(keep))
    print("done:", done, "file(s) written")
    return 0


if __name__ == "__main__":
    sys.exit(main())
