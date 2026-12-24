local IsInRaid = IsInRaid
local IsInGroup = IsInGroup
local UnitExists = UnitExists
local InCombatLockdown = InCombatLockdown
local PartyMemberBackground = PartyMemberBackground
local IsActiveBattlefieldArena = IsActiveBattlefieldArena

-- The stock party frames are hidden by a hidden parent. Their events and fields are never touched: Blizzard's code reads
-- them on every event, and one value written by an addon gets its Show / SetPoint / SetAttribute calls blocked in combat.
local Hider = CreateFrame("Frame", nil, UIParent)
Hider:SetAllPoints(UIParent)
Hider:Hide()
local Strata, Level = {}, {}   -- (SetParent changes both)
for i=1,4 do
	local Frame = _G["PartyMemberFrame"..i]
	Strata[i], Level[i] = Frame:GetFrameStrata(), Frame:GetFrameLevel()
end

local PARTY_FRAME_DISPLAY = "party"

function GetDisplayedAllyFrames()
	local UseCompact = CUF_CVar:GetCVarBool("useCompactPartyFrames")

	if ( not UseCompact and IsActiveBattlefieldArena() ) then
		return "party"
	else
		local Grouped = IsInGroup()
		if ( Grouped ) then
			if ( UseCompact or IsInRaid() ) then
				return "raid"
			end
			return "party"
		end
	end
end

function RaidOptionsFrame_UpdatePartyFrames()
	if ( not InCombatLockdown() ) then
		-- LaykovUI has the compact frames switched off: the stock party frames stay
		local Display = EML_CompactOff and "party" or GetDisplayedAllyFrames()

		if ( Display and PARTY_FRAME_DISPLAY ~= Display ) then
			local DisplayRaid = Display == "raid"

			PartyMemberBackground:SetAlpha(DisplayRaid and 0 or 1)

			for i=1,4 do
				local Frame = _G["PartyMemberFrame"..i]
				if ( DisplayRaid ) then
					Frame:SetParent(Hider)
				elseif ( Frame:GetParent() == Hider ) then
					Frame:SetParent(UIParent)
					Frame:SetFrameStrata(Strata[i])
					Frame:SetFrameLevel(Level[i])
				end
			end

			PARTY_FRAME_DISPLAY = Display
		end
	end
end

-- OmniCD asks IsAddOnLoaded("CompactRaidFrame") to know whether Blizzard's compact frames exist. The global IsAddOnLoaded is
-- never replaced (an addon-written global taints every secure caller): OmniCD's own question is answered instead.
local function PatchOmniCD()
	local E = _G.OmniCD and _G.OmniCD[1]
	if E and type(E.IsBlizzardCUFLoaded) == "function" and not E.EML_Patched then
		E.EML_Patched = true
		local orig = E.IsBlizzardCUFLoaded
		E.IsBlizzardCUFLoaded = function(...) return orig(...) or IsAddOnLoaded("Laykov_Frames") end
	end
end
if not IsAddOnLoaded("CompactRaidFrame") then
	PatchOmniCD()
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:RegisterEvent("PLAYER_LOGIN")
	f:SetScript("OnEvent", function() PatchOmniCD() end)
end

-- the compact frame templates call PropagateTooltipMouseClick; !!!ClassicAPI names it PropagateTooltipMouseClicks
if not PropagateTooltipMouseClick then
	function PropagateTooltipMouseClick(self)
		if PropagateTooltipMouseClicks then return PropagateTooltipMouseClicks(self) end
	end
end
