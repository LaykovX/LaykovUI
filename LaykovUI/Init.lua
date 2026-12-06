local ADDON, ns = ...
local L = ns.L

local ev = CreateFrame("Frame")
ns:Probe("Init:4", ev)
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
ev:RegisterEvent("PLAYER_TALENT_UPDATE")
ev:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:RegisterEvent("UI_SCALE_CHANGED")
ev:RegisterEvent("DISPLAY_SIZE_CHANGED")

local function GameMenuButton()
    if not GameMenuFrame or EMLGameMenuButton then return end
    local b = CreateFrame("Button", "EMLGameMenuButton", GameMenuFrame, "UIPanelButtonTemplate")
    b:SetSize(150, 24)
    b:SetText("Edit Mode")
    b:SetPoint("TOP", GameMenuFrame, "BOTTOM", 0, 2)
    b:SetScript("OnClick", function()
        HideUIPanel(GameMenuFrame)
        ns:Toggle()
    end)
    local k = CreateFrame("Button", "EMLGameMenuKeybindButton", GameMenuFrame, "UIPanelButtonTemplate")
    k:SetSize(150, 24)
    k:SetText(L["Quick Keybind Mode"])
    k:SetPoint("TOP", b, "BOTTOM", 0, -2)
    k:SetScript("OnClick", function()
        HideUIPanel(GameMenuFrame)
        ns.Keybind:Start()
    end)
end

-- Static popups (new/rename/delete layout, unsaved changes) must appear above the edit panel
if StaticPopup_Show then
    hooksecurefunc("StaticPopup_Show", ns.GC("hook StaticPopup_Show", function()
        for i = 1, 4 do
            local p = _G["StaticPopup" .. i]
            if p and p:IsShown() and p.which and p.which:find("^EML_") then
                p:SetFrameStrata("FULLSCREEN_DIALOG")
                p:SetFrameLevel(200)
            end
        end
    end))
end

ev:SetScript("OnEvent", ns.GC("Init:48 OnEvent", function(_, event, arg1)
    if event == "PLAYER_LOGOUT" then
        pcall(function() ns:SaveCompact() end)
    elseif event == "ADDON_LOADED" then
        if arg1 == ADDON then ns:InitDB() end
    elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
        -- another resolution or UI Scale: the layouts are fitted to the new screen
        if ns.ready and not ns.editing then
            ns:After(0.6, function()
                if InCombatLockdown() then ns.pending = true return end
                ns:FitLayouts()
                ns:ApplyAll()
            end)
        end
    elseif event == "PLAYER_LOGIN" then
        GameMenuButton()
        pcall(function() ns:FitLayouts() end)
        local ok, err = pcall(function() ns.Panel:Init() end)
        if not ok then ns.Print("Panel error: " .. tostring(err)) end
        ns.ready = true
        if ns.db.settings.clearCombatLog then ns:SetClearCombatLog(true) end
        ns:ApplyCamera()
        -- the client can reset camera cvars while the world loads: apply again a bit later
        ns:After(1, function() ns:ApplyCamera() end)
        ns:After(4, function() ns:ApplyCamera() end)
        local ok2, err2 = pcall(function() ns:ApplyAll() end)
        if not ok2 then ns.Print("Apply error: " .. tostring(err2)) end
        if UIParent_ManageFramePositions then
            hooksecurefunc("UIParent_ManageFramePositions", ns.GC("hook UIParent_ManageFramePositions", function() ns:ReapplyMoved() end))
        end
        -- the loot roll frames: Blizzard anchors each one again at every roll without clearing the old anchor, which stretched
        -- a moved frame (not protected: works in combat too)
        if GroupLootContainer_Update then
            hooksecurefunc("GroupLootContainer_Update", ns.GC("hook GroupLootContainer_Update", function()
                local e = ns.entryByKey and ns.entryByKey.loot
                local d = e and ns:FD(e.key)
                local f = e and e:Frame()
                if d and d.x and f and f:GetNumPoints() > 1 then ns:ApplyEntry(e) end
            end))
        end
        -- ... and the moment Blizzard adds its own anchor to the moved frame, ours is put back alone (not protected: any time)
        do
            local e = ns.entryByKey and ns.entryByKey.loot
            local lf = e and e:Frame()
            if lf and lf.SetPoint then
                hooksecurefunc(lf, "SetPoint", function()
                    if e.busy or ns.applying then return end
                    local d = ns:FD(e.key)
                    if d and d.x and lf:GetNumPoints() > 1 then ns:ApplyEntry(e) end
                end)
            end
        end
        ns:After(2, function() ns:ApplyAll() end)
        for _, t in ipairs({ 1, 3 }) do ns:After(t, function() ns:ApplyCompact() end) end   -- the Compact Raid Frames switch
        ns:After(2, function() if ns.VehicleDriver then ns.VehicleDriver() end end)   -- the vehicle bar follows a secure state
        for _, t in ipairs({ 1, 3, 6, 10 }) do ns:After(t, function() ns.Chat:Fix() end) end
    elseif event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "PLAYER_TALENT_UPDATE" or event == "UPDATE_BONUS_ACTIONBAR" then
        -- Blizzard re-lays out the bars when the spec / bar page changes: put ours back
        if ns.ready then
            for _, t in ipairs({ 0.3, 1.2 }) do
                ns:After(t, function()
                    if InCombatLockdown() then ns.pending = true return end
                    ns:ReapplyMoved()
                    for _, e in ipairs(ns.entries) do if e.grid then ns:ApplyEntry(e) end end
                    if ns.ActionBars then ns.ActionBars:Apply() end
                end)
            end
        end
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        if ns.ready then ns:SetClearCombatLog(ns.db.settings.clearCombatLog) end
        if ns.ready then ns:After(1, function() ns:ApplyCompact() end) end
    elseif event == "PLAYER_ENTERING_WORLD" then
        if ns.ready then ns:SetClearCombatLog(ns.db.settings.clearCombatLog); ns:ApplyCamera() end
        if ns.ready then
            ns:After(0.5, function() ns:ReapplyMoved(); ns.ActionBars:Apply() end)
            ns:After(1.5, function() ns.Chat:Fix() end)
            ns:After(4, function() ns.Chat:Fix() end)
            ns:After(2, function() ns:ApplyCompact() end)
            ns:ApplySArena()
            ns:After(2, function() ns:ApplySArena() end)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if ns.pending and ns.ready then
            ns.pending = false
            ns:ApplyAll()
        end
        if ns.pendingCompact then ns.pendingCompact = nil; ns:ApplyCompact() end
        if ns.pendingSArena then ns.pendingSArena = nil; ns:ApplySArena() end
    end
end))


