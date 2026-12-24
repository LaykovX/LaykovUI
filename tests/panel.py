"""The edit mode panel (LaykovUI Panel): every page builds, every option is on one page, nothing overlaps. Run: py tests/panel.py (needs lupa)."""
import re
from pathlib import Path

from lupa.lua51 import LuaRuntime

ui = Path(__file__).parent.parent / "LaykovUI"
read = lambda name: (ui / name).read_text(encoding="utf-8")
lua = LuaRuntime()
lua.execute(r'''
local M = {}
local function New(parent, kind, name)
    local f = setmetatable({ parent = parent, kind = kind, name = name, shown = true, scripts = {}, w = 0, h = 0 }, M)
    if name then
        _G[name] = f
        if kind == "CheckButton" or kind == "Slider" then
            for _, s in ipairs({ "Text", "Low", "High" }) do _G[name .. s] = New(f, "FontString") end
        end
    end
    if parent then parent.kids = rawget(parent, "kids") or {}; parent.kids[#parent.kids + 1] = f end
    return f
end
M.__index = function(_, k)
    if M[k] then return M[k] end
    if type(k) == "string" and k:find("^[A-Z]") then return function() end end
end
function M:CreateFontString() return New(self, "FontString") end
function M:CreateTexture() return New(self, "Texture") end
function M:GetName() return self.name end
function M:Show() self.shown = true end
function M:Hide() self.shown = false end
function M:IsShown() return self.shown end
function M:SetText(t) self.text = t end   -- (stock buttons)
function M:GetText() return rawget(self, "text") or "" end
function M:SetSize(w, h) self.w, self.h = w, h end
function M:SetWidth(w) self.w = w end
function M:SetHeight(h) self.h = h end
function M:GetWidth() return self.w end
function M:GetHeight() return self.h end
function M:GetStringWidth() return 10 end
function M:GetFont() return "f", 12, "" end
function M:GetFontString() return New(nil, "FontString") end
function M:GetValue() return 1 end
function M:GetMinMaxValues() return 0, 1 end
function M:GetFrameLevel() return 1 end
function M:GetEffectiveScale() return 1 end
function M:HasFocus() return false end
function M:SetScript(e, fn) self.scripts[e] = fn end
function M:HookScript() end
function M:ClearAllPoints() self.at = nil end
function M:SetPoint(p, a, b, c, d)
    if type(a) == "number" then self.at = { a, b } elseif type(c) == "number" and p == "TOPLEFT" and b == "TOPLEFT" then self.at = { c, d } end
end
function M:GetChildren() return unpack(rawget(self, "kids") or {}) end
function CreateFrame(kind, name, parent) return New(parent, kind, name) end
UIParent = New(); GameTooltip = New()
UISpecialFrames, StaticPopupDialogs, tinsert = {}, {}, table.insert
function GetLocale() return "enUS" end
function GetAddOnInfo() end
function GetCVar() return "1" end
function InCombatLockdown() return false end
function GetItemIcon() end
function hooksecurefunc() end
ns = {}
function load(s, name) assert(loadstring(s, name))("LaykovUI", ns) end
''')
lua.globals().load(read("Locale.lua"), "Locale")
lua.execute(r'''
local any = setmetatable({}, { __index = function() return function() end end })
local frames = function(mode) return setmetatable({ mode = mode, HasHealComm = function() return heal end }, { __index = function() return function() end end }) end
local lay = { qol = setmetatable({}, { __index = function() return 1 end }), skin = {}, raid = setmetatable({}, { __index = function(_, k) if k:find("Color") and k ~= "nameClassColor" and k ~= "bgClassColor" then return end return k ~= "where" and 1 or nil end }) }
lay.party = lay.raid
ns.db = { default = "Default", layouts = { Default = lay }, settings = setmetatable({ overlayAlpha = 1, gridSize = 30, sellList = { [35] = "Bent Staff" } }, {}) }
ns.groupOrder = { "Bars" }
ns.entries = { { key = "mainbar", group = "Bars", label = "Main" }, { key = "chatedit", group = "Bars", label = "Chat" } }
ns.entryByKey = { mainbar = ns.entries[1], chatedit = ns.entries[2] }
ns.overlays, ns.PROTECTED, ns.TextFormats = {}, {}, {}
ns.RaidFrames, ns.PartyFrames = frames("raid"), frames("party")
for _, k in ipairs({ "UnitFrames", "ActionBars", "KeyPress", "Mail", "Bags", "MinimapButtons", "IDTip", "DispelBuff", "ChatTools", "Windows", "DRTracker", "Keybind", "Vendor", "ItemLevel" }) do ns[k] = any end
function ns:Layout() return lay end
function ns:LayoutNames() return { "Default" } end
function ns:ActiveName() return "Default" end
function ns:IsHidden() return false end
function ns:FD() return {} end
function ns:GetOpt() end
function ns.fill() end
''')
lua.globals().load(read("Panel.lua"), "Panel")
lua.execute(r'''
local P = ns.Panel
P:Init(); P:Refresh()

local function visible(f) while f do if not f.shown then return false end f = f.parent end return true end
local HEIGHT = { CheckButton = 22, Slider = 16 }
-- the options of a page, and that no two of them share the same place
local function options(parent, out)
    local here = {}
    for _, k in ipairs(rawget(parent, "kids") or {}) do
        if k.shown then
            if HEIGHT[k.kind] then
                out[k] = true
                if k.at then
                    for _, o in ipairs(here) do
                        local dy = abs(o.at[2] - k.at[2])
                        local upper = o.at[2] > k.at[2] and o or k
                        assert(dy >= HEIGHT[upper.kind] or abs(o.at[1] - k.at[1]) >= 60, "overlap: " .. tostring(_G[k.name .. "Text"].text) .. " / " .. tostring(_G[o.name .. "Text"].text))
                    end
                    here[#here + 1] = k
                end
            end
            options(k, out)
        end
    end
    return out
end
abs = math.abs
local seen, pages = {}, 0
for i = 1, 13 do
    P:ShowView(i)
    pages = pages + 1
    for o in pairs(options(P.frame, {})) do seen[o] = (seen[o] or 0) + 1 end
end
for name, w in pairs(P.qol) do
    if w.kind == "CheckButton" or w.kind == "Slider" then assert(seen[w] == 1, name .. " is on " .. tostring(seen[w]) .. " pages") end
end
for _, t in ipairs({ P.top, P.p4 }) do
    for name, w in pairs(t) do
        if HEIGHT[w.kind] then assert(seen[w] == 1, name .. " is on " .. tostring(seen[w]) .. " pages") end
    end
end

-- raid page: the other sections start folded and open with a click; every raid option is reachable
local store = ns.db.settings.collapsed
assert(store.rfInit and store["rf_Health"] and not store["rf_Layout"])
local function count() local n = 0; for _ in pairs(options(P.pg3, {})) do n = n + 1 end return n end
P:ShowView(8)
local before = count()
for k in pairs(store) do if k:find("^rf_") then store[k] = nil end end
P:ShowView(8)
assert(count() > before + 20, "the folded sections open: " .. before .. " -> " .. count())

-- element window: only what applies is shown, and the window grows with it
local function names()
    local t = {}
    for w in pairs(options(P.pop, {})) do t[(_G[w.name .. "Text"].text or ""):gsub(":.*", "")] = true end
    return t
end
local bar = { key = "b", label = "Bar", Frame = function() end, options = {
    { key = "count", type = "slider", label = "Buttons", min = 1, max = 12, step = 1, default = 12, fmt = "%d" },
    { key = "mouseoverOnly", type = "check", label = "x", default = false } } }
local cast = { key = "c", label = "Cast", noAlpha = true, Frame = function() end, options = {
    { key = "quartz", type = "check", label = "Quartz", default = false },
    { key = "lag", needs = "quartz", type = "check", label = "Lag", default = true },
    { key = "lagMs", needs = "lag", type = "check", label = "Ms", default = true } } }
local fd, opt = {}, { quartz = false, lag = true, lagMs = true, count = 12 }
function ns:FD() return fd end
function ns:GetOpt(_, k) return opt[k] end
P.pop:Show()
ns.selected = bar; P:RefreshSelection()
local n, h = names(), P.pop:GetHeight()
assert(n.Buttons and n.Opacity and n["Fade out when idle"] and n["Fade until mouseover"] and not n["Faded opacity"])
fd.fade = true; P:RefreshSelection(); n = names()
assert(n["Faded opacity"] and n["Stay visible in combat"] and P.pop:GetHeight() > h)
opt.mouseoverOnly = true; P:RefreshSelection(); n = names()
assert(n["Fade until mouseover"] and not n["Fade out when idle"] and not n["Faded opacity"])
ns.selected = cast; P:RefreshSelection(); n = names()
assert(n.Quartz and not n.Lag and not n.Ms and not n.Opacity and not n["Fade until mouseover"])
opt.quartz = true; P:RefreshSelection(); n = names()
assert(n.Lag and n.Ms)
opt.lag = false; P:RefreshSelection(); n = names()
assert(n.Lag and not n.Ms)
cast.forceOpts = { quartz = true, lag = false }; P:RefreshSelection(); n = names()
assert(not n.Quartz and not n.Lag)
print(before .. " -> " .. count() .. " raid options")
''')
print("ok")
