-- Keeps chosen windows on a chosen layer (the game calls it a frame strata).
-- A window's own addon may set its layer again at any time, so every managed
-- window is hooked and put back.

local _, ns = ...

ns.LAYERS = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG" }
ns.LAYER_NAMES = {
    BACKGROUND = "Far Back", LOW = "Back", MEDIUM = "Normal", HIGH = "Front", DIALOG = "Very Front",
    FULLSCREEN = "Full Screen", FULLSCREEN_DIALOG = "Full Screen Pop-up", TOOLTIP = "Tooltip",
}
ns.RANK = {}
for rank, layer in ipairs({ "WORLD", "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG",
    "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }) do
    ns.RANK[layer] = rank
end

-- Windows are often made the first time they open, so look for them now and then.
local LOOK_EVERY = 0.5

-- Rules for windows without a name, which can't be found again after a /reload.
ns.sessionRules = {}

local db
local states = {}
local pending = {}

function ns.IsFrame(value)
    return type(value) == "table" and type(rawget(value, 0)) == "userdata"
        and type(value.GetFrameStrata) == "function" and not value:IsForbidden()
end

--- The window for a key: a global name, or a path such as "Addon.Panel.frame".
function ns.Resolve(key)
    local value = rawget(_G, key)
    if value == nil then
        value = _G
        for part in key:gmatch("[^.]+") do
            if type(value) ~= "table" then return nil end
            value = rawget(value, part)
        end
    end
    return ns.IsFrame(value) and value or nil
end

--------------------------------------------------------------------------------
-- One window
--------------------------------------------------------------------------------

local function WantedLayer(state)
    local rule = state.rule
    if not rule or (rule.from and not rule.from[state.asked]) then return state.asked end
    return rule.layer
end

local function Apply(frame)
    local state = states[frame]
    if InCombatLockdown() and frame:IsProtected() then
        pending[frame] = true
        return
    end
    state.applying = true
    local layer = WantedLayer(state)
    if frame:GetFrameStrata() ~= layer then frame:SetFrameStrata(layer) end
    -- Top-level windows come to the front of their layer when clicked.
    local toplevel = state.toplevel or (state.rule ~= nil and frame:IsMouseEnabled())
    if frame:IsToplevel() ~= toplevel then frame:SetToplevel(toplevel) end
    state.applying = false
end

local function Track(frame)
    local state = { asked = frame:GetFrameStrata(), toplevel = frame:IsToplevel() }
    states[frame] = state
    local function Moved()
        if state.applying then return end
        state.asked = frame:GetFrameStrata()
        if state.rule then Apply(frame) end
    end
    hooksecurefunc(frame, "SetFrameStrata", Moved)
    -- A window takes over the layer of a new parent.
    hooksecurefunc(frame, "SetParent", Moved)
    return state
end

--- The layer the window's own addon wants it on.
function ns.OwnLayer(frame)
    return states[frame] and states[frame].asked or frame:GetFrameStrata()
end

--------------------------------------------------------------------------------
-- Rules
--------------------------------------------------------------------------------

--- The windows of a built-in addon that exist now.
local function PresetWindows(preset)
    local found = {}
    for _, key in ipairs(preset.windows or {}) do
        found[#found + 1] = ns.Resolve(key)
    end
    if preset.patterns then
        for _, frame in ipairs({ UIParent:GetChildren() }) do
            local name = ns.IsFrame(frame) and frame:GetName()
            if name then
                for _, pattern in ipairs(preset.patterns) do
                    if name:find(pattern) then
                        found[#found + 1] = frame
                        break
                    end
                end
            end
        end
    end
    return found
end

--- Give every window its rule, and drop the rule of those that lost theirs.
function ns.Refresh()
    local rules = {}
    for id, preset in pairs(ns.presets) do
        if db.presets[id] then
            preset.rule = preset.rule or { from = preset.from }
            preset.rule.layer = db.presets[id]
            for _, frame in ipairs(PresetWindows(preset)) do rules[frame] = preset.rule end
        end
    end
    for frame, rule in pairs(ns.sessionRules) do rules[frame] = rule end
    for key, rule in pairs(db.rules) do
        local frame = ns.Resolve(key)
        if frame then rules[frame] = rule end
    end

    for frame, state in pairs(states) do
        if state.rule and not rules[frame] then
            state.rule, state.layer = nil, nil
            Apply(frame)
        end
    end
    for frame, rule in pairs(rules) do
        local state = states[frame] or Track(frame)
        if state.rule ~= rule or state.layer ~= rule.layer then
            state.rule, state.layer = rule, rule.layer
            Apply(frame)
        end
    end
end

--- True when the player moved a built-in addon off Default.
function ns.PresetOn(id)
    return db.presets[id] ~= nil
end

--- Everything in the list, built-in addons first. An entry's `layer` is nil on
--- Default, `own` is the layer its addon uses, and Set(nil) goes back to it.
function ns.Entries()
    local entries = {}
    for id, preset in pairs(ns.presets) do
        if preset.Present() then
            local frame = PresetWindows(preset)[1]
            entries[#entries + 1] = {
                builtIn = true, label = preset.label, layer = db.presets[id],
                own = frame and ns.OwnLayer(frame) or preset.usual,
                Set = function(layer) db.presets[id] = layer end,
            }
        end
    end
    for key, rule in pairs(db.rules) do
        local frame = ns.Resolve(key)
        entries[#entries + 1] = {
            label = key, layer = rule.layer, note = not frame and "Not opened yet" or nil,
            Set = function(layer) rule.layer = layer end,
            Remove = function() db.rules[key] = nil end,
        }
    end
    for frame, rule in pairs(ns.sessionRules) do
        entries[#entries + 1] = {
            label = "Window without a name", layer = rule.layer, note = "Until you /reload",
            Set = function(layer) rule.layer = layer end,
            Remove = function() ns.sessionRules[frame] = nil end,
        }
    end
    table.sort(entries, function(a, b)
        if a.builtIn ~= b.builtIn then return a.builtIn == true end
        return a.label < b.label
    end)
    return entries
end

--- Add a picked window, on the layer it is on now.
function ns.AddWindow(frame)
    local key = ns.FindKey(frame)
    local rule = { layer = frame:GetFrameStrata() }
    if not key then
        ns.sessionRules[frame] = ns.sessionRules[frame] or rule
    else
        db.rules[key] = db.rules[key] or rule
    end
    ns.Refresh()
end

--------------------------------------------------------------------------------
-- Finding a window again after a /reload
--------------------------------------------------------------------------------

local MAX_DEPTH, MAX_LOOKUPS = 3, 200000

--- Many addons keep unnamed windows in their global table. Look for `frame` there.
local function FindPath(frame)
    local seen, level, lookups = { [_G] = true, [ns] = true }, { { _G, nil } }, 0
    for _ = 1, MAX_DEPTH do
        local nextLevel = {}
        for _, item in ipairs(level) do
            for name, value in next, item[1] do
                lookups = lookups + 1
                if lookups > MAX_LOOKUPS then return nil end
                if type(value) == "table" and type(name) == "string" and not name:find(".", 1, true) then
                    local path = item[2] and (item[2] .. "." .. name) or name
                    if rawequal(value, frame) then return path end
                    if not seen[value] and type(rawget(value, 0)) ~= "userdata" then
                        seen[value] = true
                        nextLevel[#nextLevel + 1] = { value, path }
                    end
                end
            end
        end
        level = nextLevel
    end
end

function ns.FindKey(frame)
    local name = frame:GetName()
    if name and rawget(_G, name) == frame then return name end
    local ok, path = pcall(FindPath, frame)
    return ok and path or nil
end

--------------------------------------------------------------------------------
-- Start
--------------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        PeckingOrderDB = PeckingOrderDB or {}
        db = PeckingOrderDB
        db.version = 1
        db.rules = db.rules or {}
        db.presets = db.presets or {}
        ns.Refresh()
        C_Timer.NewTicker(LOOK_EVERY, ns.Refresh)
    else
        for frame in pairs(pending) do
            pending[frame] = nil
            Apply(frame)
        end
    end
end)

function PeckingOrder_Toggle() ns.ToggleWindow() end

SLASH_PECKINGORDER1 = "/order"
SLASH_PECKINGORDER2 = "/peckingorder"
SlashCmdList.PECKINGORDER = function(text)
    if text and text:lower():match("^%s*pick%s*$") then ns.StartPicking() else ns.ToggleWindow() end
end
