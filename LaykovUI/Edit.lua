local ADDON, ns = ...
local L = ns.L
local floor, abs = math.floor, math.abs

local WHITE = "Interface\\Buttons\\WHITE8X8"
local BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } }

local overlays = {}
ns.overlays = overlays

--------------------------------------------------------------------------
-- Grid Mode (grid lines, center cross, snap guides, coordinate readout)
--------------------------------------------------------------------------
local grid = CreateFrame("Frame", "EMLGrid", UIParent)
grid:SetAllPoints(UIParent)
grid:SetFrameStrata("BACKGROUND")
grid:Hide()
local gridLines = {}

local function GridLine(i)
    local t = gridLines[i]
    if not t then
        t = grid:CreateTexture(nil, "BACKGROUND")
        gridLines[i] = t
    end
    return t
end

function ns:UpdateGrid()
    local s = self.db.settings
    for _, t in ipairs(gridLines) do t:Hide() end
    if not (self.editing and s.grid and not (self.Keybind and self.Keybind.active)) then grid:Hide() return end
    grid:Show()
    local W, H, step = UIParent:GetWidth(), UIParent:GetHeight(), s.gridSize
    local cx, cy = W / 2, H / 2
    local n = 0
    local function line(vertical, pos, center)
        n = n + 1
        local t = GridLine(n)
        t:ClearAllPoints()
        if vertical then
            t:SetPoint("TOPLEFT", grid, "TOPLEFT", pos - 0.5, 0)
            t:SetPoint("BOTTOMLEFT", grid, "BOTTOMLEFT", pos - 0.5, 0)
            t:SetWidth(1)
        else
            t:SetPoint("TOPLEFT", grid, "BOTTOMLEFT", 0, pos + 0.5)
            t:SetPoint("TOPRIGHT", grid, "BOTTOMRIGHT", 0, pos + 0.5)
            t:SetHeight(1)
        end
        if center then t:SetTexture(0.8, 0.3, 1, 0.55) else t:SetTexture(1, 1, 1, 0.13) end
        t:Show()
    end
    line(true, cx, true)
    line(false, cy, true)
    local k = 1
    while cx + k * step <= W do
        line(true, cx + k * step); line(true, cx - k * step); k = k + 1
    end
    k = 1
    while cy + k * step <= H do
        line(false, cy + k * step); line(false, cy - k * step); k = k + 1
    end
end

local guides = CreateFrame("Frame", nil, UIParent)
guides:SetAllPoints(UIParent)
guides:SetFrameStrata("TOOLTIP")
local gv = guides:CreateTexture(nil, "OVERLAY"); gv:SetTexture(1, 0.2, 1, 0.9); gv:SetWidth(1)
local gh = guides:CreateTexture(nil, "OVERLAY"); gh:SetTexture(1, 0.2, 1, 0.9); gh:SetHeight(1)
gv:Hide(); gh:Hide()
local readout = guides:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
readout:Hide()

local function ShowGuides(x, y)
    if x then
        gv:ClearAllPoints()
        gv:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x - 0.5, 0)
        gv:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x - 0.5, 0)
        gv:Show()
    else gv:Hide() end
    if y then
        gh:ClearAllPoints()
        gh:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 0, y + 0.5)
        gh:SetPoint("TOPRIGHT", UIParent, "BOTTOMRIGHT", 0, y + 0.5)
        gh:Show()
    else gh:Hide() end
end

