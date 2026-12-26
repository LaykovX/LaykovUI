local ADDON, ns = ...
local L = ns.L
local floor = math.floor

-- Safe, own serializer (no loadstring on user input).
local function ser(v, out)
    local tv = type(v)
    if tv == "string" then
        out[#out + 1] = "s" .. #v .. ":" .. v
    elseif tv == "number" then
        out[#out + 1] = "n" .. string.format("%.10g", v) .. ";"
    elseif tv == "boolean" then
        out[#out + 1] = v and "T" or "F"
    elseif tv == "table" then
        out[#out + 1] = "{"
        for k, val in pairs(v) do
            if type(k) ~= "table" and type(val) ~= "function" and type(val) ~= "userdata" then
                ser(k, out)
                ser(val, out)
            end
        end
        out[#out + 1] = "}"
    end
end

local function parse(s, i, depth)
    if depth > 12 then error("depth") end
    local c = s:sub(i, i)
    if c == "s" then
        local colon = s:find(":", i, true)
        local len = colon and tonumber(s:sub(i + 1, colon - 1))
        if not len or len < 0 or len > 20000 then error("str") end
        if colon + len > #s then error("str") end
        return s:sub(colon + 1, colon + len), colon + len + 1
    elseif c == "n" then
        local e = s:find(";", i, true)
        local v = e and tonumber(s:sub(i + 1, e - 1))
        if not v then error("num") end
        return v, e + 1
    elseif c == "T" then return true, i + 1
    elseif c == "F" then return false, i + 1
    elseif c == "{" then
        local t = {}
        i = i + 1
        while s:sub(i, i) ~= "}" do
            if i > #s then error("eof") end
            local k, v
            k, i = parse(s, i, depth + 1)
            if type(k) == "table" then error("key") end
            v, i = parse(s, i, depth + 1)
            t[k] = v
        end
        return t, i + 1
    end
    error("token")
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64R = {}
for i = 1, 64 do B64R[B64:sub(i, i)] = i - 1 end

local function enc(data)
    local out = {}
    for i = 1, #data, 3 do
        local a, b, c = data:byte(i, i + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        local i1, i2, i3, i4 = floor(n / 262144), floor(n / 4096) % 64, floor(n / 64) % 64, n % 64
        out[#out + 1] = B64:sub(i1 + 1, i1 + 1) .. B64:sub(i2 + 1, i2 + 1) ..
            (b and B64:sub(i3 + 1, i3 + 1) or "=") .. (c and B64:sub(i4 + 1, i4 + 1) or "=")
    end
    return table.concat(out)
end

local function dec(s)
    s = s:gsub("[^%w%+/=]", "")
    local out = {}
    for i = 1, #s, 4 do
        local c1, c2, c3, c4 = s:sub(i, i), s:sub(i + 1, i + 1), s:sub(i + 2, i + 2), s:sub(i + 3, i + 3)
        local v1, v2 = B64R[c1], B64R[c2]
        if not v1 or not v2 then return nil end
        local v3, v4 = B64R[c3] or 0, B64R[c4] or 0
        local n = v1 * 262144 + v2 * 4096 + v3 * 64 + v4
        local b1, b2, b3 = floor(n / 65536), floor(n / 256) % 256, n % 256
        out[#out + 1] = string.char(b1)
        if c3 ~= "=" and c3 ~= "" then out[#out + 1] = string.char(b2) end
        if c4 ~= "=" and c4 ~= "" then out[#out + 1] = string.char(b3) end
    end
    return table.concat(out)
end

local PREFIX = "EML1:"

-- QoL options that live in the account settings (not inside the layout): they travel with the export too
local QOL_KEYS = { "clearCombatLog", "cameraFactor", "castOnPress", "buttonFlash", "mailOpenAll", "unifyBags", "sortButton", "guildBank", "moveWindows", "hideErrors", "rangeColor", "procGlow", "itemLevel",
    "chatHideButtons", "chatCopy", "chatLinks", "chatHideCombatLog", "chatScrollButtons", "mbfEnabled", "idTip", "dispelBuff", "bulkBuy", "bulkBuyQty", "chatClassColor", "chatClassIcon", "drtEnable", "drtTarget", "drtFocus", "drtPlayer", "drtParty", "drtSize", "drtText",
    "compactFrames", "compactFilter", "compactWhere", "sArenaFrames",   -- PvP tab: Compact Raid Frames and Arena Frames switches
    "bagsHidden", "mbfReleased",   -- bag slots hidden in the bag bar / minimap buttons taken out of the button frame
    "watchedCurrencies" }
ns.QOL_KEYS = QOL_KEYS
-- undone by "Revert All Changes" too, but never exported: a layout from someone else must not sell your items or spend your gold
ns.PRIVATE_KEYS = { "autoRepair", "repairGuild", "autoSell", "sellList" }

-- a string for any table of plain data (used by the raid / party frames export)
function ns:EncodeTable(prefix, t)
    local out = {}
    ser(t, out)
    return prefix .. enc(table.concat(out))
end

function ns:DecodeTable(prefix, str)
    str = (str or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if str:sub(1, #prefix) ~= prefix then return nil end
    local raw = dec(str:sub(#prefix + 1))
    if not raw or raw == "" then return nil end
    local ok, data = pcall(function() local v = parse(raw, 1, 0) return v end)
    if ok and type(data) == "table" then return data end
end

function ns:ExportLayout(name)
    local lay = self.db.layouts[name]
    if not lay then return nil end
    local out = {}
    local q = {}
    for _, k in ipairs(QOL_KEYS) do if self.db.settings[k] ~= nil then q[k] = self.db.settings[k] end end
    ser({ name = name, layout = lay, qolSettings = q, }, out)
    return PREFIX .. enc(table.concat(out))
end

-- like ns.fill, and a value of another type than the default's goes back to the default
function ns.FixTypes(t, def)
    for k, v in pairs(def) do
        if type(t[k]) ~= type(v) then t[k] = ns.deepcopy(v)
        elseif type(v) == "table" then ns.FixTypes(t[k], v) end
    end
end

local function sanitize(lay)
    for _, k in ipairs({ "ref", "src" }) do
        local w, h = lay[k .. "W"], lay[k .. "H"]
        if not (type(w) == "number" and w > 0 and type(h) == "number" and h > 0) then lay[k .. "W"], lay[k .. "H"] = nil, nil end
    end
    for key, d in pairs(lay.frames) do
        if type(d) ~= "table" then
            lay.frames[key] = nil
        else
            if type(d.x) ~= "number" or type(d.y) ~= "number" then d.x, d.y = nil, nil end
            for _, k in ipairs({ "ax", "ay", "fadeAlpha", "fadeDelay" }) do
                if type(d[k]) ~= "number" then d[k] = nil end
            end
            if type(d.scale) == "number" then d.scale = math.max(0.3, math.min(3, d.scale)) else d.scale = nil end
            if type(d.alpha) == "number" then d.alpha = math.max(0, math.min(1, d.alpha)) else d.alpha = nil end
        end
    end
    for key, o in pairs(lay.opts) do
        if type(o) ~= "table" then
            lay.opts[key] = nil
        else
            local e = ns.entryByKey[key]
            for _, def in ipairs(e and e.options or {}) do
                local td = type(def.default)
                if def.key and td ~= "nil" and td ~= "function" and type(o[def.key]) ~= td then o[def.key] = nil end
            end
        end
    end
end

-- keeps only well-formed profile entries from an import and appends them to the account's profiles
local function IsStr(v) return type(v) == "string" end
local function CleanEntry(e, kind)
    if type(e) ~= "table" or not IsStr(e.name) then return nil end
    local c = { name = e.name:sub(1, 30), class = IsStr(e.class) and e.class or nil, time = IsStr(e.time) and e.time or nil, macros = {} }
    if type(e.macros) == "table" then
        for _, m in ipairs(e.macros) do
            if type(m) == "table" and IsStr(m.name) and IsStr(m.body) then
                c.macros[#c.macros + 1] = { name = m.name, icon = IsStr(m.icon) and m.icon or nil, body = m.body:sub(1, 255) }
            end
        end
    end
    if kind == "char" then
        c.bindings = {}
        if type(e.bindings) == "table" then
            for _, b in ipairs(e.bindings) do
                if type(b) == "table" and IsStr(b.cmd) then
                    c.bindings[#c.bindings + 1] = { cmd = b.cmd, k1 = IsStr(b.k1) and b.k1 or nil, k2 = IsStr(b.k2) and b.k2 or nil }
                end
            end
        end
        c.bars = {}
        if type(e.bars) == "table" then
            for slot, b in pairs(e.bars) do
                if type(slot) == "number" and slot >= 1 and slot <= 120 and type(b) == "table" and IsStr(b.t) then
                    c.bars[slot] = { t = b.t, name = IsStr(b.name) and b.name or nil, rank = IsStr(b.rank) and b.rank or nil,
                        body = IsStr(b.body) and b.body or nil, id = tonumber(b.id), ct = IsStr(b.ct) and b.ct or nil }
                end
            end
        end
    end
    return c
end

function ns:MergeProfiles(src)
    if type(src) ~= "table" then return 0 end
    self.db.profiles = self.db.profiles or { general = {}, char = {} }
    local added = 0
    for _, kind in ipairs({ "general", "char" }) do
        local dst = self.db.profiles[kind]
        dst = dst or {}
        self.db.profiles[kind] = dst
        if type(src[kind]) == "table" then
            for _, e in ipairs(src[kind]) do
                local c = CleanEntry(e, kind)
                if c then
                    local dup
                    for _, x in ipairs(dst) do if x.name == c.name and x.time == c.time then dup = true break end end
                    if not dup then dst[#dst + 1] = c; added = added + 1 end
                end
            end
        end
    end
    return added
end

function ns:ImportLayout(str, newName)
    str = (str or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if str:sub(1, #PREFIX) ~= PREFIX then return false, L["Invalid import string."] end
    local raw = dec(str:sub(#PREFIX + 1))
    if not raw or raw == "" then return false, L["Invalid import string."] end
    local ok, data = pcall(function() local v = parse(raw, 1, 0) return v end)
    if not ok or type(data) ~= "table" or type(data.layout) ~= "table" then
        return false, L["Invalid import string."]
    end
    local lay = data.layout
    ns.FixTypes(lay, ns.layoutDefaults)
    sanitize(lay)
    -- (a name that NewLayout takes: the account settings below must not change for an import that fails)
    local function Name(s) return type(s) == "string" and s:match("^%s*(.-)%s*$") or "" end
    local base = Name(newName)
    if base == "" then base = Name(data.name) end
    if base == "" then base = "Imported" end
    local name, n = base, 1
    while self.db.layouts[name] do n = n + 1; name = base .. " " .. n end
    -- QoL options of the export (switches, numbers and the watched currencies)
    self:ApplyQolSettings(data.qolSettings)
    local ok2, err2 = self:NewLayout(name, lay)
    self:RefreshPvpSwitches()
    return ok2, err2
end

-- The account settings that travel with a layout (the QOL_KEYS): from an import string or from a preset that comes with the addon
function ns:ApplyQolSettings(q)
    if type(q) ~= "table" then return end
    for _, k in ipairs(QOL_KEYS) do
        local v = q[k]
        if k == "cameraFactor" then
            if type(v) == "number" then self.db.settings[k] = math.max(1, math.min(5, v)) end
        elseif k == "drtSize" then
            if type(v) == "number" then self.db.settings[k] = math.max(10, math.min(80, v)) end
        elseif k == "bulkBuyQty" then
            if type(v) == "number" then self.db.settings[k] = v end
        elseif k == "watchedCurrencies" then
            if type(v) == "table" then
                local w = {}
                for cname, c in pairs(v) do
                    if type(cname) == "string" and type(c) == "table" then
                        w[cname] = { name = cname, icon = type(c.icon) == "string" and c.icon or nil, extra = tonumber(c.extra),
                            itemID = tonumber(c.itemID), count = tonumber(c.count) }
                    end
                end
                self.db.settings[k] = w
            end
        elseif k == "compactWhere" or k == "bagsHidden" or k == "mbfReleased" then
            if type(v) == "table" then
                local w = {}
                for key, on in pairs(v) do
                    if (type(key) == "string" or type(key) == "number") and type(on) == "boolean" then w[key] = on end
                end
                self.db.settings[k] = w
            end
        elseif type(v) == "boolean" then
            self.db.settings[k] = v
        end
    end
end

-- after the PvP switches changed: show / hide the Compact Raid Frames and the arena frames, refresh the panel
function ns:RefreshPvpSwitches()
    if self.ApplyCompact then pcall(self.ApplyCompact, self) end
    if self.ApplySArena then pcall(self.ApplySArena, self) end
    if self.DRTracker and self.DRTracker.Apply then pcall(self.DRTracker.Apply, self.DRTracker) end
    if self.ItemLevel then self.ItemLevel:Refresh() end
    if self.Panel and self.Panel.Refresh then self.Panel:Refresh() end
end

-- the profiles (general macros, character macros / keybinds / bar layouts) have their own export / import string
local PPREFIX = "EMP1:"
function ns:ExportProfiles()
    local out = {}
    ser({ profiles = self.db.profiles or { general = {}, char = {} } }, out)
    return PPREFIX .. enc(table.concat(out))
end

function ns:ImportProfiles(str)
    str = (str or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if str:sub(1, #PPREFIX) ~= PPREFIX then return false, L["Invalid import string."] end
    local raw = dec(str:sub(#PPREFIX + 1))
    if not raw or raw == "" then return false, L["Invalid import string."] end
    local ok, data = pcall(function() local v = parse(raw, 1, 0) return v end)
    if not ok or type(data) ~= "table" or type(data.profiles) ~= "table" then return false, L["Invalid import string."] end
    self.importedProfiles = self:MergeProfiles(data.profiles)
    if ns.Profiles and ns.Profiles.Refresh then ns.Profiles:Refresh() end
    return true
end
