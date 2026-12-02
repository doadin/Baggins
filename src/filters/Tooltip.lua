--[[ ==========================================================================

Tooltip.lua

========================================================================== ]]--

local AddOnName, _ = ...
local AddOn = LibStub("AceAddon-3.0"):GetAddon("Baggins")

-- LUA Functions

-- WoW API

-- Libs
local LibStub = LibStub
local L = LibStub("AceLocale-3.0"):GetLocale(AddOnName)

local tip
if not AddOn:IsRetailWow() then
    tip = CreateFrame("GAMETOOLTIP", "BagginsTooltipFilterFrame", nil, "GameTooltipTemplate")
    tip:SetOwner(WorldFrame, "ANCHOR_NONE")
end

-- Test for match
local function Matches(bag, slot, rule)

    -- Empty rule?
    if not rule.text then
        return false
    end

    -- Text all UPPER_CASE? Try to match against global string
    local text = rule.text
    if text:upper() == text then
        local gtext = _G[rule.text]
        if type(gtext) == "string" then
            text = gtext
        end
    end
    if AddOn:IsRetailWow() or AddOn:IsForeverWow() then
        -- Fast path for the default Quest category's "Quest Item" check: the bind
        -- type from item info gives the same answer without fetching a tooltip.
        -- Falls back to the tooltip if the item's data isn't loaded yet.
        if text == ITEM_BIND_QUEST then
            local link = C_Container.GetContainerItemLink(bag, slot)
            if not link then return false end
            local bindType = select(14, (C_Item and C_Item.GetItemInfo or GetItemInfo)(link))
            if bindType ~= nil then
                return bindType == 4 -- quest-bound
            end
        end
        -- cached per slot, shared with other tooltip-based rules
        local lines = AddOn:GetSlotTooltipLines(bag, slot)
        if not lines then return false end
        for i = 1, #lines do
            if (lines[i].left and lines[i].left:find(text))
            or (lines[i].right and lines[i].right:find(text)) then
                return true
            end
        end
        return false
    else
        if bag == -1 then
            local invId = BankButtonIDToInvSlotID(slot, false)
            tip:SetInventoryItem("player", invId)
        else
            tip:SetBagItem(bag, slot)
        end
        for i = 1, tip:NumLines() do
            local left = _G["BagginsTooltipFilterFrameTextLeft"..i]
            local right = _G["BagginsTooltipFilterFrameTextRight"..i]
            local lefttooltiptext = left and left:GetText()
            local righttooltiptext = right and right:GetText()
            if (lefttooltiptext and lefttooltiptext ~= "" and lefttooltiptext:find(text))
            or (righttooltiptext and righttooltiptext ~= "" and righttooltiptext:find(text)) then
                return true
            end
        end
        return false
    end

end

-- Register filter
AddOn:AddCustomRule(
    "Tooltip",
    {
        DisplayName = L["Tooltip"],
        Description = L["Filter based on text contained in its tooltip"],
        Matches = Matches,
        Ace3Options =
        {
            text =
            {
                name = L["String to Match"],
                type = "input",
            },
        },
    }
)