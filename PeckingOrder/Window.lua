-- The list of managed windows.

local _, ns = ...

local WIDTH, HEIGHT, ROW_HEIGHT = 520, 400, 40

local window
local rows = {}

local function Redraw()
    ns.Refresh()
    ns.DrawWindow()
end

local function Button(parent, text, width, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 24)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

--- The next layer towards the back (-1) or the front (1), or nil at the end.
--- From Default it counts from the layer the addon itself uses.
local function NextLayer(entry, by)
    local rank = ns.RANK[entry.layer or entry.own or "MEDIUM"]
    local first, last, step = 1, #ns.LAYERS, 1
    if by < 0 then first, last, step = last, first, -1 end
    for index = first, last, step do
        if (ns.RANK[ns.LAYERS[index]] - rank) * by > 0 then return ns.LAYERS[index] end
    end
end

local function LayerText(entry)
    if entry.layer then return ns.LAYER_NAMES[entry.layer] end
    return entry.own and ("Default (%s)"):format(ns.LAYER_NAMES[entry.own]) or "Default"
end

local function Row(index)
    if rows[index] then return rows[index] end
    local row = CreateFrame("Frame", nil, window.list)
    row:SetSize(WIDTH - 60, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)

    row.remove = Button(row, "Remove", 70, function()
        if row.entry.Remove then row.entry.Remove() else row.entry.Set(nil) end
        Redraw()
    end)
    row.remove:SetPoint("RIGHT")
    row.forward = Button(row, ">", 26, function() row.entry.Set(NextLayer(row.entry, 1)) Redraw() end)
    row.forward:SetPoint("RIGHT", row.remove, "LEFT", -10, 0)
    row.layer = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.layer:SetPoint("RIGHT", row.forward, "LEFT", -2, 0)
    row.layer:SetWidth(130)
    row.back = Button(row, "<", 26, function() row.entry.Set(NextLayer(row.entry, -1)) Redraw() end)
    row.back:SetPoint("RIGHT", row.layer, "LEFT", -2, 0)

    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.label:SetPoint("LEFT", 4, 0)
    row.label:SetPoint("RIGHT", row.back, "LEFT", -8, 0)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row.note = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.note:SetPoint("TOPLEFT", row.label, "BOTTOMLEFT", 0, -1)

    rows[index] = row
    return row
end

local function Build()
    window = CreateFrame("Frame", "PeckingOrderWindow", UIParent)
    window.peckingOrder = true
    window:SetSize(WIDTH, HEIGHT)
    window:SetPoint("CENTER")
    -- In front of the windows it sorts.
    window:SetFrameStrata("FULLSCREEN")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    window:Hide()
    table.insert(UISpecialFrames, "PeckingOrderWindow")

    local edge = window:CreateTexture(nil, "BACKGROUND", nil, 0)
    edge:SetAllPoints()
    edge:SetColorTexture(0.45, 0.36, 0.2, 1)
    local back = window:CreateTexture(nil, "BACKGROUND", nil, 1)
    back:SetPoint("TOPLEFT", 2, -2)
    back:SetPoint("BOTTOMRIGHT", -2, 2)
    back:SetColorTexture(0.07, 0.09, 0.12, 1)

    local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText("Pecking Order")
    local help = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    help:SetText("On the same layer, the window you clicked last is in front.")
    CreateFrame("Button", nil, window, "UIPanelCloseButton"):SetPoint("TOPRIGHT", -2, -2)

    local scroll = CreateFrame("ScrollFrame", "PeckingOrderScroll", window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -62)
    scroll:SetPoint("BOTTOMRIGHT", -34, 50)
    window.list = CreateFrame("Frame", nil, scroll)
    window.list:SetSize(WIDTH - 60, 1)
    scroll:SetScrollChild(window.list)

    Button(window, "Pick a Window", 130, ns.StartPicking):SetPoint("BOTTOMLEFT", 14, 14)
end

function ns.DrawWindow()
    local entries = ns.Entries()
    for index, entry in ipairs(entries) do
        local row = Row(index)
        row.entry = entry
        row.label:SetText(entry.label)
        row.note:SetText(entry.note or "")
        row.layer:SetText(LayerText(entry))
        row.back:SetEnabled(NextLayer(entry, -1) ~= nil)
        row.forward:SetEnabled(NextLayer(entry, 1) ~= nil)
        row.remove:SetText(entry.Remove and "Remove" or "Reset")
        row.remove:SetEnabled(entry.Remove ~= nil or entry.layer ~= nil)
        row:Show()
    end
    for index = #entries + 1, #rows do rows[index]:Hide() end
    window.list:SetHeight(math.max(1, #entries * ROW_HEIGHT))
end

function ns.OpenWindow()
    if not window then Build() end
    ns.DrawWindow()
    window:Show()
end

function ns.CloseWindow()
    if window then window:Hide() end
end

function ns.ToggleWindow()
    if window and window:IsShown() then window:Hide() else ns.OpenWindow() end
end
