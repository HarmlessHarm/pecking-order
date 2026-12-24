-- Point at a window and click it to add it to the list.

local _, ns = ...

local LOOK_EVERY = 0.05
-- A frame filling the screen is a backdrop, not a window.
local FULL_SCREEN = 0.95

--- A frame's edges in screen pixels, or nil while it has no place.
function ns.Rect(frame)
    local left, bottom, width, height = frame:GetRect()
    if not left then return nil end
    local scale = frame:GetEffectiveScale()
    return left * scale, bottom * scale, (left + width) * scale, (bottom + height) * scale
end

local function IsUnder(frame, x, y)
    if frame.peckingOrder or frame:IsForbidden() or not frame:IsVisible() then return false end
    if frame:GetEffectiveAlpha() < 0.05 then return false end
    local left, bottom, right, top = ns.Rect(frame)
    if not left or x < left or x > right or y < bottom or y > top then return false end
    local _, _, screenRight, screenTop = ns.Rect(UIParent)
    return not (right - left >= screenRight * FULL_SCREEN and top - bottom >= screenTop * FULL_SCREEN)
end

local function IsWindow(frame)
    return frame:IsMouseEnabled() or frame:IsToplevel()
end

--- The windows under a point, front to back; frames that take no clicks last.
function ns.WindowsAt(x, y, extra)
    local found = {}
    local function Look(frame)
        -- The game hides some frames' places from addons; skip those.
        local ok, under = pcall(IsUnder, frame, x, y)
        if ok and under then found[#found + 1] = frame end
    end
    for _, frame in ipairs({ UIParent:GetChildren() }) do Look(frame) end
    for _, frame in ipairs(extra or {}) do Look(frame) end
    table.sort(found, function(a, b)
        local windowA, windowB = IsWindow(a), IsWindow(b)
        if windowA ~= windowB then return windowA end
        local rankA, rankB = ns.RANK[a:GetFrameStrata()] or 0, ns.RANK[b:GetFrameStrata()] or 0
        if rankA ~= rankB then return rankA > rankB end
        return a:GetFrameLevel() > b:GetFrameLevel()
    end)
    return found
end

--- Windows that belong to nothing, not even the game's own interface frame.
local function FramesWithoutParent()
    local frames = {}
    local frame = EnumerateFrames()
    while frame do
        if not frame:IsForbidden() and not frame:GetParent() and frame ~= UIParent and frame ~= WorldFrame then
            frames[#frames + 1] = frame
        end
        frame = EnumerateFrames(frame)
    end
    return frames
end

local overlay, outline, tip
local target, depth, extra

local function Show(frame)
    target = frame
    outline:SetShown(frame ~= nil)
    if not frame then
        tip.text:SetText("Point at a window\n|cffaaaaaaRight-click to stop|r")
    else
        local left, bottom, right, top = ns.Rect(frame)
        local scale = UIParent:GetEffectiveScale()
        outline:ClearAllPoints()
        outline:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left / scale, bottom / scale)
        outline:SetSize((right - left) / scale, (top - bottom) / scale)
        local layer = frame:GetFrameStrata()
        tip.text:SetText(("%s\nLayer: %s\n|cffaaaaaaClick to pick, scroll for windows behind it\nRight-click to stop|r")
            :format(frame:GetName() or "Window without a name", ns.LAYER_NAMES[layer] or layer))
    end
    tip:SetSize(tip.text:GetStringWidth() + 20, tip.text:GetStringHeight() + 16)
end

local function Look()
    local x, y = GetCursorPosition()
    local found = ns.WindowsAt(x, y, extra)
    depth = math.max(1, math.min(depth, #found))
    Show(found[depth])
    local scale = UIParent:GetEffectiveScale()
    tip:ClearAllPoints()
    tip:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale + 18, y / scale - 18)
end

local function Build()
    -- Named so Escape closes it.
    overlay = CreateFrame("Button", "PeckingOrderPicker", UIParent)
    overlay.peckingOrder = true
    overlay:SetAllPoints(UIParent)
    overlay:SetFrameStrata("TOOLTIP")
    overlay:EnableMouseWheel(true)
    overlay:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    overlay:Hide()
    table.insert(UISpecialFrames, "PeckingOrderPicker")

    outline = CreateFrame("Frame", nil, overlay)
    local fill = outline:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetColorTexture(0.95, 0.75, 0.3, 0.25)

    tip = CreateFrame("Frame", nil, overlay)
    tip:SetFrameLevel(outline:GetFrameLevel() + 5)
    tip:SetClampedToScreen(true)
    local back = tip:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0.06, 0.08, 0.1, 0.95)
    tip.text = tip:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    tip.text:SetPoint("TOPLEFT", 10, -8)
    tip.text:SetJustifyH("LEFT")

    local since = 0
    overlay:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if since < LOOK_EVERY then return end
        since = 0
        Look()
    end)
    overlay:SetScript("OnMouseWheel", function(_, delta)
        depth = depth - delta
        Look()
    end)
    overlay:SetScript("OnClick", function(_, button)
        local picked = button == "LeftButton" and target or nil
        if button == "LeftButton" and not picked then return end
        overlay:Hide()
        if picked then ns.AddWindow(picked) end
        ns.OpenWindow()
    end)
end

function ns.StartPicking()
    if not overlay then Build() end
    depth, extra = 1, FramesWithoutParent()
    ns.CloseWindow()
    overlay:Show()
    Look()
end
