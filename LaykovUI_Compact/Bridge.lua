-- BigDebuffs hooks the compact frames when it hears that "CompactRaidFrame" has loaded: this copy tells it
local bd = _G.BigDebuffs
if bd and bd.ADDON_LOADED and not _G.EML_CompactBridged and not IsAddOnLoaded("CompactRaidFrame") then
	_G.EML_CompactBridged = true
	pcall(bd.ADDON_LOADED, bd, "ADDON_LOADED", "CompactRaidFrame")
end
