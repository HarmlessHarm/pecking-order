-- Addons that are in the list from the start. They all begin on Default, which
-- changes nothing until the player picks a layer.
--
-- windows   global names or paths of the windows, see ns.Resolve
-- patterns  for names that vary, matched against windows directly on the screen
-- usual     the layer the addon itself uses, shown until a window has opened
-- from      only move windows while their addon has them on one of these layers

local _, ns = ...

local function Loaded(...)
    for _, addon in ipairs({ ... }) do
        if C_AddOns.IsAddOnLoaded(addon) then return true end
    end
    return false
end

ns.presets = {
    blackthornes = {
        label = "Blackthornes",
        usual = "HIGH",
        -- The craft pane goes to Back by itself to slip under the character
        -- window; leave it there.
        from = { HIGH = true, DIALOG = true },
        windows = {
            "BlackthornesOneWindow",
            "BlackthornesTSWindow", "BlackthornesTSCraftPanel", "BlackthornesTSPostPanel",
            "BlackthornesTSLists", "BlackthornesTSWishlistCard",
            "BlackthornesTS.QueueMailPanel.frame", -- has no name of its own
            "BlackthornesEquipmentWindow", "BlackthornesEquipmentInspectGear",
            "BlackthornesButlerWindow", "BlackthornesButlerBags", "BlackthornesButlerBank",
            "BlackthornesPetsWindow", "BlackthornesPetsCompendium", "BlackthornesPetsMyPets",
        },
        Present = function()
            return Loaded("Blackthornes_TS", "Blackthornes_Equipment", "Blackthornes_Butler", "Blackthornes_Pets")
        end,
    },
    dungeonjournal = {
        label = "Dungeon Journal",
        usual = "DIALOG",
        windows = { "ForeverDungeonJournalFrame", "ForeverDungeonJournalFavourites" },
        Present = function() return Loaded("ForeverDungeonJournal") end,
    },
    baganator = {
        label = "Baganator",
        usual = "MEDIUM",
        -- The names end in the skin in use.
        patterns = {
            "^Baganator_%a+ViewBackpackViewFrame", "^Baganator_%a+ViewBankViewFrame",
            "^Baganator_SingleViewGuildViewFrame", "^Baganator_CharacterSelectFrame",
        },
        Present = function() return Loaded("Baganator") end,
    },
    bagnon = {
        label = "Bagnon",
        -- BagnonInventory1 and the like.
        patterns = { "^Bagnon%a+%d+$" },
        Present = function() return Loaded("Bagnon") end,
    },
    peckingorder = {
        label = "Pecking Order",
        usual = "FULLSCREEN",
        windows = { "PeckingOrderWindow" },
        Present = function() return true end,
    },
}