--------------------------------------------------------------------------
-- Compact Raid Frames: the whole addon is the separate Laykov_Frames addon; the switch of the PvP tab shows or hides it
--------------------------------------------------------------------------
-- where is the player: the kind of instance, as the "Instance Size Type" list of the PvP tab names it
function ns:CompactPlace()
    local _, itype = IsInInstance()
    if itype == "arena" then return "arena" end
    if itype == "pvp" then return "battleground" end
    if itype == "party" then return "party" end
    if itype == "raid" then
        local size = select(5, GetInstanceInfo()) or 25
        if size <= 10 then return "raid10" elseif size <= 20 then return "raid20" elseif size <= 25 then return "raid25" end
        return "raid40"
    end
    return "none"
end

function ns:CompactAllowedHere()
    local s = ns.db and ns.db.settings
    if not s or not s.compactFrames then return false end
    if not s.compactFilter then return true end
    return (s.compactWhere and s.compactWhere[ns:CompactPlace()]) and true or false
end

--------------------------------------------------------------------------
-- The settings of the Compact Raid Frames (CompactRaidFrameDB, one per character) travel with the layout: they are saved in
-- layout.compactProfile when leaving the game or switching layout (not in Default or the presets, which are never changed),
-- and loaded from it when the Compact addon starts or the layout is switched.
--------------------------------------------------------------------------
function ns:SaveCompact()
    local DB = _G.CompactRaidFrameDB
    if not (ns.db and ns.cdb and type(DB) == "table" and DB[1]) then return end
    if ns:IsProtected(ns:ActiveName()) then return end
    local lay = ns:Layout()
    if lay then lay.compactProfile = ns.deepcopy(DB) end
end

function ns:LoadCompact(live)
    local DB = _G.CompactRaidFrameDB
    if not (ns.db and ns.cdb and type(DB) == "table") then return end
    local lay = ns:Layout()
    local src = lay and lay.compactProfile
    if type(src) ~= "table" or not src[1] then return end
    for k in pairs(DB) do DB[k] = nil end
    for k, v in pairs(ns.deepcopy(src)) do DB[k] = v end
    if live and not InCombatLockdown() and CompactUnitFrameProfiles_ActivateRaidProfile then
        local name = DB.ACTIVE_CUF_PROFILE or (DB[1] and DB[1].name)
        if name then pcall(CompactUnitFrameProfiles_ActivateRaidProfile, name) end
    end
