#!/usr/bin/env python3
"""LaykovUI settings migration (run ONCE, with the game CLOSED).

Compact Raid Frames and sArena_Reloaded used to be separate addons (LaykovUI_Compact, sArena_Reloaded); they now live inside the
LaykovUI folder, so their saved settings must be moved into LaykovUI's saved variables files:

  WTF/Account/<account>/SavedVariables/sArena_Reloaded.lua            -> .../SavedVariables/LaykovUI.lua      (sArena_ReloadedDB)
  WTF/Account/<account>/<realm>/<char>/SavedVariables/LaykovUI_Compact.lua -> .../SavedVariables/LaykovUI.lua (CompactRaidFrameDB)

The old file is renamed to *.migrated afterwards, so running the script twice does nothing. A backup of every LaykovUI.lua
that is changed is kept as LaykovUI.lua.premigrate.

Usage:  python migrate_savedvars.py "C:\\World of Warcraft\\World of Warcraft 3.3.5a\\WTF"
"""
import os
import shutil
import sys

DEFAULT_WTF = r"C:\World of Warcraft\World of Warcraft 3.3.5a\WTF"


def move_into(old_path, new_path):
    with open(old_path, encoding="utf8", errors="replace", newline="") as f:
        old = f.read()
    if not old.strip():
        os.replace(old_path, old_path + ".migrated")
        return False
    new = ""
    if os.path.exists(new_path):
        with open(new_path, encoding="utf8", errors="replace", newline="") as f:
            new = f.read()
        if not os.path.exists(new_path + ".premigrate"):
            shutil.copy2(new_path, new_path + ".premigrate")
    if new and not new.endswith("\n"):
        new += "\n"
    # a later assignment of the same global wins when the game loads the file
    with open(new_path, "w", encoding="utf8", newline="") as f:
        f.write(new + old)
    os.replace(old_path, old_path + ".migrated")
    return True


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
        new_path = os.path.join(root, "LaykovUI.lua")
        for old_name in ("sArena_Reloaded.lua", "LaykovUI_Compact.lua"):
            if old_name in files:
                if move_into(os.path.join(root, old_name), new_path):
                    done += 1
                    print("moved", os.path.join(root, old_name))
    print("done:", done, "file(s) migrated")
    return 0


if __name__ == "__main__":
    sys.exit(main())