--------------------------------------------------------------------------
-- Overlays
--------------------------------------------------------------------------
local function Style(o)
    local e = o.entry
    local r, g, b, a, er, eg, eb
    if e.secure and InCombatLockdown() then
        r, g, b, a, er, eg, eb = 0.5, 0.5, 0.5, 0.35, 0.7, 0.7, 0.7
    elseif ns:IsLocked(e) then
        r, g, b, a, er, eg, eb = 0.85, 0.3, 0.3, 0.32, 1, 0.45, 0.45
    elseif ns.multi and ns.multi[e] then
        -- part of the Alt + click group: green
        r, g, b, a, er, eg, eb = 0.2, 0.85, 0.3, 0.4, 0.4, 1, 0.5
    elseif ns.selected == e then
        r, g, b, a, er, eg, eb = 1, 0.8, 0.1, 0.38, 1, 0.9, 0.3
    elseif o.hover then
        r, g, b, a, er, eg, eb = 0.35, 0.8, 1, 0.48, 0.7, 0.95, 1
    else
        r, g, b, a, er, eg, eb = 0.2, 0.6, 0.95, 0.30, 0.45, 0.8, 1
    end
    local hidden = ns:IsHidden(e)
    if hidden and ns.selected ~= e and not (ns.multi and ns.multi[e]) then r, g, b, a, er, eg, eb = 0.45, 0.45, 0.45, 0.22, 0.6, 0.6, 0.6 end
    o.label:SetText(e.label .. (hidden and ("  (" .. L["hidden"] .. ")") or "") .. (ns:IsLocked(e) and ("  (" .. L["locked"] .. ")") or ""))
    -- locked elements sit one layer below the rest, so the ones that can still be moved stand out and win the clicks
    o:SetFrameLevel(ns:IsLocked(e) and 2 or ((ns.selected == e or (ns.multi and ns.multi[e])) and 9 or 6))
    -- ...and a locked one also drops below every other window (strata), so it never gets in the way of the frames,
    -- bags, item lists or other addons' panels under it; while Ctrl + Shift is held it comes up, or the frame it covers
    -- (raid / party samples, unit frames) would take the unlock click
    local unlocking = IsControlKeyDown() and IsShiftKeyDown()
    o:SetFrameStrata(ns:IsLocked(e) and not unlocking and "BACKGROUND" or "DIALOG")
    o.label:SetTextColor(hidden and 0.65 or 1, hidden and 0.65 or 1, hidden and 0.65 or 1)
    local k = ns.db and ns.db.settings.overlayAlpha or 0.8
    o.label:SetAlpha(k)   -- the element name follows the transparency too
    o:SetBackdropColor(r, g, b, a * 0.45 * k)
    o:SetBackdropBorderColor(er, eg, eb, k)
end

-- What each action bar represents, shown when hovering its overlay
local SLOTS = {
    mainbar = { 1, 12 }, extra2 = { 13, 24 }, multir = { 25, 36 }, multil = { 37, 48 },
    multibr = { 49, 60 }, multibl = { 61, 72 },
    extra7 = { 73, 84, 1 }, extra8 = { 85, 96, 2 }, extra9 = { 97, 108, 3 }, extra10 = { 109, 120, 4 },
}
-- bonus bar page -> stance / form (spell ids, so the names follow the client language)
local FORMS = {
    WARRIOR = { [1] = 2457, [2] = 71, [3] = 2458 },   -- Battle, Defensive, Berserker
    DRUID = { [1] = 768, [2] = 33891, [3] = 5487, [4] = 24858 },   -- Cat, Tree of Life, Bear, Moonkin
    ROGUE = { [1] = 1784 },                           -- Stealth
    PRIEST = { [1] = 15473 },                         -- Shadowform
}

-- what the shared form pages mean (rogue)
local PAGE_NOTES = {
    extra7 = "Bar 7 = Stealth / Cat Form / Shadowform",
    extra9 = "Bar 9 = Bear Form",
    extra8 = "Bar 8 = Shadow Dance / Tree of Life",
    extra10 = "Bar 10 = Moonkin Form",
}

local function ShowTip(o)
    local e = o.entry
    GameTooltip:SetOwner(o, "ANCHOR_TOP")
    GameTooltip:AddLine(e.label, 1, 0.82, 0)
    local s = SLOTS[e.key]
    if s then
        GameTooltip:AddLine(string.format(L["Action slots %d - %d"], s[1], s[2]), 0.8, 0.8, 0.8)
        if PAGE_NOTES[e.key] then
            GameTooltip:AddLine(L[PAGE_NOTES[e.key]], 1, 0.82, 0)
        end
        if e.key == "mainbar" then
            GameTooltip:AddLine(L["Swaps to the stance / form page when you change form."], 0.6, 0.85, 1, 1)
        elseif s[3] then
            local _, class = UnitClass("player")
            local id = FORMS[class] and FORMS[class][s[3]]
            local name = id and GetSpellInfo(id)
            if name then
                GameTooltip:AddLine(string.format(L["Page used by: %s"], name), 1, 1, 1)
            else
                GameTooltip:AddLine(L["Bonus page (stances / forms), free for your class."], 0.6, 0.85, 1, 1)
            end
        end
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Right-click: all options"], 0.6, 0.85, 1)
    GameTooltip:AddLine(L["Alt + click: select several elements (they move together)"], 0.6, 0.85, 1)
    GameTooltip:AddLine(L["Shift while dragging: move freely, without snapping"], 0.6, 0.85, 1)
    GameTooltip:AddLine(L["Ctrl + Shift + click: lock / unlock"], 0.6, 0.85, 1)
    GameTooltip:AddLine(L["Shift + right-click (or middle-click): show / hide"], 0.6, 0.85, 1)
    GameTooltip:Show()