end
-- called by the Compact part right after it created / loaded its saved settings
_G.EML_CompactSync = function() ns:LoadCompact(false) end

local compactHooked
function ns:ApplyCompact(manual)
    if not ns.db or not CompactRaidFrameManager then return end
    if InCombatLockdown() then ns.pendingCompact = true return end
    local on = ns:CompactAllowedHere()
    ns.compactActive = on
    if CompactRaidFrameManager_SetSetting then pcall(CompactRaidFrameManager_SetSetting, "IsShown", on) end
    if on then
        if RegisterStateDriver then pcall(RegisterStateDriver, CompactRaidFrameManager, "visibility", "[group]show;hide") end
        if CompactRaidFrameManager_UpdateShown then pcall(CompactRaidFrameManager_UpdateShown, CompactRaidFrameManager) end
    else
        if UnregisterStateDriver then pcall(UnregisterStateDriver, CompactRaidFrameManager, "visibility") end
        CompactRaidFrameManager:Hide()
    end
    if not compactHooked and CompactRaidFrameManager_UpdateShown then
        compactHooked = true
        -- the addon shows its side tab whenever the group changes: keep it away while the switch is off
        hooksecurefunc("CompactRaidFrameManager_UpdateShown", ns.GC("hook CompactRaidFrameManager_UpdateShown", function(self)
            if ns.db and not ns.compactActive and not InCombatLockdown() then self:Hide() end
        end))
    end
    -- our own raid / party frames step aside while these are on
    if ns.RaidFrames then ns.RaidFrames:Apply() end
    if ns.PartyFrames then ns.PartyFrames:Apply() end
end

--------------------------------------------------------------------------
-- Arena Frames: the separate Laykov_Sarena addon stays enabled in the addon list; the switch of the PvP tab shows or hides its frames
-- (the parent frame "sArena" holds every enemy frame), with no reload
--------------------------------------------------------------------------
local sarenaHooked
function ns:ApplySArena()
    local root = _G.sArena
    if not ns.db or not root or not root.Hide then return end
    ns.sarenaActive = ns.db.settings.sArenaFrames and true or false
    if not sarenaHooked then
        sarenaHooked = true
        -- the addon shows its frames whenever the arena starts: keep them away while the switch is off
        hooksecurefunc(root, "Show", ns.GC("hook sArena Show", function(self)
            if ns.db and not ns.sarenaActive and not InCombatLockdown() then self:Hide() end
        end))
    end
    if InCombatLockdown() then ns.pendingSArena = true return end
    if ns.sarenaActive then root:Show() else root:Hide() end
end

--------------------------------------------------------------------------
-- Bulk buying: the quantity box of a vendor item accepts more than one stack (as many stacks as needed, as far as gold,
-- stock and the free bag slots allow)
--------------------------------------------------------------------------
local bulk = CreateFrame("Frame")
ns:Probe("Init:155", bulk)
local bulkIndex, bulkLeft, bulkWait
bulk:Hide()
bulk:SetScript("OnUpdate", ns.GC("Init:160 OnUpdate", function(self, el)
    bulkWait = bulkWait - el
    if bulkWait > 0 then return end
    bulkWait = 0.12
    if not bulkIndex or bulkLeft <= 0 or not MerchantFrame or not MerchantFrame:IsShown() then self:Hide() return end
    local _, _, price, qty, avail = GetMerchantItemInfo(bulkIndex)
    local maxStack = GetMerchantItemMaxStack and GetMerchantItemMaxStack(bulkIndex) or 1
    if not price or maxStack < 1 then self:Hide() return end
    -- the quantity box counts purchases: for an item sold in bundles (Symbol of Kings, 20 each) one is a whole bundle
    local n = min(bulkLeft, maxStack)
    if avail and avail >= 0 then n = min(n, avail) end
    if price > 0 then n = min(n, floor(GetMoney() / price)) end
    if n < 1 then self:Hide() return end
    BuyMerchantItem(bulkIndex, n)
    bulkLeft = bulkLeft - n
end))

