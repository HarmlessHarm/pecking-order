local _, ns = ...

-- Tradeskills lays a separate real button over its Disenchant and Open
-- Profession buttons, one layer above the window. With another window in front
-- that button would still poke through it and take its clicks, so it is
-- switched off while it is covered. Only when Blackthornes is off Default.
local CHECK_EVERY = 0.1

-- Is `frame` a clickable window in front of the one `anchor` is on?
local function IsWindowInFront(frame, anchor)
    if frame:IsForbidden() or not (frame:IsVisible() and frame:IsToplevel() and frame:IsMouseEnabled()) then
        return false
    end
    local rank, anchorRank = ns.RANK[frame:GetFrameStrata()] or 0, ns.RANK[anchor:GetFrameStrata()] or 0
    return rank > anchorRank or (rank == anchorRank and frame:GetFrameLevel() > anchor:GetFrameLevel())
end

local function CoversButton(frame, anchor, left, bottom, right, top)
    if not IsWindowInFront(frame, anchor) then return false end
    local l, b, r, t = ns.Rect(frame)
    return l ~= nil and l < right and r > left and b < top and t > bottom
end

local function IsCovered(button, anchor)
    local left, bottom, right, top = ns.Rect(button)
    if not left then return false end
    for _, frame in ipairs({ UIParent:GetChildren() }) do
        -- The game hides some frames' places from addons; skip those.
        local ok, covers = pcall(CoversButton, frame, anchor, left, bottom, right, top)
        if ok and covers then return true end
    end
    return false
end

local function GuardButton(module)
    if type(module) ~= "table" or type(module.Place) ~= "function" then return end
    local checkedAt, covered = 0, false
    -- Place runs every frame while the button is up.
    hooksecurefunc(module, "Place", function(self)
        local button, anchor = self.overlay, self.anchor
        if not button or not anchor or InCombatLockdown() then return end
        local now = GetTime()
        if now - checkedAt < CHECK_EVERY then return end
        checkedAt = now
        local isCovered = ns.PresetOn("blackthornes") and IsCovered(button, anchor)
        if isCovered == covered then return end
        covered = isCovered
        button:SetAlpha(covered and 0 or 1)
        button:EnableMouse(not covered)
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    if BlackthornesTS then
        GuardButton(BlackthornesTS.Disenchanter)
        GuardButton(BlackthornesTS.ProfessionOpener)
    end
end)