end

local Drag

local function GetOverlay(entry)
    local o = overlays[entry.key]
    if o then return o end
    o = CreateFrame("Frame", "EMLOverlay_" .. entry.key, UIParent)
    o.entry = entry
    o:SetFrameStrata("DIALOG")
    o:SetFrameLevel(5)
    o:EnableMouse(true)
    o:SetBackdrop(BACKDROP)
    o.label = o:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    o.label:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")
    o.label:SetTextColor(1, 1, 1)
    o.label:SetShadowColor(0, 0, 0, 1)
    o.label:SetShadowOffset(1, -1)
    o.label:SetPoint("LEFT", 2, 0)
    o.label:SetPoint("RIGHT", -2, 0)
    o.label:SetText(entry.label)
    o:RegisterForDrag("LeftButton")
    o:SetScript("OnEnter", function(self) self.hover = true; Style(self); ShowTip(self) end)
    o:SetScript("OnLeave", function(self) self.hover = false; Style(self); GameTooltip:Hide() end)
    o:SetScript("OnMouseDown", function(self, btn)
        if btn == "LeftButton" and IsControlKeyDown() and IsShiftKeyDown() then
            -- Ctrl + Shift + click: lock / unlock this element
            ns:Select(self.entry)
            ns:SetLocked(self.entry, not ns:IsLocked(self.entry))
            if ns.Panel and ns.Panel.RefreshSelection then ns.Panel:RefreshSelection() end
            return
        end
        if btn == "LeftButton" and IsAltKeyDown() then
            -- Alt + click: add / remove this element from the group that moves together
            ns:ToggleMulti(self.entry)
            return
        end
        if btn == "LeftButton" then ns:Select(self.entry) end
    end)
    o:SetScript("OnMouseUp", function(self, btn)
        ns:StopDrag()
        if btn == "MiddleButton" or (btn == "RightButton" and IsShiftKeyDown()) then
            -- Shift + right click (or middle click) shows / hides the element
            ns:Select(self.entry)
            ns:ToggleHidden(self.entry)
        elseif btn == "RightButton" then
            ns:Select(self.entry); ns.Panel:OpenSelection(self.entry)
        end
    end)
    o:SetScript("OnDragStart", function(self) ns:StartDrag(self.entry) end)
    o:SetScript("OnDragStop", function() ns:StopDrag() end)
    overlays[entry.key] = o
    return o
end

-- Bounding box (UI units) of an element made of several frames / dynamic buttons.
local function Box(e)
    local f = e:Frame()
    if not f then return end
    local ui = UIParent:GetEffectiveScale()
    local L, R, T, B
    local function add(fr)
        if not fr or (fr.GetAlpha and fr:GetAlpha() == 0) then return end
        local l, r, t, b = fr:GetLeft(), fr:GetRight(), fr:GetTop(), fr:GetBottom()
        if not l then return end
        local sc = (fr.GetEffectiveScale and fr or f):GetEffectiveScale() / ui   -- (a texture uses the scale of its frame)
        l, r, t, b = l * sc, r * sc, t * sc, b * sc
        if e.ovIcon then t = b + (r - l) * 1.2 end   -- the micro buttons are far taller than their icon
        L = L and math.min(L, l) or l; R = R and math.max(R, r) or r
        T = T and math.max(T, t) or t; B = B and math.min(B, b) or b
    end
    if not e.ovPrefixes and not e.ovRegions then add(f) end          -- big anchor frames (buffs) are not part of the visible box
    -- a frame much bigger than what it draws (the durability figure): only the named pieces count
    for _, name in ipairs(e.ovRegions or {}) do
        local r = _G[name]
        if r and r.IsShown and r:IsShown() then add(r) end
    end
    if not e.ovPrefixes then
        for _, name in ipairs(e.members or {}) do add(_G[name]) end
    end
    for _, pf in ipairs(e.ovPrefixes or {}) do
        for i = 1, pf[2] do
            local btn = _G[pf[1] .. i]
            if btn and btn:IsShown() then add(btn) end
        end
    end
    if not L then
        -- nothing visible yet: small box at the element's anchor corner
        local sc = f:GetEffectiveScale() / ui
        local r, t = f:GetRight(), f:GetTop()
        if not r then return end
        R, T = r * sc, t * sc
        L, B = R - 60, T - 40
    end
    if (R - L) < 60 then L = R - 60 end
    if (T - B) < 40 and not e.ovIcon then B = T - 40 end
    return L, R, T, B
