# Changelog

Only the changes that matter to players. The full history is in the commits.

## Unreleased (2026-11-30)

### Added
- **Left sidebar** replaces the top tabs: Layouts, Unit Frames, Action Bars, Camera, Bags, Chat, Raid Frames, Party Frames, PvP Raid Frames, DR Tracker, Misc, plus Presets and Profiles at the bottom.
- **Presets**: other people's setups (Laykov Profile, Nowz Profile) with a class icon. Layouts keeps only Default. Changing Default or any preset asks for a new layout name instead of overwriting it.
- **Edit mode**: Alt+click selects several elements (shown in green) and moves them together.
- **Mirror option** for the Focus Frame (same orientation as the Player Frame, including the focus target and focus auras) and for the Target / Focus cast bars (spell icon on the right).
- **Raid / Party frames**: frame strata option.
- **Bank**: empty bank bag slots can be bought from the bag bar.
- **Possess Bar (Mind Control)**: the bar shown while mind controlling can be moved and scaled in the edit mode, with the same button style as the other bars.
- **Compact Raid Frames** settings are saved in the layout (any layout except Default and the presets), so every character on that layout gets them without configuring each one. They are saved when leaving the game or switching layout.
- **Cast bar**: "Create All" in professions shows one bar with the total time, like Quartz.

### Changed
- "Performance" is now **Misc** and includes the combat log and mailbox options.
- Raid Frames and Party Frames pages have their own titles.
- Button texts shrink to fit inside the buttons (long Spanish texts).
- Edit overlays use a 2px border so the edges no longer disappear at fractional UI scales.

### Fixed
- Special action bars: "Always show action bar (empty slots)" now draws the empty slots, and hides them when it is off.
- Bank: bag slots no longer disappear when you come back to your own bank after viewing another character's.
- Bank: closing the bank window with X / Escape no longer prevents opening it again.
- Sort: items are moved into profession bags (herbs, gems, engineering, ammo, ...) before sorting.
- Raid / Party frames: a member in a vehicle (Putricide's Mutated Abomination, ...) can be healed by clicking the frame; the frame shows the vehicle's health.
- Raid frames: members moved to a group beyond the chosen number of groups are no longer shown.
- Vehicles: the vehicle bar no longer stays on screen after leaving a vehicle in combat.
- Party frames: `ADDON_ACTION_BLOCKED` errors on the party pet frames (the stock frames are now hidden with an OnShow hook).
