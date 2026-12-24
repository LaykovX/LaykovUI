"""Options panel of Laykov_Sarena and the features repaired for 3.3.5a. Run: py tests/arena_options.py (needs lupa)."""
import re
from pathlib import Path

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).parent.parent / "Laykov_Sarena"


def read(name):
    return (ROOT / name).read_text(encoding="utf-8-sig")


def block(src, start, end):
    i = src.index(start)
    return src[i:src.index(end, i) + len(end)]


# enough of the client to load every file of the addon and build the options
STUBS = r'''
local anyM={}
function ANY(n) return setmetatable({_n=n},anyM) end
anyM.__index=setmetatable({GetFont=function() return "f",12,"" end,GetWidth=function() return 10 end,GetHeight=function() return 10 end,IsShown=function() return false end,GetScale=function() return 1 end,GetFrameLevel=function() return 1 end,GetCooldownTimes=function() return 0,0 end},{__index=function(t,k) if type(k)=="string" and k:find("^[A-Z]") then local v=function() return ANY(k) end; rawset(t,k,v); return v end end})
local function b2(f) return function(a,b) local r,p=0,1 for i=0,31 do local x,y=a%2,b%2 if f(x,y) then r=r+p end a,b,p=(a-x)/2,(b-y)/2,p*2 end return r end end
bit={band=b2(function(x,y) return x==1 and y==1 end),bor=b2(function(x,y) return x==1 or y==1 end),bxor=b2(function(x,y) return x~=y end),lshift=function(a,n) return a*2^n%2^32 end,rshift=function(a,n) return math.floor(a/2^n) end,bnot=function(a) return 2^32-1-a end}
Mixin=function(o,...) for _,m in ipairs{...} do for k,v in pairs(m) do o[k]=v end end return o end
anyM.__call=function() return ANY("c") end
anyM.__concat=function() return "" end
function CreateFrame(_,n) local f=ANY(n); if n then _G[n]=f end return f end
UIParent=ANY() WorldFrame=ANY() GameTooltip=ANY() SlashCmdList={} StaticPopupDialogs={} UISpecialFrames={}
function hooksecurefunc() end function GetLocale() return "enUS" end function UnitClass() return "Priest","PRIEST",5 end
function GetBuildInfo() return "3.3.5","12340","",30300 end function GetSpellInfo(id) return "Spell"..tostring(id),"","Interface\\Icons\\x",0,0,30 end
function GetSpellTexture() return "x" end function GetTime() return 0 end function InCombatLockdown() return false end function GetCVar() return "1" end
function UnitRace() return "Human","Human" end function UnitFactionGroup() return "Alliance","Alliance" end function UnitName() return "x" end function GetRealmName() return "r" end
function GetAddOnInfo() end function IsAddOnLoaded() return false end function GetAddOnMetadata() return "v" end function EnableAddOn() end DisableAddOn=EnableAddOn
function UnitExists() end function UnitGUID() end function GetNumRaidMembers() return 0 end GetNumPartyMembers=GetNumRaidMembers function IsInInstance() end function UnitLevel() return 80 end
RAID_CLASS_COLORS={} CLASS_ICON_TCOORDS={} LOCALIZED_CLASS_NAMES_MALE={}
for _,c in ipairs{"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","DEATHKNIGHT","SHAMAN","MAGE","WARLOCK","DRUID"} do RAID_CLASS_COLORS[c]={r=1,g=1,b=1} LOCALIZED_CLASS_NAMES_MALE[c]=c CLASS_ICON_TCOORDS[c]={0,1,0,1} end
CLASS_SORT_ORDER={"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","DEATHKNIGHT","SHAMAN","MAGE","WARLOCK","DRUID"}
CreateFont=function(n) local f=ANY(n) _G[n]=f return f end CreateColor=function(r,g,b,a) return {r=r,g=g,b=b,a=a,WrapTextInColorCode=function(_,x) return x end,GetRGB=function() return r,g,b end} end STANDARD_TEXT_FONT="f" C_Timer={After=function() end,NewTicker=function() return ANY() end,NewTimer=function() return ANY() end}
wipe=function(t) for k in pairs(t) do t[k]=nil end return t end tinsert=table.insert strsplit=function() return "" end floor=math.floor min=math.min max=math.max strlower=string.lower format=string.format
function geterrorhandler() return print end strmatch=string.match tremove=table.remove unpack=unpack date=os.date time=os.time debugstack=function() return "" end issecurevariable=function() end securecall=function(f,...) return f(...) end
function LoadAddOn() end SOUNDKIT=ANY() C_AddOns={IsAddOnLoaded=function() return false end,GetAddOnMetadata=function() return "v" end}
function geterrors() end function UnitAura() end
function runf(s,n) local f,e=loadstring(s,"@"..n) if not f then return "COMPILE "..e end local ok,er=pcall(f,"Laykov_Sarena",{}) if not ok then return er end end
'''

lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(STUBS)
g = lua.globals()