-- Shift+click on a vendor item opens the quantity box; with the option on it accepts more than one stack (up to the chosen
-- maximum) and the purchase is made stack by stack
hooksecurefunc("OpenStackSplitFrame", ns.GC("hook OpenStackSplitFrame", function(maxStack, parent)
    local s = ns.db and ns.db.settings
    if not s or not s.bulkBuy or not parent or not StackSplitFrame or not MerchantFrame or not MerchantFrame:IsShown() then return end
    local pname = parent.GetName and parent:GetName()
    if not (pname and pname:find("^MerchantItem%d+ItemButton$")) or parent.extendedCost then return end
    if not parent.emlBulk then
        parent.emlBulk = true
        local orig = parent.SplitStack
        parent.SplitStack = function(btn, split)
            local ss = ns.db and ns.db.settings
            local per = GetMerchantItemMaxStack and GetMerchantItemMaxStack(btn:GetID()) or 1
            if ss and ss.bulkBuy and split and split > per and not btn.extendedCost then
                bulkIndex = btn:GetID()
                bulkLeft = split
                bulkWait = 0
                bulk:Show()
            elseif orig then
                orig(btn, split)
            end
        end
    end
    -- the chosen maximum is in items: a bundle of 20 with a maximum of 200 allows 10 purchases
    local _, _, price, bundle = GetMerchantItemInfo(parent:GetID())
    bundle = max(tonumber(bundle) or 1, 1)
    local want = floor(min(tonumber(s.bulkBuyQty) or 255, 9999) / bundle)
    if price and price > 0 then want = min(want, floor(GetMoney() / price)) end
    StackSplitFrame.maxStack = max(maxStack or 1, want)
end))

