# Changelog

Only the changes that matter to players. The full history is in the commits.

## Unreleased (2026-12-07)

### Added
- **Procs light up the action buttons** (Action Bars page, off by default, with the glow of Retail): Slam!, Fingers of Frost, Hot Streak, The Art of War, Maelstrom Weapon... for every class, on all bars and in macros, plus the abilities the game enables for a moment (Execute, Overpower, Revenge, Kill Shot...).
- **Movable windows** (Misc, off by default): drag the spellbook, character and talent windows by the title bar; the position is saved.
- **Simpler edit mode panel**: the side bar is grouped (Edit mode, Interface, Group, PvP), every page is split by topic, the element list comes first, and the Raid / Party pages have sections that fold.
- **Simpler element window**: the options of the element come right after its size, only what applies is shown (fade settings appear when fading is on, cast bar settings when the Quartz style is on), the window is as tall as it needs and opens beside the panel. The per-element "Layout opacity" slider is gone: use "Edit Mode Transparency".
- **Hide the red error messages** (Misc, off by default): "Spell is not ready yet", "Out of range"... The yellow notices, such as quest progress, stay.
- **Red action buttons when out of range** (Misc, off by default): the whole icon, not only the key text.
- **Vendors** (Misc, off by default): repair everything when a vendor opens (with the guild's money first, if wanted) and sell the gray items and the ones of your own list (Shift+click or drop an item to add it). Refundable items are never sold. The list is not exported with the layouts.
- **Item level** (Misc, off by default) on the equipment in the character window, the bags and the bank.
- **Swing Timer**: new frame (hidden by default) with the swing timer of the main hand, the off hand and ranged weapons; each one can be shown or not.
- **Dark mode** (Unit Frames page, one switch for all): dark border on the unit frames, the action bar buttons and the stock bar art.
- **LaykovUI 4.3.4**: the Cataclysm backport (no PvP Raid Frames / sArena) now lives in its own repository, LaykovX/LaykovUI_4.3.4.
- **Left sidebar** replaces the top tabs: Layouts, Unit Frames, Action Bars, Camera, Bags, Chat, Raid Frames, Party Frames, PvP Raid Frames, DR Tracker, Misc, plus Presets and Profiles at the bottom.
- **Presets**: other people's setups (Laykov Profile, Nowz Profile) with a class icon. Layouts keeps only Default. Changing Default or any preset asks for a new layout name instead of overwriting it.
- **Edit mode**: smoother dragging and better snapping: the grid pulls only near a line, elements also snap to equal spacing and to the middle of a gap, and Shift moves freely.
- **Edit mode**: Alt+click selects several elements (shown in green) and moves them together.
- **Mirror option** for the Focus Frame (same orientation as the Player Frame, including the focus target and focus auras) and for the Target / Focus cast bars (spell icon on the right).
- **Raid / Party frames**: frame strata option.
- **Bank**: empty bank bag slots can be bought from the bag bar.
- **Possess Bar (Mind Control)**: the bar shown while mind controlling can be moved and scaled in the edit mode, with the same button style as the other bars.
- **Compact Raid Frames** settings are saved in the layout (any layout except Default and the presets), so every character on that layout gets them without configuring each one. They are saved when leaving the game or switching layout.
- **Cast bar**: "Create All" in professions shows one bar with the total time, like Quartz.
- **Three addons**: LaykovUI (HUD Edit Mode), Laykov_Frames (Compact Raid Frames) and Laykov_Sarena (arena frames). The PvP tab has a switch for each; both addons stay enabled in the addon list and the switch shows or hides them live.
- **Guild bank** in the bag window style (Misc > Bags option): Sort button, tab name / icon editor for the guild leader, logs start at the top.
- **Action Bar 13 (Special)**; the slots of the special bars can be changed in combat (applied when the combat ends).
- **Main bar**: retail style page buttons option (page number with arrows at the left of the bar).
- **Edit mode panel**: a collapse button (top left) hides the panel except its title bar.
- **Numpad keys** are shortened in the hotkey text (N5, N+, ...).
- **Presets**: Laykov Profile updated from the Main layout, now together with the switches and options of what it has on (DR Tracker, PvP Raid Frames and their instance filter, Arena Frames, bags, chat, ...). Loading a preset applies them; they are also part of the layout export / import string (they were not saved before).

### Changed
- **Arena Frames (sArena) options reorganised**: Global Settings goes in order of use (Arena Frames, Class Icon, Cooldowns, Trinkets, Racials, Diminishing Returns, Aura Highlight, Range Check, Pet Frames, Click Actions, Miscellaneous), all the swipe and cooldown text switches share the new Cooldowns page, and importing from another sArena is in the Import/Export tab.
- **Arena Frames: removed what 3.3.5a cannot do** (Retail only features that did nothing): dampening, gladiator win tracker, opponent dispels, cast bar highlight and cast target, Midnight DR options, aura sorting, sound file IDs, Shadow Word: Death as an interrupt, and the party target icon list. Old profiles still load.
- "Performance" is now **Misc** and includes the combat log and mailbox options.
- Raid Frames and Party Frames pages have their own titles.
- Button texts shrink to fit inside the buttons (long Spanish texts).
- Edit overlays use a 2px border so the edges no longer disappear at fractional UI scales.
- The retail action bar style options are in the Action Bars section, the chat edit box options in the Chat section (the Skins section is gone). The retail style is on by default.
- The stealth / shadow dance / form bar art is hidden whatever the retail style setting, so the bars behave the same with it off.
- Bag / bank sort is faster.
- The "Test mode: show 25 players" option of the Raid / Party frames is removed.
- The diagnostic commands (/lui bars, form, mem, gcscan, gcprof, garbage, cpu) are removed.

### Fixed
- **Screens other than 1920x1080 at UI Scale 0.78, or with the UI Scale option off**: the pet, stance and totem bars, the bags and the micro menu are no longer scaled twice; the player, target and focus frames follow the rest, so the cast bars no longer cover them; ultrawide screens keep the bars in the middle; presets and imported layouts get the right sizes; a change of UI Scale during a fight or in the edit mode is no longer lost. Presets installed on such a screen before this version have to be installed again.
- **"Interface action failed" after a vehicle** ("ADDON_ACTION_BLOCKED ... TargetFrameToT:Show()"): the addon no longer touches the values Blizzard uses to swap the action bars and the player frame. The same kind of error is prevented on the extra action bars, the stance bar, the target / focus auras and the minimap.
- **PvP Raid Frames**: with "Always show player first", party1 is slot 2 and party2 slot 3 in arenas too, so party1 / party2 macros always match the frames.
- **Arena Frames**: the spec of an opponent is no longer taken from the buffs of a teammate (a Shadow priest with the Beacon of Light of a Holy paladin was shown as Holy).
- **Arena Frames**: the numbers of OmniCC and sArena no longer overlap. Two new options in Global Settings > Cooldowns: "Don't use OmniCC" (on by default) and "Hide the numbers of sArena".
- **Quartz-style cast bars**: the pushback (+0.5 in red, -2.0 on a channel) always shows, on the player, target and focus bars; a hit during "Create All" no longer cuts the bar short.
- **Special action bars**: a macro (for example Nature's Swiftness + Cyclone) shows the cooldown of its spell or item, like on the game's own bars.
- **Arena Frames**: a recruited friend who logs in while you wait in the arena preparation room no longer shows up as an opponent, and an opponent never keeps the class or spec of whoever had the slot before.
- **Unit frames with class color**: the game no longer blocks its own party frames in combat ("ADDON_ACTION_BLOCKED ... PartyMemberFrame1:Hide()") when a group member leaves an arena.
- **Bags**: the gold and silver coins no longer stay on the screen with the bags closed.
- **Edit mode**: Ctrl + Shift + click always unlocks a locked element; the raid / party samples and the unit frames took the click.
- **"Interface action failed" with the party frames in combat**: turning the Compact Raid Frames off (also by the instance filter) or our own party frames off no longer breaks Blizzard's party frames.
- **Dungeon Finder**: no more error when the dungeon gives three or more rewards.
- **Arena Frames, options that did nothing now work**: your spec is detected (range spell per spec), Range Check (with icons this client has and Wrath spells by default), decimals on cooldowns, cast bar timer, bars that fill from the right, thin DR border, the healer / target / food icons, the raid style party frames for the widgets, and the interrupt color for warlocks (it follows the pet). Absorbs are shown when Laykov_Frames is on.
- **Arena Frames**: hiding the cooldown swipe no longer hides its text, and the welcome window opens without errors.
- **Arena Frames**: the big icon uses the game's real class icons. The warlock icon was the same picture as Affliction.
- **Arena Frames, DR icons**: a second crowd control no longer hides the icon and resets it to ½; it now goes ½, ¼, immune.
- **Arena Frames**: a second interrupt keeps its full time; interrupts on channeled spells are shown; Blood Fury (shaman) and Gift of the Naaru (every class) start their cooldown.
- **Arena Frames, cast bar**: the channel, not interruptible and interrupted colors work, and so does the "interrupt not ready" color.
- **Arena Frames**: importing a profile changes only the current character, and a damaged text shows a message instead of a Lua error; missing icons in test mode.
- **Compact Raid Frames**: Blizzard's party frames stay when the compact frames are off; Cancel restores the profile being edited; the main tank and the player's group are sorted correctly in raids.
- Arena Frames and Compact Raid Frames: debug code and 5,551 lines that were never loaded are gone.
- **PvP Raid Frames**: their settings follow the layout in every case (new, imported, preset, deleted or default layout, discarded changes), not only when switching; they could be lost or saved in another layout.
- **Edit mode**: "Revert All Changes" also restores the account options (bags, chat, DR Tracker, PvP switches, ...).
- **Profiles**: loading macros no longer loses the ones whose icon this client does not have (they get the question mark), and it cannot start in combat.
- Special action bars: a lower rank of a spell stays that rank; without one, moving a spell takes the highest rank.
- Quick Keybind Mode: the bars that were off in Interface > Action Bars are switched off again at the end.
- Guild bank: the Log, Money Log and Info buttons close what they open; the sort waits for items that are not loaded yet.
- Bag sort: with a herb / gem / ... bag the order could end wrong, because it was planned before the last items had arrived.
- Layout import: values of a wrong type are replaced by the default, and an import that fails no longer changes the account options.
- **Raid / Party frames**: "Set Focus" in the right-click menu no longer blocks the addon.
- Special action bars: item tooltips show the gems and the enchant of the real item, and the count shows charges (mana gems) and stack sizes like the game's own buttons.
- Stance bar: the empty slots beyond the forms the character has are hidden again when "Always show action bar (empty slots)" is off.
- Totem bar: it hangs from its own anchor frame and is marked as placed by the user, so entering combat, or showing / hiding the pet, no longer moves, stretches or hides it.
- PvP Raid Frames: with "Always show player first" the player is slot 1, party1 slot 2, party2 slot 3 (and so on), whatever the sort.
- Vehicles: the vehicle ability buttons (Abomination, Mimiron...) are placed on the first button of the main bar, at its size; in combat they are moved when the combat ends.
- Cast bar: a "Create All" run that stops (full bags, no materials) now closes the bar instead of "crafting" forever; it closes when the next item does not start within 1 s, as Quartz does.
- Special action bars: "Always show action bar (empty slots)" now draws the empty slots, and hides them when it is off.
- Bank: bag slots no longer disappear when you come back to your own bank after viewing another character's.
- Bank: closing the bank window with X / Escape no longer prevents opening it again.
- Sort: items are moved into profession bags (herbs, gems, engineering, ammo, ...) before sorting.
- Raid / Party frames: a member in a vehicle (Putricide's Mutated Abomination, ...) can be healed by clicking the frame; the frame shows the vehicle's health.
- Raid frames: members moved to a group beyond the chosen number of groups are no longer shown.
- Vehicles: the vehicle bar no longer stays on screen after leaving a vehicle in combat.
- Party frames: `ADDON_ACTION_BLOCKED` errors on the party pet frames (the stock frames are now hidden with an OnShow hook).
- Party frames: hidden party frames (and their opacity) stay as set after loading screens and group changes, also frames 2-4.
- Vehicles: the stock bars hidden by a vehicle come back when you leave it in combat.
- Focus Frame mirror: the aggro flash is removed.
- Dispel helper marks the buttons of the frame that was updated (the focus no longer marks target buffs).
- Taint / `ADDON_ACTION_BLOCKED` errors (blocked party / pet frames, stance and pet bar buttons, macros): LaykovUI no longer replaces `UnitBuff`, the bag functions or `IsAddOnLoaded`, never writes Blizzard's managed-positions table, and Laykov_Sarena no longer replaces `CreateFrame` or the shared texture / status bar methods and never shows its arena frames in combat. Blocked actions of the three addons are named in the chat.
- Loot roll frames: a moved loot frame no longer stretches when Blizzard anchors it again.
- Bags: the main backpack opens again with a click (it opened and closed in the same click).
- Pet action bar: it stays where it was placed after mounting, dismounting or entering combat, and follows the mouse while it is dragged in the edit mode.
- `/sarena` opens again; Compact Raid Frames no longer raise an error when hovering a buff.
- Action bars: lighter on the CPU with the retail style on (clicking between targets caused hitches).
- Minimap Button Frame: the right click that opens it no longer pings the map (only the left click does).
- Chat: the tabs no longer flicker (disappear and reappear) when an ability is used; they keep the game's own fading unless the Chat Frame opacity or fade is changed in the edit mode.
- Buffs: with "Consolidate Buffs" on, the visible buffs are no longer spread over random slots (the consolidated icons took a place in the rows).
- Special action bars: the icons are no longer dimmed during combat (a refresh with unchanged content was treated as a change made in combat).