def load(path):
    # (the widget library and the two windows built on it need a real client)
    if any(x in path.as_posix() for x in ("AceGUI", "AceConfig-3.0", "SettingsSearch", "IntroPopup")):
        return
    if path.suffix == ".xml":
        for name in re.findall(r'file="([^"]+)"', path.read_text(encoding="utf-8")):
            load(path.parent / name.replace("\\", "/"))
        return
    assert path.exists(), f"{path.name} is in the load list but does not exist"
    err = g.runf(path.read_text(encoding="utf-8-sig"), path.name)
    assert not err, f"{path.name}: {err}"


load(ROOT / "sArena_335.xml")

# 1. the panel: pages in order, no raw text keys, nothing that is never shown
lua.execute(r'''
sArena = setmetatable({ db = { profile = sArenaMixin.defaultSettings.profile, global = {} } }, { __index = sArenaMixin })
sArenaMixin.db, sArena_ReloadedDB = sArena.db, {}
function sArenaMixin:AddSettingsSearchOptions() end   -- (SettingsSearch.lua is not loaded here)
sArenaMixin.BuildOptionsTable(sArena)
problems, count = {}, 0
local function value(v)
    if type(v) ~= "function" then return v end
    local ok, r = pcall(v, { handler = sArena })
    return ok and r or nil
end
local function walk(args, path)
    for key, o in pairs(args) do
        local where = path .. "/" .. key
        count = count + 1
        if o.hidden == true and not key:find("[cC]lique") then   -- (shown when Clique is loaded)
            problems[#problems + 1] = where .. " is never shown"
        end
        for _, field in ipairs({ "name", "desc" }) do
            local text = value(o[field])
            if type(text) == "string" and text:find("^[A-Z]%a+_%w+$") then problems[#problems + 1] = where .. " has no text: " .. text end
        end
        if o.type == "group" and not next(o.args) and key ~= "layoutSettingsGroup" then   -- (filled when a layout is chosen)
            problems[#problems + 1] = where .. " is empty"
        end
        if o.args then walk(o.args, where) end
    end
end
local options = sArena.optionsTable or sArenaMixin.optionsTable
walk(options.args, "")
walk(sArenaMixin.GetLayoutOptionsTable(sArena, "Laykov"), "layout")
pages = {}
for key, o in pairs(options.args.globalSettingsGroup.args) do pages[#pages + 1] = { key, o.order } end
table.sort(pages, function(a, b) return a[2] < b[2] end)
for i, p in ipairs(pages) do pages[i] = p[1] end
pages = table.concat(pages, " ")
''')
assert not list(g.problems.values()), "\n".join(g.problems.values())
assert g.count > 300, g.count
assert g.pages == ("framesGroup classIconGroup cooldownsGroup trinketsGroup racialGroup drGroup auraHighlightGroup "
                   "rangeCheckGroup petFramesGroup clickActionsGroup miscGroup"), g.pages

# 2. the player's spec: the tree with the most points
lua.execute(r'''
points = { 0, 0, 0 }
function GetNumTalentTabs() return 3 end
function GetActiveTalentGroup() return 1 end
function GetTalentTabInfo(tab) return "Tree" .. tab, "icon", points[tab] end
function UnitClass() return "Mage", "MAGE" end
assert(C_SpecializationInfo.GetSpecialization() == nil, "no talents, no spec")
points = { 20, 0, 51 }
local tab = C_SpecializationInfo.GetSpecialization()
local id, name = C_SpecializationInfo.GetSpecializationInfo(tab)
assert(tab == 3 and id == 64 and name == "Tree3", "frost mage")
''')

# 3. range check: 1 in range, 0 out of range, nil (not castable on that unit) counts as in range
lua.execute(r'''
local answer
function GetSpellInfo(x) return x == 118 and "Polymorph" or type(x) == "string" and x or nil end
function IsPlayerSpell() return true end
function UnitExists() return true end
function IsSpellInRange(spell, unit) assert(spell == "Polymorph" and unit == "arena1") return answer end
local function icon() return { hasAtlas = true, Show = function(s) s.on = true end, Hide = function(s) s.on = false end, SetShown = function(s, v) s.on = v end } end
local f = { WidgetOverlay = { inRangeIcon = icon(), notInRangeIcon = icon() } }
local function check() sArenaMixin.UpdateRangeCheck(sArenaMixin, f, "arena1", 118, true, false) return f.notInRange, f.WidgetOverlay.inRangeIcon.on, f.WidgetOverlay.notInRangeIcon.on end
local out, inOn, outOn
answer = 1; out, inOn, outOn = check(); assert(not out and inOn and not outOn, "in range")
answer = 0; out, inOn, outOn = check(); assert(out and not inOn and outOn, "out of range")
answer = nil; out, inOn, outOn = check(); assert(not out and not inOn and not outOn, "unknown")
-- profiles of older versions hold Retail icon names
local atlas = sArenaMixin.GetRangeCheckAtlas(sArenaMixin, { notInRangeAtlas = "common-icon-redx" }, true)
assert(atlas:find("ReadyCheck%-NotReady"), atlas)
assert(sArenaMixin.GetRangeCheckAtlas(sArenaMixin, { inRangeAtlas = "" }, false) == "", "no icon stays no icon")
''')

