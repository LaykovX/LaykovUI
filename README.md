# LaykovUI

All-in-one interface for **World of Warcraft 3.3.5a** (Wrath). A single addon with a HUD Edit Mode where every screen
element can be moved, scaled and configured, with layouts/profiles that can be saved and shared.

## What it does

- **HUD Edit Mode** (`/eml`): move, scale, lock and configure every element. Per-element options (show on mouseover,
  fade with delay, size, etc.).
- **Layouts / profiles**: multiple saved layouts, an account-wide default, export/import, and automatic fit to the screen
  resolution and UI scale. Ships with `Default` and `Laykov Profile` (protected: changes made to them are saved as a new layout).
- **Action bars**: main bar, side bars, stance and pet bars, with configurable spacing, size and art, short hotkey text
  and bar swapping by form.
- **Unit frames**: player, target, focus and party.
- **Own raid and party frames**: width, height, orientation, groups, aura-based health bar colors (with ranks),
  right-click menu, and export/import of just these frames.
- **Bags**: unified bags with search and sorting, also usable in combat.
- **Chat**: tabs, fade, edit box matching the chat width, class-colored names, links and more.
- **Cast bar** for player, target and focus, with latency, channel ticks and a single bar for a profession's "Create All".
- **Swing Timer**: its own frame for the main hand, off hand and ranged weapons (off by default).
- **Tooltips** with spell/item IDs.
- **DR Tracker** (diminishing returns) for arena.
- **Minimap buttons** grouped in one frame, opened by hovering.
- **Movable windows**: spellbook, character and talents, dragged by the title bar (off by default).
- **Vendors**: automatic repair, and sale of gray items and of your own list (off by default).
- **Item level** on the equipment in the character window, bags and bank; red action buttons when out of range; buttons that light up on procs (off by default).
- **Quality of life**: buff dispel/purge, mail, equipment durability, Leave Vehicle button, objective tracker with adjustable height.

## Addons it replaces

| Addon | Purpose |
|---|---|
| ActionBarSaver | Save/restore action bars |
| Binder | Key binding |
| Bagnon | Unified bags |
| Genie | Bags / inventory sorting |
| Grid2 | Raid / healer frames |
| Dominos / Bartender | Action bars |
| SnowfallKeyPress | Cast on key press |
| Prat / Chatter | Chat enhancements |
| Postal | Mail |
| ClassColorFrames | Class-colored frames |
| IDTip | IDs in tooltips |
| DispelThatBuff | Click-to-remove buffs |
| MinimapButtonFrame | Minimap button grouping |
| Quartz | Cast bar |
| Compact Raid Frames | Modern-style raid frames (`Laykov_Frames`; requires ClassicAPI, which is not included) |
| Arena Frames | sArena Reloaded backport for 3.3.5a (`Laykov_Sarena`; requires ClassicAPI), switched on in the PvP tab |

## Repository contents

- `LaykovUI/`: the main addon.
- `Laykov_Frames/`: Compact Raid Frames, a separate addon.
- `Laykov_Sarena/`: sArena Reloaded backport, a separate addon.

## Installation

Copy the `LaykovUI`, `Laykov_Frames` and `Laykov_Sarena` folders into `World of Warcraft 3.3.5a\Interface\AddOns\` and restart the game.
If you used the old `LaykovUI_Compact` or `sArena_Reloaded` folders, delete them and copy their saved settings to `Laykov_Frames.lua` / `Laykov_Sarena.lua` in `WTF` (same variables, new file names).
New files require a full restart; changes to existing files only need `/reload`.