SLASH_EDITMODELAYKOV1 = "/eml"
SLASH_EDITMODELAYKOV2 = "/editmode"
SLASH_EDITMODELAYKOV3 = "/laykov"
SLASH_EDITMODELAYKOV4 = "/lui"
SlashCmdList["EDITMODELAYKOV"] = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = msg:match("^(%S+)%s*(.-)$")
    if not cmd or cmd == "toggle" then
        ns:Toggle()
    elseif cmd == "bars" then
        -- diagnostics for the optional Blizzard bars
        for _, e in ipairs(ns.entries) do
            if e.blizzToggle then
                local f = e:Frame()
                ns.Print(string.format("%s: toggle=%s shown=%s visible=%s alwaysShow=%s", e.label,
                    tostring(ns:GetBlizzBar(e.blizzToggle)), tostring(f and f:IsShown()), tostring(f and f:IsVisible()),
                    tostring(ns:GetOpt(e, "alwaysShow"))))
            end
        end
    elseif cmd == "form" then
        -- diagnostics for the form / stance pages: run it in each form and compare
        local function Dump(name)
            local b = _G[name]
            if not b then return name .. ": -" end
            local act = ActionButton_GetPagedID and ActionButton_GetPagedID(b) or b:GetAttribute("action") or "?"
            local tex = act and act ~= "?" and GetActionTexture(act)
            return string.format("%s: action=%s shown=%s alpha=%.1f icon=%s", name, tostring(act), tostring(b:IsShown()),
                b:GetAlpha(), tostring(tex and tex:match("[^\\]+$")))
        end
        ns.Print(string.format("bonusbar offset=%s  page=%s  bonus bar shown=%s", tostring(GetBonusBarOffset()),
            tostring(GetActionBarPage and GetActionBarPage()), tostring(BonusActionBarFrame and BonusActionBarFrame:IsShown())))
        ns.Print(string.format("form=%s  HasBonusActionBar=%s  class=%s  slot73=%s  slot74=%s", tostring(GetShapeshiftForm and GetShapeshiftForm()),
            tostring(HasBonusActionBar and HasBonusActionBar()), tostring(select(2, UnitClass("player"))),
            tostring(HasAction(73)), tostring(HasAction(74))))
        for _, n in ipairs({ "ActionButton1", "ActionButton2", "BonusActionButton1", "BonusActionButton2",
                "EMLActionBar7Button1", "EMLActionBar7Button2" }) do
            ns.Print(Dump(n))
        end
    elseif cmd == "mem" then
        -- what the memory of the addon is made of (the game only reports the total per addon: the parts are estimated)
        local function Count(t, seen)
            seen = seen or {}
            if type(t) ~= "table" or seen[t] then return 0 end
            seen[t] = true
            local n = 0
            for k, v in pairs(t) do
                n = n + 1
                if type(k) == "string" then n = n + #k / 24 end
                if type(v) == "string" then n = n + #v / 24 elseif type(v) == "table" then n = n + Count(v, seen) end
            end
            return n
        end
        local function KB(nodes) return string.format("%.0f KB", nodes * 40 / 1024) end   -- about 40 bytes per entry
        collectgarbage(); collectgarbage()
        UpdateAddOnMemoryUsage()
        local total = GetAddOnMemoryUsage("LaykovUI") / 1024
        ns.Print(string.format("LaykovUI: %.2f MB after a garbage collection (Laykov_Frames and Laykov_Sarena are separate addons)", total))
        local rows, seen = {}, {}
        if ns.db then
            for name, lay in pairs(ns.db.layouts or {}) do rows[#rows + 1] = { "layout " .. name, Count(lay, seen) } end
            for k, v in pairs(ns.db) do
                if k ~= "layouts" then rows[#rows + 1] = { "saved: " .. tostring(k), Count(v, seen) } end
            end
        end
        rows[#rows + 1] = { "character data", Count(ns.cdb, seen) }
        rows[#rows + 1] = { "texts / translation", Count(ns.L, seen) }
        local items = ns.RaidFrames and ns.SpellIndexInfo and ns.SpellIndexInfo()
        table.sort(rows, function(a, b) return a[2] > b[2] end)
        local sum = 0
        for i, r in ipairs(rows) do
            sum = sum + r[2]
            if i <= 8 and r[2] > 20 then ns.Print(string.format("  %-28s ~%s", r[1], KB(r[2]))) end
        end
        ns.Print(string.format("  saved data and tables in total ~%s", KB(sum)))
        if ns.SpellIndexInfo then
            local n, done = ns.SpellIndexInfo()
            ns.Print(string.format("  spell list of the slot editor: %d names (%s) ~%.1f MB", n, done and "built" or "not built yet", n * 150 / 1048576))
        end
        ns.Print(string.format("  the rest (~%.2f MB) is the code itself, the frames / textures that were created and the other lists", math.max(0, total - sum * 40 / 1048576)))
    elseif cmd == "gcscan" then
        -- finds who makes the garbage: each frame of the addon (the scripts it runs) is switched off in turn and the growth of
        -- the memory is measured with the collector stopped. Leave the character where the garbage is made (a group, combat...)
        local secs = math.max(3, math.min(tonumber(rest) or 4, 20))
        local probes = ns.probes
        local results, idx = {}, 0
        local saved
        collectgarbage(); collectgarbage("stop")
        local function Rate(cb)
            UpdateAddOnMemoryUsage()
            local b = GetAddOnMemoryUsage("LaykovUI")
            ns:After(secs, function()
                UpdateAddOnMemoryUsage()
                cb((GetAddOnMemoryUsage("LaykovUI") - b) / secs)
            end)
        end
        local function Restore()
            if saved then
                saved.frame:SetScript("OnUpdate", saved.upd)
                saved.frame:SetScript("OnEvent", saved.evt)
                saved = nil
            end
        end
        local base
        local function Next()
            Restore()
            idx = idx + 1
            if idx > #probes then
                Rate(function(r2)
                    collectgarbage("restart")
                    table.sort(results, function(a, b) return a[2] > b[2] end)
                    ns.Print(string.format("Garbage of the addon: %.1f KB/s at the start, %.1f KB/s at the end (the difference is the noise). What each part adds:", base, r2))
                    for i, r in ipairs(results) do if i <= 12 then ns.Print(string.format("  %-28s %.1f KB/s", r[1], r[2])) end end
                end)
                return
            end
            local p = probes[idx]
            saved = { frame = p.frame, upd = p.frame:GetScript("OnUpdate"), evt = p.frame:GetScript("OnEvent") }
            p.frame:SetScript("OnUpdate", nil); p.frame:SetScript("OnEvent", nil)
            Rate(function(r) results[#results + 1] = { p.name, base - r }; Next() end)
        end
        ns.Print(string.format("Measuring (%d parts, about %d seconds)...", #probes, secs * (#probes + 1)))
        Rate(function(r) base = r; Next() end)
    elseif cmd == "gcprof" then
        -- the garbage made by each script / hook of LaykovUI (what they allocate in the seconds given)
        local secs = math.max(5, math.min(tonumber(rest) or 10, 60))
        wipe(ns.gcAcc); wipe(ns.gcCalls)
        ns.gcOn = true
        ns.Print(string.format("Measuring %d seconds (play as usual)...", secs))
        ns:After(secs, function()
            ns.gcOn = false
            local rows = {}
            for label, kb in pairs(ns.gcAcc) do rows[#rows + 1] = { label, kb / secs, (ns.gcCalls[label] or 0) / secs } end
            table.sort(rows, function(a, b) return a[2] > b[2] end)
            for i = 1, math.min(#rows, 12) do ns.Print(string.format("  %-34s %.1f KB/s  (%.0f calls/s)", rows[i][1], rows[i][2], rows[i][3])) end
            if #rows == 0 then ns.Print("  nothing measured") end
        end)
    elseif cmd == "garbage" then
        -- how much garbage each addon makes per second: the collector is stopped for a while and the growth is measured
        local secs = math.max(5, math.min(tonumber(rest) or 10, 60))
        collectgarbage(); collectgarbage()
        collectgarbage("stop")
        UpdateAddOnMemoryUsage()
        local before = {}
        for i = 1, GetNumAddOns() do before[i] = GetAddOnMemoryUsage(i) end
        ns.Print(string.format("Measuring %d seconds (play as usual)...", secs))
        ns:After(secs, function()
            UpdateAddOnMemoryUsage()
            local rows = {}
            for i = 1, GetNumAddOns() do
                local d = GetAddOnMemoryUsage(i) - before[i]
                if d > 1 then rows[#rows + 1] = { (GetAddOnInfo(i)), d / secs } end
            end
            collectgarbage("restart")
            table.sort(rows, function(a, b) return a[2] > b[2] end)
            for i = 1, math.min(#rows, 6) do ns.Print(string.format("  %-24s %.1f KB/s", rows[i][1], rows[i][2])) end
            if #rows == 0 then ns.Print("  nothing measurable") end
        end)
    elseif cmd == "cpu" then
        -- which addon eats the CPU: needs the script profiler (/console scriptProfile 1, then /reload)
        if GetCVar("scriptProfile") ~= "1" then
            ns.Print("Profiler is off. Run  /console scriptProfile 1  then  /reload , play for a minute and use /lui cpu again.")
            return
        end
        if rest == "reset" then ResetCPUUsage(); ns.cpuStart = GetTime(); ns.Print("CPU counters reset.") return end
        ns.cpuStart = ns.cpuStart or ns.loadTime or GetTime()
        UpdateAddOnCPUUsage()
        local list = {}
        for i = 1, GetNumAddOns() do
            local name = GetAddOnInfo(i)
            list[#list + 1] = { name, GetAddOnCPUUsage(i) }
        end
        table.sort(list, function(a, b) return a[2] > b[2] end)
        local secs = math.max(1, GetTime() - ns.cpuStart)
        ns.Print(string.format("CPU: %.1f s measured (ms total  |  ms per second)", secs))
        for i = 1, math.min(8, #list) do
            ns.Print(string.format("%d. %s  %.0f  |  %.2f", i, list[i][1], list[i][2], list[i][2] / secs))
        end
        UpdateAddOnMemoryUsage()
        for i = 1, GetNumAddOns() do
            if GetAddOnInfo(i) == "LaykovUI" then ns.Print(string.format("LaykovUI memory: %.0f KB (run again in 30 s: a big growth = garbage)", GetAddOnMemoryUsage(i))) end
        end
    elseif cmd == "keybind" or cmd == "kb" then
        ns.Keybind:Toggle()
    elseif cmd == "copylayout" then
        -- /lui copylayout Main Default : the second layout becomes a copy of the first
        local a, b = rest:match("^(%S+)%s+(%S+)$")
        local src, dst
        for _, name in ipairs(ns:LayoutNames()) do
            if a and name:lower() == a:lower() then src = name end
            if b and name:lower() == b:lower() then dst = name end
        end
        if src and dst and ns:ReplaceLayout(src, dst) then
            ns.Print(string.format("%s -> %s: done. /reload to save it.", src, dst))
        else
            ns.Print("/lui copylayout <from> <to>   (layouts: " .. table.concat(ns:LayoutNames(), ", ") .. ")")
        end
    elseif cmd == "layout" then
        if rest == "" then
            ns.Print(L["Layouts"] .. ": " .. table.concat(ns:LayoutNames(), ", ") .. "  (" .. ns:ActiveName() .. ")")
        else
            for _, name in ipairs(ns:LayoutNames()) do
                if name:lower() == rest then ns:SwitchLayout(name) ns.Print(name) return end
            end
            ns.Print(L["Layout not found."])
        end
    else
        ns.Print("/lui  |  /lui keybind  |  /lui layout [name]")
    end
end

--------------------------------------------------------------------------
-- Vehicles: Blizzard moves the unit frames back to their default place when you enter one, and leaving a vehicle in
-- combat can leave the vehicle bar behind. Put everything back as soon as the game allows it.
--------------------------------------------------------------------------
do
    local PIN_KEYS = { "player", "pet", "runes", "target", "focus", "tot", "fot", "party", "totemtimers",
        "mainbar", "multibl", "multibr", "multir", "multil", "stance", "petbar", "totem", "vehicleleave" }
    local untilT = 0
    local watch = CreateFrame("Frame")
    ns:Probe("Init:393", watch)
    watch:Hide()

    local function Check()
        if not ns.db or not ns.ready then return end
        for _, key in ipairs(PIN_KEYS) do
            local e = ns.entryByKey[key]
            local d = e and ns:FD(key)
            local f = e and e:Frame()
            if f and d and d.x and f:GetLeft() and not (e.secure and InCombatLockdown()) then
                local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
                local x = (e.corner == "TOPRIGHT" and f:GetRight() or f:GetLeft()) * k
                if math.abs(x - d.x) > 0.6 or math.abs(f:GetTop() * k - d.y) > 0.6 then ns:ApplyEntry(e) end
            end
        end
    end
    -- Blizzard moves these frames several times in a row: put each one back the moment it is moved (no visible jumps)
    local function Fix(e)
        local d = ns:FD(e.key)
        local f = e:Frame()
        if not (d and d.x and f and f:GetLeft()) or (e.secure and InCombatLockdown()) then return end
        local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local x = (e.corner == "TOPRIGHT" and f:GetRight() or f:GetLeft()) * k
        if math.abs(x - d.x) > 0.6 or math.abs(f:GetTop() * k - d.y) > 0.6 then ns:ApplyEntry(e) end
    end
    local hooked = {}
    local function HookFrames()
        for _, key in ipairs(PIN_KEYS) do
            local e = ns.entryByKey[key]
            local f = e and e:Frame()
            if f and not hooked[f] and f.SetPoint then
                hooked[f] = true
                hooksecurefunc(f, "SetPoint", function()
                    if GetTime() <= untilT then Fix(e) end
                end)
            end
        end
    end
    local acc = 0
    watch:SetScript("OnUpdate", ns.GC("Init:437 OnUpdate", function(self, el)
        acc = acc + el
        if acc < 0.1 then return end
        acc = 0
        if GetTime() > untilT then self:Hide() return end
        Check()
    end))
    function ns:PinFrames(sec)
        HookFrames()
        untilT = math.max(untilT, GetTime() + (sec or 3))
        watch:Show()
    end

    local ReleaseBars   -- (defined below)
    -- out of combat: if the vehicle art is still up but we are not in a vehicle, release it
    local function VehicleCleanup()
        if InCombatLockdown() or (UnitHasVehicleUI and UnitHasVehicleUI("player")) then return end
        if VehicleMenuBar and VehicleMenuBar:IsShown() then
            if VehicleMenuBar_ReleaseSkins then pcall(VehicleMenuBar_ReleaseSkins) end
            if VehicleMenuBar:IsShown() then pcall(VehicleMenuBar.Hide, VehicleMenuBar) end
            if MainMenuBar_UpdateArt then pcall(MainMenuBar_UpdateArt, MainMenuBar) end
        end
        if ns.ActionBars and ns.ActionBars.SyncBonus then ns.ActionBars:SyncBonus() end
        ReleaseBars()
        if VehicleMenuBar and not VehicleMenuBar:IsShown() and VehicleMenuBar.emlFaded then VehicleMenuBar.emlFaded = nil; VehicleMenuBar:SetAlpha(1) end
    end

    -- in combat the bar cannot be hidden (protected): it is made invisible instead, and shown again for the next vehicle
    local function VehicleFade()
        local vb = VehicleMenuBar
        if not vb then return end
        local inVeh = UnitHasVehicleUI and UnitHasVehicleUI("player")
        if inVeh then
            if vb.emlFaded then vb.emlFaded = nil; vb:SetAlpha(1) end
        elseif vb:IsShown() then
            vb.emlFaded = true
            vb:SetAlpha(0)
        elseif vb.emlFaded then
            vb.emlFaded = nil
            vb:SetAlpha(1)
        end
    end
    ns.VehicleFade = VehicleFade

    -- Dominos shows its vehicle buttons with a secure state ("[target=vehicle,exists]show;hide"), which also works in combat.
    -- Here the stock vehicle bar gets the same driver: the game itself hides it the moment the player leaves the vehicle,
    -- whatever the combat state (a Hide() from addon code is blocked in combat).
    -- The stock bars that the game hides while a vehicle is driven (main bar, the four extra bars, stance, pet, totems) are put
    -- back by the game's own Lua when you leave it, and that is blocked when the player leaves in combat (the bars stayed
    -- hidden). The bars that were on before the vehicle and are hidden by it get the same secure state: shown again by the
    -- game itself the moment the vehicle UI ends, in or out of combat.
    local BAR_FRAMES = { "MainMenuBar", "MainMenuBarArtFrame", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight",
        "MultiBarLeft", "ShapeshiftBarFrame", "PetActionBarFrame", "MultiCastActionBarFrame" }
    local barSnap, barDriven = {}, {}
    local function InVehicleUI() return UnitHasVehicleUI and UnitHasVehicleUI("player") end
    local function SnapBars()
        if InVehicleUI() then return end
        for _, n in ipairs(BAR_FRAMES) do
            local f = _G[n]
            barSnap[n] = (f and f:IsShown()) and true or nil
        end
    end
    local function AdoptBars()
        if InCombatLockdown() or not InVehicleUI() or not RegisterStateDriver then return end
        for _, n in ipairs(BAR_FRAMES) do
            local f = _G[n]
            if f and barSnap[n] and not barDriven[n] and not f:IsShown() then
                if pcall(RegisterStateDriver, f, "visibility", "[vehicleui]hide;show") then barDriven[n] = true end
            end
        end
    end
    ReleaseBars = function()
        if InCombatLockdown() or InVehicleUI() or not UnregisterStateDriver then return end
        for n in pairs(barDriven) do
            local f = _G[n]
            if f then pcall(UnregisterStateDriver, f, "visibility") end
            barDriven[n] = nil
        end
    end
    ns.SnapBars = SnapBars
    local snapT = CreateFrame("Frame")
    ns:Probe("Init:snapbars", snapT)
    local snapAcc = 0
    snapT:SetScript("OnUpdate", ns.GC("Init:snapbars OnUpdate", function(_, el)
        snapAcc = snapAcc + el
        if snapAcc < 1 then return end
        snapAcc = 0
        SnapBars()
    end))

    local function VehicleDriver()
        if ns.vehDriver or InCombatLockdown() or not VehicleMenuBar or not RegisterStateDriver then return end
        if pcall(RegisterStateDriver, VehicleMenuBar, "visibility", "[vehicleui]show;hide") then ns.vehDriver = true end
    end
    ns.VehicleDriver = VehicleDriver

    local vf = CreateFrame("Frame")
    ns:Probe("Init:456", vf)
    vf:RegisterEvent("UNIT_ENTERED_VEHICLE")
    vf:RegisterEvent("UNIT_EXITED_VEHICLE")
    vf:RegisterEvent("PLAYER_REGEN_ENABLED")
    vf:SetScript("OnEvent", ns.GC("Init:466 OnEvent", function(_, event, unit)
        if (event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE") and unit ~= "player" then return end
        ns:PinFrames(4)
        VehicleDriver()
        if event ~= "UNIT_ENTERED_VEHICLE" then
            ns:After(3, VehicleCleanup)
            for _, t in ipairs({ 0.2, 1, 2.5, 4 }) do ns:After(t, VehicleFade) end
        else
            VehicleFade()
            for _, t in ipairs({ 0.5, 2 }) do ns:After(t, AdoptBars) end
        end
    end))
    for _, fn in ipairs({ "PlayerFrame_ToVehicleArt", "PlayerFrame_ToPlayerArt" }) do
        if _G[fn] then hooksecurefunc(fn, function() ns:PinFrames(2) end) end
    end

    -- say which protected action the game blocked and who tried it (for tracking down "Interface action failed")
    local bf = CreateFrame("Frame")
    ns:Probe("Init:470", bf)
    bf:RegisterEvent("ADDON_ACTION_BLOCKED")
    bf:RegisterEvent("ADDON_ACTION_FORBIDDEN")
    bf:SetScript("OnEvent", ns.GC("Init:480 OnEvent", function(_, event, addon, func)
        -- (the three Laykov addons: the message names the exact protected function that was blocked)
        if addon and addon:find("^Laykov") then ns.Print(string.format("%s [%s]: %s", event, addon, tostring(func))) end
    end))
end
