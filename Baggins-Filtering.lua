--[[ ==========================================================================

Baggins-Filtering.lua

========================================================================== ]]--

local Baggins = LibStub("AceAddon-3.0"):GetAddon("Baggins")

-- TODO: Clean up this section
-- LUA Functions
local pairs, ipairs, type, tonumber, wipe =
      pairs, ipairs, type, tonumber, wipe
local tinsert, tsort =
      tinsert, table.sort

-- TODO: Clean up this section
-- WoW API
local BagIndex = Enum and Enum.BagIndex or {}

local BACKPACK_CONTAINER = _G.BACKPACK_CONTAINER or BagIndex.Backpack or 0
local BANK_CONTAINER = Baggins:IsForeverWow() and (BagIndex.Characterbanktab or -2)or (_G.BANK_CONTAINER or -1)
local REAGENTBANK_CONTAINER = Baggins:IsForeverWow() and (BagIndex.Accountbanktab or -3) or (_G.REAGENTBANK_CONTAINER or -3)
local KEYRING_CONTAINER = BagIndex.Keyring or _G.KEYRING_CONTAINER or -1
local REAGENT_CONTAINER = Baggins:IsForeverWow() and (BagIndex.ReagentBag or 5) or (Baggins:IsRetailWow() and BagIndex.ReagentBag or math.huge)
-- local ACCOUNT_BANK_CONTAINER = Baggins:IsForeverWow() and (BagIndex.Accountbanktab or -3) or nil
local NUM_BAG_SLOTS = _G.NUM_BAG_SLOTS or _G.NUM_TOTAL_EQUIPPED_BAG_SLOTS or 4
local InventoryConstants = Constants and Constants.InventoryConstants
local NUM_BANKBAGSLOTS = (InventoryConstants and (InventoryConstants.NumCharacterBankSlots or InventoryConstants.NumBankBagSlots)) or _G.NUM_BANKBAGSLOTS
local GetContainerItemInfo = C_Container and C_Container.GetContainerItemInfo or GetContainerItemInfo
local GetContainerNumFreeSlots = C_Container and C_Container.GetContainerNumFreeSlots or GetContainerNumFreeSlots
-- local GetContainerNumSlots = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
local C_Item, ItemLocation = C_Item, ItemLocation

-- Libs
--local L = LibStub("AceLocale-3.0"):GetLocale(AddOnName)
local LibStub = LibStub
local LBU = LibStub("LibBagUtils-1.0")

-- Local storage
local BagTypes = {}

-- compatible with new and old API
local GetContainerNumSlotsCompat = (C_Container and C_Container.GetContainerNumSlots) or _G.GetContainerNumSlots

-- local GetContainerNumFreeSlotsCompat = (C_Container and C_Container.GetContainerNumFreeSlots) or _G.GetContainerNumFreeSlots

-- local GetContainerItemInfoCompat = (C_Container and C_Container.GetContainerItemInfo) or _G.GetContainerItemInfo

local function GetBagginsContainerItemInfo(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        return C_Container.GetContainerItemInfo(bag, slot)
    end

    if not GetContainerItemInfo then
        return nil
    end

    local texture, count, locked, quality, readable,
        _, link, _, _, itemID =
        GetContainerItemInfo(bag, slot)

    if not texture then
        return nil
    end

    return {
        iconFileID = texture,
        stackCount = count,
        isLocked = locked,
        quality = quality,
        isReadable = readable,
        hyperlink = link,
        itemID = itemID,
    }
end

-- Build list of bag types
local function BuildBagTypes()
    -- Common bags
    BagTypes[BACKPACK_CONTAINER] = 1
    BagTypes[BANK_CONTAINER] = 2

    if Baggins:IsForeverWow() then
        -- Backpack：1～4
        for i = 1, 4 do
            BagTypes[i] = 1
        end

        BagTypes[REAGENT_CONTAINER] = 5
        BagTypes[KEYRING_CONTAINER] = 1
        BagTypes[BANK_CONTAINER] = 2

        -- bankpack
        for i = 6, 14 do
            BagTypes[i] = 2
        end

        -- exclude Accountbanktab
    else
        -- old logic
        for i = 1, NUM_BAG_SLOTS + NUM_BANKBAGSLOTS do
            if i <= NUM_BAG_SLOTS then
                BagTypes[i] = 1
            else
                BagTypes[i] = 2
            end
        end

        -- Classic specific bag
        if Baggins:IsClassicWow() or Baggins:IsForeverWow() or Baggins:IsTBCWow() or Baggins:IsWrathWow() then
            BagTypes[KEYRING_CONTAINER] = 3
        end


        -- Retail specific bag
        if Baggins:IsRetailWow() then
            BagTypes[REAGENTBANK_CONTAINER] = 4
            BagTypes[REAGENT_CONTAINER] = 5
        end
    end
end

-- TODO: Lots of cleaning up belopw this line :)
-- ... old code ...