end
ns.EntryBox = Box

local function Place(o)
    local e = o.entry
    local f = e:Frame()
    if not f then o:Hide() return false end
    o:ClearAllPoints()
    if e.members or e.ovPrefixes or e.ovRegions then
        local L, R, T, B = Box(e)
        if L then
            o:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", L - 2, T + 2)
            o:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", R + 2, B - 2)
            return true
        end
    end
    -- bars whose frame is not the size of their buttons (stance, pet): the overlay hugs the buttons that are shown
    if e.ovFit then
        local ui = UIParent:GetEffectiveScale()
        local L, R, T, B
        for i = 1, e.ovFit[2] do
            local btn = _G[e.ovFit[1] .. i]
            if btn and btn:IsShown() and btn:GetLeft() then
                local sc = btn:GetEffectiveScale() / ui
                local l, r, t, bt = btn:GetLeft() * sc, btn:GetRight() * sc, btn:GetTop() * sc, btn:GetBottom() * sc
                L = L and math.min(L, l) or l; R = R and math.max(R, r) or r
                T = T and math.max(T, t) or t; B = B and math.min(B, bt) or bt
            end
        end
        if L then
            o:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", L - 2, T + 2)
            o:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", R + 2, B - 2)
            return true
        end
    end
    local a, b = f, f
    if e.first then
        a = _G[e.first] or f
        b = _G[e.last or e.first] or f
        -- fewer buttons shown: the overlay ends at the last visible one
        if e.hoverPrefix and e.grid and e.grid.chain then
            local cnt = ns:GetOpt(e, "count")
            if cnt then b = _G[e.hoverPrefix .. cnt] or b end
        end
    end
    local p = e.pad or {}
    local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
    o:SetPoint("TOPLEFT", a, "TOPLEFT", -(p.l or 0) * k - 2, (p.t or 0) * k + 2)
    o:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", (p.r or 0) * k + 2, -(p.b or 0) * k - 2)
    return true
end

local function entry_noOverlay(e) return e.noOverlay end

function ns:RefreshOverlays()
    local s = self.db.settings
    for _, e in ipairs(self.entries) do
        local o = GetOverlay(e)
        if self.editing and self.editVisible and not entry_noOverlay(e) and Place(o) then
            o:Show()
            Style(o)
        else
            o:Hide()
        end
    end
    self:UpdateGrid()
end

-- lightweight: only re-anchor the overlays (used while a scale slider is being dragged)
function ns:PlaceOverlays()
    for _, e in ipairs(self.entries) do
        local o = overlays[e.key]
        if o and o:IsShown() then Place(o) end
    end
end

function ns:SetEditVisible(show)
    self.editVisible = show
    if self.Panel then
        if show then self.Panel.frame:Show() else self.Panel.frame:Hide(); self.Panel:HidePopups() end
    end
    self:RefreshOverlays()
end

function ns:Select(entry)
    self.selected = entry
    -- selecting something that is not part of the group ends the group
    if self.multi and not self.multi[entry] then self.multi = nil end
    for _, o in pairs(overlays) do Style(o) end
    if self.Panel then self.Panel:RefreshSelection() end
end

-- Alt + click: several elements selected at once; dragging any of them moves all of them
function ns:ToggleMulti(entry)
    local m = self.multi
    if not m then
        m = {}
        self.multi = m
        if self.selected and self.selected ~= entry then m[self.selected] = true end
    end
    if m[entry] then
        m[entry] = nil
        if self.selected == entry then self.selected = next(m) end
    else
        m[entry] = true
        self.selected = entry
    end
    if not next(m) then self.multi = nil end
    local n = 0
    for _ in pairs(m) do n = n + 1 end
    if self.multi then self.Print(string.format(L["%d elements selected (Alt + click to add / remove, drag to move them)"], n)) end
    for _, o in pairs(overlays) do Style(o) end
    if self.Panel then self.Panel:RefreshSelection() end
