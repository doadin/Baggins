--[[ ==========================================================================

Bag.lua

========================================================================== ]]--

local AddOnName, _ = ...
local AddOn = LibStub("AceAddon-3.0"):GetAddon("Baggins")

-- LUA Functions

-- WoW API
local GetContainerItemLink = C_Container and C_Container.GetContainerItemLink or GetContainerItemLink
local BACKPACK_CONTAINER = BACKPACK_CONTAINER
local BANK_CONTAINER = BANK_CONTAINER or 2
local NUM_BAG_SLOTS = AddOn:IsForeverWow()
    and _G.NUM_BAG_SLOTS
    or (_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS or _G.NUM_BAG_SLOTS)
local InventoryConstants = Constants and Constants.InventoryConstants
local NUM_BANKBAGSLOTS = (InventoryConstants and (InventoryConstants.NumCharacterBankSlots or InventoryConstants.NumBankBagSlots)) or _G.NUM_BANKBAGSLOTS

if AddOn:IsForeverWow() then
    BANK_CONTAINER = Enum.BagIndex.CharacterBankTab_1
end

local KEYRING_CONTAINER = (Enum and Enum.BagIndex and Enum.BagIndex.Keyring)
    or _G.KEYRING_CONTAINER or -1
local REAGENTBANK_CONTAINER = REAGENTBANK_CONTAINER or -3
local REAGENT_CONTAINER = (AddOn:IsRetailWow() or AddOn:IsForeverWow()) and Enum.BagIndex.ReagentBag or math.huge

-- Libs
local LibStub = LibStub
local L = LibStub("AceLocale-3.0"):GetLocale(AddOnName)

-- Local storage
local BagNames = {}


-- Build list of bag names
local function BuildBagNames()

    -- Common bags
    BagNames[BACKPACK_CONTAINER] = L["Backpack"]
    BagNames[BANK_CONTAINER] = L["Bank Frame"]

    -- Equiped bags
    for i = 1, NUM_BAG_SLOTS do
        local key = "Bag " .. i
        BagNames[i] = rawget(L, key) or key
    end

    -- Bank bags
    local startIndex = NUM_BAG_SLOTS
    local endIndex = NUM_BAG_SLOTS + NUM_BANKBAGSLOTS
    if AddOn:IsForeverWow() then
        BagNames[REAGENT_CONTAINER] = L["Reagent Bag"]
        startIndex = BANK_CONTAINER
        endIndex = NUM_BANKBAGSLOTS - 1
    end
    for i = 1, endIndex do
        -- the game can have more bank bags than we have translations for;
        -- fall back to the English name instead of raising a locale error
        local key = "Bank Bag " .. i
        BagNames[i + startIndex] = rawget(L, key) or key
    end

    -- Classic specific bag
    if AddOn:IsClassicWow() or AddOn:IsTBCWow() or AddOn:IsWrathWow()
        or AddOn:IsForeverWow() then
        BagNames[KEYRING_CONTAINER] = L["KeyRing"]
    end

    -- Retail specific bag
    if AddOn:IsRetailWow() then
        BagNames[REAGENTBANK_CONTAINER] = L["Reagent Bank"]
        BagNames[REAGENT_CONTAINER] = L["Reagent Bag"]
    end

end


-- Test for match
local function Matches(bag, slot, rule)
    -- BUG: [#31] https://github.com/doadin/Baggins/issues/31
    -- if rule.noempty then
        local link = GetContainerItemLink(bag, slot)
        if link then
            return bag == rule.bagid
        end
    -- BUG: [#31] https://github.com/doadin/Baggins/issues/31
    -- else
    --     return bag == rule.bagid
    -- end
end

-- Clean rule
local function CleanRule(rule)

    rule.bagid=0

end


-- Register filter
AddOn:AddCustomRule(
    "Bag",
    {
        DisplayName = L["Bag"],
        Description = L["Filter by the bag the item is in"],
        Matches = Matches,
        Ace3Options =
        {
            bagid =
            {
                name = L["Bag"],
                type = "select",
                values = BagNames,
            },
            -- BUG: [#31] https://github.com/doadin/Baggins/issues/31
            -- noempty =
            -- {
            -- 	name = L["Ignore Empty Slots"],
            -- 	type = "toggle",
            -- },
        },
        CleanRule = CleanRule
})


-- Initialize filter
BuildBagNames()