# 4. bars that fill from the right
compat = read("Compat335.lua")
lua.execute(r'''
local Tex = {}
Tex.__index = function(_, k) return Tex[k] or function() end end
function Tex:SetAlpha(a) self.alpha = a end
function Tex:SetWidth(w) self.w = w end
function Tex:SetTexCoord(l, r) self.l, self.r = l, r end
function Tex:Show() self.on = true end
function Tex:Hide() self.on = false end
function Tex:GetTexture() return "bar" end
function Tex:GetDrawLayer() return "ARTWORK" end
Bar = {}
Bar.__index = Bar
function Bar:Hide() end
function Bar:HookScript(_, f) self.resized = f end
function Bar:CreateTexture() return setmetatable({}, Tex) end
function Bar:GetStatusBarTexture() return self.fill end
function Bar:SetStatusBarTexture() self.fill = self.fill or setmetatable({ alpha = 1 }, Tex) end
function Bar:SetStatusBarColor(r, g, b, a) self.c = { r, g, b, a }; if self.fill then self.fill.alpha = a or 1 end end
function Bar:GetStatusBarColor() local c = self.c or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
function Bar:SetMinMaxValues(a, b) self.min, self.max = a, b end
function Bar:GetMinMaxValues() return self.min or 0, self.max or 1 end
function Bar:SetValue(v) self.v = v end
function Bar:GetValue() return self.v or 0 end
function Bar:GetWidth() return self.width or 200 end
CreateFrame = function() return setmetatable({}, Bar) end
ScopedIdx = function() return Bar end
''')
lua.execute(block(compat[compat.index("SetStatusBarTexture reinicia el color"):], "do\n    local probe", "\nend\n"))
lua.execute(r'''
local b = setmetatable({}, Bar)
b:SetStatusBarTexture("x"); b:SetMinMaxValues(0, 100); b:SetValue(25)
assert(b._sArenaReverseTex == nil and b.fill.alpha == 1, "normal bars are not touched")
b:SetReverseFill(true)
local copy = b._sArenaReverseTex
assert(copy.on and copy.w == 50 and copy.l == 0.75 and b.fill.alpha == 0, "a quarter, from the right")
b:SetValue(100); assert(copy.w == 200, "follows the value")
b:SetStatusBarColor(1, 0, 0, 1); assert(b.fill.alpha == 0, "a new colour does not bring the real fill back")
b.width = 100; b.resized(b); assert(copy.w == 100, "follows the size")
b:SetValue(0); assert(not copy.on, "empty")
b:SetValue(50); b:SetReverseFill(false)
assert(not copy.on and b.fill.alpha == 1, "back to normal")
''')

# 5. cooldown numbers: decimals only below the threshold of the options, never "0"
lua.execute("fmt = (function() " + block(compat, "local function format_time", "\n            end\n") + " return format_time end)()")
for seconds, threshold, text in ((4.26, 5, "4.3"), (5.9, 5, "5"), (4.26, 0, "4"), (0.4, 0, "1"), (9.5, 10, "9.5"), (75, 5, "1m")):
    assert g.fmt(seconds, threshold) == text, (seconds, threshold, g.fmt(seconds, threshold))

# 6. cast bar timer: remaining time of casts and channels, empty when the cast ends
frames = read("Frames335.lua")
lua.execute(block(frames, "local function CastBar_Finish(self)", "\nend\n").replace("local ", "", 1))
lua.execute(block(frames, "local function CastBar_OnUpdate(self, elapsed)", "\nend\n").replace("local ", "", 1))
lua.execute(r'''
local none = function() end
local function bar(t)
    t.SetValue, t.GetWidth, t.Spark = none, function() return 100 end, { SetPoint = none, Hide = none }
    t.TimerText = { SetText = function(s, v) s.v = v end, SetFormattedText = function(s, ...) s.v = string.format(...) end }
    return t
end
local cast = bar({ casting = true, value = 0.5, maxValue = 2 })
CastBar_OnUpdate(cast, 0.5); assert(cast.TimerText.v == "1.0", cast.TimerText.v)
CastBar_OnUpdate(cast, 1.5); assert(cast.TimerText.v == "", "finished")
local channel = bar({ channeling = true, value = 3, maxValue = 5 })
CastBar_OnUpdate(channel, 0.5); assert(channel.TimerText.v == "2.5", channel.TimerText.v)
''')

# 7. every texture of the addon that the code names is in the folder
for path in ROOT.rglob("*.lua"):
    for name in re.findall(r"Laykov_Sarena(?:\\+|/)Textures(?:\\+|/)([\w .-]+)", path.read_text(encoding="utf-8-sig")):
        assert any((ROOT / "Textures" / (name + ext)).exists() for ext in ("", ".tga", ".blp")), (path.name, name)

print("arena options: ok")
