local ADDON, ns = ...
local L = ns.L

-- Section names follow the retail Edit Mode panel
local G_UNIT, G_BARS, G_UI = L["Frames"], L["Action Bars"], L["Misc"]
ns.groupOrder = { G_UNIT, G_BARS, G_UI }

local function padOption()
    -- 2 with the retail style; 6 (Blizzard's own spacing) when the layout keeps Blizzard's bar art
    local function def()
        local lay = ns.db and ns:Layout()
        return (lay and lay.skin and lay.skin.bars == false) and 6 or 2
    end
    return { key = "padding", type = "slider", label = L["Icon padding"], min = 0, max = 20, step = 1, default = def, fmt = "%d" }
end

local function gridOptions(defOrient)
    return {
        { key = "orient", type = "dropdown", label = L["Orientation"], default = defOrient,
          values = { { value = "H", text = L["Horizontal"] }, { value = "V", text = L["Vertical"] } } },
        { key = "rows", type = "slider", label = L["Rows / columns"], min = 1, max = 12, step = 1, default = 1, fmt = "%d" },
        { key = "invert", type = "check", label = L["Invert rows (fill from the bottom)"], default = false },
        padOption(),
    }
end

-- "attach" option of the elements that hang from another one (the parent is entry.attachTo)
local function attachOptions(base, label)
    local o = {}
    for _, v in ipairs(base or {}) do o[#o + 1] = v end
    o[#o + 1] = { key = "attach", type = "check", label = label, default = true }
    return o
end
local function attachChanged(inner)
    return function(e, k, v)
        if k == "attach" then
            local d = ns:FD(e.key)
            if d then d.ax, d.ay = nil, nil end   -- the offset is taken again from where the element is now
            ns:Touch()
            ns:ApplyEntry(e)
            if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
        elseif inner then
            inner(e, k, v)
        end
    end
end
local function attached(parent, label, base, inner)
    return { attachTo = parent, options = attachOptions(base, label), onOption = attachChanged(inner) }
end
local unitUpdate = function(e) ns.UnitFrames:UpdateEntry(e) end

local function unit(key, label, frameName, extra)
    local def = { key = key, label = label, group = G_UNIT, frameName = frameName, secure = true,
        qol = true, options = ns.UnitFrameOptions,
        onOption = unitUpdate }
    for k, v in pairs(extra or {}) do def[k] = v end
    ns:Register(def)
end

unit("player", L["Player Frame"], "PlayerFrame")
unit("target", L["Target Frame"], "TargetFrame")
do
    -- the Focus Frame can be mirrored to look like the Player Frame
    local o = {}
    for _, v in ipairs(ns.UnitFrameOptions) do o[#o + 1] = v end
    o[#o + 1] = { type = "header", label = L["Layout"] }
    o[#o + 1] = { key = "mirror", type = "check", label = L["Mirror (same orientation as the Player Frame)"], default = false }
    unit("focus", L["Focus Frame"], "FocusFrame", { options = o,
        onOption = function(e, k, v)
            if k == "mirror" then ns.UnitFrames:ApplyMirror(true) else unitUpdate(e) end
        end })
end
local function attachedUnit(key, label, frameName, parent, parentLabel, extra)
    local x = attached(parent, parentLabel, ns.UnitFrameOptions, unitUpdate)
    for k, v in pairs(extra or {}) do x[k] = v end
    unit(key, label, frameName, x)
end
attachedUnit("tot", L["Target of Target"], "TargetFrameToT", "target", L["Attach to the Target Frame"], { forceOpts = { healthFmt = 2, powerFmt = 2, shortNum = true, textSize = 11 } })
attachedUnit("fot", L["Focus Target"], "FocusFrameToT", "focus", L["Attach to the Focus Frame"], { forceOpts = { healthFmt = 2, powerFmt = 2, shortNum = true, textSize = 11 } })
attachedUnit("pet", L["Pet Frame"], "PetFrame", "player", L["Attach to the Player Frame"])
-- the rune bar only exists for death knights
if select(2, UnitClass("player")) == "DEATHKNIGHT" then
    local r = attached("player", L["Attach to the Player Frame"])
    r.key, r.label, r.group, r.frameName = "runes", L["Death Knight Runes"], G_UNIT, "RuneFrame"
    ns:Register(r)
end
-- frames 2-4 are not children of frame 1 (they only hang from it): they must follow its opacity / hidden state
unit("party", L["Party Frames"], "PartyMemberFrame1", { pad = { b = 175 },
    fadeMembers = { "PartyMemberFrame2", "PartyMemberFrame3", "PartyMemberFrame4" } })

local function bar(key, label, frameName, extra)
    local def = { key = key, label = label, group = G_BARS, frameName = frameName, secure = true }
    for k, v in pairs(extra or {}) do def[k] = v end
    local opts, base = {}, def.onOption
    if def.grid then
        opts[#opts + 1] = { key = "count", type = "slider", label = L["Buttons shown"], min = 1, max = def.grid.n,
            step = 1, default = def.grid.n, fmt = "%d" }
        opts[#opts + 1] = { key = "alwaysShow", type = "check", label = L["Always show action bar (empty slots)"],
            default = def.hideFrame and true or false }
        for _, o in ipairs(def.grid.chain and { padOption() } or gridOptions(def.defOrient)) do opts[#opts + 1] = o end
        base = function(e) ns.ActionBars:LayoutGrid(e); ns.ActionBars:Extras() end
    end
    for _, o in ipairs(def.options or {}) do opts[#opts + 1] = o end
    opts[#opts + 1] = { key = "mouseoverOnly", type = "check", label = L["Fade until mouseover"], default = false }
    def.options = opts
    -- hover detection uses the real buttons
    if def.grid then
        def.hoverPrefix, def.hoverN = def.grid.prefix, def.grid.n
    elseif def.first then
        def.hoverPrefix = (def.first:gsub("%d+$", ""))
        def.hoverN = tonumber(def.last:match("%d+$"))
    end
    def.onOption = function(e, k, v)
        if k == "mouseoverOnly" then
            -- same as the generic fade settings: invisible until the mouse is over it
            local d = ns:FD(e.key, true)
            d.fade = v or nil
            d.fadeCombat = not v
            d.fadeMouse = true
            if v and d.fadeAlpha == nil then d.fadeAlpha = 0 end
            ns:ApplyAlpha(e)
        elseif base then
            base(e, k, v)
        end
    end
    ns:Register(def)
end

bar("mainbar", L["Main Action Bar"], "MainMenuBar",
    { first = "ActionButton1", last = "ActionButton12", grid = { prefix = "ActionButton", n = 12, chain = true } })
local mainOpts = ns.entryByKey.mainbar.options
mainOpts[#mainOpts + 1] = { key = "paging", type = "check", label = L["Enable Next / Previous action bar (page buttons)"], default = true }
mainOpts[#mainOpts + 1] = { key = "pagingRetail", needs = "paging", type = "check", label = L["Retail style page buttons (arrows and page number at the left of the bar)"], default = false }
mainOpts[#mainOpts + 1] = { key = "hideArt", type = "check", label = L["Hide bar art (line)"], default = false }
mainOpts[#mainOpts + 1] = { key = "hideGryphons", type = "check", label = L["Hide gryphons"], default = false }
mainOpts[#mainOpts + 1] = { key = "hideRightArt", type = "check", label = L["Hide the bar background art"], default = false }
bar("multibl", L["Bottom Left Bar"], "MultiBarBottomLeft",
    { grid = { prefix = "MultiBarBottomLeftButton", n = 12 }, defOrient = "H", blizzToggle = 1 })
bar("multibr", L["Bottom Right Bar"], "MultiBarBottomRight",
    { grid = { prefix = "MultiBarBottomRightButton", n = 12 }, defOrient = "H", blizzToggle = 2 })
bar("multir", L["Right Bar 1"], "MultiBarRight",
    { grid = { prefix = "MultiBarRightButton", n = 12 }, defOrient = "V", blizzToggle = 3 })
bar("multil", L["Right Bar 2"], "MultiBarLeft",
    { grid = { prefix = "MultiBarLeftButton", n = 12 }, defOrient = "V", blizzToggle = 4 })
bar("stance", L["Stance Bar"], "ShapeshiftBarFrame",
    { grid = { prefix = "ShapeshiftButton", n = 10 }, defOrient = "H", ovFit = { "ShapeshiftButton", 10 } })
bar("petbar", L["Pet Action Bar"], "PetActionBarFrame",
    { grid = { prefix = "PetActionButton", n = 10 }, defOrient = "H", ovFit = { "PetActionButton", 10 } })
bar("possess", L["Possess Bar (Mind Control)"], "PossessBarFrame",
    { grid = { prefix = "PossessButton", n = 2 }, defOrient = "H", ovFit = { "PossessButton", 2 } })
-- the totem bar keeps the same button size as the stance bar (75% of the action button size)
bar("totem", L["Totem Bar"], "MultiCastActionBarFrame", {
    skipPos = function() return true end,   -- placed by ActionBars:TotemPlace (the bar hangs from its own anchor frame)
    defScale = function()
        local sk = ns:Layout().skin
        if not sk.bars then return nil end
        return math.floor((sk.buttonSize or 38) * 0.75 + 0.5) / 36
    end,
})
bar("xpbar", L["Experience Bar"], "EMLXPBar", {
    secure = false, options = ns.XPBarOptions,
    onOption = function() if ns.XPBar then ns.XPBar:Apply() end end,
})
bar("bags", L["Bags"], "MainMenuBarBackpackButton", {
    secure = false,
    members = { "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot", "KeyRingButton" },
    options = {
        { key = "hideBags", type = "check", label = L["Hide all bags"], default = false },
        { key = "hideKey", type = "check", label = L["Hide keyring"], default = false },
    },
    onOption = function() if ns.ActionBars then ns.ActionBars:BagExtras() end end,
    afterApply = function() ns.ActionBars:BagExtras() end,
})
bar("micro", L["Micro Menu"], "CharacterMicroButton", {
    secure = false,
    ovIcon = true,
    members = { "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton", "QuestLogMicroButton",
        "SocialsMicroButton", "PVPMicroButton", "LFDMicroButton", "MainMenuMicroButton", "HelpMicroButton" },
})

for _, info in ipairs(ns.ActionBars.EXTRA) do
    bar("extra" .. info.id, L["Action Bar"] .. " " .. info.id, "EMLActionBar" .. info.id, {
        grid = { prefix = "EMLActionBar" .. info.id .. "Button", n = 12 }, defOrient = "H",
        defaultHidden = true, hideFrame = true,
    })
end

-- special bars: own buttons, independent of the game's action slots
for _, info in ipairs(ns.ActionBars.CUSTOM) do
    bar("extra" .. info.id, L["Action Bar"] .. " " .. info.id .. " (" .. L["Special"] .. ")", "EMLActionBar" .. info.id, {
        grid = { prefix = "EMLActionBar" .. info.id .. "Button", n = 12 }, defOrient = "H",
        defaultHidden = true, hideFrame = true,
    })
end

local function ui(key, label, frameName, extra)
    local def = { key = key, label = label, group = G_UI, frameName = frameName }
    for k, v in pairs(extra or {}) do def[k] = v end
    ns:Register(def)
end

local function castEntry(key, label, fname, blizz, inst, mirror)
    local opts = ns.CastbarOptions
    if mirror then
        -- the target / focus cast bars can put the spell icon on the right
        opts = {}
        for _, v in ipairs(ns.CastbarOptions) do
            opts[#opts + 1] = v
            if v.key == "icon" then
                opts[#opts + 1] = { key = "mirror", needs = "icon", type = "check", label = L["Icon on the right (mirror)"], default = false }
            end
        end
    end
    ui(key, label, fname, {
        group = G_UNIT, noAlpha = true, options = opts,
        -- while the own bar is on it is the element; the player bar falls back to Blizzard's
        Frame = function()
            local I = ns[inst]
            if I and I.on then return _G[fname] end
            return (blizz and _G[blizz]) or _G[fname]
        end,
        onOption = function() if ns[inst] then ns[inst]:Apply() end end,
    })
end
castEntry("castbar", L["Cast Bar"], "EMLCastBar", "CastingBarFrame", "Castbar")
castEntry("targetcast", L["Target Cast Bar"], "EMLTargetCastBar", nil, "CastbarTarget", true)
castEntry("focuscast", L["Focus Cast Bar"], "EMLFocusCastBar", nil, "CastbarFocus", true)
ui("swing", L["Swing Timer"], "EMLSwingTimer", { group = G_UNIT, defaultHidden = true, hideFrame = true,
    options = ns.SwingOptions, onOption = function() ns.SwingTimer:Apply() end })
ui("minimap", L["Minimap"], "MinimapCluster")
for _, b in ipairs(ns.DRTracker.BARS) do
    ui(b.key, b.label, b.frame, { group = G_UNIT, noAlpha = true, onOption = function() ns.DRTracker:Apply() end,
        afterApply = function() if ns.DRTracker then ns.DRTracker:Apply() end end })
end
local function auraOptions()
    return {
        { key = "perRow", type = "slider", label = L["Icons per row"], min = 1, max = 16, step = 1, default = 8, fmt = "%d" },
        { key = "rowGap", type = "slider", label = L["Row spacing"], min = -30, max = 30, step = 1, default = 0, fmt = "%d" },
    }
end
local function auraChanged()
    if ns.Buffs then ns.Buffs:Anchor() end
    if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
end

ui("buffs", L["Buffs"], "EMLBuffHolder", {
    group = G_UNIT,
    options = auraOptions(), onOption = auraChanged,
    corner = "TOPRIGHT", noAlpha = true,
    members = ns.Buffs.buffMembers,
    ovPrefixes = { { "BuffButton", 40 }, { "TempEnchant", 3 }, { "EMLPreviewBuff", 32 } },
    afterApply = function() if ns.Buffs then ns.Buffs:Anchor() end end,
})
ui("debuffs", L["Debuffs"], "EMLDebuffHolder", {
    group = G_UNIT,
    attachTo = "buffs",   -- the debuffs follow the buffs wherever they are put (unless "attach" is switched off)
    options = attachOptions(auraOptions(), L["Attach to the Buffs"]), onOption = attachChanged(auraChanged),
    corner = "TOPRIGHT", noAlpha = true,
    members = ns.Buffs.debuffMembers,
    ovPrefixes = { { "DebuffButton", 16 }, { "EMLPreviewDebuff", 16 } },
    afterApply = function() if ns.Buffs then ns.Buffs:Anchor() end end,
})
ui("tooltip", L["Tooltip"], "EMLTooltipAnchor", {
    noAlpha = true,
    options = {
        { key = "anchorCursor", type = "check", label = L["Tooltip follows the cursor"], default = false },
        { key = "bgAlpha", type = "slider", label = L["Tooltip background opacity"], min = 0, max = 1, step = 0.05, default = 1, fmt = "%.2f" },
    },
})
ui("fps", L["FPS / MS Counter"], "EMLFpsCounter", {
    options = {
        { key = "display", type = "dropdown", label = L["Show"], default = "BOTH",
          values = { { value = "BOTH", text = L["FPS and MS"] }, { value = "FPS", text = L["Only FPS"] }, { value = "MS", text = L["Only MS"] } } },
        { key = "fontSize", type = "slider", label = L["Font size"], min = 8, max = 32, step = 1, default = 14, fmt = "%d" },
    },
    onOption = function() if ns.FpsCounter then ns.FpsCounter:Apply() end end,
})
ui("mbfframe", L["Minimap Button Frame"], "EMLMinimapButtons", {
    options = { { key = "columns", type = "slider", label = L["Columns"], min = 1, max = 12, step = 1, default = 6, fmt = "%d" } },
    onOption = function() if ns.MinimapButtons then ns.MinimapButtons:Layout() end end,
})
ui("tracker", L["Objective Tracker"], "WatchFrame", {
    options = {
        { key = "width", type = "slider", label = L["Width"], min = 150, max = 700, step = 1, default = 306, fmt = "%d" },
        { key = "height", type = "slider", label = L["Height"], min = 100, max = 1000, step = 1, default = 500, fmt = "%d" },
    },
    onOption = function() if ns.Tracker then ns.Tracker:Apply() end end,
    afterApply = function() if ns.Tracker then ns.Tracker:Apply() end end,
})
ui("durability", L["Equipment Durability"], "DurabilityFrame", {
    ovRegions = { "DurabilityHead", "DurabilityShoulders", "DurabilityChest", "DurabilityWrists", "DurabilityHands", "DurabilityWaist",
        "DurabilityLegs", "DurabilityFeet", "DurabilityMainHand", "DurabilityOffHand", "DurabilityRanged" },
})
ui("totemtimers", L["Totem Timers"], "TotemFrame", (function() local x = attached("player", L["Attach to the Player Frame"]); x.group = G_UNIT; return x end)())   -- the totem icons with their timers under the player frame
ui("vehicle", L["Vehicle Seats"], "VehicleSeatIndicator")
ui("vehicleleave", L["Leave Vehicle"], "MainMenuBarVehicleLeaveButton")   -- the red "leave vehicle" button
ui("mirror", L["Mirror Timer"], "MirrorTimer1")
ui("loot", L["Loot Roll Frames"], "GroupLootFrame1")
ui("bagsframe", L["Bags (unified)"], "EMLBagsFrame", {
    noAlpha = true, noOverlay = true, noList = true, options = ns.BagsOptions,
    onOption = function() if ns.Bags then ns.Bags:Relayout() end end,
})
ui("bankframe", L["Bank (unified)"], "EMLBankFrame", {
    noAlpha = true, noOverlay = true, noList = true, options = ns.BankOptions,
    onOption = function() if ns.Bank then ns.Bank:Relayout() end end,
})
ui("chat", L["Chat Frame"], "ChatFrame1", {
    fadeNoAfter = true,
    keepVisible = function() return ChatFrame1EditBox and ChatFrame1EditBox:IsShown() end,   -- while you are typing
    -- the chat tabs and buttons fade (and show on mouseover) together with the window
    fadeMembers = function()
        local t = { "ChatFrameMenuButton", "ChatFrame1ButtonFrame", "FriendsMicroButton" }
        for i = 1, (NUM_CHAT_WINDOWS or 7) do t[#t + 1] = "ChatFrame" .. i .. "Tab" end
        return t
    end,
    options = {
        { key = "width", type = "slider", label = L["Width"], min = 150, max = 1200, step = 1, default = 430, fmt = "%d" },
        { key = "height", type = "slider", label = L["Height"], min = 60, max = 900, step = 1, default = 120, fmt = "%d" },
    },
    onOption = function() if ns.Chat then ns.Chat:Fix(); if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end end end,
    afterApply = function() if ns.Chat then ns.Chat:Unclamp(); ns.Chat:ApplySize() end end,
})
ui("chatedit", L["Chat Edit Box"], "ChatFrame1EditBox", {
    options = ns.ChatEditOptions,
    onOption = function() ns.Chat:Apply() end,
    skipPos = function(e) return ns:GetOpt(e, "mode") ~= "FREE" end,
    onMoved = function(e)
        ns:SetOpt(e, "mode", "FREE")
    end,
})
