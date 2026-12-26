local ADDON, ns = ...
local L = ns.L
_G.LaykovUI = ns
_G.EditModeLaykov = ns   -- old name, kept as an alias

ns.title = "LaykovUI"
ns.entries = {}
ns.entryByKey = {}
ns.modules = {}
ns.editing = false

local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local REF_W, REF_H = 1750.4274737255, 984.6153926956   -- the screen (in UI units: 1920 x 1080 at UI Scale 0.78) the layouts that come with the addon are made for

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffLaykovUI|r: " .. tostring(msg))
end

local function deepcopy(o)
    if type(o) ~= "table" then return o end
    local r = {}
    for k, v in pairs(o) do r[k] = deepcopy(v) end
    return r
end
ns.deepcopy = deepcopy

local function fill(dst, src)
    for k, v in pairs(src) do
        if dst[k] == nil then
            dst[k] = deepcopy(v)
        elseif type(v) == "table" and type(dst[k]) == "table" then
            fill(dst[k], v)
        end
    end
    return dst
end
ns.fill = fill

-- Account wide editor settings
ns.settingsDefaults = {
    snap = true, snapDist = 10,
    grid = true, gridSize = 30, gridSnap = true,
    overlayAlpha = 1.0,
    clearCombatLog = true,
    chatClassColor = false,  -- speakers in their class color
    chatClassIcon = false,   -- class icon in front of the speaker
    chatHideButtons = false, -- the chat buttons stay
    chatCopy = true,         -- copy text from the chat
    chatLinks = true,        -- copyable links
    chatScrollButtons = false, -- scroll up / down buttons inside the chat
    unifyBags = false,       -- one window for all the bags
    sortButton = false,      -- the sort button of the bag window
    guildBank = false,       -- the guild bank in our own bag window
    moveWindows = false,     -- spellbook, character and talent windows dragged by the title (positions in windowPos)
    bulkBuy = false,         -- Alt+click on a vendor item buys many
    bulkBuyQty = 255,
    hideErrors = false,      -- no red error texts ("Spell is not ready yet.")
    rangeColor = false,      -- the whole action button turns red out of range
    procGlow = false,        -- the action buttons of procs light up (Procs.lua)
    itemLevel = false,       -- item level on the equipment (character, bags, bank)
    autoRepair = false, repairGuild = false,   -- at a vendor: repair everything (with the guild's money first)
    autoSell = false,        -- at a vendor: sell the gray items and the ones of sellList ([item id] = link)
    sellList = {},
    compactFrames = false,   -- the Compact Raid Frames (PvP tab)
    sArenaFrames = false,    -- the arena enemy frames of sArena_Reloaded (PvP tab)
    compactFilter = false,   -- only in the kinds of instance chosen below
    compactWhere = { arena = true, battleground = true },
    drtEnable = false,       -- DR Tracker (PvP tab)
    drtTarget = true, drtFocus = true, drtPlayer = false, drtParty = false,
    drtSize = 28, drtText = true,
}

-- Per layout data
ns.layoutDefaults = {
    frames = {},   -- [key] = {x, y, scale, alpha, hidden, fade, fadeAlpha, fadeCombat, fadeMouse}
    opts = {},     -- [key] = {option = value}
    qol = { classColor = false, nameColor = false, nameBgHidden = false, classPortrait = false, darkMode = false, eliteFrame = 1, healthFmt = 1, powerFmt = 1, shortNum = true, textSize = 11 },
    raid = { enable = true, width = 80, height = 44, spacing = 3, groupSpacing = 6, growth = "DOWN", maxGroups = 8,
        flat = true, healthColorMode = "CLASS", singleColor = { r = 0.31, g = 0.31, b = 0.31 }, bgClassColor = false, bgAlpha = 0.85,
        debuffColorBar = true, shieldColorBar = false, shieldColor = { r = 0.10, g = 0.80, b = 0.56 }, showDispelText = true,
        healthText = "DEFICIT", healthTextSize = 10, nameSize = 11, nameLength = 8, nameClassColor = false,
        showPower = false, powerHeight = 3, showRole = true, showLeader = true, showRaidIcon = true, showReady = true, iconSize = 12,
        showDebuffs = true, onlyDispellable = false, maxDebuffs = 3, debuffSize = 18, debuffPos = "CENTER",
        bossDebuffs = true, bossSize = 22, bossCustom = "", slotCooldown = true,
        targetHighlight = true, aggro = true, aggroStyle = "BORDER", strata = "HIGH", aggroColor = { r = 1, g = 0.15, b = 0.1 }, dispelHighlight = true,
        rangeFade = true, outOfRangeAlpha = 0.5, hideBlizzard = false,
        healPrediction = true, healHots = true, healOthers = true, healWindow = 4, healAlpha = 0.5,
        healMineColor = { r = 0.2, g = 1, b = 0.5 }, healOtherColor = { r = 0.3, g = 0.8, b = 1 } },
    skin = { bars = true, hideHotkey = false, hideMacro = false, hotkeyPos = "TOPRIGHT", buttonSize = 38, sizeVer = 6, bgAlpha = 0.5 },
}
-- the party frames start as a copy of the raid ones: one group, a little wider, the stock party frames hidden
ns.layoutDefaults.party = deepcopy(ns.layoutDefaults.raid)
ns.layoutDefaults.party.maxGroups = 1
ns.layoutDefaults.party.width = 100
ns.layoutDefaults.party.hideBlizzard = true

-- The layouts that come with the addon cannot be changed: what is edited in them is saved as a new layout
ns.PROTECTED = { ["Default"] = true }
-- a layout whose content cannot be changed: Default, and the copies made from a preset (changes are saved under a new name)
function ns:IsProtected(name)
    if ns.PROTECTED[name] then return true end
    local p = self.db and self.db.presetLayouts
    return (p and p[name]) and true or false
end

-- The blank "Default" layout: the interface as Blizzard ships it (stock bar art and buttons, stock unit and party frames,
-- every element where the game puts it, nothing of the addon switched on)
function ns:BlankLayout()
    -- what the addon ships as "Default" (Defaults.lua), completed with the defaults of anything it does not mention
    if self.shipped and self.shipped.defaultLayout then
        local lay = fill(deepcopy(self.shipped.defaultLayout), self.layoutDefaults)
        lay.refW, lay.refH = REF_W, REF_H
        return lay
    end
    local lay = deepcopy(self.layoutDefaults)
    lay.skin.bars = true               -- retail action bar style (art and buttons)
    lay.raid.enable = false            -- no raid frames of our own
    lay.party.enable = false           -- the stock party frames stay
    lay.party.hideBlizzard = false
    -- the experience / reputation bar sits on top of the main bar, as Blizzard's own does
    lay.frames.xpbar = { x = 406.5, y = 63, scale = 1 }
    lay.opts.xpbar = { width = 1107, height = 16 }
    return lay
end

function ns:Register(def)
    if not def.Frame then
        def.Frame = function(self)
            if not self.frame then self.frame = _G[self.frameName] end
            return self.frame
        end
    end
    table.insert(self.entries, def)
    self.entryByKey[def.key] = def
end

function ns:RegisterModule(m) table.insert(self.modules, m) end

--------------------------------------------------------------------------
-- Database / layouts
--------------------------------------------------------------------------
function ns:InitDB()
    EditModeLaykovDB = EditModeLaykovDB or {}
    EditModeLaykovCharDB = EditModeLaykovCharDB or {}
    local db = EditModeLaykovDB
    db.layouts = db.layouts or {}
    if not next(db.layouts) then
        -- first run: "Default" is the addon as if it had just been installed (nothing activated); the layouts the addon
        -- ships (Defaults.lua) are added next to it
        db.layouts["Default"] = self:BlankLayout()
        db.default = "Default"
    end
    -- (the other layouts that come with the addon are the "Presets": they are installed from the Presets page, not added here)
    -- "Default" is the blank layout (the addon as if it had just been installed): an older "Default" that holds a
    -- configuration is kept as "Default (backup)" and Default starts blank (once)
    if not db.defaultBlankMig2 then
        db.defaultBlankMig2 = true
        local d = db.layouts.Default
        if type(d) == "table" and ((type(d.frames) == "table" and next(d.frames)) or (type(d.opts) == "table" and next(d.opts))) then
            local nm, n = "Default (backup)", 1
            while db.layouts[nm] do n = n + 1; nm = "Default (backup " .. n .. ")" end
            db.layouts[nm] = d
        end
        if type(d) == "table" then db.layouts.Default = self:BlankLayout() end
    end
    -- "Default" is never edited by hand (what is changed in it is saved as another layout), so when the addon brings a new
    -- Default every account takes it
    local sv = self.shipped and self.shipped.defaultVersion
    if sv and db.defaultVer ~= sv then
        db.defaultVer = sv
        if db.layouts.Default then db.layouts.Default = self:BlankLayout() end
    end
    -- the blank Default also gets the place of the experience bar (once, only if nothing was put there yet)
    if not db.defaultXPBarMig then
        db.defaultXPBarMig = true
        local d = db.layouts.Default
        if type(d) == "table" and type(d.frames) == "table" and type(d.opts) == "table" and not d.frames.xpbar and not d.opts.xpbar then
            d.frames.xpbar = { x = 406.5, y = 63, scale = 1 }
            d.opts.xpbar = { width = 1107, height = 16 }
        end
    end
    for _, lay in pairs(db.layouts) do
        fill(lay, self.layoutDefaults)
        if not lay.buffsHolder then
            lay.buffsHolder = true
            lay.frames.buffs, lay.frames.debuffs = nil, nil   -- buffs/debuffs are now separate holder-driven elements
        end
        if not lay.pagingMigrated then
            lay.pagingMigrated = true   -- the old "hide page buttons" option became "enable next / previous action bar"
            local mo = lay.opts.mainbar
            if mo and mo.hidePaging ~= nil then mo.paging = not mo.hidePaging; mo.hidePaging = nil end
        end
        if not lay.bagsColsReset then
            lay.bagsColsReset = true   -- bag window goes back to its default (10 columns); the bank keeps 14
            if lay.opts.bagsframe then lay.opts.bagsframe.cols = nil end
        end
        if not lay.buffsCorner then
            lay.buffsCorner = true
            lay.frames.buffs = nil       -- old data stored the other corner
        end
        if not lay.dispelBarMig then
            -- the bar takes the color of the dispellable debuff by default: layouts that already existed get it once
            lay.dispelBarMig = true
            for _, k in ipairs({ "raid", "party" }) do
                if type(lay[k]) == "table" then lay[k].debuffColorBar = true end
            end
        end
        if not lay.qolMigrated then
            lay.qolMigrated = true
            for _, e in ipairs({ "player", "target", "focus", "tot", "pet", "party" }) do
                local o = lay.opts[e]
                if o then
                    for _, k in ipairs({ "classColor", "nameColor", "nameBgHidden", "healthFmt", "powerFmt", "shortNum", "textSize" }) do o[k] = nil end
                    if not next(o) then lay.opts[e] = nil end
                end
            end
        end
        if lay.skin.sizeVer ~= 6 then lay.skin.sizeVer = 6; lay.skin.buttonSize = 38 end
    end
    -- the shipped layout used to be called "Main": it is "Default" now
    if db.layouts.Main and not db.layouts.Default and not db.mainRenamed then
        db.mainRenamed = true
        db.layouts.Default, db.layouts.Main = db.layouts.Main, nil
        if db.default == "Main" then db.default = "Default" end
        if EditModeLaykovCharDB.layout == "Main" then EditModeLaykovCharDB.layout = "Default" end
    end
    if not db.default or not db.layouts[db.default] then db.default = self:LayoutNames()[1] end
    db.settings = fill(db.settings or {}, self.settingsDefaults)
    if db.settings.ver ~= 2 then
        db.settings.ver = 2
        db.settings.overlayAlpha, db.settings.gridSize, db.settings.snapDist = 1.0, 30, 10
    end
    self.db = db
    self.cdb = EditModeLaykovCharDB
end

-- Screen fit: the layouts the addon ships are made for a screen of 1750 x 985 UI units (1920 x 1080 pixels at UI Scale 0.78). What
-- UIParent measures follows the resolution, the UI Scale and whether that option is on. On another screen the interface is scaled to
-- the smaller side, and every moved element keeps its distance to the nearest edge (or to the middle), so the look stays and what
-- is together stays together. Each layout remembers the size it is fitted to (refW / refH), so this happens once per change of
-- screen, and the one it was made on (srcW / srcH), so going to a screen of another shape and back gives the same sizes again.

-- the ones that are children of another element's frame: they already take its scale
local SCALED_BY = { stance = "mainbar", petbar = "mainbar", possess = "mainbar", totem = "mainbar", bags = "mainbar", micro = "mainbar",
    vehicleleave = "mainbar", pet = "player", totemtimers = "player", tot = "target", fot = "focus" }
-- big elements that are often left in Blizzard's place: they are scaled too, or the rest would end up on top of them
local ALWAYS_FIT = { "player", "target", "focus", "multir", "multil", "debuffs" }

local function FitLayout(self, lay, W, H)
    -- a layout that does not know its screen was made on this one (the ones the addon ships are marked with the size above)
    local rw, rh = lay.refW or W, lay.refH or H
    if abs(rw - W) > 1 or abs(rh - H) > 1 then
        local sw, sh = lay.srcW or rw, lay.srcH or rh
        local s = min(W / sw, H / sh) / min(rw / sw, rh / sh)
        local fr = lay.frames
        for _, key in ipairs(ALWAYS_FIT) do fr[key] = fr[key] or {} end
        local fit = {}
        for key, d in pairs(fr) do fit[key] = type(d) == "table" and (d.x and d.y or d.scale) and true end
        for _, key in ipairs(ALWAYS_FIT) do fit[key] = true end
        for key in pairs(fit) do
            local d = fr[key]
            if d.x and d.y then
                local x, y = d.x * s, d.y * s
                if d.x > rw * 2 / 3 then x = W - (rw - d.x) * s elseif d.x > rw / 3 then x = W / 2 + (d.x - rw / 2) * s end
                if d.y > rh / 2 then y = H - (rh - d.y) * s end
                -- (rounded to a hundredth, so going back and forth between screens does not drift)
                d.x, d.y = floor(x * 100 + 0.5) / 100, floor(y * 100 + 0.5) / 100
                if d.ax then d.ax = d.ax * s end
                if d.ay then d.ay = d.ay * s end
            end
            if not fit[SCALED_BY[key]] then
                local base = d.scale
                if not base then
                    -- (the scale the frame had before the addon: the one on screen belongs to the active layout)
                    local e = self.entryByKey[key]
                    local f = e and e:Frame()
                    base = (e and e.defScale and e.defScale()) or (e and e.default and e.default.scale) or (f and f:GetScale()) or 1
                end
                d.scale = max(0.3, min(3, base * s))
            end
        end
        lay.srcW, lay.srcH = sw, sh
    end
    lay.refW, lay.refH = W, H
end

function ns:FitLayouts()
    if not self.db then return end
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    if not W or not H or W < 400 or H < 300 then return end
    for _, lay in pairs(self.db.layouts) do FitLayout(self, lay, W, H) end
    -- (what "Discard" goes back to, when the screen changes with the edit mode open)
    for _, lay in pairs(self.snapshot and self.snapshot.layouts or {}) do FitLayout(self, lay, W, H) end
    -- the windows the player moved: same place in proportion
    local st = self.db.settings
    local ow, oh = st.screenW or W, st.screenH or H
    local function Move(p) if p and p[1] and p[2] then p[1], p[2] = p[1] * W / ow, p[2] * H / oh end end
    Move(st.guildBankPos)
    for _, p in pairs(st.windowPos or {}) do Move(p) end
    st.screenW, st.screenH = W, H
end

function ns:LayoutNames()
    local t = {}
    for name in pairs((self.db or EditModeLaykovDB).layouts) do t[#t + 1] = name end
    table.sort(t, function(a, b) return a:lower() < b:lower() end)
    return t
end

function ns:ActiveName()
    local n = self.cdb.layout
    if n and self.db.layouts[n] then return n end
    return self.db.default
end

function ns:Layout() return self.db.layouts[self:ActiveName()] end

function ns:Touch() self.dirty = true end

function ns:FD(key, create)
    local fr = self:Layout().frames
    if not fr[key] and create then fr[key] = {} end
    return fr[key]
end

local QOL_KEYS = { classColor = true, nameColor = true, nameBgHidden = true, classPortrait = true, darkMode = true, healthFmt = true, powerFmt = true, shortNum = true, textSize = true }

function ns:GetOpt(entry, key)
    -- some elements force a value (the target of target never shows bar text)
    if entry.forceOpts and entry.forceOpts[key] ~= nil then return entry.forceOpts[key] end
    local o = self:Layout().opts[entry.key]
    local v = o and o[key]
    if v ~= nil then return v end
    -- unit frames follow the global QoL tab unless they have their own explicit value
    if entry.qol and QOL_KEYS[key] then
        local q = self:Layout().qol
        if q and q[key] ~= nil then return q[key] end
    end
    for _, def in ipairs(entry.options or {}) do
        if def.key == key then
            if type(def.default) == "function" then return def.default(entry) end   -- (a default that depends on the layout)
            return def.default
        end
    end
end

-- Sets a global QoL value and drops per-element overrides of the same key so it really applies everywhere.
function ns:SetQol(key, val)
    local lay = self:Layout()
    lay.qol[key] = val
    for _, e in ipairs(self.entries) do
        local o = e.qol and lay.opts[e.key]
        if o then
            o[key] = nil
            if not next(o) then lay.opts[e.key] = nil end
        end
    end
    self:Touch()
end

function ns:HasOpts(entry)
    return self:Layout().opts[entry.key] ~= nil
end

function ns:SetOpt(entry, key, val)
    local lay = self:Layout()
    lay.opts[entry.key] = lay.opts[entry.key] or {}
    lay.opts[entry.key][key] = val
    self:Touch()
    if entry.onOption then entry.onOption(entry, key, val) end
end

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

-- Every change of the active layout goes through here: the Compact Raid Frames settings (one per character) are saved in the
-- layout that is left and loaded from the new one. keepCompact: the new layout goes on with the current ones
function ns:ChangeActive(change, keepCompact)
    local old = self:ActiveName()
    pcall(self.SaveCompact, self)
    change()
    self:Touch()
    self:ApplyAll()
    if not keepCompact and self:ActiveName() ~= old then pcall(self.LoadCompact, self, true) end
end

function ns:NewLayout(name, source)
    name = trim(name)
    if name == "" then return false, L["Invalid name."] end
    if self.db.layouts[name] then return false, L["A layout with that name already exists."] end
    -- a new layout starts as a copy of "Default" (or of the shipped default when it was deleted)
    local own = not source or source == self:Layout()   -- (blank or a duplicate, not an import or a preset)
    source = source or self.db.layouts.Default
    local lay = source and deepcopy(source) or deepcopy(self.layoutDefaults)
    fill(lay, self.layoutDefaults)
    self.db.layouts[name] = lay
    self:FitLayouts()   -- (an imported layout may come from another screen)
    self:ChangeActive(function() self.cdb.layout = name end, own)
    return true
end

-- Installs one of the presets that come with the addon as a new layout of the player (never touches an existing one)
function ns:InstallPreset(name)
    local preset
    for _, s in ipairs((self.shipped and self.shipped.layouts) or {}) do
        if s.name == name and s.layout then preset = s end
    end
    if not preset then return false end
    local nm, n = name, 1
    while self.db.layouts[nm] do n = n + 1; nm = name .. " (" .. n .. ")" end
    local lay = deepcopy(preset.layout)
    lay.refW, lay.refH = REF_W, REF_H
    -- the account switches of the preset (DR Tracker, PvP Raid Frames, Arena Frames, bags, chat...) come with it
    if preset.qolSettings and self.ApplyQolSettings then self:ApplyQolSettings(deepcopy(preset.qolSettings)) end
    local ok = self:NewLayout(nm, lay)
    if preset.qolSettings and self.RefreshPvpSwitches then self:RefreshPvpSwitches() end
    if ok then
        -- this copy is protected like Default: editing it asks for a new name to save the changes under
        self.db.presetLayouts = self.db.presetLayouts or {}
        self.db.presetLayouts[nm] = true
        -- the edit mode compares with what it opened with: the new copy counts as unchanged from now on
        if self.snapshot then self.snapshot.layouts[nm] = deepcopy(self.db.layouts[nm]) end
        return nm
    end
    return false
end

-- Replaces the content of the layout `dst` with a copy of the layout `src` (e.g. Main -> Default, the account default)
function ns:ReplaceLayout(src, dst)
    local layouts = self.db.layouts
    if not layouts[src] or not layouts[dst] or src == dst then return false end
    local lay = deepcopy(layouts[src])
    fill(lay, self.layoutDefaults)
    layouts[dst] = lay
    self:Touch()
    if self:ActiveName() == dst then
        self:ApplyAll()
        pcall(self.LoadCompact, self, true)
    end
    if self.Panel and self.Panel.Refresh then self.Panel:Refresh() end
    return true
end

function ns:DeleteLayout(name)
    if ns.PROTECTED[name] then return false, L["The layouts that come with the addon cannot be deleted."] end
    local n = 0
    for _ in pairs(self.db.layouts) do n = n + 1 end
    if n <= 1 or not self.db.layouts[name] then return false, L["You need at least one layout."] end
    self:ChangeActive(function()
        self.db.layouts[name] = nil
        if self.db.presetLayouts then self.db.presetLayouts[name] = nil end
        if self.db.default == name then self.db.default = self:LayoutNames()[1] end
        if self.cdb.layout == name then self.cdb.layout = nil end
    end)
    return true
end

function ns:RenameLayout(old, new)
    if self:IsProtected(old) then return false, L["The layouts that come with the addon cannot be renamed."] end
    new = trim(new)
    if new == "" then return false, L["Invalid name."] end
    if self.db.layouts[new] then return false, L["A layout with that name already exists."] end
    if not self.db.layouts[old] then return false end
    self.db.layouts[new] = self.db.layouts[old]
    self.db.layouts[old] = nil
    if self.db.default == old then self.db.default = new end
    if self.cdb.layout == old then self.cdb.layout = new end
    self:Touch()
    -- the layout selector and its list must show the new name right away
    if self.Panel and self.Panel.Refresh then self.Panel:Refresh() end
    return true
end

function ns:SwitchLayout(name)
    if not self.db.layouts[name] then return false end
    self:ChangeActive(function() self.cdb.layout = name end)
    return true
end

-- Makes `name` the default layout for the whole account (every character without an explicit choice)
function ns:SetAccountDefault(name)
    if not self.db.layouts[name] then return end
    self:ChangeActive(function() self.db.default, self.cdb.layout = name, nil end)
end

-- Only changes which layout is the account default (the characters that follow it switch; the ones that picked their own do not)
function ns:SetDefaultLayout(name)
    if not self.db.layouts[name] or self.db.default == name then return end
    self:ChangeActive(function() self.db.default = name end)
    if self.Panel and self.Panel.Refresh then self.Panel:Refresh() end
end

function ns:SetFollowDefault(follow)
    self:ChangeActive(function() self.cdb.layout = not follow and self:ActiveName() or nil end)
end

--------------------------------------------------------------------------
-- Positioning
--------------------------------------------------------------------------
local function UIEff() return UIParent:GetEffectiveScale() end

-- Never write to Blizzard's managed-positions table (UIPARENT_MANAGED_FRAME_POSITIONS): it taints UIParent_ManageFramePositions, and
-- then Show / SetPoint / SetAttribute on protected frames get blocked. Blizzard keeps positioning the frames and ReapplyMoved
-- (hooked after that function) puts them back where the user placed them.

-- Some elements are several independent frames (micro menu buttons, bag slots):
-- entry.members lists the extra frame names that must follow scale and opacity.
local function EachMember(entry, fn)
    if not entry.members then return end
    for _, name in ipairs(entry.members) do
        local m = _G[name]
        if m then fn(m, name) end
    end
end

function ns:Capture(entry)
    if entry.default then return end
    local f = entry:Frame()
    if not f then return end
    local pts = {}
    for i = 1, f:GetNumPoints() do
        local p, rel, rp, x, y = f:GetPoint(i)
        pts[i] = { p, rel, rp, x, y }
    end
    entry.default = { points = pts, scale = f:GetScale(), mscale = {} }
    EachMember(entry, function(m, name) entry.default.mscale[name] = m:GetScale() end)
end

function ns:Restore(entry, noScale)
    local def = entry.default
    if not def then return end
    local f = entry:Frame()
    if not noScale then
        f:SetScale((entry.defScale and entry.defScale()) or def.scale)
        EachMember(entry, function(m, name) m:SetScale(def.mscale[name] or 1) end)
    end
    f:ClearAllPoints()
    for _, p in ipairs(def.points) do f:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
end

-- Attached elements (target of target -> target frame, pet / runes / totem timers -> player frame ...): the element keeps its
-- offset (d.ax, d.ay) from its parent and goes wherever the parent goes, unless the "attach" option is switched off.
function ns:IsAttached(entry)
    return entry.attachTo ~= nil and self:GetOpt(entry, "attach") ~= false
end

local function ParentXY(self, entry)
    local pe = self.entryByKey[entry.attachTo]
    if not pe then return end
    local pd = self:FD(pe.key)
    if pd and pd.x then return pd.x, pd.y end
    local f = pe:Frame()
    if not f then return end
    local l, t = (pe.corner == "TOPRIGHT" and f:GetRight() or f:GetLeft()), f:GetTop()   -- (buffs / debuffs are placed by their right edge)
    if not l or not t then return end
    local k = f:GetEffectiveScale() / UIEff()
    return l * k, t * k
end

-- the offset from the parent, after the element has been put somewhere
function ns:SaveAttach(entry)
    if not self:IsAttached(entry) then return end
    local d = self:FD(entry.key)
    local px, py = ParentXY(self, entry)
    if d and d.x and px then d.ax, d.ay = d.x - px, d.y - py end
end

-- the parent moved: its attached elements follow
function ns:FollowChildren(entry)
    local any
    for _, e in ipairs(self.entries) do
        if e.attachTo == entry.key and self:IsAttached(e) then
            local d = self:FD(e.key)
            if d and d.x then self:ApplyEntry(e); any = true end
        end
    end
    if any and self.editing and self.PlaceOverlays then self:PlaceOverlays() end
end

function ns:PlaceTopLeft(entry, x, y)
    local f = entry:Frame()
    if not f then return end
    x, y = floor(x * 2 + 0.5) / 2, floor(y * 2 + 0.5) / 2
    local d = self:FD(entry.key, true)
    d.x, d.y = x, y
    f:ClearAllPoints()
    local k = UIEff() / f:GetEffectiveScale()
    f:SetPoint(entry.corner or "TOPLEFT", UIParent, "BOTTOMLEFT", x * k, y * k)
    self:SaveAttach(entry)
    self:FollowChildren(entry)
    -- elements made of several frames (buffs + weapon enchants...) must be re-anchored while dragging too
    if entry.afterApply then entry.afterApply(entry) end
end

function ns:SavePosition(entry)
    local f = entry:Frame()
    if not f then return end
    local l, t = (entry.corner == "TOPRIGHT" and f:GetRight() or f:GetLeft()), f:GetTop()
    local k = f:GetEffectiveScale() / UIEff()
    if entry.ovPrefixes and self.EntryBox then
        -- the holder is only a handle: the real position is where the icons are
        local L2, R2, T2 = self.EntryBox(entry)
        if L2 then l, t, k = R2, T2, 1 end
    end
    if not l or not t then return end
    local d = self:FD(entry.key, true)
    d.x, d.y = l * k, t * k
    self:SaveAttach(entry)
    self:FollowChildren(entry)
end

function ns:SetScale(entry, scale)
    local d = self:FD(entry.key, true)
    if not d.x then self:SavePosition(entry) end
    d.scale = scale
    self:Touch()
    self:ApplyEntry(entry)
    if self.editing and self.PlaceOverlays then self:PlaceOverlays() end
end

-- a locked frame has no edit overlay and cannot be moved
function ns:IsLocked(entry)
    local d = self:FD(entry.key)
    return d and d.locked and true or false
end

function ns:SetLocked(entry, on)
    local d = self:FD(entry.key, true)
    d.locked = on and true or nil
    self:Touch()
    if self.RefreshOverlays then self:RefreshOverlays() end
end

function ns:Nudge(entry, dx, dy)
    if self:IsLocked(entry) then return end
    if entry.secure and InCombatLockdown() then return end
    local d = self:FD(entry.key, true)
    if not d.x then self:SavePosition(entry) end
    if not d.x then return end
    self:Capture(entry)
    self:PlaceTopLeft(entry, d.x + dx, d.y + dy)
    self:Touch()
end

-- hidden: explicit user choice wins, otherwise the element's own default (extra bars start hidden)
function ns:IsHidden(entry)
    local d = self:FD(entry.key)
    if self.kbAll and entry.grid then return false end   -- Quick Keybind Mode shows every bar
    if d and d.hidden ~= nil then return d.hidden and true or false end
    return entry.defaultHidden and true or false
end

-- Blizzard's own switches for the four extra bars (Interface > Action Bars): 1 bottom left, 2 bottom right,
-- 3 right, 4 right 2. A bar that is switched off there is never shown, whatever we do with its frame.
function ns:GetBlizzBar(idx)
    local t = { GetActionBarToggles() }
    return t[idx] and true or false
end

-- The SHOW_MULTI_ACTIONBAR_* globals are never written and MultiActionBar_Update is never run from here: Blizzard reads them while it
-- slides the bars AND the player frame in and out of a vehicle, so PlayerFrame.unit got tainted and then TargetFrameToT:Show()
-- (it reads that unit every frame) was blocked for the rest of the session. The switch itself is saved by the game, and until the
-- next /reload, when Blizzard loads it, a secure state shows or hides the bars whose globals still say otherwise.
-- shortcut: until that /reload the page arrows still follow the old switches, matters only to who pages the main bar
local MULTI_BARS = { "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft" }
local barWant, barSeen = {}, {}
ns.barDriven = {}
local function BlizzOn(i)
    local v = _G["SHOW_MULTI_ACTIONBAR_" .. i]
    return (v and v ~= "0") and true or false
end

local function ApplyBlizzBars()
    local on = {}
    for i = 1, 4 do
        barSeen[i] = BlizzOn(i)
        on[i] = barSeen[i]
        if barWant[i] ~= nil then on[i] = barWant[i] end
    end
    SetActionBarToggles(on[1] and 1 or nil, on[2] and 1 or nil, on[3] and 1 or nil, on[4] and 1 or nil, ALWAYS_SHOW_MULTIBARS)
    if InCombatLockdown() then return end   -- (the secure states go on)
    for i, name in ipairs(MULTI_BARS) do
        local want = on[i] and (i < 4 or on[3])   -- (the second right bar needs the first one)
        if want ~= (barSeen[i] and (i < 4 or barSeen[3])) then
            RegisterStateDriver(_G[name], "visibility", want and "[vehicleui]hide;show" or "hide")
            ns.barDriven[name] = true
        elseif ns.barDriven[name] then
            UnregisterStateDriver(_G[name], "visibility")
            ns.barDriven[name] = nil
            if want then _G[name]:Show() else _G[name]:Hide() end
        end
    end
    UIParent_ManageFramePositions()
end

function ns:SetBlizzBar(idx, on)
    on = on and true or false
    if self:GetBlizzBar(idx) == on then return end
    if InCombatLockdown() then
        self.Print(L["Cannot move this frame in combat."])
        return
    end
    barWant[idx] = on
    ApplyBlizzBars()
end

-- Interface > Action Bars saves the four switches from its globals: the one the player changed there wins, ours are saved again
if InterfaceOptions_UpdateMultiActionBars then
    hooksecurefunc("InterfaceOptions_UpdateMultiActionBars", function()
        if not next(barWant) then return end
        for i = 1, 4 do if barSeen[i] ~= BlizzOn(i) then barWant[i] = nil end end
        ApplyBlizzBars()
    end)
end

function ns:ToggleHidden(entry)
    if entry.secure and InCombatLockdown() then
        self.Print(L["Cannot move this frame in combat."])
        return
    end
    local d = self:FD(entry.key, true)
    d.hidden = not self:IsHidden(entry)
    if entry.blizzToggle then self:SetBlizzBar(entry.blizzToggle, not d.hidden) end
    self:Touch()
    self:ApplyAlpha(entry)
    if self.RestyleOverlays then self:RestyleOverlays() end
    if self.Panel and self.Panel.Refresh then self.Panel:Refresh() end
end

function ns:BaseAlpha(entry)
    local d = self:FD(entry.key)
    if self:IsHidden(entry) then return self.editing and 0.3 or 0 end
    return d and d.alpha or 1
end

-- names of frames that fade together with the element without being part of it (a list or a function that returns one)
local function FadeNames(e)
    local t = e.fadeMembers
    if type(t) == "function" then t = t(e) end
    return t
end

function ns:ApplyAlpha(entry)
    local f = entry:Frame()
    if entry.hideFrame then
        -- elements whose "hidden" means really hidden (extra action bars)
        if not f or (entry.secure and InCombatLockdown()) then return end
        local hidden = self:IsHidden(entry)
        if self.editing or not hidden then
            local d = self:FD(entry.key)
            f:Show()
            f:SetAlpha(hidden and 0.35 or (d and d.alpha or 1))
        else
            f:Hide()
        end
        entry.cur = f:GetAlpha()
        return
    end
    if entry.noAlpha then return end
    if not f then return end
    entry.cur = self:BaseAlpha(entry)
    f:SetAlpha(entry.cur)
    EachMember(entry, function(m) m:SetAlpha(entry.cur) end)
    -- (the extra frames that fade with the element, e.g. the chat tabs, are only forced while the element is not at full opacity:
    -- at 1 the game's own fading of the tabs (Blizzard fades them in and out itself) must not be reset on every re-apply)
    local fm = FadeNames(entry)
    if fm and (entry.cur ~= 1 or entry.memTouched) then
        for _, mname in ipairs(fm) do local m = _G[mname]; if m then m:SetAlpha(entry.cur) end end
        entry.memTouched = entry.cur ~= 1
    end
    if entry.afterApply then entry.afterApply(entry) end
end

function ns:ApplyEntry(entry)
    local f = entry:Frame()
    if not f or entry.busy then return end
    entry.busy = true
    self:ApplyEntryNow(entry, f)
    entry.busy = false
end

function ns:ApplyEntryNow(entry, f)
    -- (IsProtected: also a plain frame that a protected one is anchored to, like the minimap with the boss frames)
    if (entry.secure or f:IsProtected()) and InCombatLockdown() then self.pending = true return end
    local d = self:FD(entry.key) or {}
    if d.x and self:IsAttached(entry) then
        local px, py = ParentXY(self, entry)
        if px then
            if d.ax == nil then d.ax, d.ay = d.x - px, d.y - py else d.x, d.y = px + d.ax, py + d.ay end
        end
    end
    local moved = d.x ~= nil or d.scale ~= nil
    if moved then
        self:Capture(entry)
        f:SetScale(d.scale or (entry.defScale and entry.defScale()) or entry.default.scale)
        EachMember(entry, function(m, name)
            m:SetScale(d.scale or entry.default.mscale[name] or 1)
        end)
        if d.x and not (entry.skipPos and entry.skipPos(entry)) then
            f:ClearAllPoints()
            local k = UIEff() / f:GetEffectiveScale()
            f:SetPoint(entry.corner or "TOPLEFT", UIParent, "BOTTOMLEFT", d.x * k, d.y * k)
        end
    elseif entry.default then
        self:Restore(entry)
    end
    self:ApplyAlpha(entry)
    if entry.afterApply then entry.afterApply(entry) end
end

function ns:ApplyAll()
    if not self.db then return end
    self.applying = true
    for _, e in ipairs(self.entries) do self:ApplyEntry(e) end
    for _, m in ipairs(self.modules) do if m.Apply then m:Apply() end end
    self.applying = false
    if self.editing and self.RefreshOverlays then self:RefreshOverlays() end
    if self.Panel and self.Panel.Refresh then self.Panel:Refresh() end
end

function ns:ReapplyMoved()
    if self.applying or self.sliding or not self.db or InCombatLockdown() then return end
    for _, e in ipairs(self.entries) do
        local d = self:FD(e.key)
        local f = e:Frame()
        if d and d.x and f then
            -- only touch frames Blizzard actually moved/rescaled, to avoid needless re-anchoring
            local l, t = (e.corner == "TOPRIGHT" and f:GetRight() or f:GetLeft()), f:GetTop()
            local k = f:GetEffectiveScale() / UIEff()
            local off = not l or abs(l * k - d.x) > 0.6 or abs(t * k - d.y) > 0.6
                or (d.scale and abs(f:GetScale() - d.scale) > 0.001)
                -- a frame we placed has one anchor: when Blizzard adds its own (without clearing ours) the frame stretches
                or (not (e.skipPos and e.skipPos(e)) and f:GetNumPoints() > 1)
            if off then self:ApplyEntry(e) end
        end
    end
end

function ns:ResetEntry(entry)
    local lay = self:Layout()
    lay.frames[entry.key] = nil
    lay.opts[entry.key] = nil
    self:Touch()
    self:ApplyEntry(entry)
    for _, m in ipairs(self.modules) do if m.Apply then m:Apply() end end
    if self.RefreshOverlays then self:RefreshOverlays() end
end

function ns:ResetAll()
    local lay = self:Layout()
    lay.frames = {}
    lay.opts = {}
    self:Touch()
    self:ApplyAll()
end

--------------------------------------------------------------------------
-- Fade driver
--------------------------------------------------------------------------
-- mouse over the element: real buttons when we know them (the bar frame itself can be much larger)
local function Hover(e, f)
    if e.hoverPrefix then
        local names = e.hoverNames
        if not names then
            names = {}
            for i = 1, e.hoverN or 12 do names[i] = e.hoverPrefix .. i end
            e.hoverNames = names
        end
        for i = 1, #names do
            local b = _G[names[i]]
            if b and b:IsVisible() and MouseIsOver(b) then return true end
        end
        return false
    end
    if MouseIsOver(f) then return true end
    -- frames that fade with the element but are not part of it (the chat tabs)
    local fm = FadeNames(e)
    if fm then
        for _, name in ipairs(fm) do
            local m = _G[name]
            if m and m:IsShown() and MouseIsOver(m) then return true end
        end
    end
    -- elements made of several frames (the micro menu buttons...): any of them counts
    if e.members then
        for _, name in ipairs(e.members) do
            local m = _G[name]
            if m and m:IsShown() and MouseIsOver(m) then return true end
        end
    end
    return false
end

local fader, acc = CreateFrame("Frame"), 0
fader:SetScript("OnUpdate", function(_, el)
    acc = acc + el
    if acc < 0.03 then return end
    el, acc = acc, 0
    if ns.editing or not ns.db then return end
    local lay = ns:Layout()
    local combat = UnitAffectingCombat("player")
    for _, e in ipairs(ns.entries) do
        local d = lay.frames[e.key]
        local oo = lay.opts[e.key]
        local mo = oo and oo.mouseoverOnly   -- (the option is off by default: nothing to look up for most elements)
        if mo and not d then d = ns:FD(e.key, true) end
        if d and (d.fade or mo) and not ns:IsHidden(e) and not e.noAlpha then
            local f = e:Frame()
            if f then
                local base = d.alpha or 1
                local target = d.fadeAlpha or 0.25
                if mo then target = 0 end   -- Fade until mouseover wins over the idle-fade settings
                local now = GetTime()
                if not e.lastShow then e.lastShow = now end
                if ns.kbAll or (e.keepVisible and e.keepVisible()) or (not mo and d.fadeCombat ~= false and combat) or (mo and Hover(e, f)) or (not mo and d.fadeMouse and Hover(e, f)) then
                    target = base
                    e.lastShow = now
                elseif (d.fadeDelay or 0) > 0 and now - e.lastShow < d.fadeDelay then
                    target = base   -- the seconds before it fades have not passed yet
                end
                local cur = e.cur or base
                cur = cur + (target - cur) * min(1, el * 8)
                if abs(cur - target) < 0.01 then cur = target end
                e.cur = cur
                f:SetAlpha(cur)
                if e.members then
                    for _, mname in ipairs(e.members) do
                        local m = _G[mname]
                        if m then m:SetAlpha(cur) end
                    end
                end
                local fm = FadeNames(e)
                if fm then
                    for _, mname in ipairs(fm) do
                        local m = _G[mname]
                        if m then m:SetAlpha(cur) end
                    end
                end
                if e.afterApply and not e.fadeNoAfter then e.afterApply(e) end   -- (the chat re-sizes its windows there: not 30 times a second)
            end
        end
    end
end)

--------------------------------------------------------------------------
-- Camera distance: the saved value is the source of truth and is re-applied whenever the client may have reset it
--------------------------------------------------------------------------
function ns:ApplyCamera()
    local v = self.db and self.db.settings.cameraFactor
    if v then SetCVar("cameraDistanceMaxFactor", v) end
end

--------------------------------------------------------------------------
-- Combat log clearing (same as the well known one-line macro, but automatic)
--------------------------------------------------------------------------
local clearFrame = CreateFrame("Frame")
function ns:SetClearCombatLog(on)
    if self.db then self.db.settings.clearCombatLog = on and true or false end
    if on and CombatLogClearEntries then
        clearFrame:SetScript("OnUpdate", CombatLogClearEntries)
    else
        clearFrame:SetScript("OnUpdate", nil)
    end
end

--------------------------------------------------------------------------
-- Misc > "Hide the red error messages": only the red ones, the yellow notices (quest progress...) stay
--------------------------------------------------------------------------
local Errors = {}
ns.Errors = Errors
ns:RegisterModule(Errors)
function Errors:Apply()
    local hide = ns.db.settings.hideErrors
    if hide then
        UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE")
    elseif self.hidden then   -- (not ours when a macro or another addon switched them off)
        UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE")
    end
    self.hidden = hide
end

--------------------------------------------------------------------------
-- Delayed calls
--------------------------------------------------------------------------
local timers = {}
local tf = CreateFrame("Frame")
tf:SetScript("OnUpdate", function(_, el)
    for i = #timers, 1, -1 do
        local t = timers[i]
        t.left = t.left - el
        if t.left <= 0 then
            table.remove(timers, i)
            t.fn()
        end
    end
end)
function ns:After(sec, fn) timers[#timers + 1] = { left = sec, fn = fn } end