local RuleTypes = {}

local categorycache = {}
local bankcategorycache = {}
local useditems = {}
local slotcache = {}

function Baggins:GetCategoryCache() --luacheck: ignore 212
    return categorycache
end

function Baggins:GetBankCategoryCache() --luacheck: ignore 212
    return bankcategorycache
end

function Baggins:GetBagTypes() --luacheck: ignore 212
    return BagTypes
end

local bankuseditems = {}

local categories

function Baggins:SetCategoryTable(cats) --luacheck: ignore 212
    categories = cats
end

function Baggins:AddCustomRule(ruletype,description) --luacheck: ignore 212
    RuleTypes[ruletype] = description
end

--removes any fields not used by the current rule type and sets up defaults if needed
function Baggins:CleanRule(rule) --luacheck: ignore 212
    wipe(rule)
    rule.type = type

    if RuleTypes[rule.ruletype].CleanRule then
        RuleTypes[rule.ruletype].CleanRule(rule)
    end
end



function Baggins:OpenRuleDewdrop(rule,...) --luacheck: ignore 212
    if RuleTypes[rule.type] then
        RuleTypes[rule.type].DewDropOptions(rule, ...)
    end
end

function Baggins:RuleTypeIterator(sorted) --luacheck: ignore 212
    if not sorted then
        return pairs(RuleTypes)
    end
    local t = {}
    for k,_ in pairs(RuleTypes) do
        tinsert(t,k)
    end
    tsort(t, function(a,b) return RuleTypes[a].DisplayName < RuleTypes[b].DisplayName end)
    local i=0
    return function(k) --luacheck: ignore 212
        i=i+1
        local rt=t[i]
        if not rt then
            return nil,nil
        end
        return rt, RuleTypes[rt]
    end
end

local types = {}
function Baggins:GetRuleTypes() --luacheck: ignore 212
    wipe(types)
    for k,v in pairs(RuleTypes) do
        types[k] = v.DisplayName
    end
    return types
end

function Baggins:GetAce3Opts(rule) --luacheck: ignore 212
    if RuleTypes[rule.type] then
        return RuleTypes[rule.type].Ace3Options
    end
end

function Baggins:RuleIsDeprecated(rule) --luacheck: ignore 212
    local ruleType = RuleTypes[rule.type]
    if not ruleType then return true end
    if ruleType.Ace3Options then return end
    return ruleType.DewDropOptions ~= nil
end

function Baggins:IsSpecialBag(bag) --luacheck: ignore 212
    if not bag then return end
    if type(bag) == "string" then bag = tonumber(bag) end
    local prefix = ""
    if bag == BANK_CONTAINER then
        return "b", 0
    end
    if BagTypes[bag] == 2 then
        prefix = "b"
    end
    if BagTypes[bag] == 3 then
        return "k", 256
    end
    if BagTypes[bag] == 4 then
        return "r"
    end
    if BagTypes[bag] == 5 then
        return "re"
    end
    if bag>=1 and bag<= 11 then
        local _,fam = GetContainerNumFreeSlots(bag)

        if Baggins:IsClassicWow() or Baggins:IsForeverWow() or Baggins:IsTBCWow() or Baggins:IsWrathWow() or Baggins:IsCataWow() or Baggins:IsMistWow() then
            if type(fam)~="number" then --luacheck: ignore 542
                -- assume normal bag
            elseif fam==0 then --luacheck: ignore 542
                -- normal bag
            elseif fam==1 or fam==2 then	-- quiver / ammo
                return prefix.."a", fam
            elseif fam==3 then		-- soul
                return prefix.."s", fam
            elseif fam==4 then		-- leatherworking?
                return prefix.."l", fam
            elseif fam==5 then		-- inscription?
                return prefix.."i", fam
            elseif fam==6 then		-- herb
                return prefix.."h", fam
            elseif fam==7 then		-- eNchant
                return prefix.."n", fam
            elseif fam==8 then	-- engineering
                return prefix.."e", fam
            elseif fam==9 then	-- keyring
                return prefix.."k", fam
            elseif fam==10 then	-- gems?
                return prefix.."g", fam
            elseif fam==11 then	-- mining?
                return prefix.."m", fam
            else
                return prefix.."?", fam
            end
        end

        if Baggins:IsRetailWow() then
            if type(fam)~="number" then --luacheck: ignore 542
                -- assume normal bag
                --Baggins:Debug('IsSpecialBag Got Normal Bag')
            elseif fam==0 then --luacheck: ignore 542
                -- normal bag
                --Baggins:Debug('IsSpecialBag Got Normal Bag')
            elseif fam==1 or fam==2 then	-- quiver / ammo
                return prefix.."a", fam
            elseif fam==4 then		-- soul
                return prefix.."s", fam
            elseif fam==8 then		-- leatherworking
                return prefix.."l", fam
            elseif fam==16 then		-- inscription
                return prefix.."i", fam
            elseif fam==32 then		-- herb
                return prefix.."h", fam
            elseif fam==64 then		-- eNchant
                return prefix.."n", fam
            elseif fam==128 then	-- engineering
                return prefix.."e", fam
            elseif fam==256 then	-- keyring
                return prefix.."k", fam
            elseif fam==512 then	-- gems
                return prefix.."g", fam
            elseif fam==1024 then	-- mining
                return prefix.."m", fam
            else
                return prefix.."?", fam
            end
        end

    end

    if prefix ~= "" then
        return prefix, 0
    end
    return nil,0
