local ADDON, ns = ...

-- Movable game windows (Misc > "Move the spellbook, character and talent windows"): dragged by the title bar. The game still opens
-- and closes them; it anchors them again every time, so the saved position is put back right after.
local W = {}
ns.Windows = W
ns:RegisterModule(W)

local NAMES = { "SpellBookFrame", "CharacterFrame", "PlayerTalentFrame" }   -- (the talents exist once Blizzard_TalentUI is loaded)
local handles = {}
local busy, moving

-- the spellbook holds protected buttons: it cannot be touched in combat
local function Blocked(f) return InCombatLockdown() and f:IsProtected() end

local function Place(f)
    local s = ns.db.settings
    local p = s.moveWindows and s.windowPos and s.windowPos[f:GetName()]
    if not p or busy or moving == f or Blocked(f) then return end
    busy = true
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
    busy = false
end

local function Stop()
    local f = moving
    if not f then return end
    f:StopMovingOrSizing()
    f:SetUserPlaced(false)   -- the position is ours, not the client's layout cache
    local s = ns.db.settings
    s.windowPos = s.windowPos or {}
    s.windowPos[f:GetName()] = { f:GetLeft(), f:GetTop() }
    moving = nil
    Place(f)
end

local function Setup(f)
    local h = CreateFrame("Frame", nil, f)
    h:SetPoint("TOPLEFT", 72, -12)
    h:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -62, -36)
    h:SetFrameLevel(f:GetFrameLevel() + 10)   -- above the pages of the window, which take the mouse too
    h:EnableMouse(true)
    h:RegisterForDrag("LeftButton")
    h:SetScript("OnDragStart", function()
        if Blocked(f) then return end
        moving = f
        f:StartMoving()
    end)
    h:SetScript("OnDragStop", Stop)
    h:SetScript("OnHide", Stop)   -- closed with the button still down
    f:SetMovable(true)
    f:SetClampRectInsets(10, -30, -10, 70)   -- the empty margins of the window art may leave the screen
    hooksecurefunc(f, "SetPoint", Place)
    handles[f] = h
end

function W:Apply()
    local on = ns.db.settings.moveWindows
    for _, name in ipairs(NAMES) do
        local f = _G[name]
        if f and not Blocked(f) and (on or handles[f]) then
            if not handles[f] then Setup(f) end
            f:SetClampedToScreen(on and true or false)
            if on then handles[f]:Show() else handles[f]:Hide() end
            Place(f)
        end
    end
end

function W:SetEnabled(on)
    ns.db.settings.moveWindows = on and true or false
    ns:Touch()
    self:Apply()
    if not on and not InCombatLockdown() then UpdateUIPanelPositions() end   -- back to the game's places
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event, name)
    if event == "PLAYER_REGEN_DISABLED" then
        Stop()
    elseif ns.ready and (event == "PLAYER_REGEN_ENABLED" or name == "Blizzard_TalentUI") then
        W:Apply()
    end
end)
