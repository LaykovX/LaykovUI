local ADDON, ns = ...
local L = ns.L

local Chat = {}
ns.Chat = Chat
ns:RegisterModule(Chat)

local WHITE = "Interface\\Buttons\\WHITE8X8"
local BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
local PARTS = { "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }

ns.ChatEditOptions = {
    { key = "mode", type = "dropdown", label = L["Edit box position"], default = "BOTTOM",
      values = { { value = "BOTTOM", text = L["Below chat (default)"] },
                 { value = "TOP", text = L["Above chat"] },
                 { value = "FREE", text = L["Free (drag it)"] } } },
    { key = "polish", type = "check", label = L["Polished edit box skin"], default = true },
    { key = "matchWidth", type = "check", label = L["Same width as the chat frame"], default = true },
    { key = "width", type = "slider", label = L["Width (free mode)"], min = 150, max = 900, step = 10, default = 420, fmt = "%d" },
    { key = "fontSize", type = "slider", label = L["Font size"], min = 10, max = 20, step = 1, default = 14, fmt = "%d" },
    { key = "bgAlpha", type = "slider", label = L["Background opacity"], min = 0, max = 1, step = 0.05, default = 0.85, fmt = "%.2f" },
    { key = "borderAlpha", type = "slider", label = L["Border opacity"], min = 0, max = 1, step = 0.05, default = 1, fmt = "%.2f" },
}

local function Polish(eb, on, fontSize, bgA, borderA)
    local name = eb:GetName()
    for _, p in ipairs(PARTS) do
        local t = _G[name .. p]
        if t then t:SetAlpha(on and 0 or 1) end
    end
    if on then
        eb:SetBackdrop(BACKDROP)
        eb:SetBackdropColor(0.04, 0.04, 0.05, bgA or 0.85)
        eb:SetBackdropBorderColor(0.32, 0.34, 0.40, borderA or 1)
        local file, _, flags = eb:GetFont()
        if file then eb:SetFont(file, fontSize, flags) end
    else
        eb:SetBackdrop(nil)
    end
end

-- the chat frames can be placed anywhere, even partly or fully off screen
function Chat:Unclamp()
    for i = 1, NUM_CHAT_WINDOWS do
        local f = _G["ChatFrame" .. i]
        if f then
            f:SetClampedToScreen(false)
            if f.SetClampRectInsets then f:SetClampRectInsets(0, 0, 0, 0) end
        end
    end
end

-- the edit box follows the width of the chat frame (when it is set to match it)
do
    local queued
    local function Sync()
        queued = nil
        local e = ns.entryByKey.chatedit
        if e and ns.db and ns:GetOpt(e, "matchWidth") and Chat.Apply then Chat:Apply() end
    end
    if ChatFrame1 then
        ChatFrame1:HookScript("OnSizeChanged", function()
            if queued or not ns.db then return end
            queued = true
            ns:After(0.1, Sync)
        end)
    end
end

-- Blizzard restores / re-clamps the chat windows after the addon has placed them (login, docking, undocking),
-- which pushes them back inside the screen: unclamp again and put the saved position back
-- chat window size (only once the width / height options have been used)
function Chat:ApplySize()
    local o = ns.db and ns:Layout().opts.chat
    local f = _G.ChatFrame1
    if not (o and f and (o.width or o.height)) then return end
    local w, h = o.width or f:GetWidth(), o.height or f:GetHeight()
    if math.abs(f:GetWidth() - w) < 0.5 and math.abs(f:GetHeight() - h) < 0.5 then return end   -- nothing to do: no more re-docking
    f:SetSize(w, h)
    if FCF_DockUpdate then pcall(FCF_DockUpdate) end   -- docked windows follow the first one
end

local fixQueued
function Chat:Fix()
    if not ns.db then return end
    Chat:Unclamp()
    Chat:ApplySize()
    local e, d = ns.entryByKey.chat, ns:FD("chat")
    if e and d and d.x then ns:ApplyEntry(e) end
end
local function QueueFix()
    if fixQueued then return end
    fixQueued = true
    ns:After(0.1, function() fixQueued = nil; Chat:Fix() end)
end
for _, fn in ipairs({ "FCF_DockUpdate", "FCF_RestorePositionAndDimensions", "FCF_SetLocked", "FCF_UpdateButtonSide", "FCF_SetWindowAlpha" }) do
    if _G[fn] then hooksecurefunc(fn, QueueFix) end
end

function Chat:Apply()
    self:Unclamp()
    self:ApplySize()
    local e = ns.entryByKey.chatedit
    if not e or not ChatFrame1EditBox then return end
    local mode = ns:GetOpt(e, "mode")
    local polish = ns:GetOpt(e, "polish")
    local match = ns:GetOpt(e, "matchWidth")   -- same width as the chat frame
    local width = (match and ChatFrame1 and ChatFrame1:GetWidth()) or ns:GetOpt(e, "width")
    local inset = match and 0 or 5
    local fs = ns:GetOpt(e, "fontSize")
    local bgA, borderA = ns:GetOpt(e, "bgAlpha"), ns:GetOpt(e, "borderAlpha")
    local d = ns:FD("chatedit")
    if mode == "FREE" and not (d and d.x) then mode = "BOTTOM" end
    local eb1 = ChatFrame1EditBox
    if mode == "FREE" then
        ns:ApplyEntry(e)
        eb1:SetWidth(width)
    end
    for i = 1, NUM_CHAT_WINDOWS do
        local eb, chat = _G["ChatFrame" .. i .. "EditBox"], _G["ChatFrame" .. i]
        if eb and chat then
            if mode == "FREE" then
                if i > 1 then
                    eb:ClearAllPoints()
                    eb:SetAllPoints(eb1)
                end
            elseif mode == "TOP" then
                eb:ClearAllPoints()
                eb:SetPoint("BOTTOMLEFT", chat, "TOPLEFT", -inset, 28)
                eb:SetPoint("BOTTOMRIGHT", chat, "TOPRIGHT", inset, 28)
            else
                eb:ClearAllPoints()
                eb:SetPoint("TOPLEFT", chat, "BOTTOMLEFT", -inset, -2)
                eb:SetPoint("TOPRIGHT", chat, "BOTTOMRIGHT", inset, -2)
            end
            Polish(eb, polish, fs, bgA, borderA)
        end
    end
end

-- ===== Buffs / Debuffs =====
-- Two fully independent elements. Once an element has been moved, WE lay out its icons (rows of
-- BUFFS_PER_ROW, anchored to the element's own holder frame) every time Blizzard re-anchors them.
-- No measuring and no shifting of Blizzard's chain, so nothing can drift or shake.
-- While the edit mode is open, sample icons (3 rows of buffs, 2 rows of debuffs) are shown instead.
do
    local B = {}
    ns.Buffs = B
    ns:RegisterModule(B)

    local function MakeHolder(name)
        local f = CreateFrame("Frame", name, UIParent)
        f:SetSize(40, 40)
        f:SetPoint("TOPRIGHT", BuffFrame or UIParent, "TOPRIGHT", 0, 0)
        return f
    end
    local buffHolder = MakeHolder("EMLBuffHolder")
    local debuffHolder = MakeHolder("EMLDebuffHolder")

    B.buffMembers = { "TemporaryEnchantFrame", "ConsolidatedBuffs", "TempEnchant1", "TempEnchant2", "TempEnchant3" }
    for i = 1, 40 do B.buffMembers[#B.buffMembers + 1] = "BuffButton" .. i end
    B.debuffMembers = {}
    for i = 1, 16 do B.debuffMembers[i] = "DebuffButton" .. i end

    -- sample icons shown in edit mode
    local BUFF_TEX = { "Spell_Holy_WordFortitude", "Spell_Holy_ArcaneIntellect", "Spell_Nature_Regeneration",
        "Spell_Holy_DivineSpirit", "Spell_Shadow_AntiShadow", "Spell_Holy_MagicalSentry",
        "Ability_Warrior_BattleShout", "Spell_Holy_PowerWordShield" }
    local DEBUFF_TEX = { "Spell_Shadow_ShadowWordPain", "Spell_Frost_FrostNova", "Spell_Nature_Slow",
        "Ability_Rogue_Rupture", "Spell_Shadow_CurseOfSargeras", "Spell_Fire_Immolation",
        "Spell_Shadow_UnholyFrenzy", "Spell_Frost_ChainsOfIce" }
    local TIMES = { "12m", "3m", "45s", "1h", "28m", "9s", "2m", "30m" }
    local previews = { buff = {}, debuff = {} }
    local function MakePreview(kind, i)
        local f = CreateFrame("Frame", (kind == "buff" and "EMLPreviewBuff" or "EMLPreviewDebuff") .. i, UIParent)
        f:SetSize(30, 30)
        f:SetFrameStrata("MEDIUM")
        local t = f:CreateTexture(nil, "ARTWORK")
        t:SetAllPoints()
        local set = kind == "buff" and BUFF_TEX or DEBUFF_TEX
        t:SetTexture("Interface\\Icons\\" .. set[(i - 1) % #set + 1])
        t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        f.tex = t
        if kind == "debuff" then
            f:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
            f:SetBackdropBorderColor(0.8, 0.1, 0.1, 1)
        end
        local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetPoint("TOP", f, "BOTTOM", 0, -1)
        fs:SetText(TIMES[(i - 1) % #TIMES + 1])
        f:Hide()
        return f
    end
    for i = 1, 32 do   -- the sample always shows 32 buffs
        previews.buff[i] = MakePreview("buff", i)
        B.buffMembers[#B.buffMembers + 1] = "EMLPreviewBuff" .. i
    end
    for i = 1, 16 do
        previews.debuff[i] = MakePreview("debuff", i)
        B.debuffMembers[#B.debuffMembers + 1] = "EMLPreviewDebuff" .. i
    end

    local function list(names)
        local t = {}
        for _, n in ipairs(names) do if _G[n] then t[#t + 1] = _G[n] end end
        return t
    end

    local function Rows(perRow)
        local n = (BUFF_ACTUAL_DISPLAY or 0) + ((BuffFrame and BuffFrame.numEnchants) or 0)
        if BuffFrame and (BuffFrame.numConsolidated or 0) > 0 then n = n - BuffFrame.numConsolidated + 1 end
        return math.ceil(n / (perRow or BUFFS_PER_ROW or 8))
    end

    local function RowH() return (BUFF_BUTTON_HEIGHT or 50) + (BUFF_ROW_SPACING or 0) end

    local function SyncScale(entry)
        local d = ns:FD(entry.key)
        if not d or not d.scale then return end
        local lock = InCombatLockdown()
        for _, f in ipairs(list(entry.members)) do
            if f:GetScale() ~= d.scale and not (lock and f:IsProtected()) then f:SetScale(d.scale) end
        end
    end

    -- Place the visible buttons of a group in rows, top-right corner = holder's top-right corner
    -- per-element settings: icons per row, horizontal spacing, extra row spacing
    local function Cfg(entry)
        local perRow = (entry and ns:GetOpt(entry, "perRow")) or BUFFS_PER_ROW or 8
        local gap = -(BUFF_HORIZ_SPACING or -5)
        local rowH = RowH() + ((entry and ns:GetOpt(entry, "rowGap")) or 0)
        return perRow, gap, rowH
    end

    local function Layout(frames, holder, entry)
        local perRow, gap, rowH = Cfg(entry)
        local k = 0
        local lock = InCombatLockdown()
        for _, f in ipairs(frames) do
            -- with "Consolidate Buffs" the consolidated icons stay "shown" inside Blizzard's own container (hidden unless its
            -- popup is open): they are not part of the rows, so they neither take a slot nor get moved out of the container
            local inside = f.consolidated or (ConsolidatedBuffsContainer and f:GetParent() == ConsolidatedBuffsContainer)
            if f:IsShown() and not inside then
                local col, row = k % perRow, math.floor(k / perRow)
                -- in combat only frames that are not protected can be moved (the icons usually are not)
                if not (lock and f:IsProtected()) then
                    f:ClearAllPoints()
                    f:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -col * (f:GetWidth() + gap), -row * rowH)
                end
                k = k + 1
            end
        end
    end

    local function RealFrames(prefixes)
        local frames = {}
        for _, pf in ipairs(prefixes) do
            for i = pf[2] and 1 or 1, pf[2] do
                local f = _G[pf[1] .. i]
                if f then frames[#frames + 1] = f end
            end
        end
        return frames
    end

    function B:Anchor()
        if not ns.db or not BuffFrame then return end
        local ed, eb = ns.entryByKey.debuffs, ns.entryByKey.buffs
        local dd, db = ns:FD("debuffs"), ns:FD("buffs")

        -- sample icons while editing (our own frames: safe even in combat)
        if B.preview then
            if not (dd and dd.x) then
                debuffHolder:ClearAllPoints()
                local pr, _, rh = Cfg(eb)
                debuffHolder:SetPoint("TOPRIGHT", buffHolder, "TOPRIGHT", 0, -math.ceil(#previews.buff / pr) * rh * ((db and db.scale) or 1))
            end
            if eb then SyncScale(eb) end
            if ed then SyncScale(ed) end
            Layout(previews.buff, buffHolder, eb)
            Layout(previews.debuff, debuffHolder, ed)
            -- hide the real icons so they do not overlap the samples
            for _, f in ipairs(RealFrames({ { "BuffButton", 40 }, { "TempEnchant", 3 }, { "DebuffButton", 16 } })) do f:SetAlpha(0) end
            if ConsolidatedBuffs then ConsolidatedBuffs:SetAlpha(0) end
        end
        -- no combat guard here: Blizzard re-lays the auras out in combat too, and the icons are laid out again each time
        -- (Layout / SyncScale skip a frame only if it is really protected)
        local buffsMoved, debuffsMoved = db and (db.x or db.scale), dd and (dd.x or dd.scale)
        local buffsActive = (db and db.x) or (eb and ns:HasOpts(eb))
        local debuffsActive = (dd and dd.x) or (ed and ns:HasOpts(ed))
        if buffsActive or debuffsActive then
            if not (dd and dd.x) and not B.preview then
                -- debuffs not moved: pin them where Blizzard would put them (below the buff rows)
                local pr, _, rh = Cfg(eb)
                debuffHolder:ClearAllPoints()
                -- under the buff rows wherever the buffs are (moved or not) and at the size they have
                debuffHolder:SetPoint("TOPRIGHT", buffHolder, "TOPRIGHT", 0, -Rows(pr) * rh * ((db and db.scale) or 1))
            end
            if ed and debuffsMoved then SyncScale(ed) end
            Layout(RealFrames({ { "DebuffButton", 16 } }), debuffHolder, ed)
        end
        if buffsActive then
            if eb and buffsMoved then SyncScale(eb) end
            local frames = {}
            if ConsolidatedBuffs then frames[#frames + 1] = ConsolidatedBuffs end
            for _, f in ipairs(RealFrames({ { "TempEnchant", 3 }, { "BuffButton", 40 } })) do frames[#frames + 1] = f end
            Layout(frames, buffHolder, eb)
        end
    end
    B.Apply = B.Anchor

    -- With "Consolidate Buffs" on (Interface > Buffs and Debuffs) the first slot is Blizzard's
    -- consolidation button, so the first sample icon shows it too.
    local function SyncConsolidatedSample()
        local first = previews.buff[1]
        if not first then return end
        local ic = _G.ConsolidatedBuffsIcon
        local tex = ic and ic.GetTexture and ic:GetTexture()
        if GetCVar("consolidateBuffs") == "1" and tex then
            first.tex:SetTexture(tex)
            first.tex:SetTexCoord(0, 1, 0, 1)
        else
            first.tex:SetTexture("Interface\\Icons\\" .. BUFF_TEX[1])
            first.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        end
    end

    function B:SetPreview(on)
        B.preview = on and true or false
        if on then SyncConsolidatedSample() end
        for _, f in ipairs(previews.buff) do if on then f:Show() else f:Hide() end end
        for _, f in ipairs(previews.debuff) do if on then f:Show() else f:Hide() end end
        if not on then
            -- give the real icons back
            for _, f in ipairs(RealFrames({ { "BuffButton", 40 }, { "TempEnchant", 3 }, { "DebuffButton", 16 } })) do f:SetAlpha(1) end
            if ConsolidatedBuffs then ConsolidatedBuffs:SetAlpha(1) end
            if not InCombatLockdown() then
                if not (ns:FD("debuffs") and ns:FD("debuffs").x) then
                    -- back to the normal holder spot for unmoved debuffs
                    local pr, _, rh = Cfg(ns.entryByKey.buffs)
                    debuffHolder:ClearAllPoints()
                    local bd = ns:FD("buffs")
                    debuffHolder:SetPoint("TOPRIGHT", buffHolder, "TOPRIGHT", 0, -Rows(pr) * rh * ((bd and bd.scale) or 1))
                end
            end
        end
        B:Anchor()
    end

    if DebuffButton_UpdateAnchors then
        -- Blizzard anchors debuff 2, 3, 4... one after the other after the first: our layout runs once more on the next frame,
        -- when all of them are in place (otherwise some stayed on top of each other)
        local late = CreateFrame("Frame")
        late:Hide()
        late:SetScript("OnUpdate", function(self)
            self:Hide()
            B:Anchor()
        end)
        hooksecurefunc("DebuffButton_UpdateAnchors", ns.GC("hook DebuffButton_UpdateAnchors", function(_, index)
            if index == 1 then B:Anchor() end
            late:Show()
        end))
    end
    if BuffFrame_UpdateAllBuffAnchors then
        hooksecurefunc("BuffFrame_UpdateAllBuffAnchors", ns.GC("hook BuffFrame_UpdateAllBuffAnchors", function() B:Anchor() end))
    end
end

-- ===== Experience / Reputation bar =====
-- Our own flat, segmented bar (XP in purple, rested bonus in blue). Shift + click switches to the
-- watched reputation. The stock XP / reputation bars are hidden.
do
    local XP = {}
    ns.XPBar = XP
    ns:RegisterModule(XP)
    local FLAT = "Interface\\Buttons\\WHITE8X8"

    ns.XPBarOptions = {
        { key = "width", type = "slider", label = L["Width"], min = 100, max = 1400, step = 5, default = 520, fmt = "%d" },
        { key = "height", type = "slider", label = L["Height"], min = 4, max = 40, step = 1, default = 16, fmt = "%d" },
        { key = "textFmt", type = "dropdown", label = L["Text format"], default = "FULL",
          values = { { value = "FULL", text = L["Full: 98478 / 734 K  13.4%"] },
                     { value = "PERCENT", text = L["Percentage only: 13.4%"] },
                     { value = "VALUES", text = L["Values only: 98478 / 734 K"] },
                     { value = "VALUES_PCT", text = L["Values + percentage"] } } },
        { key = "showRested", type = "check", label = L["Show rested bonus (+1206 K)"], default = true },
        { key = "textSize", type = "slider", label = L["Text size"], min = 8, max = 18, step = 1, default = 11, fmt = "%d" },
        { key = "segments", type = "slider", label = L["Segments"], min = 0, max = 40, step = 1, default = 20, fmt = "%d" },
    }

    local f = CreateFrame("Frame", "EMLXPBar", UIParent)
    f:SetSize(520, 16)
    f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 4)
    f:SetFrameStrata("MEDIUM")
    f:EnableMouse(true)
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    f.bg:SetTexture(0.03, 0.05, 0.12, 0.9)
    f.rest = CreateFrame("StatusBar", nil, f)
    f.rest:SetAllPoints()
    f.rest:SetStatusBarTexture(FLAT)
    f.xp = CreateFrame("StatusBar", nil, f)
    f.xp:SetAllPoints()
    f.xp:SetStatusBarTexture(FLAT)
    f.xp:SetFrameLevel(f.rest:GetFrameLevel() + 1)
    f.over = CreateFrame("Frame", nil, f)
    f.over:SetAllPoints()
    f.over:SetFrameLevel(f.xp:GetFrameLevel() + 1)
    f.over:SetBackdrop({ edgeFile = FLAT, edgeSize = 1 })
    f.over:SetBackdropBorderColor(0, 0, 0, 1)
    f.seg = {}
    f.text = f.over:CreateFontString(nil, "OVERLAY")
    f.text:SetPoint("CENTER", f, "CENTER", 0, 0)
    XP.frame = f

    local function Num(n)
        n = n or 0
        if n >= 100000 then return string.format("%d K", math.floor(n / 1000 + 0.5)) end
        return tostring(math.floor(n))
    end

    local function Segments(count)
        local w = f:GetWidth()
        for i = 1, 40 do
            local t = f.seg[i]
            if i < count then
                if not t then
                    t = f.over:CreateTexture(nil, "OVERLAY")
                    t:SetTexture(0, 0, 0, 0.65)
                    f.seg[i] = t
                end
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", f, "TOPLEFT", w * i / count - 0.5, 0)
                t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", w * i / count - 0.5, 0)
                t:SetWidth(1)
                t:Show()
            elseif t then
                t:Hide()
            end
        end
    end

    local function Mode()
        local name = GetWatchedFactionInfo()
        local maxLevel = UnitLevel("player") >= (GetMaxPlayerLevel and GetMaxPlayerLevel() or 80)
        local mode = ns.cdb and ns.cdb.xpMode or "XP"
        if maxLevel then return name and "REP" or "NONE" end
        if mode == "REP" and not name then return "XP" end
        return mode
    end

    function XP:Update()
        local e = ns.entryByKey.xpbar
        if not e or not ns.db then return end
        local fmt, showRested = ns:GetOpt(e, "textFmt"), ns:GetOpt(e, "showRested")
        f.text:SetFont(STANDARD_TEXT_FONT, ns:GetOpt(e, "textSize"), "OUTLINE")
        local mode = Mode()
        f.mode = mode
        local cur, mx, restedAmount, prefix, pct = 0, 1, 0, "", 0
        if mode == "XP" then
            cur, mx = UnitXP("player"), UnitXPMax("player")
            restedAmount = GetXPExhaustion() or 0
            f.xp:SetStatusBarColor(0.58, 0.0, 0.55)
            f.rest:SetStatusBarColor(0.0, 0.39, 0.88)
        elseif mode == "REP" then
            local name, standing, rmin, rmax, rval = GetWatchedFactionInfo()
            cur, mx = rval - rmin, math.max(1, rmax - rmin)
            prefix = name .. ":  "
            local c = FACTION_BAR_COLORS[standing] or { r = 0, g = 0.6, b = 0 }
            f.xp:SetStatusBarColor(c.r, c.g, c.b)
            f.rest:SetStatusBarColor(0, 0, 0, 0)
        else
            f.xp:SetMinMaxValues(0, 1); f.xp:SetValue(0)
            f.rest:SetMinMaxValues(0, 1); f.rest:SetValue(0)
            f.text:SetText("")
            return
        end
        mx = math.max(1, mx or 1)
        f.xp:SetMinMaxValues(0, mx); f.xp:SetValue(cur)
        f.rest:SetMinMaxValues(0, mx); f.rest:SetValue(math.min(mx, cur + restedAmount))
        pct = cur / mx * 100
        local rested = (showRested and restedAmount > 0) and (" (+" .. Num(restedAmount) .. ")") or ""
        local txt
        if fmt == "PERCENT" then
            txt = string.format("%.1f%%", pct)
        elseif fmt == "VALUES" then
            txt = Num(cur) .. " / " .. Num(mx) .. rested
        elseif fmt == "VALUES_PCT" then
            txt = Num(cur) .. " / " .. Num(mx) .. rested .. "  " .. string.format("%.1f%%", pct)
        else
            txt = Num(cur) .. " / " .. Num(mx) .. rested .. " " .. string.format("%.1f%%", pct)
        end
        f.text:SetText(prefix .. txt)
    end

    local function HideStock()
        for _, name in ipairs({ "MainMenuExpBar", "ReputationWatchBar" }) do
            local b = _G[name]
            if b then
                b:Hide()
                if not b.emlHooked then
                    b.emlHooked = true
                    hooksecurefunc(b, "Show", function(self) self:Hide() end)
                end
            end
        end
    end

    function XP:Apply()
        local e = ns.entryByKey.xpbar
        if not e or not ns.db then return end
        HideStock()
        f:SetSize(ns:GetOpt(e, "width"), ns:GetOpt(e, "height"))
        Segments(ns:GetOpt(e, "segments"))
        XP:Update()
    end

    f:SetScript("OnSizeChanged", function()
        local e = ns.entryByKey.xpbar
        if e and ns.db then Segments(ns:GetOpt(e, "segments")) end
    end)

    -- Shift + click: switch between experience and the watched reputation
    f:SetScript("OnMouseUp", function(_, button)
        if button ~= "LeftButton" or not IsShiftKeyDown() or ns.editing then return end
        if not GetWatchedFactionInfo() then
            ns.Print(L["No reputation is being watched."])
            return
        end
        ns.cdb.xpMode = (f.mode == "REP") and "XP" or "REP"
        XP:Update()
    end)
    f:SetScript("OnEnter", function(self)
        if ns.editing then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local cur, mx = UnitXP("player"), UnitXPMax("player")
        if f.mode == "REP" then
            local name, _, rmin, rmax, rval = GetWatchedFactionInfo()
            GameTooltip:AddLine(name, 1, 0.82, 0)
            GameTooltip:AddLine(string.format("%d / %d", rval - rmin, rmax - rmin), 1, 1, 1)
        else
            GameTooltip:AddLine(L["Experience"], 1, 0.82, 0)
            GameTooltip:AddLine(string.format("%d / %d", cur, mx), 1, 1, 1)
            local r = GetXPExhaustion()
            if r then GameTooltip:AddLine(string.format(L["Rested: %d"], r), 0.3, 0.6, 1) end
        end
        GameTooltip:AddLine(L["Shift + click: switch between experience and reputation"], 0.6, 0.85, 1, 1)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local ev = CreateFrame("Frame")
    ns:Probe("Chat:514", ev)
    for _, e in ipairs({ "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP", "UPDATE_FACTION", "PLAYER_ENTERING_WORLD" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", ns.GC("Chat:519 OnEvent", function() XP:Update() end))
end

-- ===== Cast on key press + button flash (SnowfallKeyPress-style) =====
-- Every key bound to an action bar button is re-routed (override binding) to a hidden secure button that
-- reacts on key DOWN and clicks the real button. Button flash is an independent option.
do
    local KP = {}
    ns.KeyPress = KP
    ns:RegisterModule(KP)

    local owner = CreateFrame("Frame", "EMLKeyPressOwner", UIParent)
    local clicks = {}

    -- star flash over the pressed button
    local flashes, nextFlash = {}, 1
    for i = 1, 5 do
        local f = CreateFrame("Frame")
        ns:Probe("Chat:535", f)
        local t = f:CreateTexture()
        t:SetTexture("Interface\\Cooldown\\star4")
        t:SetAlpha(0)
        t:SetAllPoints()
        t:SetBlendMode("ADD")
        local g = t:CreateAnimationGroup()
        local a = g:CreateAnimation("Alpha"); a:SetChange(1); a:SetDuration(0); a:SetOrder(1)
        local s1 = g:CreateAnimation("Scale"); s1:SetScale(2, 2); s1:SetDuration(0); s1:SetOrder(1)
        local s2 = g:CreateAnimation("Scale"); s2:SetScale(0, 0); s2:SetDuration(0.2); s2:SetOrder(2)
        local r = g:CreateAnimation("Rotation"); r:SetDegrees(90); r:SetDuration(0.2); r:SetOrder(2)
        flashes[i] = { frame = f, group = g }
    end

    local function Flash(target)
        if not (ns.db and ns.db.settings.buttonFlash) then return end
        local b = type(target) == "string" and _G[target] or target
        if not b or not b.IsVisible or not b:IsVisible() then return end
        local fl = flashes[nextFlash]
        fl.frame:SetFrameStrata(b:GetFrameStrata())
        fl.frame:SetFrameLevel(b:GetFrameLevel() + 10)
        fl.frame:SetAllPoints(b)
        fl.group:Stop()
        fl.group:Play()
        nextFlash = nextFlash % #flashes + 1
    end
    KP.Flash = Flash

    local MULTI = { MULTIACTIONBAR1BUTTON = "MultiBarBottomLeftButton", MULTIACTIONBAR2BUTTON = "MultiBarBottomRightButton",
        MULTIACTIONBAR3BUTTON = "MultiBarRightButton", MULTIACTIONBAR4BUTTON = "MultiBarLeftButton" }

    local function Resolve(cmd)
        local n = cmd:match("^ACTIONBUTTON(%d+)$")
        if n then return { macro = n } end
        for prefix, btn in pairs(MULTI) do
            local m = cmd:match("^" .. prefix .. "(%d+)$")
            if m then return { click = btn .. m } end
        end
        n = cmd:match("^SHAPESHIFTBUTTON(%d+)$")
        if n then return { click = "ShapeshiftButton" .. n } end
        n = cmd:match("^BONUSACTIONBUTTON(%d+)$")
        if n then return { click = "PetActionButton" .. n } end
        local name = cmd:match("^CLICK (EMLActionBar%d+Button%d+):")
        if name then return { click = name } end
    end

    local function OnPostClick(b)
        if b.flashN then
            local n = b.flashN
            local target = "ActionButton" .. n
            if VehicleMenuBar and VehicleMenuBar:IsShown() and tonumber(n) <= (VEHICLE_MAX_ACTIONBUTTONS or 6) then
                target = "VehicleMenuBarActionButton" .. n
            elseif BonusActionBarFrame and BonusActionBarFrame:IsShown() then
                target = "BonusActionButton" .. n
            end
            Flash(target)
        elseif b.flashName then
            Flash(b.flashName)
        end
    end

    local function DoRebuild()
        ClearOverrideBindings(owner)
        if not (ns.db and ns.db.settings.castOnPress) then return end
        if IsAddOnLoaded and IsAddOnLoaded("SnowfallKeyPress") then
            if not KP.warned then KP.warned = true; ns.Print(L["SnowfallKeyPress is loaded: disable it to use the built-in cast on key press."]) end
            return
        end
        local used = 0
        for i = 1, GetNumBindings() do
            local cmd, k1, k2 = GetBinding(i)
            local r = cmd and Resolve(cmd)
            if r then
                for idx = 1, 2 do
                    local key = (idx == 1) and k1 or k2
                    if key then
                        used = used + 1
                        local b = clicks[used]
                        if not b then
                            b = CreateFrame("Button", "EMLKeyPress" .. used, UIParent, "SecureActionButtonTemplate")
                            b:RegisterForClicks("AnyDown")
                            b:SetScript("PostClick", OnPostClick)
                            clicks[used] = b
                        end
                        if r.macro then
                            local n = r.macro
                            -- a plain [bonusbar] did not match every form (Tree of Life kept pressing the main bar):
                            -- every bonus page is listed explicitly
                            local bonus = ""
                            for page = 1, 5 do bonus = bonus .. "[bonusbar:" .. page .. "] BonusActionButton" .. n .. "; " end
                            local mt
                            if tonumber(n) <= (VEHICLE_MAX_ACTIONBUTTONS or 6) then
                                mt = "/click [vehicleui] VehicleMenuBarActionButton" .. n .. "; " .. bonus .. "[bonusbar] BonusActionButton" .. n .. "; ActionButton" .. n
                            else
                                mt = "/click " .. bonus .. "[bonusbar] BonusActionButton" .. n .. "; ActionButton" .. n
                            end
                            b:SetAttribute("type", "macro")
                            b:SetAttribute("macrotext", mt)
                            b:SetAttribute("clickbutton", nil)
                            b.flashN, b.flashName = n, nil
                        else
                            b:SetAttribute("type", "click")
                            b:SetAttribute("clickbutton", _G[r.click])
                            b:SetAttribute("macrotext", nil)
                            b.flashN, b.flashName = nil, r.click
                        end
                        SetOverrideBindingClick(owner, false, key, b:GetName(), "LeftButton")
                    end
                end
            end
        end
    end

    function KP:Rebuild()
        if InCombatLockdown() then KP.pending = true return end
        KP.pending = nil
        local ok = pcall(DoRebuild)
        if not ok then ClearOverrideBindings(owner) end   -- never leave the keys half re-routed
    end
    KP.Apply = KP.Rebuild

    function KP:SetCast(on)
        ns.db.settings.castOnPress = on and true or false
        KP:Rebuild()
    end

    function KP:SetFlash(on)
        ns.db.settings.buttonFlash = on and true or false
    end

    -- flash when "cast on key press" is off: hook Blizzard's own key down handlers
    if ActionButtonDown then
        hooksecurefunc("ActionButtonDown", ns.GC("hook ActionButtonDown", function(id)
            if ns.db and not ns.db.settings.castOnPress then Flash("ActionButton" .. id) end
        end))
    end
    if MultiActionButtonDown then
        hooksecurefunc("MultiActionButtonDown", ns.GC("hook MultiActionButtonDown", function(bar, id)
            if ns.db and not ns.db.settings.castOnPress then Flash(bar .. "Button" .. id) end
        end))
    end

    local ev = CreateFrame("Frame")
    ns:Probe("Chat:673", ev)
    ev:RegisterEvent("UPDATE_BINDINGS")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", ns.GC("Chat:680 OnEvent", function(_, event)
        if not ns.db then return end
        if event == "PLAYER_REGEN_ENABLED" and not KP.pending then return end
        KP:Rebuild()
    end))
end

-- ===== Mailbox: "Open All" button (Postal-style) =====
-- Takes every attachment and all the gold, one step at a time (waiting for the mailbox to change),
-- never deletes mail, skips COD mail. Prints the gold of every mail and the total at the end.
do
    local MB = {}
    ns.Mail = MB
    ns:RegisterModule(MB)

    local floor = math.floor
    local button
    local mailIndex, attachIndex, wait, lastAttach, lastGold, lastItem, invFull, running, total, skipped, ticks
    local ATT = ATTACHMENTS_MAX_RECEIVE or 16

    local function Money(c)
        local g, s, co = floor(c / 10000), floor(c % 10000 / 100), c % 100
        local t = {}
        if g > 0 then t[#t + 1] = g .. "|cffffd700g|r" end
        if s > 0 or g > 0 then t[#t + 1] = s .. "|cffc7c7cfs|r" end
        t[#t + 1] = co .. "|cffeda55fc|r"
        return table.concat(t, " ")
    end

    local function Count()
        local items, gold = 0, 0
        for i = 1, GetInboxNumItems() do
            local money, _, _, hasItem = select(5, GetInboxHeaderInfo(i))
            items = items + (hasItem or 0)
            gold = gold + (money or 0)
        end
        return items, gold
    end

    local ticker = CreateFrame("Frame")
    ns:Probe("Chat:716", ticker)
    ticker:Hide()
    ticker.left = 0

    local function Finish()
        running = false
        ticker:Hide()
        if button then button:SetText(L["Open All"]) end
        ns.Print(string.format(L["Total gold received: %s"], Money(total or 0)))
        if skipped then ns.Print(L["Some mail was skipped (COD or GM)."]) end
        InboxFrame_Update()
    end

    local function Step()
        if not running then return end
        if mailIndex < 1 then return Finish() end
        if wait then
            local a, g = Count()
            if g ~= lastGold then
                wait = false
                mailIndex, attachIndex = mailIndex - 1, ATT
                return Step()
            elseif a ~= lastAttach then
                wait = false
                attachIndex = attachIndex - 1
                if lastItem then
                    lastItem = false
                    mailIndex, attachIndex = mailIndex - 1, ATT
                    return Step()
                end
            else
                ticks = (ticks or 0) + 1
                if ticks > 25 then
                    -- the server never answered: give up on this mail instead of hanging
                    wait, ticks = false, 0
                    mailIndex, attachIndex = mailIndex - 1, ATT
                    return Step()
                end
                ticker.left = 0.25; ticker:Show()
                return
            end
        end
        ticks = 0
        GetInboxText(mailIndex)   -- reading the mail marks it as read, so the minimap "unread mail" icon goes away
        local sender, subject, money, cod, _, hasItem, _, _, _, _, isGM = select(3, GetInboxHeaderInfo(mailIndex))
        if (cod and cod > 0) or isGM then
            skipped = true
            mailIndex, attachIndex = mailIndex - 1, ATT
            return Step()
        end
        while attachIndex > 0 and not GetInboxItemLink(mailIndex, attachIndex) do attachIndex = attachIndex - 1 end

        if attachIndex > 0 and not invFull then
            local link = GetInboxItemLink(mailIndex, attachIndex)
            local _, _, count = GetInboxItem(mailIndex, attachIndex)
            TakeInboxItem(mailIndex, attachIndex)
            ns.Print(string.format("%s%s", link or "", (count and count > 1) and (" x" .. count) or ""))
            lastAttach, lastGold = Count()
            wait = true
            local nextIdx = attachIndex - 1
            while nextIdx > 0 and not GetInboxItemLink(mailIndex, nextIdx) do nextIdx = nextIdx - 1 end
            if nextIdx == 0 and (money or 0) == 0 then lastItem = true end
            ticker.left = 0.25; ticker:Show()
        elseif money and money > 0 then
            TakeInboxMoney(mailIndex)
            total = (total or 0) + money
            ns.Print(string.format("%s: +%s", subject or sender or "?", Money(money)))
            lastAttach, lastGold = Count()
            wait = true
            ticker.left = 0.25; ticker:Show()
        else
            mailIndex, attachIndex = mailIndex - 1, ATT
            return Step()
        end
    end

    ticker:SetScript("OnUpdate", ns.GC("Chat:796 OnUpdate", function(self, el)
        self.left = self.left - el
        if self.left <= 0 then self:Hide(); Step() end
    end))

    function MB:Stop()
        running = false
        ticker:Hide()
        if button then button:SetText(L["Open All"]) end
    end

    function MB:OpenAll()
        if running then
            MB:Stop()
            ns.Print(L["Open All stopped."])
            return
        end
        local n = GetInboxNumItems()
        if n == 0 then return end
        mailIndex, attachIndex = n, ATT
        wait, lastItem, invFull, skipped, ticks, total = false, false, false, false, 0, 0
        running = true
        if button then button:SetText(L["In Progress"]) end
        Step()
    end

    function MB:Apply()
        local on = ns.db and ns.db.settings.mailOpenAll
        if on and not button and InboxFrame then
            button = CreateFrame("Button", "EMLMailOpenAllButton", InboxFrame, "UIPanelButtonTemplate")
            button:SetSize(120, 25)
            button:SetPoint("CENTER", InboxFrame, "TOP", 0, -410)
            button:SetText(L["Open All"])
            button:SetScript("OnClick", function() MB:OpenAll() end)
            button:SetFrameLevel(button:GetFrameLevel() + 1)
        end
        if button then
            if on then button:Show() else button:Hide(); MB:Stop() end
        end
    end

    function MB:SetEnabled(on)
        ns.db.settings.mailOpenAll = on and true or false
        MB:Apply()
    end

    local ev = CreateFrame("Frame")
    ns:Probe("Chat:838", ev)
    ev:RegisterEvent("MAIL_SHOW")
    ev:RegisterEvent("MAIL_CLOSED")
    ev:RegisterEvent("PLAYER_LEAVING_WORLD")
    ev:RegisterEvent("UI_ERROR_MESSAGE")
    ev:SetScript("OnEvent", ns.GC("Chat:848 OnEvent", function(_, event, msg)
        if event == "UI_ERROR_MESSAGE" then
            if running and msg == ERR_INV_FULL then
                invFull = true
                wait = false
                ns.Print(L["Bags are full: not taking more items."])
            end
        elseif event == "MAIL_SHOW" then
            MB:Apply()
        else
            MB:Stop()
            if event == "MAIL_CLOSED" then
                -- hide the minimap icon when nothing unread is left (same check Postal does)
                for i = 1, GetInboxNumItems() do
                    if not select(9, GetInboxHeaderInfo(i)) then return end
                end
                if MiniMapMailFrame then MiniMapMailFrame:Hide() end
            end
        end
    end))
end

-- ===== Unified bags (Bagnon-style) + native sort =====
-- One window with the backpack and all four bags. The real item buttons are used for your own bags
-- (secure template, one holder per bag so Blizzard's click / drag / tooltip code keeps working).
-- Bag toggles hide single bags, a menu shows the saved bags of your other characters and the gold tooltip
-- lists every character. The sort button is built in (stack, then order by type / quality / name).
do
    local orig = {}
    ns.BagWindows = {}
    ns.BagsOptions = {
        { key = "cols", type = "slider", label = L["Columns"], min = 4, max = 24, step = 1, default = 8, fmt = "%d" },
        { key = "alpha", type = "slider", label = L["Opacity"], min = 0.2, max = 1, step = 0.05, default = 0.95, fmt = "%.2f" },
    }
    ns.BankOptions = {
        { key = "cols", type = "slider", label = L["Columns"], min = 4, max = 24, step = 1, default = 14, fmt = "%d" },
        { key = "alpha", type = "slider", label = L["Opacity"], min = 0.2, max = 1, step = 0.05, default = 0.95, fmt = "%.2f" },
    }

    local function Create(kind)
    local isBank = kind == "bank"
    local UB = { kind = kind }
    ns.BagWindows[#ns.BagWindows + 1] = UB
    ns:RegisterModule(UB)
    local EKEY = isBank and "bankframe" or "bagsframe"
    local FN = isBank and "EMLBank" or "EMLBags"
    local BAGLIST = { 0, 1, 2, 3, 4, -2 }   -- -2 = the key ring
    local KEY_TEX = "Interface\\ContainerFrame\\KeyRing-Bag-Icon"
    local BANKLIST = { -1, 5, 6, 7, 8, 9, 10, 11 }
    local BAGS = isBank and BANKLIST or BAGLIST   -- the live bags of this window
    local SLOT, GAP, PAD, HEAD, FOOT = 37, 4, 12, 82, 34
    local WHITE = "Interface\\Buttons\\WHITE8X8"
    local BACKPACK_TEX = "Interface\\Buttons\\Button-Backpack-Up"
    local BANK_TEX = "Interface\\Icons\\INV_Misc_Bag_10"
    local function InvSlot(bag)
        -- ContainerIDToInventoryID maps bank bags (5-11) to the bank BAG slots (68-74)
        return ContainerIDToInventoryID(bag)
    end


    local frame = CreateFrame("Frame", (FN .. "Frame"), UIParent)
    frame:SetSize(260, 120)
    if isBank then frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 120, -140) else frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -120, 140) end
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(true)
    frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    frame:SetBackdropColor(0.05, 0.04, 0.032, 0.95)
    frame:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
    frame:Hide()
    UB.frame = frame
    tinsert(UISpecialFrames, (FN .. "Frame"))

    ----------------------------------------------------------------------
    -- saved characters
    ----------------------------------------------------------------------
    local function Chars()
        ns.db.chars = ns.db.chars or {}
        return ns.db.chars
    end
    local function MyKey() return GetRealmName() .. "-" .. UnitName("player") end
    local function Hidden()
        ns.db.settings.bagsHidden = ns.db.settings.bagsHidden or {}
        return ns.db.settings.bagsHidden
    end

    local function Money(c)
        c = c or 0
        if GetCoinTextureString then return GetCoinTextureString(c) end
        return string.format("%dg %ds %dc", math.floor(c / 10000), math.floor(c % 10000 / 100), c % 100)
    end

    function UB:SaveSelf()
        if not ns.db then return end
        local name = UnitName("player")
        if not name or name == UNKNOWN then return end
        if isBank and not UB.atBank then return end   -- bank data only exists while the bank is open
        local totalSlots = 0
        for _, bag in ipairs(BAGS) do totalSlots = totalSlots + (GetContainerNumSlots(bag) or 0) end
        if totalSlots == 0 then return end   -- no bag data yet: keep what was saved before
        local c = Chars()[MyKey()] or {}
        c.name, c.realm = name, GetRealmName()
        c.class = select(2, UnitClass("player"))
        c.faction = UnitFactionGroup("player")
        c.money = GetMoney()
        local store = {}
        for _, bag in ipairs(BAGS) do
            local n = GetContainerNumSlots(bag) or 0
            local t = { size = n, items = {} }
            if bag == 0 then t.icon = BACKPACK_TEX
            elseif bag == -1 then t.icon = BANK_TEX
            elseif bag == -2 then t.icon = KEY_TEX
            else t.icon = GetInventoryItemTexture("player", InvSlot(bag)) end
            for slot = 1, n do
                local link = GetContainerItemLink(bag, slot)
                if link then
                    local _, count = GetContainerItemInfo(bag, slot)
                    t.items[slot] = { link = link, count = count }
                end
            end
            store[bag] = t
        end
        if isBank then c.bank = store else c.bags = store end
        if UB.SaveCurrencies then UB:SaveCurrencies(c) end
        Chars()[MyKey()] = c
    end

    local saveQueued
    local function QueueSave()
        if saveQueued then return end
        saveQueued = true
        ns:After(2, function() saveQueued = nil; UB:SaveSelf() end)
    end

    local function ViewData()
        if not UB.viewKey or (UB.viewKey == MyKey() and not UB.viewBank) then return nil end
        local d = Chars()[UB.viewKey]
        if d and not d.bags then d.bags = {} end
        return d
    end

    -- which bags are shown: the window's own bags, or (viewing another character) the saved bank
    local function Active()
        if isBank then return BANKLIST end
        if UB.viewBank and ViewData() then return BANKLIST end
        return BAGLIST
    end
    local function DataBags(dt)
        if not dt then return {} end
        if isBank or UB.viewBank then dt.bank = dt.bank or {}; return dt.bank end
        dt.bags = dt.bags or {}
        return dt.bags
    end
    local function BtnCount() return #Active() end

    ----------------------------------------------------------------------
    -- header
    ----------------------------------------------------------------------
    local charBtn = CreateFrame("Button", nil, frame)
    charBtn:SetSize(28, 28)
    charBtn:SetPoint("TOPLEFT", 8, -8)
    charBtn.icon = charBtn:CreateTexture(nil, "ARTWORK")
    charBtn.icon:SetAllPoints()
    charBtn.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
    charBtn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    local bankBtn
    if not isBank then
        bankBtn = CreateFrame("Button", nil, frame)
        bankBtn:SetSize(28, 28)
        bankBtn:SetPoint("LEFT", charBtn, "RIGHT", 4, 0)
        bankBtn.icon = bankBtn:CreateTexture(nil, "ARTWORK")
        bankBtn.icon:SetAllPoints()
        bankBtn.icon:SetTexture(BANK_TEX)
        bankBtn.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        bankBtn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    end
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", bankBtn or charBtn, "RIGHT", 8, 0)
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    local function IconButton(parent, tex, tip)
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(22, 22)
        -- every texture call is guarded: a missing texture must never break the whole addon load
        b:SetNormalTexture(tex)
        b:SetPushedTexture(tex)
        b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
        local nt, pt = b:GetNormalTexture(), b:GetPushedTexture()
        if nt and tex:find("Icons") then nt:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
        if pt then
            if tex:find("Icons") then pt:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
            pt:SetVertexColor(0.7, 0.7, 0.7)
        end
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(tip, 1, 1, 1)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end
    local gear = IconButton(frame, "Interface\\Icons\\INV_Misc_Gear_01", L["Bag window settings"])
    gear:SetPoint("RIGHT", close, "LEFT", -2, -1)
    local sortBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    sortBtn:SetSize(56, 22)
    sortBtn:SetText(L["Sort"])
    sortBtn:SetPoint("RIGHT", gear, "LEFT", -4, 0)
    sortBtn:SetScript("OnClick", function() UB:Sort() end)

    -- the window can be dragged by its header; the position is saved in the layout
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        local le = ns.entryByKey[EKEY]
        if le and ns:IsLocked(le) then return end
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local e = ns.entryByKey[EKEY]
        if e then ns:Capture(e); ns:SavePosition(e); ns:Touch() end
    end)

    -- settings window: columns / rows / opacity
    local cfg
    local function BuildConfig()
        if cfg then return cfg end
        cfg = CreateFrame("Frame", (FN .. "Config"), UIParent)
        cfg:SetSize(280, 200)
        cfg:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        cfg:SetFrameStrata("FULLSCREEN_DIALOG")
        cfg:SetMovable(true)
        cfg:SetClampedToScreen(true)
        cfg:RegisterForDrag("LeftButton")
        cfg:SetScript("OnDragStart", function(self) self:StartMoving() end)
        cfg:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        cfg:EnableMouse(true)
        local cclose = CreateFrame("Button", nil, cfg, "UIPanelCloseButton")
        cclose:SetPoint("TOPRIGHT", 2, 2)
        cfg:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        cfg:SetBackdropColor(0.05, 0.04, 0.032, 0.97)
        cfg:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
        cfg:Hide()
        local t = cfg:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        t:SetPoint("TOP", 0, -10)
        t:SetText(L["Bag window settings"])
        cfg.sliders = {}
        local y = -30
        for _, def in ipairs({ { "cols", L["Columns"], 4, 24, 1, "%d" }, { "alpha", L["Opacity"], 0.2, 1, 0.05, "%.2f" }, { "scale", L["Scale"], 0.5, 2, 0.05, "%.2f" } }) do
            local s = CreateFrame("Slider", FN .. "Cfg" .. def[1], cfg, "OptionsSliderTemplate")
            s:SetPoint("TOPLEFT", 16, y - 16)
            s:SetWidth(208)
            s:SetHeight(16)
            s:SetMinMaxValues(def[3], def[4])
            s:SetValueStep(def[5])
            _G[s:GetName() .. "Low"]:SetText("")
            _G[s:GetName() .. "High"]:SetText("")
            s.text, s.key, s.def = _G[s:GetName() .. "Text"], def[1], def
            s.noEvent = true
            s:SetScript("OnValueChanged", function(self, v)
                v = tonumber(string.format("%.3f", math.floor(v / def[5] + 0.5) * def[5]))
                self.text:SetText(def[2] .. ": " .. string.format(def[6], v))
                if self.noEvent then return end
                local e = ns.entryByKey[EKEY]
                if not e then return end
                if def[1] == "scale" then ns:SetScale(e, v) else ns:SetOpt(e, def[1], v) end
            end)
            s.noEvent = false
            cfg.sliders[#cfg.sliders + 1] = s
            y = y - 46
        end
        cfg:SetScript("OnShow", function(self)
            local e = ns.entryByKey[EKEY]
            if not e then return end
            for _, s in ipairs(self.sliders) do
                local val
                if s.key == "scale" then
                    local fd = ns:FD(e.key)
                    val = (fd and fd.scale) or frame:GetScale()
                else
                    val = ns:GetOpt(e, s.key)
                end
                s.noEvent = true
                s:SetValue(val)
                s.text:SetText(s.def[2] .. ": " .. string.format(s.def[6], val))
                s.noEvent = false
            end
        end)
        return cfg
    end
    gear:SetScript("OnClick", function()
        local c = BuildConfig()
        if c:IsShown() then c:Hide() else c:Show() end
    end)
    local free = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    free:SetPoint("BOTTOMLEFT", 14, 12)

    -- money (own gold uses Blizzard's money frame, other characters a plain text)
    local function Noop() end
    local money = { ClearAllPoints = Noop, SetPoint = Noop, Show = Noop, Hide = Noop }   -- own gold uses the same text as other characters
    local otherMoney = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    otherMoney:SetPoint("BOTTOMRIGHT", -10, 12)
    local moneyHit = CreateFrame("Frame", nil, frame)
    moneyHit:SetSize(190, 22)
    moneyHit:SetPoint("BOTTOMRIGHT", -4, 6)
    moneyHit:EnableMouse(true)
    moneyHit:SetScript("OnEnter", function(self)
        local realm = GetRealmName()
        GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT")
        GameTooltip:AddLine(string.format(L["%s Totals"], realm), 1, 0.82, 0)
        local list, total = {}, 0
        for _, c in pairs(Chars()) do
            if c.realm == realm then list[#list + 1] = c; total = total + (c.money or 0) end
        end
        table.sort(list, function(a, b) return (a.money or 0) > (b.money or 0) end)
        for _, c in ipairs(list) do
            local col = c.class and RAID_CLASS_COLORS[c.class]
            local nm = col and string.format("|cff%02x%02x%02x%s|r", col.r * 255, col.g * 255, col.b * 255, c.name) or c.name
            GameTooltip:AddDoubleLine(nm, Money(c.money), 1, 1, 1, 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine(L["Total"], Money(total), 1, 0.82, 0, 1, 1, 1)
        GameTooltip:Show()
    end)
    moneyHit:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- character menu
    local catcher = CreateFrame("Frame", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("TOOLTIP")
    catcher:SetFrameLevel(1)
    catcher:EnableMouse(true)
    catcher:Hide()
    local menu = CreateFrame("Frame", nil, UIParent)
    menu:SetFrameStrata("TOOLTIP")
    menu:SetFrameLevel(10)
    menu:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    menu:SetBackdropColor(0.05, 0.04, 0.032, 0.97)
    menu:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
    menu:Hide()
    menu.btns = {}
    catcher:SetScript("OnMouseDown", function() menu:Hide(); catcher:Hide() end)
    local function ShowMenu(bankMode, anchor)
        local realm = GetRealmName()
        local list = {}
        for key, c in pairs(Chars()) do if c.realm == realm then list[#list + 1] = { key = key, c = c } end end
        table.sort(list, function(a, b) return a.c.name < b.c.name end)
        for i, it in ipairs(list) do
            local b = menu.btns[i]
            if not b then
                b = CreateFrame("Button", nil, menu)
                b:SetHeight(20)
                b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                b.text:SetPoint("LEFT", 22, 0)
                b.check = b:CreateTexture(nil, "OVERLAY")
                b.check:SetSize(14, 14)
                b.check:SetPoint("LEFT", 4, 0)
                b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
                b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
                menu.btns[i] = b
            end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4 - (i - 1) * 20)
            b:SetWidth(160)
            local col = it.c.class and RAID_CLASS_COLORS[it.c.class]
            b.text:SetText(it.c.name)
            if col then b.text:SetTextColor(col.r, col.g, col.b) else b.text:SetTextColor(1, 1, 1) end
            local cur = (UB.viewKey or MyKey()) == it.key and (not UB.viewBank) == (not isBank)
            if cur then b.check:Show() else b.check:Hide() end
            b:SetScript("OnClick", function()
                menu:Hide(); catcher:Hide()
                if bankMode and not isBank then
                    -- the bank of that character opens in its own (bank) window
                    if ns.Bank then ns.Bank:OpenView(it.key) end
                    return
                end
                if isBank and it.key == MyKey() and UB.atBank then UB:Open() return end   -- the live bank, not the saved copy
                -- the bank window always shows saved banks when it is not the live one
                UB.viewKey = (isBank or it.key ~= MyKey()) and it.key or nil
                UB.viewBank = isBank and true or nil
                UB:Relayout()
            end)
            b:Show()
        end
        for i = #list + 1, #menu.btns do menu.btns[i]:Hide() end
        menu:SetSize(168, #list * 20 + 8)
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", anchor or charBtn, "BOTTOMLEFT", 0, -2)
        menu:Show(); catcher:Show()
    end
    charBtn:SetScript("OnClick", function()
        UB:SaveSelf()
        ShowMenu(false, charBtn)
    end)
    charBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["Switch character"], 1, 1, 1)
        GameTooltip:Show()
    end)
    charBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    if bankBtn then
        -- Shift + click: show the bank of the selected character (and back)
        -- click: list of characters, the chosen one's bank is shown
        bankBtn:SetScript("OnClick", function(self)
            UB:SaveSelf()
            ShowMenu(true, self)
        end)
        bankBtn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(L["Bank"], 1, 1, 1)
            GameTooltip:AddLine(L["Click: choose a character to see its bank"], 0.6, 0.85, 1)
            GameTooltip:Show()
        end)
        bankBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end

    -- bag toggles (hide / show the content of a single bag); the buttons follow the active bag list
    local bagBtns = {}
    for idx = 1, 8 do
        local b = CreateFrame("Button", nil, frame)
        b:SetSize(26, 26)
        b:SetPoint("TOPLEFT", PAD + (idx - 1) * 30, -44)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.border = CreateFrame("Frame", nil, b)
        b.border:SetPoint("TOPLEFT", -1, 1)
        b.border:SetPoint("BOTTOMRIGHT", 1, -1)
        b.border:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
        b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:RegisterForDrag("LeftButton")
        local function Toggle(bag)
            local h = Hidden()
            h[bag] = (not h[bag]) or nil
            UB:Relayout()
        end
        -- real equipped bags (not the backpack / bank / key ring) can be picked up and swapped
        local function Swappable(self)
            local bag = self.bag
            return bag and bag > 0 and not ViewData()
        end
        -- a bank bag slot that has not been bought yet (live bank only)
        local function Unbought(self)
            local bag = self.bag
            return isBank and bag and bag > 4 and not ViewData() and (bag - 4) > (GetNumBankSlots() or 0)
        end
        local function BuySlot()
            if not UB.atBank then return end
            local cost = GetBankSlotCost and GetBankSlotCost(GetNumBankSlots() or 0)
            if BankFrame and cost then BankFrame.nextSlotCost = cost end
            StaticPopup_Show("CONFIRM_BUY_BANK_SLOT")
        end
        local function PickOrPut(self)
            if not Swappable(self) then return end
            if CursorHasItem and CursorHasItem() then
                PutItemInBag(InvSlot(self.bag))
            elseif PickupBagFromSlot then
                PickupBagFromSlot(InvSlot(self.bag))
            end
        end
        b:SetScript("OnClick", function(self, button)
            local bag = self.bag
            if not bag then return end
            if Unbought(self) then
                if button == "LeftButton" then BuySlot() end
                return
            end
            if button == "RightButton" or not Swappable(self) then Toggle(bag) else PickOrPut(self) end
        end)
        b:SetScript("OnDragStart", PickOrPut)
        b:SetScript("OnReceiveDrag", PickOrPut)
        b:SetScript("OnEnter", function(self)
            local bag = self.bag
            if not bag then return end
            if UB.HighlightBag then UB.HighlightBag(bag, true) end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local data = ViewData()
            if Unbought(self) then
                GameTooltip:AddLine(string.format(L["Bag %d"], bag), 1, 1, 1)
                GameTooltip:AddLine(L["Bank slot not purchased yet"], 1, 0.3, 0.3)
                local cost = GetBankSlotCost and GetBankSlotCost(GetNumBankSlots() or 0)
                if cost and (bag - 4) == (GetNumBankSlots() or 0) + 1 then
                    GameTooltip:AddLine(L["Click: buy this slot"] .. " " .. (GetCoinTextureString and GetCoinTextureString(cost) or ""), 0.6, 0.85, 1)
                end
                GameTooltip:Show()
                return
            end
            if bag == -2 then
                GameTooltip:AddLine(KEYRING or "Key Ring", 1, 1, 1)
            elseif bag == 0 then
                GameTooltip:AddLine(BACKPACK_TOOLTIP or "Backpack", 1, 1, 1)
            elseif bag == -1 then
                GameTooltip:AddLine(L["Bank"], 1, 1, 1)
            elseif not data and GetInventoryItemLink("player", InvSlot(bag)) then
                GameTooltip:SetInventoryItem("player", InvSlot(bag))
            else
                GameTooltip:AddLine(string.format(L["Bag %d"], bag), 1, 1, 1)
            end
            if Swappable(self) then
                GameTooltip:AddLine(L["Click: pick up / swap this bag"], 0.6, 0.85, 1)
                GameTooltip:AddLine(L["Right-click: show / hide this bag"], 0.6, 0.85, 1)
            else
                GameTooltip:AddLine(L["Click: show / hide this bag"], 0.6, 0.85, 1)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self)
            if UB.HighlightBag and self.bag then UB.HighlightBag(self.bag, false) end
            GameTooltip:Hide()
        end)
        bagBtns[idx] = b
    end

    -- item filter: type a name, type, subtype or quality; everything else is dimmed
    UB.filter = ""
    local search = CreateFrame("EditBox", (FN .. "Search"), frame, "InputBoxTemplate")
    search:SetHeight(20)
    search:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + 5 * 30 + 12, -47)
    search:SetWidth(100)
    search:SetAutoFocus(false)
    search:SetMaxLetters(40)
    local hint = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", 2, 0)
    hint:SetText(L["Search items..."])
    local function RefreshHint()
        if search:GetText() == "" and not search:HasFocus() then hint:Show() else hint:Hide() end
    end
    UB.RefreshHint = RefreshHint
    search:SetScript("OnEditFocusGained", RefreshHint)
    search:SetScript("OnEditFocusLost", RefreshHint)
    search:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)   -- Enter leaves the box: no more typing
    search:SetScript("OnTextChanged", function(self)
        UB.filter = self:GetText() or ""
        RefreshHint()
        UB:Refresh()
    end)

    local function Match(link)
        local f = UB.filter
        if not f or f == "" then return true end
        if not link then return false end
        local name, _, quality, _, _, itype, subtype, _, equip = GetItemInfo(link)
        local hay = table.concat({ name or "", itype or "", subtype or "",
            quality and _G["ITEM_QUALITY" .. quality .. "_DESC"] or "", equip and _G[equip] or "" }, " "):lower()
        return hay:find(f:lower(), 1, true) ~= nil
    end

    -- tracked currencies (Shift + click a row of the Currency tab): icon + amount next to the free slots
    local curBtns = {}

    local function Watched()
        ns.db.settings.watchedCurrencies = ns.db.settings.watchedCurrencies or {}
        return ns.db.settings.watchedCurrencies
    end

    -- correct icon per currency (arena / honor have their own artwork, the list returns a generic one)
    local function CurrencyIcon(w)
        if w.extra == 1 then return "Interface\\PVPFrame\\PVP-ArenaPoints-Icon" end
        if w.extra == 2 then
            return "Interface\\PVPFrame\\PVP-Currency-" .. (UnitFactionGroup("player") == "Horde" and "Horde" or "Alliance")
        end
        return w.icon or "Interface\\Icons\\INV_Misc_QuestionMark"
    end

    -- the currency line sits in its own row under the gold, with a separator
    local sep = frame:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(0.5, 0.42, 0.24, 0.7)
    sep:SetHeight(1)
    local function ExtraFooter()
        if isBank or not next(Watched()) then return 0 end
        return 26
    end
    local function PlaceFooter(extra)
        free:ClearAllPoints();       free:SetPoint("BOTTOMLEFT", 14, 12 + extra)
        money:ClearAllPoints();      money:SetPoint("BOTTOMRIGHT", -6, 8 + extra)
        otherMoney:ClearAllPoints(); otherMoney:SetPoint("BOTTOMRIGHT", -10, 12 + extra)
        moneyHit:ClearAllPoints();   moneyHit:SetPoint("BOTTOMRIGHT", -4, 4 + extra)
        sep:ClearAllPoints()
        sep:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 30)
        sep:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 30)
        if extra > 0 then sep:Show() else sep:Hide() end
    end

    local function CurrencyCount(w)
        if w.extra == 1 and GetArenaCurrency then return GetArenaCurrency() or 0 end
        if w.extra == 2 and GetHonorCurrency then return GetHonorCurrency() or 0 end
        if w.itemID and w.itemID > 0 then return GetItemCount(w.itemID, true) or 0 end
        return w.count or 0
    end

    function UB:SaveCurrencies(c)
        c.currencies = {}
        for name, w in pairs(Watched()) do c.currencies[name] = CurrencyCount(w) end
    end

    local function CurrencyTip(self)
        local w = self.cur
        if not w then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(w.name, 1, 0.82, 0)
        local realm = GetRealmName()
        local rows, total = {}, 0
        for key, c in pairs(Chars()) do
            if c.realm == realm then
                local n = (key == MyKey()) and CurrencyCount(w) or (c.currencies and c.currencies[w.name])
                if n then rows[#rows + 1] = { c = c, n = n }; total = total + n end
            end
        end
        table.sort(rows, function(x, y) return x.n > y.n end)
        for _, r in ipairs(rows) do
            local col = r.c.class and RAID_CLASS_COLORS[r.c.class]
            local nm = col and string.format("|cff%02x%02x%02x%s|r", col.r * 255, col.g * 255, col.b * 255, r.c.name) or r.c.name
            GameTooltip:AddDoubleLine(nm, r.n, 1, 1, 1, 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine(L["Total"], total, 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddLine(L["Shift + click: stop showing this currency"], 0.6, 0.85, 1)
        GameTooltip:Show()
    end

    local function CurBtn(i)
        local b = curBtns[i]
        if not b then
            b = CreateFrame("Button", nil, frame)
            b:SetHeight(22)
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetSize(20, 20)
            b.icon:SetPoint("LEFT", 0, 0)
            b.text = b:CreateFontString(nil, "OVERLAY")
            b.text:SetFont(STANDARD_TEXT_FONT, 13, "OUTLINE")
            b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
            b:SetScript("OnEnter", CurrencyTip)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            b:SetScript("OnClick", function(self)
                if IsShiftKeyDown() and self.cur then
                    Watched()[self.cur.name] = nil
                    ns.Print(string.format(L["No longer tracking %s."], self.cur.name))
                    GameTooltip:Hide()
                    UB:Relayout()
                end
            end)
            curBtns[i] = b
        end
        return b
    end

    function UB:UpdateCurrencies()
        if isBank then for i = 1, #curBtns do curBtns[i]:Hide() end return end
        local list = {}
        for _, w in pairs(Watched()) do list[#list + 1] = w end
        table.sort(list, function(x, y) return x.name < y.name end)
        local n, total = #list, 0
        for i, w in ipairs(list) do
            local b = CurBtn(i)
            b.cur = w
            b.icon:SetTexture(CurrencyIcon(w))
            b.text:SetText(CurrencyCount(w))
            b:SetWidth(26 + (b.text:GetStringWidth() or 0))
            total = total + b:GetWidth()
        end
        -- fit the row to the window: spread when there is room, shrink everything when there is not
        local avail = math.max(60, frame:GetWidth() - 28)
        local scale, gap = 1, 14
        if n > 1 then
            if total + (n - 1) * 8 > avail then
                scale = math.max(0.5, (avail - (n - 1) * 8) / total)
                gap = 8
            else
                gap = math.min(36, (avail - total) / (n - 1))
            end
        end
        local x = 0
        for i = 1, n do
            local b = curBtns[i]
            b:SetScale(scale)
            b:ClearAllPoints()
            b:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", (14 + x) / scale, 6 / scale)
            b:Show()
            x = x + b:GetWidth() * scale + gap
        end
        for i = #list + 1, #curBtns do curBtns[i]:Hide() end
    end

    function UB:ToggleCurrencyFromRow(button)
        local fs = button and button.GetName and _G[button:GetName() .. "Name"]
        local name = fs and fs:GetText()
        if not name then return end
        local w = Watched()
        if w[name] then
            w[name] = nil
            ns.Print(string.format(L["No longer tracking %s."], name))
        else
            for i = 1, GetCurrencyListSize() do
                local n, isHeader, _, _, _, count, extra, icon, itemID = GetCurrencyListInfo(i)
                if not isHeader and n == name then
                    w[name] = { name = name, icon = icon, extra = extra, itemID = itemID, count = count }
                    ns.Print(string.format(L["Tracking %s in the bags."], name))
                    break
                end
            end
        end
        UB:Relayout()   -- the window grows / shrinks for the currency row
    end

    local function HookTokens()
        if UB.tokenHooked or not TokenButton_OnClick then return end
        UB.tokenHooked = true
        hooksecurefunc("TokenButton_OnClick", ns.GC("hook TokenButton_OnClick", function(self)
            if IsShiftKeyDown() then UB:ToggleCurrencyFromRow(self) end
        end))
    end
    UB.HookTokens = HookTokens

    local function UpdateHeader()
        local data = ViewData()
        local name = data and data.name or UnitName("player")
        local class = data and data.class or select(2, UnitClass("player"))
        title:SetText(string.format((isBank or (data and UB.viewBank)) and L["%s's Bank"] or L["%s's Inventory"], name or "?"))
        local tc = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
        if tc then charBtn.icon:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end
        local act = Active()
        for idx = 1, #bagBtns do
            local bag = act[idx]
            local b = bagBtns[idx]
            if not bag then
                b.bag = nil
                b:Hide()
            else
                b.bag = bag
                local bd = DataBags(data)[bag]
                local tex
                if data then
                    tex = bd and bd.icon
                elseif bag == 0 then
                    tex = BACKPACK_TEX
                elseif bag == -1 then
                    tex = BANK_TEX
                elseif bag == -2 then
                    tex = KEY_TEX
                else
                    tex = GetInventoryItemTexture("player", InvSlot(bag))
                end
                local size = data and (bd and bd.size) or (not data and GetContainerNumSlots(bag)) or 0
                b.icon:SetTexture(tex or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag")
                if bag == -2 then
                    -- the stock key ring button's own art
                    local kt = KeyRingButtonIconTexture
                    local kp = kt and kt:GetTexture()
                    if kp then
                        b.icon:SetTexture(kp)
                        b.icon:SetTexCoord(kt:GetTexCoord())
                    end
                else
                    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
                end
                local emptySlot = (not data) and bag > 0
                if size == 0 and not emptySlot then b:Hide() else b:Show() end
                if isBank and not data and bag > 4 and (bag - 4) > (GetNumBankSlots() or 0) then
                    b.icon:SetVertexColor(1, 0.35, 0.35)
                    b.border:SetBackdropBorderColor(0.8, 0.2, 0.2, 1)
                elseif Hidden()[bag] then
                    b.icon:SetVertexColor(0.4, 0.4, 0.4)
                    b.border:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
                else
                    b.icon:SetVertexColor(1, 1, 1)
                    b.border:SetBackdropBorderColor(1, 0.82, 0, 1)
                end
            end
        end
        search:ClearAllPoints()
        search:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + BtnCount() * 30 + 12, -47)
        if bankBtn then
            if data and UB.viewBank then bankBtn.icon:SetVertexColor(1, 1, 1) else bankBtn.icon:SetVertexColor(0.7, 0.7, 0.7) end
        end
        otherMoney:SetText(Money(data and data.money or GetMoney()))
        otherMoney:Show()
    end

    ----------------------------------------------------------------------
    -- item buttons
    ----------------------------------------------------------------------
    local holders = {}
    local viewBtns = {}
    local sizes = ""

    local function QualityBorder(b)
        local qb = b:CreateTexture(nil, "OVERLAY")
        qb:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        qb:SetBlendMode("ADD")
        qb:SetSize(SLOT * 1.8, SLOT * 1.8)
        qb:SetPoint("CENTER")
        qb:Hide()
        b.qb = qb
    end

    local function EnsureButtons()
        if InCombatLockdown() then return false end
        for _, bag in ipairs(BAGS) do
            local h = holders[bag]
            if not h then
                h = CreateFrame("Frame", FN .. "Holder" .. bag, frame)
                h:SetID(bag)
                h:SetAllPoints(frame)
                h.btns = {}
                holders[bag] = h
            end
            for i = #h.btns + 1, (GetContainerNumSlots(bag) or 0) do
                local tmpl = (bag == -1) and "BankItemButtonGenericTemplate" or "ContainerFrameItemButtonTemplate"
                local ok, b = pcall(CreateFrame, "Button", h:GetName() .. "Item" .. i, h, tmpl)
                if not ok or not b then b = CreateFrame("Button", h:GetName() .. "Item" .. i, h, "ContainerFrameItemButtonTemplate") end
                b:SetID(i)
                b:SetSize(SLOT, SLOT)
                QualityBorder(b)
                h.btns[i] = b
            end
        end
        return true
    end

    -- hovering a bag button lights up the slots of that bag
    local function Glow(b, on)
        if not b.emlHl then
            if not on then return end
            b.emlHl = b:CreateTexture(nil, "OVERLAY")
            b.emlHl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
            b.emlHl:SetBlendMode("ADD")
            b.emlHl:SetAllPoints()
        end
        if on then b.emlHl:Show() else b.emlHl:Hide() end
    end
    function UB.HighlightBag(bag, on)
        if ViewData() then
            for _, b in ipairs(viewBtns) do if b.bag == bag then Glow(b, on) end end
        else
            local h = holders[bag]
            if h then for _, b in ipairs(h.btns) do Glow(b, on) end end
        end
    end

    local function ViewButton(i)
        local b = viewBtns[i]
        if not b then
            b = CreateFrame("Button", nil, frame)
            b:SetSize(SLOT, SLOT)
            b.icon = b:CreateTexture(nil, "BORDER")
            b.icon:SetAllPoints()
            b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
            b.count:SetPoint("BOTTOMRIGHT", -2, 2)
            b:SetNormalTexture("Interface\\Buttons\\UI-Quickslot2")
            local nt = b:GetNormalTexture()
            if nt then nt:ClearAllPoints(); nt:SetSize(SLOT * 64 / 37, SLOT * 64 / 37); nt:SetPoint("CENTER") end
            b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
            QualityBorder(b)
            b:SetScript("OnEnter", function(self)
                if not self.link then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetHyperlink(self.link)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            b:SetScript("OnClick", function(self)
                if self.link and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.link) end
            end)
            viewBtns[i] = b
        end
        return b
    end

    -- rows (when set) decide the columns from the number of slots; otherwise the columns option is used
    local function Cols()
        local e = ns.entryByKey[EKEY]
        return (e and ns:GetOpt(e, "cols")) or (isBank and 14 or 8)
    end

    local function SlotList(data)
        local list = {}
        for _, bag in ipairs(Active()) do
            if not Hidden()[bag] then
                local bdd = DataBags(data)[bag]
                local n = data and (bdd and bdd.size or 0) or (GetContainerNumSlots(bag) or 0)
                for slot = 1, n do list[#list + 1] = { bag = bag, slot = slot } end
            end
        end
        return list
    end

    local function Place(b, k, cols)
        local col, row = k % cols, math.floor(k / cols)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + col * (SLOT + GAP), -(HEAD + row * (SLOT + GAP)))
    end

    local function Layout()
        local data = ViewData()
        local list = SlotList(data)
        local cols = Cols(#list)
        if data then
            for _, h in pairs(holders) do for _, b in ipairs(h.btns) do b:Hide() end end
            for k, it in ipairs(list) do
                local b = ViewButton(k)
                Place(b, k - 1, cols)
                b.bag, b.slot = it.bag, it.slot
                b:Show()
            end
            for k = #list + 1, #viewBtns do viewBtns[k]:Hide() end
        else
            for _, b in ipairs(viewBtns) do b:Hide() end
            if InCombatLockdown() then return end
            local shown = {}
            for k, it in ipairs(list) do
                local h = holders[it.bag]
                local b = h and h.btns[it.slot]
                if b then
                    Place(b, k - 1, cols)
                    b:Show()
                    shown[b] = true
                end
            end
            for _, h in pairs(holders) do
                for _, b in ipairs(h.btns) do if not shown[b] then b:Hide() end end
            end
        end
        local rows = math.max(1, math.ceil(#list / cols))
        local w = math.max(280, PAD * 2 + BtnCount() * 30 + 110, PAD * 2 + cols * SLOT + (cols - 1) * GAP)
        local extra = ExtraFooter()
        PlaceFooter(extra)
        moneyHit:SetSize(math.max(170, w * 0.45), 34)   -- follows the window width (columns / scale)
        frame:SetSize(w, HEAD + rows * (SLOT + GAP) - GAP + FOOT + extra)
        search:SetWidth(math.max(60, w - (PAD + BtnCount() * 30 + 12) - PAD))
    end

    local function UpdateItems()
        local data = ViewData()
        local freeSlots, totalSlots = 0, 0
        if data then
            local k = 0
            for _, bag in ipairs(Active()) do
                local bd = DataBags(data)[bag]
                if bd then
                    if bag ~= -2 then totalSlots = totalSlots + bd.size end
                    for slot = 1, bd.size do
                        local it = bd.items[slot]
                        if not it and bag ~= -2 then freeSlots = freeSlots + 1 end
                        if not Hidden()[bag] then
                            k = k + 1
                            local b = ViewButton(k)
                            b:SetAlpha(Match(it and it.link) and 1 or 0.25)
                            if it then
                                local _, _, quality, _, _, _, _, _, _, tex = GetItemInfo(it.link)
                                b.link = it.link
                                b.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
                                b.count:SetText((it.count and it.count > 1) and it.count or "")
                                if quality and quality > 1 then
                                    local r, g, bl = GetItemQualityColor(quality)
                                    b.qb:SetVertexColor(r, g, bl); b.qb:Show()
                                else b.qb:Hide() end
                            else
                                b.link = nil
                                b.icon:SetTexture(nil)
                                b.count:SetText("")
                                b.qb:Hide()
                            end
                        end
                    end
                end
            end
        else
            for _, bag in ipairs(BAGS) do
                local h = holders[bag]
                local n = GetContainerNumSlots(bag) or 0
                if h and not Hidden()[bag] then
                    for i = 1, math.min(n, #h.btns) do
                        local b = h.btns[i]
                        local texture, count, locked, quality = GetContainerItemInfo(bag, i)
                        SetItemButtonTexture(b, texture)
                        SetItemButtonCount(b, count)
                        SetItemButtonDesaturated(b, locked)
                        if UB.filter ~= "" then b:SetAlpha(Match(GetContainerItemLink(bag, i)) and 1 or 0.25) else b:SetAlpha(1) end
                        if texture and quality and quality > 1 then
                            local r, g, bl = GetItemQualityColor(quality)
                            b.qb:SetVertexColor(r, g, bl); b.qb:Show()
                        else b.qb:Hide() end
                        local cd = _G[b:GetName() .. "Cooldown"]
                        if cd and CooldownFrame_SetTimer then
                            local start, duration, enable = GetContainerItemCooldown(bag, i)
                            CooldownFrame_SetTimer(cd, start, duration, enable)
                        end
                    end
                end
                local f = GetContainerNumFreeSlots(bag)
                if f and (bag == 0 or bag == -1 or GetBagName(bag)) then freeSlots = freeSlots + f end
                if bag ~= -2 then totalSlots = totalSlots + n end
            end
        end
        free:SetText(string.format("(%d/%d)", freeSlots, totalSlots))
    end

    local function LayoutSig(data)
        local sig = { tostring(UB.viewKey), tostring(UB.viewBank) }
        for _, bag in ipairs(Active()) do
            local bdd = DataBags(data)[bag]
            sig[#sig + 1] = data and (bdd and bdd.size or 0) or (GetContainerNumSlots(bag) or 0)
        end
        return table.concat(sig, ",")
    end

    -- Out of combat, with the window closed: create and place the item buttons now. Opening the bag in the middle of a
    -- fight cannot create or move them (protected), so it would show an empty, unsized window.
    function UB:Prepare()
        if InCombatLockdown() or not UB.on or ViewData() then return end
        if not EnsureButtons() then return end
        local sig = LayoutSig(nil)
        if sig ~= sizes then sizes = sig; Layout() end
    end

    function UB:Refresh()
        if not frame:IsShown() then return end
        if ns.db and ns.db.settings.keyInit == nil then ns.db.settings.keyInit = true; Hidden()[-2] = true end
        local e = ns.entryByKey[EKEY]
        frame:SetBackdropColor(0.05, 0.04, 0.032, (e and ns:GetOpt(e, "alpha")) or 0.95)
        local data = ViewData()
        local sig = LayoutSig(data)
        if sig ~= sizes then
            if data or EnsureButtons() then sizes = sig; Layout() end
        end
        UpdateHeader()
        UpdateItems()
        UB:UpdateCurrencies()
    end

    function UB:Relayout()
        sizes = ""
        if not ViewData() then EnsureButtons() end
        UB:Refresh()
        if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
    end

    function UB:Open()
        if not UB.on then return end
        if isBank and not UB.atBank then return end   -- the live bank only exists while the bank is open
        UB.opened = true
        UB:SaveSelf()
        UB.viewKey = nil
        UB.viewBank = nil
        frame:Show()
        if not InCombatLockdown() then sizes = "" end   -- in combat the buttons prepared earlier are used as they are
        UB:Refresh()
    end
    -- the bank window showing the SAVED bank of a character (works away from the bank)
    function UB:OpenView(key)
        if not UB.on then return end
        if key == MyKey() and UB.atBank then UB:Open() return end
        UB.opened = true
        UB.viewKey = key
        UB.viewBank = true
        frame:Show()
        sizes = ""
        UB:Refresh()
    end
    function UB:Close()
        UB.opened = false
        menu:Hide(); catcher:Hide()
        if cfg then cfg:Hide() end
        search:SetText(""); search:ClearFocus()
        UB.closing = true
        frame:Hide()
        UB.closing = nil
    end
    -- closed with the X button or Escape (not by the addon): the banker conversation ends too, so that it can be opened again
    if isBank then
        frame:HookScript("OnHide", function()
            if not UB.closing and UB.atBank and not ns.editing and CloseBankFrame then
                UB.opened = false
                CloseBankFrame()
            end
        end)
    end
    function UB:Toggle()
        if UB.opened and frame:IsShown() then UB:Close() else UB:Open() end
    end

    -- no sample window in the edit mode: opening it closes the bag / bank windows
    function UB:SetPreview(on)
        if on then UB:Close() end
    end

    ----------------------------------------------------------------------
    -- native sort: stack, then order by type / quality / name inside each kind of bag
    ----------------------------------------------------------------------
    local sorter = CreateFrame("Frame")
    ns:Probe("Chat:1881", sorter)
    sorter:Hide()
    local ops, opIndex, sortTotal, sortPhase

    local function ItemId(link) return tonumber(link and link:match("item:(%d+)")) end

    local function Plan()
        local classRank = {}
        for i, name in ipairs({ GetAuctionItemClasses() }) do classRank[name] = i end
        -- bags grouped by their family (a quiver only sorts with quivers, ...)
        local groups, order = {}, {}
        for _, bag in ipairs(BAGS) do
            local n = GetContainerNumSlots(bag) or 0
            if n > 0 and bag ~= -2 then
                local fam = select(2, GetContainerNumFreeSlots(bag)) or 0
                if not groups[fam] then groups[fam] = {}; order[#order + 1] = fam end
                for slot = 1, n do table.insert(groups[fam], { bag, slot }) end
            end
        end
        local plan = {}
        for _, fam in ipairs(order) do
            local slots = groups[fam]
            local items = {}
            local pos = {}
            for idx, p in ipairs(slots) do
                local link = GetContainerItemLink(p[1], p[2])
                if link then
                    local _, count = GetContainerItemInfo(p[1], p[2])
                    local name, _, quality, _, _, itype, _, stack = GetItemInfo(link)
                    local it = { id = ItemId(link) or 0, name = name or link, quality = quality or 0,
                        class = classRank[itype] or 99, count = count or 1, stack = stack or 1, at = idx }
                    items[#items + 1] = it
                    pos[idx] = it
                end
            end
            -- 1) merge partial stacks of the same item
            local byId = {}
            for _, it in ipairs(items) do
                if it.count < it.stack then
                    byId[it.id] = byId[it.id] or {}
                    table.insert(byId[it.id], it)
                end
            end
            for _, partial in pairs(byId) do
                table.sort(partial, function(a, b) return a.count > b.count end)
                local lo, hi = #partial, 1
                while lo > hi do
                    local from, to = partial[lo], partial[hi]
                    plan[#plan + 1] = { slots[from.at], slots[to.at] }
                    local moved = math.min(from.count, to.stack - to.count)
                    to.count = to.count + moved
                    from.count = from.count - moved
                    if from.count <= 0 then
                        pos[from.at] = nil
                        from.gone = true
                        lo = lo - 1
                    end
                    if to.count >= to.stack then hi = hi + 1 end
                    if hi == lo and from.count > 0 then break end
                end
            end
            local kept = {}
            for _, it in ipairs(items) do if not it.gone then kept[#kept + 1] = it end end
            -- 2) order
            table.sort(kept, function(a, b)
                -- the Hearthstone always goes first
                local ha, hb = a.id == 6948, b.id == 6948
                if ha ~= hb then return ha end
                if a.class ~= b.class then return a.class < b.class end
                if a.quality ~= b.quality then return a.quality > b.quality end
                if a.name ~= b.name then return a.name < b.name end
                if a.count ~= b.count then return a.count > b.count end
                return a.at < b.at
            end)
            for i, it in ipairs(kept) do
                local cur = pos[i]
                if cur ~= it then
                    plan[#plan + 1] = { slots[it.at], slots[i] }
                    pos[it.at] = cur
                    if cur then cur.at = it.at end
                    pos[i] = it
                    it.at = i
                end
            end
        end
        return plan
    end

    local function Locked(p)
        return select(3, GetContainerItemInfo(p[1], p[2]))
    end

    sorter:SetScript("OnUpdate", ns.GC("Chat:1979 OnUpdate", function(self, el)
        self.t = (self.t or 0) - el
        if self.t > 0 then return end
        self.t = 0.03
        if InCombatLockdown() then
            self:Hide(); ns.Print(L["Cannot sort bags in combat."]) return
        end
        if CursorHasItem() then return end
        -- several independent moves per tick: a move only waits when one of its two slots is still locked by the previous one
        for _ = 1, 4 do
            local nx = ops[opIndex]
            if not nx or Locked(nx[1]) or Locked(nx[2]) then break end
            PickupContainerItem(nx[1][1], nx[1][2])
            PickupContainerItem(nx[2][1], nx[2][2])
            opIndex = opIndex + 1
            if CursorHasItem() then return end
        end
        local op = ops[opIndex]
        if not op and sortPhase == 1 then
            -- the items are in their special bags: now order every kind of bag
            sortPhase = 2
            ops, opIndex = Plan(), 1
            if #ops > 0 then return end
        end
        if not op then
            self:Hide()
            ns.Print(L["Bags sorted."])
            return
        end
        if Locked(op[1]) or Locked(op[2]) then return end
        PickupContainerItem(op[1][1], op[1][2])
        PickupContainerItem(op[2][1], op[2][2])
        opIndex = opIndex + 1
    end))

    -- phase 1: items that belong in a special bag (herbs, gems, engineering, ...) go into its free slots
    local function FillPlan()
        local free, ops = {}, {}
        for _, bag in ipairs(BAGS) do
            local n = GetContainerNumSlots(bag) or 0
            local fam = select(2, GetContainerNumFreeSlots(bag)) or 0
            if n > 0 and bag ~= -2 and fam ~= 0 then
                for slot = 1, n do
                    if not GetContainerItemLink(bag, slot) then free[#free + 1] = { bag, slot, fam } end
                end
            end
        end
        if #free == 0 then return ops end
        for _, bag in ipairs(BAGS) do
            local n = GetContainerNumSlots(bag) or 0
            local fam = select(2, GetContainerNumFreeSlots(bag)) or 0
            if n > 0 and bag ~= -2 and fam == 0 then
                for slot = 1, n do
                    local link = GetContainerItemLink(bag, slot)
                    local ifam = link and GetItemFamily and GetItemFamily(link) or 0
                    if ifam and ifam ~= 0 then
                        for i, f in ipairs(free) do
                            if bit.band(ifam, f[3]) ~= 0 then
                                ops[#ops + 1] = { { bag, slot }, { f[1], f[2] } }
                                table.remove(free, i)
                                break
                            end
                        end
                    end
                end
            end
        end
        return ops
    end

    function UB:Sort()
        if UB.viewKey then return end   -- a saved inventory cannot be sorted
        if InCombatLockdown() then ns.Print(L["Cannot sort bags in combat."]) return end
        if sorter:IsShown() then sorter:Hide(); ns.Print(L["Sorting stopped."]) return end
        if CursorHasItem() then return end
        ops, opIndex = FillPlan(), 1
        sortPhase = 1
        if #ops == 0 then ops, sortPhase = Plan(), 2 end
        sortTotal = #ops
        if sortTotal == 0 then ns.Print(L["Bags are already sorted."]) return end
        ns.Print(string.format(L["Sorting bags (%d moves)..."], sortTotal))
        sorter.t = 0
        sorter:Show()
    end

    -- sort button on Blizzard's backpack when the bags are not unified
    local sort2
    local function SortButton2()
        if isBank or sort2 or not ContainerFrame1 then return end
        sort2 = CreateFrame("Button", "EMLBackpackSortButton", ContainerFrame1, "UIPanelButtonTemplate")
        sort2:SetSize(48, 22)
        sort2:SetText(L["Sort"])
        sort2:SetPoint("TOPRIGHT", ContainerFrame1, "TOPRIGHT", -40, -27)
        sort2:SetScript("OnClick", function() UB:Sort() end)
    end

    -- the bank is shown by our window: Blizzard's bank frame is hidden (still "open" for the server)
    local function ApplyBankFrame()
        if not isBank or not BankFrame then return end
        if UB.on then BankFrame:SetAlpha(0); BankFrame:SetScale(0.001)
        else BankFrame:SetAlpha(1); BankFrame:SetScale(1) end
    end

    function UB:Apply()
        if not ns.db then return end
        if not isBank then UB.HookTokens() end   -- already loaded (e.g. /reload with the Currency tab loaded)
        UB.on = ns.db.settings.unifyBags and true or false
        if isBank and BankFrame and not UB.bfHooked then
            UB.bfHooked = true
            BankFrame:HookScript("OnShow", function() ApplyBankFrame() end)
        end
        ApplyBankFrame()
        if not isBank and UB.on and SetModifiedClick and not UB.tokenClickOff then
            UB.tokenClickOff = true
            SetModifiedClick("TOKENWATCHTOGGLE", "NONE")
        end
        local wantSort = ns.db.settings.sortButton
        if wantSort then sortBtn:Show() else sortBtn:Hide() end
        if wantSort then SortButton2() end
        if sort2 then if wantSort and not UB.on then sort2:Show() else sort2:Hide() end end
        if UB.on then
            EnsureButtons()
        elseif frame:IsShown() and not ns.editing then
            frame:Hide()
        end
        if UB.on and orig.CloseAllBags then orig.CloseAllBags() end
    end

    function UB:SetUnify(on)
        ns.db.settings.unifyBags = on and true or false
        for _, w in ipairs(ns.BagWindows) do w:Apply() end
    end
    function UB:SetSortButton(on)
        ns.db.settings.sortButton = on and true or false
        for _, w in ipairs(ns.BagWindows) do w:Apply() end
    end

    local ev = CreateFrame("Frame")
    ns:Probe("Chat:2058", ev)
    ev:RegisterEvent("BAG_UPDATE")
    ev:RegisterEvent("BAG_UPDATE_COOLDOWN")
    ev:RegisterEvent("ITEM_LOCK_CHANGED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("PLAYER_MONEY")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("PLAYER_LOGOUT")
    ev:RegisterEvent("ADDON_LOADED")
    ev:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
    ev:RegisterEvent("HONOR_CURRENCY_UPDATE")
    if isBank then
        ev:RegisterEvent("BANKFRAME_OPENED")
        ev:RegisterEvent("BANKFRAME_CLOSED")
        ev:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
        ev:RegisterEvent("PLAYERBANKBAGSLOTS_CHANGED")
    end
    ev:SetScript("OnEvent", ns.GC("Chat:2082 OnEvent", function(_, event, arg1)
        if event == "ADDON_LOADED" then
            if arg1 == "Blizzard_TokenUI" and not isBank then UB.HookTokens() end
            return
        end
        if not ns.db then return end
        if event == "BANKFRAME_OPENED" then
            UB.atBank = true
            ApplyBankFrame()
            ns:After(0.6, function() UB:SaveSelf() end)
            if UB.on then UB:Open(); if ns.Bags then ns.Bags:Open() end end
            return
        elseif event == "BANKFRAME_CLOSED" then
            UB.atBank = false
            UB:Close()
            return
        elseif event == "PLAYERBANKSLOTS_CHANGED" or event == "PLAYERBANKBAGSLOTS_CHANGED" then
            QueueSave()
            if event == "PLAYERBANKBAGSLOTS_CHANGED" then sizes = "" end
            if UB.on and not UB.viewKey then UB:Refresh() end
            return
        end
        if event == "CURRENCY_DISPLAY_UPDATE" or event == "HONOR_CURRENCY_UPDATE" then
            QueueSave()
            if UB.on and frame:IsShown() then UB:UpdateCurrencies() end
            return
        end
        if event == "PLAYER_LOGOUT" then return end   -- bag data is already gone at logout: saved while playing
        if event == "PLAYER_ENTERING_WORLD" then ns:After(3, function() UB:SaveSelf(); UB:Prepare() end) return end
        if event == "BAG_UPDATE" or event == "PLAYER_MONEY" then QueueSave() end
        if not UB.on then return end
        if (event == "BAG_UPDATE" or event == "PLAYER_REGEN_ENABLED") and not UB.viewKey and not frame:IsShown() then UB:Prepare() end
        if event == "PLAYER_REGEN_ENABLED" and frame:IsShown() then sizes = "" end
        if not UB.viewKey then UB:Refresh() end
    end))
        return UB
    end

    local Bags = Create("bags")
    ns.Bags = Bags
    local Bank = Create("bank")
    ns.Bank = Bank

    -- Blizzard's bag functions are only hooked (never replaced: a global written by the addon taints every secure caller).
    -- The original runs and opens Blizzard's container frames; our window follows and Blizzard's frames are hidden again.
    local closing
    local function HideBlizzBags()
        closing = true
        for i = 1, (NUM_CONTAINER_FRAMES or 13) do
            local f = _G["ContainerFrame" .. i]
            if f and f:IsShown() then f:Hide() end
        end
        closing = false
    end
    -- Blizzard's bag functions call each other (ToggleBackpack -> OpenBackpack / CloseBackpack ...) and every one of them is
    -- hooked: acting on each would open and close our window in the same click. The hooks of one click run innermost first,
    -- so only the last one (the function that was really called) is carried out, on the next frame.
    local queued, qargs
    local runner = CreateFrame("Frame")
    runner:Hide()
    runner:SetScript("OnUpdate", function(self)
        self:Hide()
        local fn, a = queued, qargs
        queued, qargs = nil, nil
        if fn and Bags.on then fn(unpack(a)); HideBlizzBags() end
    end)
    local function Replace(name, fn)
        if type(_G[name]) == "function" and not orig[name] then
            orig[name] = _G[name]
            hooksecurefunc(name, function(...)
                if closing or not Bags.on then return end
                queued, qargs = fn, { ... }
                runner:Show()
                HideBlizzBags()
            end)
        end
    end
    local function MyBag(id) return id == nil or (id >= 0 and id <= 4) end
    local function BankBag(id) return id and id >= 5 end
    local function OpenBoth() Bags:Open(); if Bank.atBank then Bank:Open() end end
    local function CloseBoth() Bags:Close(); Bank:Close() end
    local function ToggleBoth()
        if (Bags.opened and Bags.frame:IsShown()) or (Bank.opened and Bank.frame:IsShown()) then CloseBoth() else OpenBoth() end
    end
    Replace("ToggleBackpack", function() Bags:Toggle() end)
    Replace("OpenBackpack", function() Bags:Open() end)
    Replace("CloseBackpack", function() Bags:Close() end)
    Replace("ToggleBag", function(id)
        if MyBag(id) then Bags:Toggle() elseif BankBag(id) and Bank.atBank then Bank:Toggle() end
    end)
    Replace("OpenBag", function(id)
        if MyBag(id) then Bags:Open() elseif BankBag(id) and Bank.atBank then Bank:Open() end
    end)
    Replace("CloseBag", function(id)
        if MyBag(id) then Bags:Close() elseif BankBag(id) then Bank:Close() end
    end)
    -- "open all bags" opens the bank window together with the bags while the bank is open
    -- (it is a toggle unless something forces it open: vendor, mail, bank, ...)
    Replace("OpenAllBags", function(force) if force then OpenBoth() else ToggleBoth() end end)
    Replace("CloseAllBags", function() CloseBoth() end)
    Replace("ToggleAllBags", function() ToggleBoth() end)
end

-- ===== Cast bar: own bar driven by the spell cast events (Quartz-like) =====
-- A flat bar replaces Blizzard's casting bar while the option is on. It follows the cast events itself:
-- start / stop / failed / interrupted / delayed (pushback is shown as +x.x), channels count down,
-- latency is measured from the moment the spell is sent to the moment the cast starts.
do
    ns.CastbarOptions = {
        { key = "quartz", type = "check", label = L["Quartz-style cast bar"], default = false },
        { key = "width", type = "slider", label = L["Width"], min = 120, max = 500, step = 5, default = 250, fmt = "%d" },
        { key = "height", type = "slider", label = L["Height"], min = 10, max = 40, step = 1, default = 22, fmt = "%d" },
        { key = "fontSize", type = "slider", label = L["Font size"], min = 8, max = 18, step = 1, default = 11, fmt = "%d" },
        { key = "icon", type = "check", label = L["Show spell icon"], default = true },
        { key = "lag", type = "check", label = L["Lag bar and ms"], default = true },
        { key = "lagMs", type = "check", label = L["Show ms number"], default = true },
        { key = "ticks", type = "check", label = L["Channel ticks"], default = true },
        { key = "target", type = "check", label = L["Target name"], default = false },
        { key = "layout", type = "dropdown", label = L["Text layout"], default = "CENTER",
          values = { { value = "CENTER", text = L["Name + time centered"] }, { value = "SIDES", text = L["Name left, time right"] } } },
        { key = "color", type = "dropdown", label = L["Bar color"], default = "DEFAULT",
          values = { { value = "DEFAULT", text = L["Default (orange / green)"] }, { value = "CLASS", text = L["Class color"] },
                     { value = "PURPLE", text = L["Purple"] } } },
    }

    local function Make(UNIT, KEY, FNAME, DEFY)
    local CB = { unit = UNIT }
    ns:RegisterModule(CB)
    local FLAT = "Interface\\Buttons\\WHITE8X8"
    local SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark"
    local min, max, floor = math.min, math.max, math.floor


    -- channel spells and their number of ticks (spell ids)
    local TICKS = {}
    for id, n in pairs({ [1120] = 5, [689] = 5, [5138] = 5, [5740] = 4, [740] = 4, [16914] = 10, [15407] = 3,
        [48045] = 5, [47540] = 2, [5143] = 5, [10] = 5, [12051] = 4, [1510] = 6 }) do
        local name = GetSpellInfo(id)
        if name then TICKS[name] = n end
    end

    local bar = CreateFrame("StatusBar", FNAME, UIParent)
    bar:SetSize(250, 22)
    bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, DEFY)
    bar:SetFrameStrata("MEDIUM")
    bar:SetStatusBarTexture(FLAT)
    bar:SetMinMaxValues(0, 1)
    bar:Hide()
    CB.bar = bar
    local frame = CreateFrame("Frame", nil, bar)
    frame:SetPoint("TOPLEFT", -1, 1)
    frame:SetPoint("BOTTOMRIGHT", 1, -1)
    frame:SetFrameLevel(max(0, bar:GetFrameLevel() - 1))
    frame:SetBackdrop({ bgFile = FLAT, edgeFile = FLAT, edgeSize = 1 })
    frame:SetBackdropColor(0.06, 0.06, 0.07, 0.85)
    frame:SetBackdropBorderColor(0, 0, 0, 1)
    local icon = bar:CreateTexture(nil, "ARTWORK")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local iconBg = bar:CreateTexture(nil, "BACKGROUND")
    iconBg:SetTexture(0, 0, 0, 1)
    local spark = bar:CreateTexture(nil, "OVERLAY")
    spark:SetTexture(SPARK)
    spark:SetBlendMode("ADD")
    spark:SetWidth(20)
    local nameText = bar:CreateFontString(nil, "OVERLAY")
    local timeText = bar:CreateFontString(nil, "OVERLAY")
    local lagBox = bar:CreateTexture(nil, "OVERLAY")
    lagBox:SetTexture(FLAT)
    lagBox:SetVertexColor(0.9, 0.1, 0.1, 0.6)
    local lagText = bar:CreateFontString(nil, "OVERLAY")
    local ticksTex = {}

    local st = {}   -- cast state: casting / channeling / startTime / endTime / delay / fadeOut / stopTime / sendTime / target
    local c = { w = 250, h = 22, icon = true, lag = true, lagMs = true, ticks = true, target = false, layout = "CENTER",
        color = "DEFAULT", fontSize = 11 }
    CB.c = c

    local function BarColor(isCast)
        if c.color == "CLASS" then
            local _, class = UnitClass("player")
            local rc = class and RAID_CLASS_COLORS[class]
            if rc then return rc.r, rc.g, rc.b end
        elseif c.color == "PURPLE" then
            return 0.55, 0.2, 0.9
        end
        if isCast then return 1, 0.65, 0.1 end
        return 0.2, 0.85, 0.25
    end

    local function SetTicks(n)
        for i = 1, max(n, #ticksTex) do
            local t = ticksTex[i]
            if i <= n then
                if not t then
                    t = bar:CreateTexture(nil, "OVERLAY")
                    t:SetTexture(0, 0, 0, 0.8)
                    t:SetWidth(1)
                    ticksTex[i] = t
                end
                t:ClearAllPoints()
                local x = c.w * (i - 1) / n
                t:SetPoint("TOP", bar, "TOPLEFT", c.w - x, 0)
                t:SetPoint("BOTTOM", bar, "BOTTOMLEFT", c.w - x, 0)
                t:Show()
            elseif t then
                t:Hide()
            end
        end
    end

    local function TimeString(remaining, total)
        local d = st.delay or 0
        local pre = ""
        if d ~= 0 then pre = string.format(st.channeling and "|cffff0000-%.1f|r " or "|cffff0000+%.1f|r ", math.abs(d)) end
        return pre .. string.format("%.1f / %.1f", max(0, remaining), total)
    end

    local function ShowTexts(label, timeStr)
        if c.layout == "SIDES" then
            nameText:SetText(label)
            timeText:SetText(timeStr)
        else
            nameText:SetText(label .. "   " .. timeStr)
            timeText:SetText("")
        end
    end

    local function Place()
        nameText:ClearAllPoints(); timeText:ClearAllPoints()
        if c.layout == "SIDES" then
            nameText:SetPoint("LEFT", bar, "LEFT", 5, 0); nameText:SetJustifyH("LEFT")
            timeText:SetPoint("RIGHT", bar, "RIGHT", -5, 0); timeText:SetJustifyH("RIGHT")
            timeText:Show()
        else
            nameText:SetPoint("CENTER", bar, "CENTER", 0, 0); nameText:SetJustifyH("CENTER")
            timeText:Hide()
        end
        lagText:ClearAllPoints()
        lagText:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -2)
        icon:ClearAllPoints(); iconBg:ClearAllPoints()
        icon:SetSize(c.h, c.h)
        if c.mirror then icon:SetPoint("LEFT", bar, "RIGHT", 3, 0) else icon:SetPoint("RIGHT", bar, "LEFT", -3, 0) end
        iconBg:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
        iconBg:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
        if c.icon then icon:Show(); iconBg:Show() else icon:Hide(); iconBg:Hide() end
        spark:SetHeight(c.h * 2.4)
    end

    local function LagFor(castLength, isCast)
        if not (c.lag and st.sendTime and castLength and castLength > 0) then lagBox:Hide(); lagText:Hide() return end
        local diff = min(GetTime() - st.sendTime, castLength)
        local frac = diff / castLength
        lagBox:ClearAllPoints()
        lagBox:SetPoint(isCast and "TOPRIGHT" or "TOPLEFT", bar, isCast and "TOPRIGHT" or "TOPLEFT")
        lagBox:SetPoint(isCast and "BOTTOMRIGHT" or "BOTTOMLEFT", bar, isCast and "BOTTOMRIGHT" or "BOTTOMLEFT")
        lagBox:SetWidth(max(1, c.w * frac))
        lagBox:Show()
        lagText:SetFormattedText("%dms", diff * 1000)
        if c.lagMs then lagText:Show() else lagText:Hide() end
    end

    local function OnUpdate(self)
        if CB.preview then return end
        local now = GetTime()
        if st.casting or st.channeling then
            local perc, remaining
            local total = st.endTime - st.startTime
            if st.casting then
                local t = min(now, st.endTime)
                remaining = st.endTime - t
                perc = (t - st.startTime) / total
            else
                remaining = st.endTime - now
                perc = remaining / total
            end
            perc = max(0, min(1, perc))
            self:SetValue(perc)
            spark:ClearAllPoints()
            spark:SetPoint("CENTER", self, "LEFT", perc * c.w, 0)
            ShowTexts(st.label or "", TimeString(remaining, total))
            if now > st.endTime then
                st.casting, st.channeling = nil, nil
                st.fadeOut, st.stopTime = true, now
            elseif st.ts and st.ts.lastStop and now - st.ts.lastStop > 1 then
                -- "Create All": an item ended and the next one never started (full bags, no materials...), as Quartz does
                st.ts = nil
                st.casting, st.channeling = nil, nil
                st.fadeOut, st.stopTime = true, now
                spark:Hide()
            end
        elseif st.fadeOut then
            spark:Hide()
            local a = 1 - (now - st.stopTime - 0.3) / 0.5
            if a >= 1 then a = 1 end
            if a <= 0 then
                st.fadeOut = nil
                self:Hide()
            else
                self:SetAlpha(a)
            end
        else
            self:Hide()
        end
    end
    bar:SetScript("OnUpdate", OnUpdate)

    local function ReadInfo(unit, isCast)
        local name, text, tex, s, e
        if isCast then
            name, _, text, tex, s, e = UnitCastingInfo(unit)
        else
            name, _, text, tex, s, e = UnitChannelInfo(unit)
            text = name
        end
        return name, text, tex, s, e
    end

    local function Fade(value, text, r, g, b)
        st.casting, st.channeling = nil, nil
        st.fadeOut, st.stopTime = true, GetTime()
        bar:SetValue(value)
        if r then bar:SetStatusBarColor(r, g, b) end
        if text then ShowTexts(text, ""); end
        spark:Hide()
        SetTicks(0)
    end

    -- "Create All" of a profession: ONE bar for the whole run (like Quartz) instead of a new bar per item
    if UNIT == "player" and DoTradeSkill then
        hooksecurefunc("DoTradeSkill", function(index, num)
            num = tonumber(num) or 1
            if num > 1 then st.ts = { n = num, done = 0, asked = GetTime() } else st.ts = nil end
        end)
    end

    local function StartCast(unit, isCast)
            local name, text, tex, s, e = ReadInfo(unit, isCast)
            if not s then return end
            local ts = st.ts
            if ts and isCast then
                if ts.begun then
                    -- the next item of the same run: the bar keeps going, only its end is corrected
                    st.castID, st.spellName = select(8, UnitCastingInfo(unit)), name
                    ts.dur, ts.lastStop = (e - s) / 1000, nil
                    st.endTime = s / 1000 + ts.dur * (ts.n - ts.done)
                    st.casting, st.channeling, st.fadeOut = true, nil, nil
                    bar:SetAlpha(1); bar:Show(); spark:Show()
                    return
                elseif GetTime() - ts.asked < 2 then
                    ts.begun, ts.dur = true, (e - s) / 1000
                    e = s + ts.dur * 1000 * ts.n
                else
                    st.ts = nil
                end
            end
            -- which cast this is (the id the game gives it): the end / failure of ANOTHER spell must not cancel it
            st.castID, st.spellName = nil, name
            if isCast then st.castID = select(8, UnitCastingInfo(unit)) end
            st.casting, st.channeling = isCast or nil, (not isCast) or nil
            st.startTime, st.endTime, st.delay, st.fadeOut = s / 1000, e / 1000, 0, nil
            st.label = text or name
            if c.target and isCast and st.target and st.target ~= "" and st.target ~= UnitName("player") then
                st.label = st.label .. " (" .. st.target .. ")"
            end
            bar:SetStatusBarColor(BarColor(isCast))
            bar:SetValue(isCast and 0 or 1)
            bar:SetAlpha(1)
            bar:Show()
            spark:Show()
            icon:SetTexture(tex)
            LagFor(st.endTime - st.startTime, isCast)
            SetTicks((c.ticks and not isCast and TICKS[name]) or 0)
    end

    -- does a stop / failure belong to a different cast than the one on the bar? (lineID is the 4th value of these events)
    local function ForeignCast(spell, lineID)
        if st.castID and lineID and lineID ~= st.castID then return true end
        if not (st.castID and lineID) and spell and st.spellName and spell ~= st.spellName then return true end
        return false
    end

    local function OnEvent(self, event, unit, spell, rank, target)
        if not CB.on or CB.preview then return end
        if event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_FOCUS_CHANGED" then
            -- the watched unit changed: drop the old cast and pick up one already in progress
            st.casting, st.channeling, st.fadeOut = nil, nil, nil
            bar:Hide(); SetTicks(0)
            if UnitCastingInfo(UNIT) then StartCast(UNIT, true) elseif UnitChannelInfo(UNIT) then StartCast(UNIT, false) end
            return
        end
        if event == "UI_ERROR_MESSAGE" then
            -- full bags end a "Create All" run without any spell event: close the bar now
            if unit == ERR_INV_FULL and st.ts and st.ts.begun then
                local _, _, _, s, e = ReadInfo("player", true)
                if s and e and st.casting then
                    -- the item in progress still finishes, then the run is over
                    st.ts.n = st.ts.done + 1
                    st.endTime = e / 1000
                else
                    st.ts = nil
                    if st.casting then Fade(1, FAILED, 1, 0.1, 0.1) end
                end
            end
            return
        end
        if unit ~= UNIT and not (UNIT == "player" and unit == "vehicle") then return end
        if event == "UNIT_SPELLCAST_SENT" then
            st.sendTime = GetTime()
            st.target = target
        elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
            StartCast(unit, event == "UNIT_SPELLCAST_START")
        elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
            -- a spell that was pressed while this one was casting (and refused) also ends: it is not this cast
            if event == "UNIT_SPELLCAST_STOP" and st.casting and ForeignCast(spell, target) then return end
            if event == "UNIT_SPELLCAST_STOP" and st.casting and st.ts and st.ts.begun then
                st.ts.done = st.ts.done + 1
                if st.ts.done < st.ts.n then st.ts.lastStop = GetTime() return end   -- more items to craft: the bar stays
                st.ts = nil
            end
            if (event == "UNIT_SPELLCAST_STOP" and st.casting) then
                Fade(1)
            elseif (event == "UNIT_SPELLCAST_CHANNEL_STOP" and st.channeling) then
                Fade(0)
            end
        elseif event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED"
            or event == "UNIT_SPELLCAST_CHANNEL_INTERRUPTED" then
            if not (st.casting or st.channeling) then st.ts = nil return end
            if event == "UNIT_SPELLCAST_FAILED" and not st.casting then return end
            -- pressing another spell mid-cast fails THAT spell: the cast in progress goes on
            if event ~= "UNIT_SPELLCAST_CHANNEL_INTERRUPTED" and st.casting and ForeignCast(spell, target) then return end
            if event == "UNIT_SPELLCAST_FAILED" and st.casting and UnitCastingInfo(UNIT) and not st.castID then return end
            st.ts = nil
            Fade(1, event == "UNIT_SPELLCAST_FAILED" and FAILED or INTERRUPTED, 1, 0.1, 0.1)
        elseif event == "UNIT_SPELLCAST_DELAYED" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
            if not (st.casting or st.channeling) then return end
            local _, _, _, s, e = ReadInfo(unit, st.casting and true or false)
            if not s then return end
            s, e = s / 1000, e / 1000
            if st.casting then st.delay = (st.delay or 0) + (s - st.startTime)
            else st.delay = (st.delay or 0) + (st.endTime - e) end
            st.startTime, st.endTime = s, e
        end
    end
    bar:SetScript("OnEvent", OnEvent)
    for _, ev in ipairs({ "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
        "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
        "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_CHANNEL_INTERRUPTED" }) do
        bar:RegisterEvent(ev)
    end
    if UNIT == "target" then bar:RegisterEvent("PLAYER_TARGET_CHANGED") end
    if UNIT == "focus" then bar:RegisterEvent("PLAYER_FOCUS_CHANGED") end
    if UNIT == "player" then bar:RegisterEvent("UI_ERROR_MESSAGE") end

    -- Blizzard's own cast bar is silenced while ours is on
    local BLIZZ_EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
        "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_CHANNEL_UPDATE",
        "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "PLAYER_ENTERING_WORLD" }
    local BLIZZ_FRAME = { player = "CastingBarFrame", target = "TargetFrameSpellBar", focus = "FocusFrameSpellBar" }
    local function SilenceBlizzard(hide)
        local bf = _G[BLIZZ_FRAME[UNIT]]
        if not bf then return end
        if hide then
            bf.RegisterEvent = function() end
            bf:UnregisterAllEvents()
            bf:Hide()
        else
            bf.RegisterEvent = nil
            bf:UnregisterAllEvents()
            for _, ev in ipairs(BLIZZ_EVENTS) do bf:RegisterEvent(ev) end
            if UNIT == "target" then bf:RegisterEvent("PLAYER_TARGET_CHANGED") end
            if UNIT == "focus" then bf:RegisterEvent("PLAYER_FOCUS_CHANGED") end
        end
    end

    function CB:Apply()
        local e = ns.entryByKey[KEY]
        if not e or not ns.db then return end
        local on = ns:GetOpt(e, "quartz") and true or false
        local changed = CB.on ~= on
        CB.on = on
        c.w, c.h = ns:GetOpt(e, "width"), ns:GetOpt(e, "height")
        c.icon, c.lag, c.ticks, c.target = ns:GetOpt(e, "icon"), ns:GetOpt(e, "lag"), ns:GetOpt(e, "ticks"), ns:GetOpt(e, "target")
        c.lagMs = ns:GetOpt(e, "lagMs")
        c.mirror = ns:GetOpt(e, "mirror") and true or false
        c.layout, c.color, c.fontSize = ns:GetOpt(e, "layout"), ns:GetOpt(e, "color"), ns:GetOpt(e, "fontSize")
        if changed then SilenceBlizzard(on) end
        if on then
            bar:SetSize(c.w, c.h)
            nameText:SetFont(STANDARD_TEXT_FONT, c.fontSize, "OUTLINE")
            timeText:SetFont(STANDARD_TEXT_FONT, c.fontSize, "OUTLINE")
            lagText:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
            lagText:SetTextColor(1, 0.35, 0.35)
            Place()
            if not (st.casting or st.channeling or st.fadeOut or CB.preview) then bar:Hide() end
        else
            bar:Hide()
        end
        if changed then
            e.default = nil
            ns:ApplyEntry(e)
            if ns.editing and ns.RefreshOverlays then ns:RefreshOverlays() end
        elseif ns.editing and ns.PlaceOverlays then
            ns:PlaceOverlays()
        end
        if on and CB.preview then CB:SetPreview(true) end
    end

    -- the edit mode shows a frozen sample cast
    function CB:SetPreview(on)
        CB.preview = on and true or false
        if on and CB.on then
            bar:SetAlpha(1)
            bar:SetStatusBarColor(BarColor(true))
            bar:SetValue(0.36)
            spark:Show(); spark:ClearAllPoints(); spark:SetPoint("CENTER", bar, "LEFT", 0.36 * c.w, 0)
            icon:SetTexture("Interface\\Icons\\Spell_Holy_HolyBolt")
            ShowTexts("Spell Name", "0.5 / 1.4")
            SetTicks(0)
            if c.lag then
                lagBox:ClearAllPoints()
                lagBox:SetPoint("TOPRIGHT", bar, "TOPRIGHT"); lagBox:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT")
                lagBox:SetWidth(c.w * 0.1); lagBox:Show()
                lagText:SetText("140ms"); if c.lagMs then lagText:Show() else lagText:Hide() end
            else
                lagBox:Hide(); lagText:Hide()
            end
            bar:Show()
        elseif not on and not (st.casting or st.channeling or st.fadeOut) then
            bar:Hide()
        end
    end
        return CB
    end

    ns.Castbar = Make("player", "castbar", "EMLCastBar", 170)
    ns.CastbarTarget = Make("target", "targetcast", "EMLTargetCastBar", 230)
    ns.CastbarFocus = Make("focus", "focuscast", "EMLFocusCastBar", 290)
    ns.CastbarList = { ns.Castbar, ns.CastbarTarget, ns.CastbarFocus }
end

-- ===== Swing timer: an element of its own with a thin bar per hand (main hand, off hand, ranged), like the Swing module of Quartz =====
do
    local SW = {}
    ns.SwingTimer = SW
    ns:RegisterModule(SW)
    ns.SwingOptions = {
        { key = "main", type = "check", label = L["Show main hand"], default = true },
        { key = "off", type = "check", label = L["Show off hand"], default = true },
        { key = "ranged", type = "check", label = L["Show ranged"], default = true },
        { key = "width", type = "slider", label = L["Width"], min = 80, max = 500, step = 5, default = 250, fmt = "%d" },
        { key = "height", type = "slider", label = L["Height"], min = 6, max = 30, step = 1, default = 11, fmt = "%d" },
    }
    local FLAT = "Interface\\Buttons\\WHITE8X8"
    local max = math.max

    local holder = CreateFrame("Frame", "EMLSwingTimer", UIParent)
    holder:SetSize(250, 25)
    holder:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 196)
    holder:Hide()
    -- a swing: start, stop (when the next one is due) and dur
    local function MakeBar(label, r, g, b)
        local f = CreateFrame("StatusBar", nil, holder)
        f:SetStatusBarTexture(FLAT)
        f:SetStatusBarColor(r, g, b)
        f:SetMinMaxValues(0, 1)
        local bg = f:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(0, 0, 0, 0.85)
        bg:SetPoint("TOPLEFT", -1, 1)
        bg:SetPoint("BOTTOMRIGHT", 1, -1)
        local name = f:CreateFontString(nil, "OVERLAY")
        name:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
        name:SetPoint("LEFT", 4, 0)
        name:SetText(label)
        f.time = f:CreateFontString(nil, "OVERLAY")
        f.time:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
        f.time:SetPoint("RIGHT", -4, 0)
        f:Hide()
        return f
    end
    local main = MakeBar(INVTYPE_WEAPONMAINHAND, 0.8, 0.25, 0.2)
    local off = MakeBar(INVTYPE_WEAPONOFFHAND, 0.25, 0.5, 0.85)
    local ranged = MakeBar(INVTYPE_RANGED, 0.3, 0.7, 0.3)
    local BARS = { main, off, ranged }

    local function Names(...)
        local t = {}
        for i = 1, select("#", ...) do
            local n = GetSpellInfo((select(i, ...)))
            if n then t[n] = true end
        end
        return t
    end
    -- they replace the next main hand swing: Heroic Strike, Cleave, Maul, Raptor Strike, Rune Strike
    local ON_SWING = Names(78, 845, 6807, 2973, 56815)
    local SHOTS = Names(75, 5019, 3018, 2764)   -- Auto Shot, Shoot (wand / bow, gun, crossbow), Throw
    local SLAM = GetSpellInfo(1464)

    local INVSLOT_MAIN, INVSLOT_OFF, INVSLOT_RANGED = 16, 17, 18
    local slamAt, slamID     -- the swings wait while Slam is cast
    local extra, extraAt = 0, 0   -- extra attacks (Sword Specialization...) do not restart the swing

    -- the speeds of the weapons in the main hand, off hand and ranged slots, with haste (what the character sheet shows)
    local function Speeds()
        local m, o = UnitAttackSpeed("player")
        return m, o, (UnitRangedDamage("player"))
    end

    local function Start(f, dur)
        if not dur or dur <= 0 then return end
        f.start, f.dur = GetTime(), dur
        f.stop = f.start + dur
        if f == ranged then main:Hide(); off:Hide() else ranged:Hide() end
        f:Show()
    end

    -- the combat log of this client does not tell the hand: it is the one whose swing was due first
    local function Swing()
        local now = GetTime()
        if extra > 0 and now - extraAt < 0.5 then extra = extra - 1 return end
        extra = 0
        local m, o = Speeds()
        if not o or not main:IsShown() and not off.stop then return Start(main, m) end
        if not off.stop then return Start(off, o) end
        local mainStop = main.stop or 0
        if now >= mainStop and now >= off.stop or mainStop <= off.stop then
            Start(main, m)
        else
            Start(off, o)
        end
    end

    -- haste gained or lost: what is left of the swing changes in the same proportion
    local function Rescale(f, dur)
        if not (f:IsShown() and dur and dur > 0) or dur == f.dur then return end
        local now, k = GetTime(), dur / f.dur
        f.start, f.stop, f.dur = now - (now - f.start) * k, now + (f.stop - now) * k, dur
    end

    -- a parry of the player speeds up the next swing: 40% of its time less, never under 20%
    local function Parry()
        local now = GetTime()
        local f = main
        if off:IsShown() and (not main:IsShown() or off.stop < main.stop) then f = off end
        if not f:IsShown() then return end
        local left = f.stop - now
        local new = max(left - 0.4 * f.dur, math.min(left, 0.2 * f.dur))
        f.start, f.stop = f.start - (left - new), now + new
    end

    holder:SetScript("OnUpdate", function()
        if SW.preview or slamAt then return end
        local now = GetTime()
        for _, f in ipairs(BARS) do
            if f:IsShown() then
                if now >= f.stop then
                    f:Hide()
                else
                    f:SetValue((now - f.start) / f.dur)
                    f.time:SetFormattedText("%.1f / %.1f", f.stop - now, f.dur)
                end
            end
        end
    end)

    holder:SetScript("OnEvent", function(_, event, a1, a2, a3, a4, _, a6, _, _, a9, _, _, a12)
        if SW.preview then return end
        if event == "COMBAT_LOG_EVENT_UNFILTERED" then
            local me = UnitGUID("player")
            if a3 == me then
                if a2 == "SWING_DAMAGE" or a2 == "SWING_MISSED" then
                    Swing()
                elseif a2 == "SPELL_EXTRA_ATTACKS" then
                    extra, extraAt = tonumber(a12) or 1, GetTime()
                end
            elseif a6 == me and a2 == "SWING_MISSED" and a9 == "PARRY" then
                Parry()
            end
        elseif event == "PLAYER_REGEN_ENABLED" then
            off:Hide(); off.stop = nil   -- the first swing of a fight is the main hand's
        elseif event == "PLAYER_EQUIPMENT_CHANGED" then
            -- another weapon in the slot: its swing starts over
            local f = a1 == INVSLOT_MAIN and main or a1 == INVSLOT_OFF and off or a1 == INVSLOT_RANGED and ranged
            if not f or not f:IsShown() then return end
            local m, o, r = Speeds()
            f:Hide()
            Start(f, f == main and m or f == off and o or f == ranged and r)
        elseif a1 ~= "player" then
            return
        elseif event == "UNIT_ATTACK_SPEED" or event == "UNIT_RANGEDDAMAGE" then
            local m, o, r = Speeds()
            if not o then off:Hide(); off.stop = nil end   -- (shield, two-hander or nothing in the off hand slot)
            Rescale(main, m); Rescale(off, o); Rescale(ranged, r)
        elseif event == "UNIT_SPELLCAST_START" then
            if a2 == SLAM then slamAt, slamID = GetTime(), select(8, UnitCastingInfo("player")) end
        else   -- succeeded / stop (interrupted)
            -- (a4 = the id of the cast: Slam pressed again while it is cast is refused and also ends)
            if a2 == SLAM and slamAt and not (a4 and slamID and a4 ~= slamID) then
                local d = GetTime() - slamAt
                slamAt = nil
                for _, f in ipairs(BARS) do if f:IsShown() then f.start, f.stop = f.start + d, f.stop + d end end
            elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
                if ON_SWING[a2] then Start(main, (Speeds())) elseif SHOTS[a2] then Start(ranged, select(3, Speeds())) end
            end
        end
    end)

    -- the element is off = hidden: nothing is listened to
    holder:SetScript("OnShow", function(self)
        for _, ev in ipairs({ "COMBAT_LOG_EVENT_UNFILTERED", "PLAYER_REGEN_ENABLED", "PLAYER_EQUIPMENT_CHANGED", "UNIT_ATTACK_SPEED", "UNIT_RANGEDDAMAGE",
            "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_INTERRUPTED" }) do self:RegisterEvent(ev) end
    end)
    holder:SetScript("OnHide", function(self) self:UnregisterAllEvents(); slamAt = nil end)

    function SW:Apply()
        local e = ns.entryByKey.swing
        if not e or not ns.db then return end
        local h, m, o, r = ns:GetOpt(e, "height"), ns:GetOpt(e, "main"), ns:GetOpt(e, "off"), ns:GetOpt(e, "ranged")
        -- a hand that is not wanted is only made invisible: its swings are still needed to know which hand hit
        main:SetAlpha(m and 1 or 0); off:SetAlpha(o and 1 or 0); ranged:SetAlpha(r and 1 or 0)
        -- ranged and main hand never run together: they share the first row
        local offY = (m or r) and -(h + 3) or 0
        for _, f in ipairs(BARS) do
            local y = f == off and offY or 0
            f:SetHeight(h)
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, y)
            f:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, y)
        end
        holder:SetSize(ns:GetOpt(e, "width"), h + (o and -offY or 0))
        self.first = m and main or ranged
        if self.preview then self:SetPreview(true) end
        if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
    end

    -- the edit mode shows the bars of the equipped weapons frozen
    function SW:SetPreview(on)
        self.preview = on and true or false
        for _, f in ipairs(BARS) do f:Hide() end
        if not on then return end
        local m, o, r = Speeds()
        local function Sample(f, dur, done)
            if not dur or dur <= 0 then return end
            f:SetValue(done)
            f.time:SetFormattedText("%.1f / %.1f", dur * (1 - done), dur)
            f:Show()
        end
        if self.first == ranged then Sample(ranged, r, 0.5) else Sample(main, m, 0.5) end
        Sample(off, o, 0.3)
    end
    ns.CastbarList[#ns.CastbarList + 1] = SW
end

-- ===== Chat tools: hide buttons, copy chat text, clickable / copyable links =====
do
    local CT = {}
    ns.ChatTools = CT
    ns:RegisterModule(CT)
    local WHITE = "Interface\\Buttons\\WHITE8X8"
    local BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } }

    local function S() return ns.db and ns.db.settings end

    ----------------------------------------------------------------------
    -- 1) hide the chat buttons (scroll arrows, menu, social)
    ----------------------------------------------------------------------
    local hooked = {}
    local function ForceHidden(f)
        if not f then return end
        if not hooked[f] then
            hooked[f] = true
            hooksecurefunc(f, "Show", function(self)
                local st = S()
                if st and st.chatHideButtons then self:Hide() end
            end)
        end
    end
    local function ChatButtons()
        local list = { _G.ChatFrameMenuButton, _G.FriendsMicroButton, _G.ChatFrameChannelButton }
        for i = 1, NUM_CHAT_WINDOWS do list[#list + 1] = _G["ChatFrame" .. i .. "ButtonFrame"] end
        return list
    end
    local function ApplyButtons()
        local hide = S() and S().chatHideButtons
        for _, f in ipairs(ChatButtons()) do
            if f then
                if hide then ForceHidden(f); f:Hide()
                elseif hooked[f] and f.Show then f:Show() end
            end
        end
    end

    -- hide the combat log tab (the combat log window is ChatFrame2 by default)
    local tabHooked
    local function ApplyCombatTab()
        local tab = _G.ChatFrame2Tab
        if not tab then return end
        local hide = false   -- the option is gone: the combat log tab always shows
        if hide then
            if not tabHooked then
                tabHooked = true
                hooksecurefunc(tab, "Show", function(self)
                    local st = S()
                    if st and st.chatHideCombatLog then self:Hide() end
                end)
            end
            tab:Hide()
        elseif tabHooked then
            tab:Show()
        end
    end

    -- scroll up / down buttons inside each chat frame, at the lower right
    local scrollBtns = {}
    local function ApplyScrollButtons()
        local on = S() and S().chatScrollButtons
        for i = 1, NUM_CHAT_WINDOWS do
            local f = _G["ChatFrame" .. i]
            if f then
                local pair = scrollBtns[i]
                if on and not pair then
                    pair = {}
                    local function Make(tex, anchorY, fnName, pageName)
                        local b = CreateFrame("Button", nil, f)
                        b:SetSize(20, 20)
                        b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, anchorY)
                        b:SetFrameLevel(f:GetFrameLevel() + 5)
                        b:SetNormalTexture(tex .. "-Up")
                        b:SetPushedTexture(tex .. "-Down")
                        b:SetHighlightTexture("Interface\Buttons\ButtonHilight-Square")
                        b:SetAlpha(0.6)
                        b:SetScript("OnEnter", function(self) self:SetAlpha(1) end)
                        b:SetScript("OnLeave", function(self) self:SetAlpha(0.6) end)
                        b:SetScript("OnClick", function()
                            -- Shift: a whole page / jump to the end
                            if IsShiftKeyDown() then
                                if fnName == "ScrollUp" then f:PageUp() else f:ScrollToBottom() end
                            else
                                f[fnName](f)
                            end
                        end)
                        return b
                    end
                    pair.down = Make("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown", 2, "ScrollDown")
                    pair.up = Make("Interface\\ChatFrame\\UI-ChatIcon-ScrollUp", 22, "ScrollUp")
                    scrollBtns[i] = pair
                end
                if pair then
                    if on then pair.up:Show(); pair.down:Show() else pair.up:Hide(); pair.down:Hide() end
                end
            end
        end
    end

    ----------------------------------------------------------------------
    -- 2) copy text from the chat
    ----------------------------------------------------------------------
    local function Plain(s)
        s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        s = s:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", "")
        return s
    end

    local win
    local function BuildWindow()
        if win then return win end
        win = CreateFrame("Frame", "EMLChatCopyWindow", UIParent)
        win:SetSize(560, 360)
        win:SetPoint("CENTER")
        win:SetFrameStrata("FULLSCREEN_DIALOG")
        win:SetBackdrop(BACKDROP)
        win:SetBackdropColor(0.05, 0.04, 0.032, 0.97)
        win:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
        win:EnableMouse(true)
        win:SetMovable(true)
        win:RegisterForDrag("LeftButton")
        win:SetScript("OnDragStart", function(self) self:StartMoving() end)
        win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        win:Hide()
        tinsert(UISpecialFrames, "EMLChatCopyWindow")
        win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        win.title:SetPoint("TOP", 0, -12)
        win.title:SetText(L["Copy chat"])
        local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", 2, 2)
        local sf = CreateFrame("ScrollFrame", "EMLChatCopyScroll", win, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 14, -36)
        sf:SetPoint("BOTTOMRIGHT", -34, 14)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetFontObject(ChatFontNormal)
        eb:SetWidth(500)
        eb:SetAutoFocus(false)
        eb:SetScript("OnEscapePressed", function(self) self:ClearFocus(); win:Hide() end)
        sf:SetScrollChild(eb)
        win.eb, win.sf = eb, sf
        return win
    end

    local function ChatText(frame)
        local out = {}
        local n = frame.GetNumMessages and frame:GetNumMessages() or 0
        for i = 1, n do
            local ok, msg = pcall(frame.GetMessageInfo, frame, i)
            if ok and msg then out[#out + 1] = Plain(msg) end
        end
        return table.concat(out, "\n")
    end

    function CT:OpenCopy(frame)
        frame = frame or SELECTED_CHAT_FRAME or ChatFrame1
        local w = BuildWindow()
        w.eb:SetText(ChatText(frame))
        w:Show()
        w.eb:SetCursorPosition(w.eb:GetText():len())   -- the newest messages are at the end
        w.eb:SetFocus()
        w.sf:SetVerticalScroll(w.sf:GetVerticalScrollRange())
    end

    local copyBtns = {}
    local function ApplyCopyButtons()
        local on = S() and S().chatCopy
        for i = 1, NUM_CHAT_WINDOWS do
            local f = _G["ChatFrame" .. i]
            if f then
                local b = copyBtns[i]
                if on and not b then
                    b = CreateFrame("Button", nil, f)
                    b:SetSize(18, 18)
                    b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
                    b:SetFrameLevel(f:GetFrameLevel() + 5)
                    b:SetNormalTexture("Interface\\Buttons\\UI-GuildButton-PublicNote-Up")
                    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
                    b:SetAlpha(0.35)
                    b:SetScript("OnEnter", function(self)
                        self:SetAlpha(1)
                        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                        GameTooltip:AddLine(L["Copy chat"], 1, 1, 1)
                        GameTooltip:Show()
                    end)
                    b:SetScript("OnLeave", function(self) self:SetAlpha(0.35); GameTooltip:Hide() end)
                    b:SetScript("OnClick", function() CT:OpenCopy(f) end)
                    copyBtns[i] = b
                end
                if b then if on then b:Show() else b:Hide() end end
            end
        end
    end

    ----------------------------------------------------------------------
    -- 3) links: web addresses become clickable and open a box to copy them
    ----------------------------------------------------------------------
    local urlBox
    local function ShowUrl(url)
        if not urlBox then
            urlBox = CreateFrame("Frame", "EMLChatUrlBox", UIParent)
            urlBox:SetSize(460, 78)
            urlBox:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
            urlBox:SetFrameStrata("FULLSCREEN_DIALOG")
            urlBox:SetBackdrop(BACKDROP)
            urlBox:SetBackdropColor(0.05, 0.04, 0.032, 0.97)
            urlBox:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
            urlBox:EnableMouse(true)
            urlBox:Hide()
            tinsert(UISpecialFrames, "EMLChatUrlBox")
            local t = urlBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            t:SetPoint("TOP", 0, -10)
            t:SetText(L["Press Ctrl+C to copy the link"])
            local eb = CreateFrame("EditBox", nil, urlBox, "InputBoxTemplate")
            eb:SetSize(430, 22)
            eb:SetPoint("TOP", 0, -34)
            eb:SetAutoFocus(false)
            eb:SetScript("OnEscapePressed", function() urlBox:Hide() end)
            eb:SetScript("OnEnterPressed", function() urlBox:Hide() end)
            urlBox.eb = eb
        end
        urlBox.eb:SetText(url)
        urlBox:Show()
        urlBox.eb:SetFocus()
        urlBox.eb:HighlightText()
    end

    local function Linkify(msg)
        if type(msg) ~= "string" then return msg end
        msg = msg:gsub("(%a[%w+.-]-://[%w_/%.%-%?%%&=#:~;@%+,]+)", function(u) return "|cff4da6ff|Hurl:" .. u .. "|h[" .. u .. "]|h|r" end)
        msg = msg:gsub("(%f[%w]www%.[%w_/%.%-%?%%&=#:~;@%+,]+)", function(u) return "|cff4da6ff|Hurl:" .. u .. "|h[" .. u .. "]|h|r" end)
        return msg
    end
    local function Filter(self, event, msg, ...)
        local st = S()
        if not (st and st.chatLinks) or type(msg) ~= "string" or msg:find("|Hurl:", 1, true) then return false end
        local new = Linkify(msg)
        if new ~= msg then return false, new, ... end
        return false
    end

    local EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
        "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING",
        "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_BATTLEGROUND",
        "CHAT_MSG_BATTLEGROUND_LEADER", "CHAT_MSG_SYSTEM", "CHAT_MSG_AFK", "CHAT_MSG_DND" }
    local registered
    local function ApplyLinks()
        if not registered and ChatFrame_AddMessageEventFilter then
            registered = true
            for _, ev in ipairs(EVENTS) do ChatFrame_AddMessageEventFilter(ev, Filter) end
            hooksecurefunc("SetItemRef", ns.GC("hook SetItemRef", function(link)
                local url = type(link) == "string" and link:match("^url:(.+)")
                if url then ShowUrl(url) end
            end))
        end
    end

    local EVENTS_ALL = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
        "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING",
        "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_BATTLEGROUND",
        "CHAT_MSG_BATTLEGROUND_LEADER" }

    ----------------------------------------------------------------------
    -- 3) names of the speakers in the color of their class, and / or the class icon in front of them
    ----------------------------------------------------------------------
    local COLOR_TYPES = { "SAY", "EMOTE", "YELL", "GUILD", "OFFICER", "WHISPER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER",
        "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "ACHIEVEMENT", "GUILD_ACHIEVEMENT" }
    local colored
    local function ApplyClassColor()
        local on = S() and S().chatClassColor and true or false
        if not on and not colored then return end
        colored = on
        if not SetChatColorNameByClass then return end
        for _, t in ipairs(COLOR_TYPES) do if ChatTypeInfo and ChatTypeInfo[t] then pcall(SetChatColorNameByClass, t, on) end end
        for i = 1, 10 do pcall(SetChatColorNameByClass, "CHANNEL" .. i, on) end
    end

    local classOf = {}   -- name -> English class token
    local function Learn(name, guid)
        if not name or classOf[name] then return end
        if guid and GetPlayerInfoByGUID then
            local _, class = GetPlayerInfoByGUID(guid)
            if class then classOf[name] = class return end
        end
    end
    local function ClassOfName(name)
        local c = classOf[name]
        if c then return c end
        -- people of the group are known without a message
        for _, u in ipairs({ "player", "target", "focus", "mouseover" }) do
            if UnitExists(u) and UnitName(u) == name then
                local _, cl = UnitClass(u)
                if cl then classOf[name] = cl return cl end
            end
        end
        for i = 1, GetNumRaidMembers() do
            local u = "raid" .. i
            if UnitName(u) == name then local _, cl = UnitClass(u); classOf[name] = cl; return cl end
        end
        for i = 1, GetNumPartyMembers() do
            local u = "party" .. i
            if UnitName(u) == name then local _, cl = UnitClass(u); classOf[name] = cl; return cl end
        end
    end
    local function ClassFilter(self, event, msg, sender, ...)
        local st = S()
        if st and st.chatClassIcon then Learn(sender, select(10, ...)) end
        return false
    end
    local ICON_FILE = "Interface\\WorldStateFrame\\Icons-Classes"
    local function IconFor(class)
        local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
        if not c then return "" end
        return format("|T%s:14:14:0:0:256:256:%d:%d:%d:%d|t", ICON_FILE, c[1] * 256, c[2] * 256, c[3] * 256, c[4] * 256)
    end
    local function AddIcons(text)
        if type(text) ~= "string" or not text:find("|Hplayer:", 1, true) or text:find("Icons-Classes", 1, true) then return text end
        return (text:gsub("(|Hplayer:([^:|]+)[^|]*|h)", function(link, name)
            local class = ClassOfName(name)
            if class then return IconFor(class) .. " " .. link end
            return link
        end))
    end
    local iconHooked = {}
    local function ApplyClassIcon()
        if S() and S().chatClassIcon and not ns.chatIconFilter and ChatFrame_AddMessageEventFilter then
            ns.chatIconFilter = true
            for _, ev in ipairs(EVENTS_ALL) do ChatFrame_AddMessageEventFilter(ev, ClassFilter) end
        end
        for i = 1, NUM_CHAT_WINDOWS do
            local f = _G["ChatFrame" .. i]
            if f and not iconHooked[f] and f ~= ChatFrame2 then
                iconHooked[f] = true
                local orig = f.AddMessage
                f.AddMessage = function(self, text, ...)
                    if S() and S().chatClassIcon then text = AddIcons(text) end
                    return orig(self, text, ...)
                end
            end
        end
    end

    function CT:Apply()
        if not ns.db then return end
        ApplyClassColor()
        ApplyClassIcon()
        ApplyButtons()
        ApplyCombatTab()
        ApplyScrollButtons()
        ApplyCopyButtons()
        ApplyLinks()
    end
    function CT:Set(key, on)
        ns.db.settings[key] = on and true or false
        CT:Apply()
    end
end

-- ===== Objective tracker: width / height =====
do
    local T = {}
    ns.Tracker = T
    ns:RegisterModule(T)
    local busy

    function T:Apply()
        if busy or not ns.db or not WatchFrame then return end
        local o = ns:Layout().opts.tracker
        if not o or (not o.width and not o.height) then return end   -- untouched: Blizzard's own size
        busy = true
        if o.width then
            WATCHFRAME_EXPANDEDWIDTH = o.width
            if WATCHFRAME_MAXLINEWIDTH then WATCHFRAME_MAXLINEWIDTH = max(60, o.width - 12) end
            WatchFrame:SetWidth(o.width)
        end
        if o.height then
            -- Blizzard anchors the tracker at the top AND the bottom: with two anchors the height is decided by them and
            -- SetHeight does nothing. Keep only the top one.
            if WatchFrame:GetNumPoints() > 1 then
                local keep
                for i = 1, WatchFrame:GetNumPoints() do
                    local pt = WatchFrame:GetPoint(i)
                    if pt and pt:find("TOP", 1, true) then keep = i break end
                end
                local pt, rel, rp, x, y = WatchFrame:GetPoint(keep or 1)
                WatchFrame:ClearAllPoints()
                WatchFrame:SetPoint(pt, rel, rp, x, y)
            end
            WatchFrame:SetHeight(o.height)
        end
        -- the lines are laid out again for the new size (wrapped to the width, cut at the height)
        if (o.width or o.height) and WatchFrame_Update then pcall(WatchFrame_Update) end
        busy = false
        if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
    end

    -- Blizzard resets the size when it lays out the interface and when the list changes
    if UIParent_ManageFramePositions then hooksecurefunc("UIParent_ManageFramePositions", ns.GC("hook UIParent_ManageFramePositions", function() T:Apply() end)) end
    if WatchFrame_Update then hooksecurefunc("WatchFrame_Update", function() T:Apply() end) end
end

-- ===== Minimap buttons in one frame =====
-- The buttons addons put around the minimap are gathered in a grid frame. Right-click the minimap to open /
-- close it; Ctrl + Shift + click a button to send that one back to the minimap (and again to bring it in).
do
    local MB = {}
    ns.MinimapButtons = MB
    ns:RegisterModule(MB)
    local WHITE = "Interface\\Buttons\\WHITE8X8"
    local CELL, MARGIN = 34, 10

    local frame = CreateFrame("Frame", "EMLMinimapButtons", UIParent)
    frame:SetSize(80, 80)
    frame:SetFrameStrata("MEDIUM")
    frame:EnableMouse(true)
    frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    frame:SetBackdropColor(0.05, 0.04, 0.032, 0.92)
    frame:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
    frame:SetPoint("TOPRIGHT", Minimap, "BOTTOMLEFT", 34, 30)
    frame:Hide()
    local content = CreateFrame("Frame", nil, frame)
    content:SetPoint("TOPLEFT", MARGIN, -MARGIN)
    content:SetPoint("BOTTOMRIGHT", -MARGIN, MARGIN)

    local collected, known = {}, {}

    local function S() return ns.db and ns.db.settings end
    local function Enabled() return S() and S().mbfEnabled end
    local function Released() local st = S(); st.mbfReleased = st.mbfReleased or {}; return st.mbfReleased end

    -- Blizzard's own minimap pieces are never moved
    local SKIP_NAMES = { MinimapZoomIn = 1, MinimapZoomOut = 1, MiniMapWorldMapButton = 1, MiniMapMailFrame = 1,
        MiniMapBattlefieldFrame = 1, MiniMapLFGFrame = 1, MiniMapInstanceDifficulty = 1, GuildInstanceDifficulty = 1,
        MiniMapVoiceChatFrame = 1, GameTimeFrame = 1, TimeManagerClockButton = 1, MinimapZoneTextButton = 1,
        MiniMapRecordingButton = 1, MiniMapMeetingStoneFrame = 1, MinimapBackdrop = 1, MinimapCluster = 1 }
    local SKIP_PATTERNS = { "^MiniMapTracking", "^MiniMapMail", "^MiniMapBattlefield", "^MiniMapLFG", "^MiniMapVoiceChat",
        "^MinimapZoom", "Border$", "^EML" }
    local function IsAddonButton(f)
        if not f or f:GetObjectType() ~= "Button" then return false end
        local name = f:GetName()
        if name then
            if SKIP_NAMES[name] then return false end
            for _, pat in ipairs(SKIP_PATTERNS) do if name:find(pat) then return false end end
        end
        local w = f:GetWidth() or 0
        if w > 0 and (w < 12 or w > 64) then return false end
        return true
    end

    local function Columns()
        local e = ns.entryByKey.mbfframe
        return (e and ns:GetOpt(e, "columns")) or 6
    end

    function MB:Layout()
        local cols = Columns()
        local n = #collected
        for i, b in ipairs(collected) do
            if b:GetParent() ~= content then b:SetParent(content); b:SetFrameLevel(content:GetFrameLevel() + 5) end
            local idx = i - 1
            b:ClearAllPoints()
            b:SetPoint("CENTER", content, "TOPLEFT", (idx % cols) * CELL + CELL / 2, -(math.floor(idx / cols) * CELL) - CELL / 2)
        end
        local usedCols = (n >= cols) and cols or math.max(n, 1)
        local rows = math.max(1, math.ceil(n / cols))
        frame:SetSize(usedCols * CELL + MARGIN * 2, rows * CELL + MARGIN * 2)
        if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
    end

    function MB:Collect(b)
        if b.emlCollected then return end
        if not b.emlOrig then
            local pts = {}
            for i = 1, b:GetNumPoints() do pts[i] = { b:GetPoint(i) } end
            b.emlOrig = { parent = b:GetParent(), points = pts }
        end
        b.emlCollected = true
        local name = b:GetName()
        if name then Released()[name] = nil end
        b:SetParent(content)
        b:SetFrameStrata("MEDIUM")
        b:SetFrameLevel(content:GetFrameLevel() + 5)
        b:Show()
        for _, x in ipairs(collected) do if x == b then return MB:Layout() end end
        collected[#collected + 1] = b
        MB:Layout()
    end

    function MB:Release(b, remember)
        if not b.emlCollected then return end
        b.emlCollected = false
        local name = b:GetName()
        if name and remember then Released()[name] = true end
        for i, x in ipairs(collected) do if x == b then table.remove(collected, i) break end end
        local o = b.emlOrig
        b:SetParent((o and o.parent) or Minimap)
        b:ClearAllPoints()
        if o and #o.points > 0 then
            for _, p in ipairs(o.points) do b:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
        else
            b:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
        end
        b:Show()
        MB:Layout()
    end

    local function OnDown(self)
        if IsControlKeyDown() and IsShiftKeyDown() then
            if self.emlCollected then MB:Release(self, true) else MB:Collect(self) end
        end
    end

    function MB:Scan()
        if not Enabled() then return end
        for _, parent in ipairs({ Minimap, MinimapBackdrop }) do
            if parent then
                for _, child in ipairs({ parent:GetChildren() }) do
                    if IsAddonButton(child) then
                        if not known[child] then known[child] = true; child:HookScript("OnMouseDown", OnDown) end
                        local name = child:GetName()
                        if not child.emlCollected and not (name and Released()[name]) then MB:Collect(child) end
                    end
                end
            end
        end
        MB:Layout()
    end

    function MB:Show() frame:Show(); S().mbfShown = true; MB:Layout() end
    function MB:Hide() frame:Hide(); S().mbfShown = false end
    function MB:Toggle() if frame:IsShown() then MB:Hide() else MB:Show() end end

    -- keep the grid tidy while it is open (an addon may put its button back)
    frame:SetScript("OnUpdate", ns.GC("Chat:3048 OnUpdate", function(self, el)
        self.t = (self.t or 0) + el
        if self.t > 0.5 then self.t = 0; MB:Layout() end
    end))

    Minimap:EnableMouse(true)
    -- the right click opens this frame, so it must not also ping the map: the ping is made by Minimap:PingLocation (called by
    -- Blizzard's click handler); on the minimap's own table only (nothing shared is touched), skipped for the right button
    if Minimap.PingLocation and not Minimap.emlPingGuard then
        Minimap.emlPingGuard = true
        local origPing = Minimap.PingLocation
        Minimap.PingLocation = function(self, ...)
            if Enabled() and GetMouseButtonClicked and GetMouseButtonClicked() == "RightButton" then return end
            return origPing(self, ...)
        end
    end
    Minimap:HookScript("OnMouseUp", function(_, button)
        if button ~= "RightButton" or not Enabled() then return end
        if frame.hoverOpened then
            frame.hoverOpened = nil   -- opened by the mouse: a click keeps it open
            MB:Show()
        else
            MB:Toggle()
        end
    end)

    -- "Show on mouseover" (the element's option, on by default): the grid opens when the mouse goes over the place where it
    -- sits (its layout position) and closes a moment after the mouse leaves; right-click on the minimap still opens / closes it for good
    -- the invisible spot where the grid sits: it stays there (and does not take clicks) even while the grid is closed
    local hot = CreateFrame("Frame", nil, UIParent)
    hot:SetAllPoints(frame)
    hot:EnableMouse(false)
    local watch, hoverT, leaveT = CreateFrame("Frame"), 0, 0
    ns:Probe("Chat:minimap buttons hover", watch)
    watch:SetScript("OnUpdate", ns.GC("Chat:minimap buttons hover", function(_, el)
        hoverT = hoverT + el
        if hoverT < 0.1 then return end
        el, hoverT = hoverT, 0
        if not Enabled() or ns.editing then return end
        local d = ns:FD("mbfframe")
        if not (d and d.fadeMouse) then   -- "Show on mouseover" is off unless it was switched on
            if frame.hoverOpened then frame.hoverOpened = nil; frame:Hide() end
            return
        end
        local over = MouseIsOver(hot)
        if over then
            leaveT = 0
            if not frame:IsShown() then frame:Show(); frame.hoverOpened = true; MB:Layout() end
        elseif frame.hoverOpened then
            leaveT = leaveT + el
            if leaveT > 0.4 then frame.hoverOpened = nil; leaveT = 0; frame:Hide() end
        end
    end))

    local scheduled
    function MB:Apply()
        if not ns.db then return end
        if Enabled() then
            MB:Scan()
            if not scheduled then
                scheduled = true
                for _, t in ipairs({ 2, 5, 10 }) do ns:After(t, function() MB:Scan() end) end
                if S().mbfShown then frame:Show() end
            end
        else
            for i = #collected, 1, -1 do MB:Release(collected[i], false) end
            frame:Hide()
        end
    end
    function MB:SetEnabled(on)
        S().mbfEnabled = on and true or false
        MB:Apply()
    end

    -- the edit mode shows the frame so it can be placed
    function MB:SetPreview(on)
        if not Enabled() then return end
        if on then frame:Show() elseif not S().mbfShown then frame:Hide() end
    end
end

-- ===== Spell / item ids in tooltips =====
do
    local ID = {}
    ns.IDTip = ID
    ns:RegisterModule(ID)
    local WHITE = "Interface\\Buttons\\WHITE8X8"
    local BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } }

    local function On() return ns.db and ns.db.settings.idTip end

    ----------------------------------------------------------------------
    -- ids in tooltips
    ----------------------------------------------------------------------
    local function AddId(tt, label, id)
        if not On() or not id then return end
        local key = label .. id
        if tt.emlLast == key then return end
        tt.emlLast = key
        tt:AddDoubleLine(label, "|cffffffff" .. id .. "|r", 0.5, 0.8, 1)
        tt:Show()
    end

    local function FromLink(link)
        if type(link) ~= "string" then return end
        local sp = link:match("spell:(%d+)")
        if sp then return L["Spell ID"], tonumber(sp) end
        local it = link:match("item:(%d+)")
        if it then return L["Item ID"], tonumber(it) end
    end

    local function HookTooltip(tt)
        if not tt or not tt.HookScript then return end
        tt:HookScript("OnTooltipCleared", function(self) self.emlLast = nil end)
        tt:HookScript("OnTooltipSetSpell", function(self)
            local name, rank = self:GetSpell()
            if name then
                local link = GetSpellLink(name, rank)
                local label, id = FromLink(link)
                if id then AddId(self, label, id) end
            end
        end)
        tt:HookScript("OnTooltipSetItem", function(self)
            local _, link = self:GetItem()
            local label, id = FromLink(link)
            if id then AddId(self, label, id) end
        end)
        hooksecurefunc(tt, "SetHyperlink", function(self, link)
            local label, id = FromLink(link)
            if id then AddId(self, label, id) end
        end)
    end
    HookTooltip(GameTooltip)
    HookTooltip(ItemRefTooltip)

    hooksecurefunc(GameTooltip, "SetSpell", function(self, index, bookType)
        local label, id = FromLink(GetSpellLink(index, bookType))
        if id then AddId(self, label, id) end
    end)
    -- buffs and debuffs: the aura's spell id is the 11th value of UnitAura
    hooksecurefunc(GameTooltip, "SetUnitAura", function(self, unit, i, filter)
        AddId(self, L["Spell ID"], select(11, UnitAura(unit, i, filter)))
    end)
    hooksecurefunc(GameTooltip, "SetUnitBuff", function(self, unit, i)
        AddId(self, L["Spell ID"], select(11, UnitBuff(unit, i)))
    end)
    hooksecurefunc(GameTooltip, "SetUnitDebuff", function(self, unit, i)
        AddId(self, L["Spell ID"], select(11, UnitDebuff(unit, i)))
    end)

    function ID:SetEnabled(on)
        ns.db.settings.idTip = on and true or false
    end
end

-- ===== Dispel / purge helper: Magic buffs on enemy targets are shown as removable =====
-- The target / focus frames only mark "stealable" buffs. For classes that can remove magic effects from enemies
-- every Magic buff is reported as stealable, so the frames highlight it.
do
    local DB = {}
    ns.DispelBuff = DB
    ns:RegisterModule(DB)
    local _, class = UnitClass("player")
    local CLASSES = { SHAMAN = true, PRIEST = true, WARRIOR = true }
    local original

    local function Refresh()
        if TargetFrame_UpdateAuras then pcall(TargetFrame_UpdateAuras, TargetFrame) end
        if FocusFrame_UpdateAuras then pcall(FocusFrame_UpdateAuras, FocusFrame) end
    end

    -- NOT a replacement of the global UnitBuff: that taints Blizzard's target / party frame code (their updates then get
    -- Show / Hide / SetPoint of the party frames blocked in combat). After Blizzard's own update the stealable mark is added
    -- the buff buttons always belong to the frame that was updated (FocusFrame uses TargetFrame_UpdateAuras too)
    local function Mark(frame)
        if not (ns.db and ns.db.settings.dispelBuff) or not frame or not frame.GetName then return end
        local fname = frame:GetName()
        if fname ~= "TargetFrame" and fname ~= "FocusFrame" then return end
        local prefix = fname .. "Buff"
        local unit = frame.unit
        if not (unit and UnitExists(unit) and UnitIsEnemy("player", unit)) then return end
        for i = 1, 40 do
            local btn = _G[prefix .. i]
            if not btn then break end
            if btn:IsShown() then
                local _, _, _, _, debuffType = UnitBuff(unit, i)
                local st = _G[prefix .. i .. "Stealable"]
                if st then
                    if debuffType == "Magic" then
                        local w = btn:GetWidth() * 1.4
                        st:SetWidth(w); st:SetHeight(w)
                        st:Show()
                    end
                end
            end
        end
    end

    local function Install()
        if original or not CLASSES[class] then return end
        original = true
        if TargetFrame_UpdateAuras then
            hooksecurefunc("TargetFrame_UpdateAuras", ns.GC("hook TargetFrame_UpdateAuras", function(f) Mark(f) end))
        end
        if FocusFrame_UpdateAuras then
            hooksecurefunc("FocusFrame_UpdateAuras", ns.GC("hook FocusFrame_UpdateAuras", function(f) Mark(f) end))
        end
    end

    function DB:Apply()
        if not ns.db then return end
        if ns.db.settings.dispelBuff then Install(); Refresh() end
    end
    function DB:SetEnabled(on)
        ns.db.settings.dispelBuff = on and true or false
        if on then Install() end
        Refresh()
    end
    function DB:Usable() return CLASSES[class] and true or false end
end

-- ===== Tooltip: movable anchor, scale, background opacity, anchor to cursor =====
do
    local TT = {}
    ns.Tooltip = TT
    ns:RegisterModule(TT)

    -- invisible anchor the default tooltip position hangs on (its bottom-right corner)
    local holder = CreateFrame("Frame", "EMLTooltipAnchor", UIParent)
    holder:SetSize(200, 90)
    holder:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -90, 110)

    local function Opt(key)
        local o = ns.db and ns:Layout().opts.tooltip
        return o and o[key]
    end
    local function Moved()
        local d = ns.db and ns:FD("tooltip")
        return d and d.x and true or false
    end

    -- the default anchor is applied after SetOwner, so it can be replaced right away
    hooksecurefunc("GameTooltip_SetDefaultAnchor", ns.GC("hook GameTooltip_SetDefaultAnchor", function(tt, parent)
        if not ns.db then return end
        if Opt("anchorCursor") then
            tt:SetOwner(parent, "ANCHOR_CURSOR")
        elseif Moved() then
            tt:ClearAllPoints()
            tt:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", 0, 0)
        end
    end))

    GameTooltip:HookScript("OnShow", function(self)
        if not ns.db then return end
        local d = ns:FD("tooltip")
        if d and d.scale then self:SetScale(d.scale) end
        local a = Opt("bgAlpha")
        if a then
            local r, g, b = 0.09, 0.09, 0.19
            if TOOLTIP_DEFAULT_BACKGROUND_COLOR then r, g, b = TOOLTIP_DEFAULT_BACKGROUND_COLOR.r, TOOLTIP_DEFAULT_BACKGROUND_COLOR.g, TOOLTIP_DEFAULT_BACKGROUND_COLOR.b end
            self:SetBackdropColor(r, g, b, a)
        end
    end)

    -- keeps the anchor's scale in step with the tooltip's (the element's scale slider)
    function TT:Apply()
        local d = ns.db and ns:FD("tooltip")
        if d and d.scale then holder:SetScale(d.scale) end
    end
end

-- ===== Profiles: save / load general macros and a character profile (macros, keybinds, bar layout) =====
do
    local PR = {}
    ns.Profiles = PR
    local WHITE = "Interface\\Buttons\\WHITE8X8"
    local BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } }
    local MAX_ACC = MAX_ACCOUNT_MACROS or 36

    local function Store()
        ns.db.profiles = ns.db.profiles or { general = {}, char = {} }
        ns.db.profiles.general = ns.db.profiles.general or {}
        ns.db.profiles.char = ns.db.profiles.char or {}
        return ns.db.profiles
    end

    ----------------------------------------------------------------------
    -- macros
    ----------------------------------------------------------------------
    local function ReadMacros(from, to)
        local list = {}
        for i = from, to do
            local name, icon, body = GetMacroInfo(i)
            if name then list[#list + 1] = { name = name, icon = icon, body = body } end
        end
        return list
    end

    local iconIndex
    local function IconIndexOf(path)
        if not iconIndex then
            iconIndex = {}
            if GetNumMacroIcons and GetMacroIconInfo then
                for i = 1, GetNumMacroIcons() do
                    local p = GetMacroIconInfo(i)
                    if p then iconIndex[(tostring(p):match("([^\\]+)$") or ""):lower()] = i end
                end
            end
        end
        return iconIndex[(tostring(path or ""):match("([^\\]+)$") or ""):lower()]
    end

    local function MakeMacro(m, perChar)
        local idx = IconIndexOf(m.icon)
        local ok = idx and pcall(CreateMacro, m.name, idx, m.body, perChar and 1 or nil)
        if not ok then ok = pcall(CreateMacro, m.name, m.icon, m.body, perChar and 1 or nil) end
        return ok
    end

    -- are the macros already there? (same names and texts, in any order): then there is nothing to replace
    local function SameMacros(list, perChar)
        local nAcc, nChar = GetNumMacros()
        local from, to = 1, nAcc
        if perChar then from, to = MAX_ACC + 1, MAX_ACC + nChar end
        local want = {}
        for _, m in ipairs(list) do
            local key = tostring(m.name) .. "|#|" .. tostring(m.body)
            want[key] = (want[key] or 0) + 1
        end
        local have = 0
        for i = from, to do
            local name, _, body = GetMacroInfo(i)
            if name then
                local key = name .. "|#|" .. tostring(body)
                if not want[key] or want[key] < 1 then return false end
                want[key] = want[key] - 1
                have = have + 1
            end
        end
        return have == #list
    end

    local function ReplaceMacros(list, perChar)
        if SameMacros(list, perChar) then return #list, 0, true end   -- already identical: skip
        local nAcc, nChar = GetNumMacros()
        if perChar then
            for i = MAX_ACC + nChar, MAX_ACC + 1, -1 do DeleteMacro(i) end
        else
            for i = nAcc, 1, -1 do DeleteMacro(i) end
        end
        local fail = 0
        for _, m in ipairs(list) do if not MakeMacro(m, perChar) then fail = fail + 1 end end
        return #list - fail, fail
    end

    ----------------------------------------------------------------------
    -- key bindings
    ----------------------------------------------------------------------
    -- the extra bars (2, 7, 8, 9, 10) are bound with CLICK commands that are not in the key bindings list
    local function ExtraCommands()
        local cmds = {}
        for _, list in ipairs({ (ns.ActionBars and ns.ActionBars.EXTRA) or {}, (ns.ActionBars and ns.ActionBars.CUSTOM) or {} }) do
            for _, info in ipairs(list) do
                for i = 1, 12 do cmds[#cmds + 1] = "CLICK EMLActionBar" .. info.id .. "Button" .. i .. ":LeftButton" end
            end
        end
        return cmds
    end

    local function ReadBindings()
        local list = {}
        for _, cmd in ipairs(ExtraCommands()) do
            local k1, k2 = GetBindingKey(cmd)
            if type(k1) == "string" or type(k2) == "string" then
                list[#list + 1] = { cmd = cmd, k1 = type(k1) == "string" and k1 or nil, k2 = type(k2) == "string" and k2 or nil }
            end
        end
        for i = 1, GetNumBindings() do
            local cmd, k1, k2 = GetBinding(i)
            if cmd and not tostring(cmd):find("^HEADER_") and (type(k1) == "string" or type(k2) == "string") then
                list[#list + 1] = { cmd = cmd, k1 = type(k1) == "string" and k1 or nil, k2 = type(k2) == "string" and k2 or nil }
            end
        end
        return list
    end

    local function ApplyBindings(list)
        for _, cmd in ipairs(ExtraCommands()) do
            local k1, k2 = GetBindingKey(cmd)
            if type(k1) == "string" then SetBinding(k1) end
            if type(k2) == "string" then SetBinding(k2) end
        end
        for i = 1, GetNumBindings() do
            local cmd, k1, k2 = GetBinding(i)
            if cmd and not tostring(cmd):find("^HEADER_") then
                if type(k1) == "string" then SetBinding(k1) end
                if type(k2) == "string" then SetBinding(k2) end
            end
        end
        for _, b in ipairs(list) do
            if b.k1 then SetBinding(b.k1, b.cmd) end
            if b.k2 then SetBinding(b.k2, b.cmd) end
        end
        SaveBindings(GetCurrentBindingSet())
        return #list
    end

    ----------------------------------------------------------------------
    -- action bar layout (slots 1-120)
    ----------------------------------------------------------------------
    local function ReadBars()
        local bars = {}
        for slot = 1, 120 do
            local t, id, sub = GetActionInfo(slot)
            if t and id then
                if t == "spell" and id > 0 then
                    -- this client reports the spell ID here (older ones, the spellbook index): tell them apart by the icon
                    local name, rank
                    local n1, r1, icon1 = GetSpellInfo(id)
                    local tex = GetActionTexture(slot)
                    if n1 and icon1 and tex and icon1 == tex then
                        name, rank = n1, r1
                    else
                        name, rank = GetSpellName(id, "spell")
                        if not name then name, rank = n1, r1 end
                    end
                    if name then bars[slot] = { t = "spell", name = name, rank = rank or "" } end
                elseif t == "item" then
                    bars[slot] = { t = "item", id = id }
                elseif t == "macro" then
                    local name, _, body = GetMacroInfo(id)
                    if name then bars[slot] = { t = "macro", name = name, body = body } end
                elseif t == "companion" then
                    bars[slot] = { t = "companion", id = id, ct = sub }
                end
            end
        end
        return bars
    end

    local function ApplyBars(bars)
        ClearCursor()
        local cache = {}
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, num = GetSpellTabInfo(tab)
            for i = offset + 1, offset + num do
                local name, rank = GetSpellName(i, "spell")
                if name then cache[name] = i; cache[name .. (rank or "")] = i end
            end
        end
        local macroAt = {}
        for i = 1, MAX_ACC + 18 do
            local name, _, body = GetMacroInfo(i)
            if name then macroAt[name .. "\n" .. (body or "")] = i; macroAt[name] = macroAt[name] or i end
        end
        local placed, failed = 0, 0
        for slot = 1, 120 do
            if GetActionInfo(slot) then PickupAction(slot); ClearCursor() end
            local b = bars[slot]
            if b then
                if b.t == "spell" then
                    local idx = cache[b.name .. b.rank] or cache[b.name]
                    if idx then PickupSpell(idx, "spell") end
                elseif b.t == "item" then
                    PickupItem(b.id)
                elseif b.t == "macro" then
                    local idx = macroAt[b.name .. "\n" .. (b.body or "")] or macroAt[b.name]
                    if idx then PickupMacro(idx) end
                elseif b.t == "companion" then
                    PickupCompanion(b.ct, b.id)
                end
                if GetCursorInfo() then PlaceAction(slot); placed = placed + 1 else ClearCursor(); failed = failed + 1 end
            end
        end
        return placed, failed
    end

    ----------------------------------------------------------------------
    -- saving / loading
    ----------------------------------------------------------------------
    local function NewEntry(label)
        local _, class = UnitClass("player")
        return { name = UnitName("player") .. " " .. label, class = class, time = date("%d/%m/%y %H:%M") }
    end

    function PR:SaveGeneral()
        local nAcc = GetNumMacros()
        local e = NewEntry(L["General"])
        e.macros = ReadMacros(1, nAcc)
        table.insert(Store().general, e)
        ns.Print(string.format(L["Saved %d general macros."], #e.macros))
        PR:Refresh()
    end

    function PR:SaveCharacter()
        local _, nChar = GetNumMacros()
        local e = NewEntry(L["Character"])
        e.macros = ReadMacros(MAX_ACC + 1, MAX_ACC + nChar)
        e.bindings = ReadBindings()
        e.bars = ReadBars()
        table.insert(Store().char, e)
        ns.Print(string.format(L["Saved the character profile (%d macros, %d keybinds)."], #e.macros, #e.bindings))
        PR:Refresh()
    end

    StaticPopupDialogs["EML_PROFILE_LOAD"] = {
        text = "%s", button1 = ACCEPT, button2 = CANCEL, timeout = 0, whileDead = 1, hideOnEscape = 1,
        OnAccept = function() if PR.pending then local f = PR.pending; PR.pending = nil; f() end end,
    }
    local function Confirm(text, fn)
        if InCombatLockdown() then ns.Print(L["Cannot do this in combat."]) return end
        PR.pending = fn
        StaticPopup_Show("EML_PROFILE_LOAD", text)
    end

    function PR:LoadGeneral(e)
        Confirm(string.format(L["Replace ALL your general macros with \"%s\"?"], e.name), function()
            local ok, fail = ReplaceMacros(e.macros or {}, false)
            ns.Print(string.format(L["General macros loaded: %d (failed: %d)."], ok, fail))
        end)
    end
    -- one button: macros first, then the bar layout (it looks the macros up), then the keybinds
    function PR:LoadCharacter(e)
        Confirm(string.format(L["Load \"%s\"? It replaces your character macros, bar layout and keybinds."], e.name), function()
            local ok, fail, same = ReplaceMacros(e.macros or {}, true)
            if same then
                ns.Print(L["Character macros already match: skipped."])
            else
                ns.Print(string.format(L["Character macros loaded: %d (failed: %d)."], ok, fail))
            end
            ns:After(same and 0 or 0.5, function()
                local placed, failed = ApplyBars(e.bars or {})
                ns.Print(string.format(L["Bar layout loaded: %d placed, %d could not be placed."], placed, failed))
                ns:After(0.5, function()
                    ns.Print(string.format(L["Keybinds loaded: %d."], ApplyBindings(e.bindings or {})))
                end)
            end)
        end)
    end

    -- spells (bar layout) and keybinds only: the macros are left as they are
    function PR:LoadSpellsKeys(e)
        Confirm(string.format(L["Load the spells and keybinds of \"%s\"? Your macros stay as they are."], e.name), function()
            local placed, failed = ApplyBars(e.bars or {})
            ns.Print(string.format(L["Bar layout loaded: %d placed, %d could not be placed."], placed, failed))
            ns:After(0.5, function()
                ns.Print(string.format(L["Keybinds loaded: %d."], ApplyBindings(e.bindings or {})))
            end)
        end)
    end

    function PR:LoadMacros(e)
        Confirm(string.format(L["Replace your character macros with \"%s\"?"], e.name), function()
            local ok, fail, same = ReplaceMacros(e.macros or {}, true)
            if same then
                ns.Print(L["Character macros already match: skipped."])
            else
                ns.Print(string.format(L["Character macros loaded: %d (failed: %d)."], ok, fail))
            end
        end)
    end
    function PR:LoadKeybinds(e)
        Confirm(string.format(L["Replace your keybinds with \"%s\"?"], e.name), function()
            ns.Print(string.format(L["Keybinds loaded: %d."], ApplyBindings(e.bindings or {})))
        end)
    end
    function PR:LoadBars(e)
        Confirm(string.format(L["Replace the action bar layout with \"%s\"?"], e.name), function()
            local placed, failed = ApplyBars(e.bars or {})
            ns.Print(string.format(L["Bar layout loaded: %d placed, %d could not be placed."], placed, failed))
        end)
    end

    ----------------------------------------------------------------------
    -- window (attached to the edit mode panel)
    ----------------------------------------------------------------------
    local win, content, emptyText
    local ROW_W, ROW_H = 330, 108
    local pools = { general = {}, char = {} }
    PR.tab = PR.tab or "general"

    -- flat, dark buttons (the stock red buttons are heavy for a list like this)
    local FLAT = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
    local function Flat(parent, text, w, h, onClick)
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(w, h)
        b:SetBackdrop(FLAT)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("CENTER")
        b.text:SetText(text)
        if ns.FitText then ns.FitText(b.text, w - 14) end
        local function Paint(self, hover)
            if self.active then
                self:SetBackdropColor(0.26, 0.2, 0.08, 1); self:SetBackdropBorderColor(1, 0.82, 0, 1)
                self.text:SetTextColor(1, 0.82, 0)
            elseif hover then
                self:SetBackdropColor(0.2, 0.17, 0.1, 1); self:SetBackdropBorderColor(0.8, 0.66, 0.2, 1)
                self.text:SetTextColor(1, 1, 1)
            else
                self:SetBackdropColor(0.12, 0.105, 0.085, 1); self:SetBackdropBorderColor(0.36, 0.31, 0.19, 1)
                self.text:SetTextColor(0.85, 0.85, 0.85)
            end
        end
        b.Paint = Paint
        b:SetScript("OnEnter", function(self) Paint(self, true) end)
        b:SetScript("OnLeave", function(self) Paint(self, false) end)
        b:SetScript("OnClick", onClick)
        Paint(b, false)
        return b
    end

    -- deleting asks first: Yes / No
    StaticPopupDialogs["EML_PROFILE_DELETE"] = {
        text = "%s", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
        OnAccept = function()
            local p = PR.deleting
            PR.deleting = nil
            if not p then return end
            for idx, e in ipairs(Store()[p.kind]) do if e == p.entry then table.remove(Store()[p.kind], idx) break end end
            PR:Refresh()
        end,
        OnCancel = function() PR.deleting = nil end,
    }
    function PR:ConfirmDelete(kind, entry)
        if not entry then return end
        PR.deleting = { kind = kind, entry = entry }
        StaticPopup_Show("EML_PROFILE_DELETE", string.format(L["Delete the profile \"%s\"? This cannot be undone."], entry.name or "?"))
    end

    local function MakeRow(kind)
        local r = CreateFrame("Frame", nil, content)
        r:SetSize(ROW_W, ROW_H - 8)
        r:SetBackdrop(FLAT)
        r:SetBackdropColor(0.085, 0.075, 0.065, 1)
        r:SetBackdropBorderColor(0.28, 0.24, 0.15, 1)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(40, 40)
        r.icon:SetPoint("TOPLEFT", 10, -10)
        r.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        r.del = Flat(r, "x", 24, 24, function() PR:ConfirmDelete(kind, r.entry) end)
        r.del:SetPoint("TOPRIGHT", -10, -10)
        -- the name is a plain field: it shows all the text and Enter renames the profile
        r.name = CreateFrame("EditBox", nil, r)
        r.name:SetHeight(22)
        r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 12, 0)
        r.name:SetPoint("RIGHT", r.del, "LEFT", -8, 0)
        r.name:SetFontObject(GameFontHighlight)
        r.name:SetTextInsets(6, 6, 0, 0)
        r.name:SetAutoFocus(false)
        r.name:SetMaxLetters(40)
        r.name:SetBackdrop(FLAT)
        r.name:SetBackdropColor(0.04, 0.035, 0.03, 1)
        r.name:SetBackdropBorderColor(0.2, 0.18, 0.12, 1)
        r.name:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(1, 0.82, 0, 1); self:HighlightText() end)
        r.name:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(0.2, 0.18, 0.12, 1); self:HighlightText(0, 0) end)
        local function Commit(self)
            local e = r.entry
            if e then
                local t = (self:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
                if t ~= "" then
                    if e.name ~= t then ns.Print(string.format(L["Profile renamed to \"%s\"."], t)) end
                    e.name = t
                end
                self:SetText(e.name or "")
            end
            self:ClearFocus()
        end
        r.name:SetScript("OnEnterPressed", Commit)
        r.name:SetScript("OnEscapePressed", function(self) self:SetText(r.entry and r.entry.name or ""); self:ClearFocus() end)
        r.time = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        r.time:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 2, -6)
        local inner = ROW_W - 20
        if kind == "general" then
            local b = Flat(r, L["Load"], inner, 24, function() PR:LoadGeneral(r.entry) end)
            b:SetPoint("BOTTOMLEFT", 10, 10)
        else
            local half = math.floor((inner - 6) / 2)
            local b = Flat(r, L["Load"], half, 24, function() PR:LoadCharacter(r.entry) end)
            b:SetPoint("BOTTOMLEFT", 10, 10)
            local b2 = Flat(r, L["Spells + Keybinds"], half, 24, function() PR:LoadSpellsKeys(r.entry) end)
            b2:SetPoint("BOTTOMRIGHT", -10, 10)
            b2:HookScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(L["Spells + Keybinds"], 1, 1, 1)
                GameTooltip:AddLine(L["Loads the bar layout and the keybinds, not the macros."], 0.6, 0.85, 1, 1)
                GameTooltip:Show()
            end)
            b2:HookScript("OnLeave", function() GameTooltip:Hide() end)
        end
        return r
    end

    local tabs = {}
    function PR:Refresh()
        if not win then return end
        local kind = PR.tab
        for k, b in pairs(tabs) do b.active = (k == kind); b:Paint(false) end
        win.save.text:SetText(kind == "general" and L["Save General Macros"] or L["Save Character Profile"])
        local list = Store()[kind]
        for other, pool in pairs(pools) do
            if other ~= kind then for _, r in ipairs(pool) do r:Hide() end end
        end
        local pool = pools[kind]
        local y = 0
        for i, e in ipairs(list) do
            local r = pool[i] or MakeRow(kind)
            pool[i] = r
            r.entry = e
            local tc = e.class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[e.class]
            if tc then r.icon:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end
            r.name:SetText(e.name or "")
            r.name:SetCursorPosition(0)
            r.time:SetText(e.time or "")
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
            r:Show()
            y = y + ROW_H
        end
        for i = #list + 1, #pool do pool[i]:Hide() end
        if #list == 0 then emptyText:Show() else emptyText:Hide() end
        content:SetHeight(math.max(y, 40))
    end

    local function Build()
        if win or not ns.Panel or not ns.Panel.frame then return win end
        local parent = ns.Panel.frame
        win = CreateFrame("Frame", "EMLProfiles", parent)
        win:SetWidth(380)
        win:SetPoint("TOPLEFT", parent, "TOPRIGHT", 4, 0)
        win:SetPoint("BOTTOMLEFT", parent, "BOTTOMRIGHT", 4, 0)
        win:SetBackdrop(BACKDROP)
        win:SetBackdropColor(0.05, 0.04, 0.032, 0.97)
        win:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
        win:EnableMouse(true)
        win:Hide()

        local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 18, -16)
        title:SetText(L["Profiles"])
        local line = win:CreateTexture(nil, "ARTWORK")
        line:SetTexture(0.5, 0.42, 0.24, 0.7)
        line:SetHeight(1)
        line:SetPoint("TOPLEFT", 14, -42)
        line:SetPoint("TOPRIGHT", -14, -42)

        -- own export / import of the profiles (not tied to the layouts)
        local bImp = Flat(win, L["Import"], 70, 24, function() ns:ShowShare("pimport") end)
        bImp:SetPoint("TOPRIGHT", -14, -12)
        local bExp = Flat(win, L["Export"], 70, 24, function() ns:ShowShare("pexport") end)
        bExp:SetPoint("RIGHT", bImp, "LEFT", -6, 0)

        -- two tabs instead of one long list
        tabs.general = Flat(win, L["General Macros"], 171, 28, function() PR.tab = "general"; PR:Refresh() end)
        tabs.general:SetPoint("TOPLEFT", 14, -54)
        tabs.char = Flat(win, L["Character Profile"], 171, 28, function() PR.tab = "char"; PR:Refresh() end)
        tabs.char:SetPoint("LEFT", tabs.general, "RIGHT", 6, 0)

        win.save = Flat(win, "", 348, 30, function()
            if PR.tab == "general" then PR:SaveGeneral() else PR:SaveCharacter() end
        end)
        win.save:SetPoint("TOPLEFT", 14, -92)
        win.save.text:SetFontObject(GameFontNormal)

        local sf = CreateFrame("ScrollFrame", "EMLProfilesScroll", win, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 14, -134)
        sf:SetPoint("BOTTOMRIGHT", -34, 14)
        content = CreateFrame("Frame", nil, sf)
        content:SetSize(ROW_W, 100)
        sf:SetScrollChild(content)
        emptyText = content:CreateFontString(nil, "OVERLAY", "GameFontDisable")
        emptyText:SetPoint("TOP", 0, -30)
        emptyText:SetText(L["No saved profiles yet."])
        return win
    end

    function PR:Toggle()
        local w = Build()
        if not w then return end
        if w:IsShown() then w:Hide() else PR:Refresh(); w:Show() end
    end
end

-- ===== Pet bar: Blizzard slides / re-lays it out when the pet appears, which undid the saved position =====
do
    local watch = CreateFrame("Frame")
    ns:Probe("Chat:3937", watch)
    local untilT = 0
    local function Check()
        local e, d = ns.entryByKey.petbar, ns.db and ns:FD("petbar")
        if not (e and d and d.x) or InCombatLockdown() then return end
        local f = e:Frame()
        if not f or not f:GetLeft() then return end
        local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if math.abs(f:GetLeft() * k - d.x) > 0.6 or math.abs(f:GetTop() * k - d.y) > 0.6 or f:GetNumPoints() > 1 then ns:ApplyEntry(e) end
    end
    watch:Hide()
    watch:SetScript("OnUpdate", ns.GC("Chat:3957 OnUpdate", function(self)
        if GetTime() > untilT then self:Hide() return end
        Check()
    end))
    function ns:PinPetBar(sec)
        untilT = max(untilT, GetTime() + sec)
        watch:Show()
    end
    for _, fn in ipairs({ "ShowPetActionBar", "HidePetActionBar", "PetActionBar_Update", "PetActionBar_UpdatePositionValues" }) do
        if _G[fn] then hooksecurefunc(fn, function() ns:PinPetBar(3) end) end
    end
    local ev = CreateFrame("Frame")
    ns:Probe("Chat:3959", ev)
    ev:RegisterEvent("UNIT_PET")
    ev:RegisterEvent("PET_BAR_UPDATE")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    -- mounting / dismounting (and form changes) make Blizzard slide the pet bar again: watched for a while after each change
    ev:RegisterEvent("UNIT_AURA")
    ev:RegisterEvent("COMPANION_UPDATE")
    ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    local wasMounted = IsMounted and IsMounted() or false
    ev:SetScript("OnEvent", ns.GC("Chat:3973 OnEvent", function(_, event, unit)
        if not ns.ready then return end
        if event == "UNIT_AURA" then
            if unit ~= "player" then return end
            local m = IsMounted and IsMounted() or false
            if m == wasMounted then return end
            wasMounted = m
            ns:PinPetBar(8)
        elseif event == "PLAYER_REGEN_ENABLED" then
            ns:PinPetBar(3)
        else
            ns:PinPetBar(6)
        end
    end))
end

-- ===== FPS / MS counter =====
do
    local C = {}
    ns.FpsCounter = C
    ns:RegisterModule(C)

    local f = CreateFrame("Frame", "EMLFpsCounter", UIParent)
    ns:Probe("fps counter", f)
    f:SetSize(150, 22)
    f:SetPoint("TOP", UIParent, "TOP", 0, -8)
    f:SetFrameStrata("MEDIUM")
    local text = f:CreateFontString(nil, "OVERLAY")
    text:SetPoint("CENTER")
    local size, mode = 14, "BOTH"

    local function Update()
        local fps = math.floor((GetFramerate() or 0) + 0.5)
        local _, _, home, world = GetNetStats()
        local ms = world or home or 0
        -- the ms number goes from green (low) through yellow to red (high)
        local t = math.max(0, math.min(1, (ms - 40) / 260))
        local r, g = math.min(1, t * 2), math.min(1, 2 * (1 - t))
        local msText = string.format("MS: |cff%02x%02x00%d|r", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), ms)
        local fpsText = string.format("FPS: %d", fps)
        if mode == "FPS" then text:SetText(fpsText)
        elseif mode == "MS" then text:SetText(msText)
        else text:SetText(fpsText .. "   " .. msText) end
        f:SetSize(text:GetStringWidth() + 12, size + 8)
    end

    function C:Apply()
        local e = ns.entryByKey.fps
        if not e or not ns.db then return end
        size = ns:GetOpt(e, "fontSize")
        mode = ns:GetOpt(e, "display")
        text:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
        Update()
        if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
    end

    local acc = 0.5
    f:SetScript("OnUpdate", ns.GC("Chat:4017 OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.5 then return end
        acc = 0
        Update()
    end))
end

-- ===== Item counts of every character in item tooltips (bags + bank, saved by the unified bags) =====
do
    local IC = {}
    ns.ItemCount = IC

    local function On() return ns.db ~= nil end   -- always on: not an option

    local function Sum(store, id)
        local n = 0
        if store then
            for _, bag in pairs(store) do
                for _, it in pairs(bag.items or {}) do
                    if it.link and tonumber(it.link:match("item:(%d+)")) == id then n = n + (it.count or 1) end
                end
            end
        end
        return n
    end

    local function Line(r)
        local parts = {}
        if r.bags > 0 then parts[#parts + 1] = "Bags:" .. r.bags end
        if r.bank > 0 then parts[#parts + 1] = "Bank:" .. r.bank end
        return (r.bags + r.bank) .. " (" .. table.concat(parts, "|") .. ")"
    end

    local function Add(tip)
        if tip.emlItemCounts or not On() or not tip.GetItem then return end
        local _, link = tip:GetItem()
        if not link then return end
        local id = tonumber(link:match("item:(%d+)"))
        if not id then return end
        local me = UnitName("player")
        local myKey = GetRealmName() .. "-" .. me
        local rows, mine = {}, nil
        local bags = GetItemCount(id) or 0
        local all = GetItemCount(id, true) or 0
        if all > 0 then
            mine = { name = me, class = select(2, UnitClass("player")), bags = bags, bank = math.max(0, all - bags) }
        end
        for key, c in pairs(ns.db.chars or {}) do
            if key ~= myKey then
                local b, k = Sum(c.bags, id), Sum(c.bank, id)
                if b + k > 0 then rows[#rows + 1] = { name = c.name or key, class = c.class, bags = b, bank = k } end
            end
        end
        table.sort(rows, function(a, b) return a.name < b.name end)
        if mine then table.insert(rows, 1, mine) end
        if #rows == 0 then return end
        tip.emlItemCounts = true
        local total = 0
        tip:AddLine(" ")
        for _, r in ipairs(rows) do
            total = total + r.bags + r.bank
            local c = r.class and RAID_CLASS_COLORS[r.class]
            if c then
                tip:AddDoubleLine(r.name, Line(r), c.r, c.g, c.b, 1, 1, 1)
            else
                tip:AddDoubleLine(r.name, Line(r), 1, 1, 1, 1, 1, 1)
            end
        end
        tip:AddDoubleLine("Total", total, 1, 0.82, 0, 1, 1, 1)
        tip:Show()
    end

    for _, t in ipairs({ GameTooltip, ItemRefTooltip }) do
        if t then
            t:HookScript("OnTooltipSetItem", Add)
            t:HookScript("OnTooltipCleared", function(self) self.emlItemCounts = nil end)
        end
    end
end