end

-- Per-slot tooltip cache (see GetSlotTooltipLines below)
local tooltipCache = {}
-- Bumped for every bag scan: entries for items whose data hasn't loaded yet are
-- reused within that scan (all rules on one item share one fetch), then refetched.
local tooltipScanGen = 0

--------------------
-- Item Filtering --
--------------------
function Baggins:CheckSlotsChanged(bag, forceupdate, changedItems)
    local itemschanged, slotschanged
    tooltipScanGen = tooltipScanGen + 1
    local numSlots = GetContainerNumSlotsCompat and GetContainerNumSlotsCompat(bag) or 0

    for slot = 1, numSlots do
        local key = bag..":"..slot
        local iteminfo = nil

        local itemInfo = GetBagginsContainerItemInfo(bag, slot)

        local count = itemInfo and itemInfo.stackCount
        local link = itemInfo and itemInfo.hyperlink
        local itemid = itemInfo and itemInfo.itemID

        if link and not itemid then
            if C_Item and C_Item.GetItemID
                and ItemLocation
                and ItemLocation.CreateFromBagAndSlot then

                local location =
                    ItemLocation:CreateFromBagAndSlot(bag, slot)

                if location then
                    itemid = C_Item.GetItemID(location)
                end
            end

            if not itemid then
                itemid = tonumber(link:match("|Hitem:(%d+)"))
            end
        end
        if itemid then
            -- "|cffffffff|Hitem:6948::::::::1:259::::::|h[Hearthstone]|h|r"
            -- "|cff1eff00|Hbattlepet:261:1:2:151:11:10:0000000000000000|h[Personal World Destroyer]|h|r",
            -- "|cffa335ee|Hkeystone:198:9:5:13:0|h[Keystone: Darkheart Thicket]|h|r"
            local itemstring = link:match("|H(.-)|h") or "_"
            iteminfo = ("%s %d %s"):format(itemid, count, itemstring)
        end

        if slotcache[key] ~= iteminfo or forceupdate then
            local olditemid = tonumber((slotcache[key] or ""):match("^(%d+)"))
            if itemid ~= olditemid then
                itemschanged = true
            end
            slotschanged = true
            if changedItems then
                changedItems[olditemid or "empty"] = true
                changedItems[itemid or "empty"] = true
            end
            slotcache[key] = iteminfo
            self:OnSlotChanged(bag, slot)
        end
    end
    return itemschanged, slotschanged
end

local categoriesrun = { [true] = {}, [false] = {}}
local recursionmagic = 12345