end

--------------------------------------------------------------------------
-- Dragging with snap
--------------------------------------------------------------------------
-- One axis: lo = 1 (left / right) or 3 (bottom / top) of the boxes { left, right, bottom, top }.
-- Returns how far to move the box and the line it lands on. The closest candidate wins: edges and centres of the elements
-- (the ones far away pull much less), edges and centre of the screen, the spacing that two neighbours already have, the middle
-- of a gap; and the grid when nothing else is near.
local NEAR, MAXGAP = 150, 60
local function SnapAxis(box, targets, lo, size)
    local s = ns.db.settings
    local hi, plo = lo + 1, 4 - lo
    local phi = plo + 1
    local a, z = box[lo], box[lo + 1]
    local mid = (a + z) / 2
    local best, off, line
    local function try(d, at, reach)
        local score = abs(d) / reach
        if score <= 1 and (not best or score < best) then best, off, line = score, d, at end
    end
    local dist = s.snapDist
    if s.snap then
        try(-a, 0, dist); try(size - z, size, dist); try(size / 2 - mid, size / 2, dist)
        local row, before, after = {}, nil, nil
        for _, t in ipairs(targets) do
            local ta, tz = t[lo], t[hi]
            local away = math.max(t[plo] - box[phi], box[plo] - t[phi])
            local reach = away <= NEAR and dist or dist * 0.4
            try(ta - a, ta, reach); try(tz - z, tz, reach)
            try(tz - a, tz, reach); try(ta - z, ta, reach)
            try((ta + tz) / 2 - mid, (ta + tz) / 2, reach)
            if away < 0 then   -- side by side with the box
                row[#row + 1] = t
                if tz <= mid then before = math.max(before or tz, tz) end
                if ta >= mid then after = math.min(after or ta, ta) end
            end
        end
        for _, p in ipairs(row) do
            for _, q in ipairs(row) do
                local gap = q[lo] - p[hi]
                if gap > 0 and gap <= MAXGAP then
                    try(q[hi] + gap - a, q[hi] + gap, dist)
                    try(p[lo] - gap - z, p[lo] - gap, dist)
                end
            end
        end
        if before and after then try((before + after) / 2 - mid, (before + after) / 2, dist) end
    end
    if s.gridSnap and not best then
        -- only next to a line: forcing every position onto the grid made the frame jump from line to line
        local step = s.gridSize
        for _, v in ipairs({ a, z }) do
            try(size / 2 + floor((v - size / 2) / step + 0.5) * step - v, nil, math.min(dist, step / 6))
        end
    end
    return off or 0, line
end

local dragFrame = CreateFrame("Frame")

-- puts the dragged element (and its group) at this distance from where it started
local function MoveDragged(dx, dy)
    dx, dy = floor(dx * 2 + 0.5) / 2, floor(dy * 2 + 0.5) / 2
    if dx == Drag.dx and dy == Drag.dy then return end
    Drag.dx, Drag.dy = dx, dy
    ns:PlaceTopLeft(Drag.entry, Drag.sx + dx, Drag.sy + dy)
    for _, g in ipairs(Drag.group or {}) do
        ns:PlaceTopLeft(g.entry, g.x + dx, g.y + dy)
        local go = overlays[g.entry.key]
        if go then Place(go) end
    end
    -- overlay straight from the numbers (no rectangle reads): never one frame behind
    local o, b = overlays[Drag.entry.key], Drag.box
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", b[1] + dx - 2, b[4] + dy + 2)
    o:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", b[2] + dx + 2, b[3] + dy - 2)
end

local function DragUpdate(_, elapsed)
    if not Drag then return end
    local ui = UIParent:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    cx, cy = cx / ui, cy / ui
    local dx, dy, b = cx - Drag.cx, cy - Drag.cy, Drag.box
    local ox, oy, gx, gy = 0, 0, nil, nil
    if not IsShiftKeyDown() then   -- Shift: free movement
        local box = { b[1] + dx, b[2] + dx, b[3] + dy, b[4] + dy }
        ox, gx = SnapAxis(box, Drag.targets, 1, UIParent:GetWidth())
        oy, gy = SnapAxis(box, Drag.targets, 3, UIParent:GetHeight())
    end
    Drag.endX, Drag.endY = dx + ox, dy + oy
    -- the element is always under the cursor; only the pull of the snap is eased
    local k = math.min(1, elapsed * 20)
    Drag.easeX = Drag.easeX + (ox - Drag.easeX) * k
    Drag.easeY = Drag.easeY + (oy - Drag.easeY) * k
    MoveDragged(dx + Drag.easeX, dy + Drag.easeY)
    ShowGuides(gx, gy)
    readout:ClearAllPoints()
    readout:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", cx + 14, cy + 14)
    readout:SetText(string.format("X: %d   Y: %d", Drag.sx + Drag.endX, Drag.sy + Drag.endY))
    readout:Show()
end

-- the box that is seen: the overlay without its border
local function OverlayBox(o)
    if not (o and o:IsShown() and o:GetLeft()) then return end
    return { o:GetLeft() + 2, o:GetRight() - 2, o:GetBottom() + 2, o:GetTop() - 2 }
end

function ns:StartDrag(entry)
    if self:IsLocked(entry) then return end
    if entry.secure and InCombatLockdown() then
        self.Print(L["Cannot move this frame in combat."])
        return
    end
    local f = entry:Frame()
    local box = OverlayBox(overlays[entry.key])
    if not f or not f:GetLeft() or not box then return end
    self:Capture(entry)
    self:Select(entry)
    local ui = UIParent:GetEffectiveScale()
    local es = f:GetEffectiveScale() / ui
    local cx, cy = GetCursorPosition()
    cx, cy = cx / ui, cy / ui
    Drag = { entry = entry, box = box, cx = cx, cy = cy, easeX = 0, easeY = 0, sx = f:GetLeft() * es, sy = f:GetTop() * es, targets = {} }
    if entry.corner then Drag.sx, Drag.sy = box[2], box[4] end   -- (buffs: placed by the top right corner of the visible box)
    -- Alt + click group: remember where each of the others starts
    if self.multi and self.multi[entry] then
        for e2 in pairs(self.multi) do
            local f2 = e2 ~= entry and e2:Frame()
            if f2 and f2:GetLeft() and not self:IsLocked(e2) and not (e2.secure and InCombatLockdown()) then
                local x, y
                if e2.corner then
                    local _, R2, T2 = Box(e2)
                    x, y = R2, T2
                else
                    local es2 = f2:GetEffectiveScale() / ui
                    x, y = f2:GetLeft() * es2, f2:GetTop() * es2
                end
                if x and y then
                    self:Capture(e2)
                    Drag.group = Drag.group or {}
                    Drag.group[#Drag.group + 1] = { entry = e2, x = x, y = y }
                end
            end
        end
    end
    -- what it can snap to: everything that does not move with it
    local moving = { [entry.key] = true }
    for _, g in ipairs(Drag.group or {}) do moving[g.entry.key] = true end
    for _, e in ipairs(self.entries) do
        local b = not moving[e.key] and not (moving[e.attachTo or ""] and self:IsAttached(e)) and OverlayBox(overlays[e.key])
        if b then Drag.targets[#Drag.targets + 1] = b end
    end
    dragFrame:SetScript("OnUpdate", DragUpdate)
end

function ns:StopDrag()
    if not Drag then return end
    dragFrame:SetScript("OnUpdate", nil)
    ShowGuides(nil, nil)
    readout:Hide()
    local e, group = Drag.entry, Drag.group
    if Drag.endX then MoveDragged(Drag.endX, Drag.endY) end   -- released before the pull ended
    Drag = nil
    Place(overlays[e.key])
    self:Touch()
    if e.onMoved then e.onMoved(e) end
    for _, g in ipairs(group or {}) do if g.entry.onMoved then g.entry.onMoved(g.entry) end end
    if self.Panel then self.Panel:Refresh() end
end

--------------------------------------------------------------------------
-- Enter / exit
--------------------------------------------------------------------------
-- what "Discard" goes back to
function ns:TakeSnapshot()
    self.snapshot = { layouts = ns.deepcopy(self.db.layouts), default = self.db.default, clayout = self.cdb.layout,
        presets = ns.deepcopy(self.db.presetLayouts or {}), settings = {} }
    for _, keys in ipairs({ ns.QOL_KEYS, ns.PRIVATE_KEYS }) do
        for _, k in ipairs(keys) do self.snapshot.settings[k] = ns.deepcopy(self.db.settings[k]) end
    end
end

function ns:EnterEdit()
    if self.editing then return end
    self.editing = true
    self.editVisible = true
    self:TakeSnapshot()
    self.dirty = false
    HideUIPanel(GameMenuFrame)
    for _, e in ipairs(self.entries) do self:ApplyAlpha(e) end
    if self.Buffs then self.Buffs:SetPreview(true) end
    if self.Bags and self.Bags.SetPreview then self.Bags:SetPreview(true) end
    if self.MinimapButtons then self.MinimapButtons:SetPreview(true) end
    for _, w in ipairs(self.CastbarList or {}) do w:SetPreview(true) end
    if self.Bank and self.Bank.SetPreview then self.Bank:SetPreview(true) end
    if self.RaidFrames then self.RaidFrames:SetPreview(true) end
    if self.PartyFrames then self.PartyFrames:SetPreview(true) end
    if self.DRTracker then self.DRTracker:SetPreview(true) end
    self.Panel.frame:Show()
    self:RefreshOverlays()
    self.Panel:Refresh()
end

function ns:CloseEdit()
    self.editing = false
    self.snapshot = nil
    self.dirty = false
    self.selected = nil
    self.multi = nil
    if self.Keybind then self.Keybind:Stop() end
    self.Panel.frame:Hide()
    self.Panel:HidePopups()
    if self.Buffs then self.Buffs:SetPreview(false) end
    if self.Bags and self.Bags.SetPreview then self.Bags:SetPreview(false) end
    if self.MinimapButtons then self.MinimapButtons:SetPreview(false) end
    for _, w in ipairs(self.CastbarList or {}) do w:SetPreview(false) end
    if self.Bank and self.Bank.SetPreview then self.Bank:SetPreview(false) end
    if self.RaidFrames then self.RaidFrames:SetPreview(false) end
    if self.PartyFrames then self.PartyFrames:SetPreview(false) end
    if self.DRTracker then self.DRTracker:SetPreview(false) end
    for _, o in pairs(overlays) do o:Hide() end
    ShowGuides(nil, nil)
    grid:Hide()
    for _, e in ipairs(self.entries) do self:ApplyAlpha(e) end
end

function ns:Save()
    self:TakeSnapshot()
    self.dirty = false
    self.Print(L["Changes saved."])
end

-- "Default" never changes: what is edited while it is the active layout is saved as a new layout instead
local function Equal(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    -- an empty table counts as nothing (selecting an element creates one without changing anything)
    local function Empty(v) return type(v) == "table" and next(v) == nil end
    for k, v in pairs(a) do
        if b[k] == nil then
            if not Empty(v) then return false end
        elseif not Equal(v, b[k]) then
            return false
        end
    end
    for k, v in pairs(b) do if a[k] == nil and not Empty(v) then return false end end
    return true
end

-- is the active layout one of the protected ones, and was it changed since the edit mode opened?
function ns:DefaultModified()
    local cur = self:ActiveName()
    if not self.snapshot or not ns:IsProtected(cur) then return false end
    local base, now = self.snapshot.layouts[cur], self.db.layouts[cur]
    return base ~= nil and now ~= nil and not Equal(now, base)
end

-- the edited layout becomes the layout `name`; the protected one goes back to what it was when the edit mode was opened
function ns:SplitDefault(name)
    name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return false, L["Invalid name."] end
    if self.db.layouts[name] then return false, L["A layout with that name already exists."] end
    local cur = self:ActiveName()
    self.db.layouts[name] = ns.deepcopy(self.db.layouts[cur])
    self.db.layouts[cur] = ns.deepcopy(self.snapshot.layouts[cur])
    self.cdb.layout = name
    self.Print(string.format(L["%s cannot be changed: your changes were saved as the layout \"%s\"."], cur, name))
    return true
end

-- Save (and close) from the edit mode: a modified Default asks for the name of the layout that will keep the changes
function ns:SaveAndClose()
    if self:DefaultModified() then
        StaticPopup_Show("EML_SAVEASNEW", self:ActiveName())
        return
    end
    self:Save()
    self:CloseEdit()
end

-- the same without asking (a fight started): the name is chosen here
function ns:SaveAndCloseAuto()
    if self:DefaultModified() then
        local name, n = L["My layout"], 1
        while self.db.layouts[name] do n = n + 1; name = L["My layout"] .. " " .. n end
        self:SplitDefault(name)
    end
    self:Save()
    self:CloseEdit()
end

StaticPopupDialogs["EML_SAVEASNEW"] = {
    text = L["%s cannot be changed. Name for the new layout that keeps your changes:"],
    button1 = L["Save"], button2 = CANCEL,
    hasEditBox = 1, maxLetters = 24, timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnShow = function(self)
        local name, n = L["My layout"], 1
        while ns.db.layouts[name] do n = n + 1; name = L["My layout"] .. " " .. n end
        self.editBox:SetText(name); self.editBox:HighlightText(); self.editBox:SetFocus()
    end,
    OnAccept = function(self)
        local ok, err = ns:SplitDefault(self.editBox:GetText())
        if ok then
            ns:Save(); ns:CloseEdit()
            if ns.Panel and ns.Panel.Refresh then ns.Panel:Refresh() end
        else
            ns.Print(err)
            StaticPopup_Show("EML_SAVEASNEW", ns:ActiveName())
        end
    end,
    EditBoxOnEnterPressed = function(self)
        local parent = self:GetParent()
        local ok, err = ns:SplitDefault(self:GetText())
        parent:Hide()
        if ok then
            ns:Save(); ns:CloseEdit()
            if ns.Panel and ns.Panel.Refresh then ns.Panel:Refresh() end
        else
            ns.Print(err)
            StaticPopup_Show("EML_SAVEASNEW", ns:ActiveName())
        end
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
}

function ns:Revert()
    if not self.snapshot then return end
    self:ChangeActive(function()
        local layouts = ns.deepcopy(self.snapshot.layouts)
        -- (the Compact Raid Frames settings are not edited here: the ones saved meanwhile stay)
        for name, lay in pairs(layouts) do
            local now = self.db.layouts[name]
            if now then lay.compactProfile = now.compactProfile end
        end
        self.db.layouts = layouts
        -- the protected copies of the presets: the ones deleted meanwhile are back, the ones that are gone free their name
        local presets = self.db.presetLayouts or {}
        for name in pairs(self.snapshot.presets) do presets[name] = true end
        for name in pairs(presets) do if not layouts[name] then presets[name] = nil end end
        self.db.presetLayouts = presets
        self.db.default = self.snapshot.default
        self.cdb.layout = self.snapshot.clayout
        for _, keys in ipairs({ ns.QOL_KEYS, ns.PRIVATE_KEYS }) do
            for _, k in ipairs(keys) do self.db.settings[k] = ns.deepcopy(self.snapshot.settings[k]) end
        end
    end)
    self:ApplyCamera()
    self:SetClearCombatLog(self.db.settings.clearCombatLog)
    self:RefreshPvpSwitches()
    self.dirty = false
end

StaticPopupDialogs["EML_UNSAVED"] = {
    text = L["You have unsaved changes."],
    button1 = L["Save"],
    button2 = L["Discard"],
    OnAccept = function() ns:SaveAndClose() end,
    OnCancel = function(self, data, reason)
        if reason ~= "override" then ns:Revert(); ns:CloseEdit() end
    end,
    timeout = 0, whileDead = 1, hideOnEscape = 0,
}

function ns:RequestClose()
    if self.dirty then StaticPopup_Show("EML_UNSAVED") else self:CloseEdit() end
end

function ns:Toggle()
    if self.editing then self:RequestClose() else self:EnterEdit() end
end

-- keep overlays glued after combat state changes
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("MODIFIER_STATE_CHANGED")
ev:SetScript("OnEvent", function(_, event)
    if ns.editing and event == "PLAYER_REGEN_DISABLED" then
        -- a fight starts: the secure frames cannot be changed from now on, so the editor is closed (what was done is kept)
        ns.Print(L["Combat started: the edit mode was closed and the changes kept."])
        ns:StopDrag()
        ns:SaveAndCloseAuto()
        return
    end
    if ns.editing then for _, o in pairs(overlays) do Style(o) end end
end)

function ns:RestyleOverlays()
    for _, o in pairs(overlays) do Style(o) end
end