local function CheckCategory(catid, category, bag, slot, key, isbank, cache, used)
    if (categoriesrun[isbank][catid] or 0) == recursionmagic then return end
    categoriesrun[isbank][catid] = recursionmagic

    if not cache[catid] then
        cache[catid] = {}
    end
    local wasMatch = cache[catid][key]
    cache[catid][key] = nil
    local anymatch
    local catmatch = false
    cache[catid]["Other"] = nil
    for ruleid, rule in ipairs(category) do
        local rulematch
        if rule.type == "Other" then
            cache[catid]["Other"] = true
        else
            if rule.type == "Category" then
                if rule.category and categories[rule.category] then
                    anymatch = (CheckCategory(rule.category,categories[rule.category], bag, slot, key, isbank, cache, used) and Baggins:CategoryInUse(rule.category, isbank)) or anymatch
                end
            end

            local operation
            if ruleid == 1 then
                operation = "OR"
            else
                operation = rule.operation or "OR"
            end
            local ruleType = RuleTypes[rule.type]
            -- Skip rules that can't change the result (rules combine left to right):
            -- OR on an already-true result, AND/NOT on an already-false one.
            local skip = (operation == "OR" and catmatch) or (operation ~= "OR" and not catmatch)
            if skip then --luacheck: ignore 542
                -- result can't change
            else
                rulematch = (ruleType and ruleType.Matches(bag,slot,rule))
            end
            if skip then --luacheck: ignore 542
                -- skipped: catmatch unchanged
            elseif operation == "OR" then
                catmatch = catmatch or rulematch
            elseif operation == "AND" then
                catmatch = catmatch and rulematch
            elseif operation == "NOT" then
                catmatch = catmatch and (not rulematch)
            end
        end
    end


    if catmatch then
        cache[catid][key] = true
    end

    if not wasMatch and catmatch then
        Baggins:FireSignal("CategoryMatchAdded", catid, key, isbank)
    elseif wasMatch and not catmatch then
        Baggins:FireSignal("CategoryMatchRemoved", catid, key, isbank)
    elseif catmatch and wasMatch then
        Baggins:FireSignal("SlotMoved", catid, key, isbank)
    end

    return catmatch or anymatch
end

function Baggins:OnSlotChanged(bag, slot)
    recursionmagic = recursionmagic + 1
    local isbank
    local cache
    local used
    if BagTypes[bag] == 2 or BagTypes[bag] == 4 then
        used = bankuseditems
        cache = bankcategorycache
        isbank = true
    else
        used = useditems
        cache = categorycache
        isbank = false	-- nil ain't good enuf because of how :CategoryInUse treats nils
    end

    local key = bag..":"..slot
    if not used[key] then
        used[key] = false
    end
    local anymatch
    if type(categories) ~= "table" then
        self:SetCategoryTable(self.db.profile.categories)
    end
    for catid, category in pairs(categories) do
        if self:CategoryInUse(catid, isbank) then
        --if true then
            anymatch = CheckCategory(catid, category, bag, slot, key, isbank, cache, used) or anymatch
        end
    end


    for catid, _ in pairs(categories) do
        if cache[catid] and cache[catid]["Other"] then
            local wasMatch = cache[catid][key]
            local catmatch
            if not anymatch then
                cache[catid][key] = true
                catmatch = true
            else
                cache[catid][key] = nil
            end
            if not wasMatch and catmatch then
                self:FireSignal("CategoryMatchAdded", catid, key, isbank)
            elseif wasMatch and not catmatch then
                self:FireSignal("CategoryMatchRemoved", catid, key, isbank)
            elseif catmatch and wasMatch then
                self:FireSignal("SlotMoved", catid, key, isbank)
            end
            cache[catid]["Other"] = nil
        end
    end

end

function Baggins:OnRuleChanged()
    -- bank slots must be re-categorized against the new rules next time the bank opens
    self.doInitialBankUpdate = true
    self:ForceFullUpdate()
    self:Baggins_CategoriesChanged()
end

local function ClearCache(cache)
    for k, v in pairs(cache) do
        if type(v) == "table" then
            ClearCache(v)
        else
            cache[k] = nil
        end
    end
end

-- Tooltip text per slot, shared by the filters that read tooltips (Tooltip, Bind).
-- Fetching and unpacking a tooltip is the most expensive part of categorizing an
-- item, and an item is usually tested against several tooltip rules.
-- Entries are reused only while the slot holds the same item in the same bound state.

function Baggins:GetSlotTooltipLines(bag, slot) --luacheck: ignore 212
    if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then
        return nil
    end
    local link = C_Container.GetContainerItemLink(bag, slot)
    if not link then
        return nil
    end
    local info = C_Container.GetContainerItemInfo(bag, slot)
    local bound = info and info.isBound or false
    local key = bag .. ":" .. slot
    local entry = tooltipCache[key]
    if entry and entry.link == link and entry.bound == bound
        and (entry.complete or entry.gen == tooltipScanGen) then
        return entry.lines
    end

    local tooltipData = C_TooltipInfo.GetBagItem(bag, slot)
    if not tooltipData then
        return nil
    end
    if TooltipUtil and TooltipUtil.SurfaceArgs then
        TooltipUtil.SurfaceArgs(tooltipData)
        for _, line in ipairs(tooltipData.lines) do
            TooltipUtil.SurfaceArgs(line)
        end
    end
    local lines = {}
    for i = 1, #tooltipData.lines do
        local line = tooltipData.lines[i]
        lines[i] = { left = line.leftText, right = line.rightText }
    end
    -- An unloaded item's tooltip may be incomplete: keep it only for this scan.
    local GetItemInfoFn = C_Item and C_Item.GetItemInfo or GetItemInfo
    tooltipCache[key] = {
        link = link, bound = bound, lines = lines,
        complete = GetItemInfoFn(link) and true or false,
        gen = tooltipScanGen,
    }
    return lines
end

function Baggins:ClearSortingCaches() --luacheck: ignore 212
    wipe(tooltipCache)
    ClearCache(bankuseditems)
    ClearCache(bankcategorycache)
    ClearCache(useditems)
    ClearCache(categorycache)
    ClearCache(slotcache)
end


function Baggins:ForceFullRefresh()
    self:ClearSortingCaches()
    self:ClearSectionCaches()
    self:ForceFullUpdate()
end

-- skipBank: leave bank bags alone (used when the bank was just scanned)
function Baggins:ForceFullUpdate(skipBank)
    --local start = GetTime()
    local maxBagID = Baggins:IsForeverWow() and 14 or 11
    local function check(bagid)
        if skipBank and (BagTypes[bagid] == 2 or BagTypes[bagid] == 4) then
            return
        end
        self:CheckSlotsChanged(bagid, true)
    end

    for bagid = 0, maxBagID do
        check(bagid)
    end
    if not Baggins:IsCataWow() and not Baggins:IsMistWow() then
        check(-2)
    end
    check(-1)
    self:Baggins_CategoriesChanged()
end

-- onlyChanged: only re-categorize slots whose contents differ from the cache
function Baggins:ForceFullBankUpdate(onlyChanged)
    local force = not onlyChanged
    for bagid in LBU:IterateBags("BANK") do
        self:CheckSlotsChanged(bagid, force)
    end
    if Baggins:IsRetailWow() then
        for bagid in LBU:IterateBags("REAGENTBANK") do
            self:CheckSlotsChanged(bagid, force)
        end
    end

end

function Baggins:GetIncludeRule(category,create) --luacheck: ignore 212
    local numrules = #category
    for i = numrules,1,-1 do
        if category[i].type == "ItemID" then
            if category[i].operation ~= "NOT" then
                return category[i]
            end
        end
    end
    if create then
        local newrule = { type="ItemID", operation="OR"}
        tinsert( category, newrule )
        return newrule
    end
end

function Baggins:GetExcludeRule(category,create) --luacheck: ignore 212
    local numrules = #category
    for i = numrules,1,-1 do
        if category[i].type == "ItemID" then
            if category[i].operation == "NOT" then
                return category[i]
            end
        end
    end
    if create then
        local newrule = { type="ItemID", operation="NOT"}
        tinsert( category, newrule )
        return newrule
    end
end

function Baggins:IncludeItemInCategory(catname, itemid)
    local cat = categories[catname]
    if not cat then return end

    for _, rule in ipairs(cat) do
        if rule.ids and rule.operation == "NOT" then
            rule.ids[itemid] = nil
        end
    end
    local rule = self:GetIncludeRule(cat,true)
    if not rule.ids then
        rule.ids = {}
    end
    rule.ids[itemid] = true
    self:RebuildCategoryOptions()
    self:ForceFullUpdate()
end

function Baggins:ExcludeItemFromCategory(catname, itemid)
    local cat = categories[catname]
    if not cat then return end

    for _, rule in ipairs(cat) do
        if rule.ids and rule.operation ~= "NOT" then
            rule.ids[itemid] = nil
        end
    end
    local rule = self:GetExcludeRule(cat,true)
    if not rule.ids then
        rule.ids = {}
    end
    rule.ids[itemid] = true
    self:RebuildCategoryOptions()
    self:ForceFullUpdate()
end

function Baggins:GetRuleDefinition(rulename) --luacheck: ignore 212
    return RuleTypes[rulename]
end

function Baggins:GetCachedItem(item) --luacheck: ignore 212
    return slotcache[item]
end

-- Initialize module
BuildBagTypes()
