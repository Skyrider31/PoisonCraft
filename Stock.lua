local _, PC = ...
if not PC.isRogue then
    return
end

local Stock = {}
PC.Stock = Stock

Stock.atPoisonVendor = false
Stock.vendorItems = {}
Stock.didAutoBuyThisVisit = false
Stock.openedUIThisVisit = false
Stock.autoBuyScheduled = false
Stock.vendorVisitID = 0
Stock.lastAutoBuyTime = 0
Stock.inFlightPurchases = {}
Stock.inFlightClearAt = 0
Stock.openSkillIndexByItemID = {}
Stock.craftButton = nil
Stock.pendingCraftAttrUpdate = false
Stock.craftPendingUntil = 0

local MIN_TARGET = 0
local MAX_TARGET = 200

-- Target quota getters & setters (saved per character in PoisonCraftCharDB.targets)
function Stock:GetTarget(familyKey)
    if PC.charDB and PC.charDB.targets and PC.charDB.targets[familyKey] ~= nil then
        return PC.charDB.targets[familyKey]
    end
    return 0
end

function Stock:SetTarget(familyKey, value)
    if not (PC.charDB and PC.charDB.targets) then
        return
    end
    local clamped = math.max(MIN_TARGET, math.min(MAX_TARGET, math.floor(value or 0)))
    PC.charDB.targets[familyKey] = clamped

    if PC.UI then
        if PC.UI.UpdateStockDrawer then
            PC.UI:UpdateStockDrawer()
        end
        if PC.UI.UpdateWeaponIndicators then
            PC.UI:UpdateWeaponIndicators()
        end
    end
end

function Stock:AdjustTarget(familyKey, delta)
    self:SetTarget(familyKey, self:GetTarget(familyKey) + (delta or 0))
end

-- Check whether the currently open TradeSkill window is the Poisons profession
-- Supports both Classic TradeSkillFrame and modern C_TradeSkillUI (WoW Forever 16001)
function Stock:IsPoisonsWindowOpen()
    local poisonsName = PC.Data:GetPoisonsSpellName()
    if not poisonsName then
        return false
    end

    if TradeSkillFrame and TradeSkillFrame:IsShown() and GetTradeSkillLine then
        local lineName = GetTradeSkillLine()
        if lineName and lineName == poisonsName then
            return true
        end
    end

    if C_TradeSkillUI and C_TradeSkillUI.IsTradeSkillReady and C_TradeSkillUI.IsTradeSkillReady() then
        local childInfo = C_TradeSkillUI.GetChildProfessionInfo and C_TradeSkillUI.GetChildProfessionInfo()
        if childInfo and childInfo.professionName and childInfo.professionName == poisonsName then
            return true
        end
        local baseInfo = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
        if baseInfo and baseInfo.professionName and baseInfo.professionName == poisonsName then
            return true
        end
    end

    return false
end

-- Dynamically scan learned max-rank poison recipes on TRADE_SKILL_SHOW / TRADE_SKILL_UPDATE
function Stock:ScanTradeSkill(announceNew)
    if not self:IsPoisonsWindowOpen() then
        return 0
    end

    wipe(self.openSkillIndexByItemID)

    local bestByFamily = {}
    local scannedCount = 0

    if GetNumTradeSkills and GetTradeSkillInfo and TradeSkillFrame and TradeSkillFrame:IsShown() then
        local numSkills = GetNumTradeSkills() or 0
        for i = 1, numSkills do
            local _, skillType = GetTradeSkillInfo(i)
            if skillType and skillType ~= "header" and skillType ~= "subheader" then
                local itemLink = GetTradeSkillItemLink(i)
                local itemID = PC:GetItemIDFromLink(itemLink)
                local poisonInfo = itemID and PC.Data.PoisonByItemID[itemID] or nil

                if poisonInfo then
                    self.openSkillIndexByItemID[itemID] = i

                    local numReagents = GetTradeSkillNumReagents(i) or 0
                    local reagents = {}
                    for r = 1, numReagents do
                        local _, _, reagentCount = GetTradeSkillReagentInfo(i, r)
                        local rLink = GetTradeSkillReagentItemLink(i, r)
                        local rID = PC:GetItemIDFromLink(rLink)
                        if rID and reagentCount and reagentCount > 0 then
                            table.insert(reagents, {
                                itemID = rID,
                                count = reagentCount,
                            })
                        end
                    end

                    local minMade = GetTradeSkillNumMade(i)
                    local numMade = (minMade and minMade > 0) and minMade or 1

                    local existing = bestByFamily[poisonInfo.family]
                    if (not existing) or (poisonInfo.rank > existing.rank) then
                        bestByFamily[poisonInfo.family] = {
                            itemID = itemID,
                            family = poisonInfo.family,
                            rank = poisonInfo.rank,
                            roman = poisonInfo.roman,
                            numMade = numMade,
                            reagents = reagents,
                        }
                    end
                end
            end
        end
    elseif C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetRecipeSchematic then
        local recipeIDs = C_TradeSkillUI.GetAllRecipeIDs() or {}
        for _, recipeID in ipairs(recipeIDs) do
            local recipeInfo = C_TradeSkillUI.GetRecipeInfo and C_TradeSkillUI.GetRecipeInfo(recipeID)
            if not recipeInfo or recipeInfo.learned ~= false then
                local schematic = C_TradeSkillUI.GetRecipeSchematic(recipeID, false)
                local itemID = schematic and schematic.outputItemID
                local poisonInfo = itemID and PC.Data.PoisonByItemID[itemID] or nil

                if poisonInfo then
                    self.openSkillIndexByItemID[itemID] = recipeID

                    local reagents = {}
                    if schematic.reagentSlotSchematics then
                        for _, slot in ipairs(schematic.reagentSlotSchematics) do
                            if slot.required ~= false then
                                local firstReagent = slot.reagents and slot.reagents[1]
                                local rID = firstReagent and firstReagent.itemID
                                local rCount = slot.quantityRequired
                                if rID and rCount and rCount > 0 then
                                    table.insert(reagents, {
                                        itemID = rID,
                                        count = rCount,
                                    })
                                end
                            end
                        end
                    end

                    local numMade = (schematic.quantityMin and schematic.quantityMin > 0) and schematic.quantityMin or 1
                    local existing = bestByFamily[poisonInfo.family]
                    if (not existing) or (poisonInfo.rank > existing.rank) then
                        bestByFamily[poisonInfo.family] = {
                            itemID = itemID,
                            family = poisonInfo.family,
                            rank = poisonInfo.rank,
                            roman = poisonInfo.roman,
                            numMade = numMade,
                            reagents = reagents,
                        }
                    end
                end
            end
        end
    end

    if PC.charDB then
        PC.charDB.learnedRecipes = PC.charDB.learnedRecipes or {}
        local hadBefore = PC.Data:HasSyncedRecipes()
        for familyKey, recipe in pairs(bestByFamily) do
            if #recipe.reagents > 0 then
                PC.charDB.learnedRecipes[familyKey] = recipe
                scannedCount = scannedCount + 1
            end
        end
        if announceNew and not hadBefore and scannedCount > 0 then
            PC:Print(PC:L("MSG_RECIPES_SYNCED", scannedCount))
        end
    end

    return scannedCount
end

-- Exact differential calculation:
-- 1) Current poisons in bags per family
-- 2) Missing poisons = max(0, target - current)
-- 3) Raw reagents required across all 5 families
-- 4) Reagents to buy = max(0, rawNeeded - reagentsAlreadyInBags)
function Stock:CalculateNeeds()
    local currentPoisons = {}
    local missingPoisons = {}
    local rawReagentsNeeded = {}
    local toBuy = {}
    local toBuyList = {}
    local craftPlan = {}

    local totalMissingPoisons = 0
    local totalReagentsToBuy = 0
    local totalCraftableNow = 0
    local remainingReagents = {}

    local function GetRemainingReagent(itemID)
        if remainingReagents[itemID] == nil then
            remainingReagents[itemID] = PC.GetItemCount(itemID, false, false) or 0
        end
        return remainingReagents[itemID]
    end

    for _, familyKey in ipairs(PC.Data.FamilyOrder) do
        local current = PC.Data:GetFamilyBagCount(familyKey)
        local target = self:GetTarget(familyKey)
        local missing = math.max(0, target - current)

        currentPoisons[familyKey] = current
        missingPoisons[familyKey] = missing
        totalMissingPoisons = totalMissingPoisons + missing

        if missing > 0 then
            local recipe = PC.Data:GetTargetRecipe(familyKey)
            if recipe and recipe.reagents then
                local numMade = (recipe.numMade and recipe.numMade > 0) and recipe.numMade or 1
                local craftsNeeded = math.ceil(missing / numMade)

                -- Calculate how many crafts are possible right now with reagents in bags
                -- (reserving shared reagents like Deathweed / Crystal Vials across families)
                local maxCraftable = craftsNeeded
                for _, reagent in ipairs(recipe.reagents) do
                    local rawAdd = reagent.count * craftsNeeded
                    rawReagentsNeeded[reagent.itemID] = (rawReagentsNeeded[reagent.itemID] or 0) + rawAdd

                    local have = GetRemainingReagent(reagent.itemID)
                    local possible = math.floor(have / reagent.count)
                    if possible < maxCraftable then
                        maxCraftable = possible
                    end
                end

                if maxCraftable < 0 then
                    maxCraftable = 0
                end
                if maxCraftable > 0 then
                    for _, reagent in ipairs(recipe.reagents) do
                        local used = reagent.count * maxCraftable
                        remainingReagents[reagent.itemID] = math.max(0, GetRemainingReagent(reagent.itemID) - used)
                    end
                end
                totalCraftableNow = totalCraftableNow + (maxCraftable * numMade)

                table.insert(craftPlan, {
                    family = familyKey,
                    itemID = recipe.itemID,
                    roman = recipe.roman,
                    missing = missing,
                    craftsNeeded = craftsNeeded,
                    canCraftNow = maxCraftable,
                    numMade = numMade,
                })
            end
        end
    end

    if self.inFlightClearAt > 0 and GetTime() >= self.inFlightClearAt then
        wipe(self.inFlightPurchases)
        self.inFlightClearAt = 0
    end

    for reagentID, rawNeeded in pairs(rawReagentsNeeded) do
        local have = (PC.GetItemCount(reagentID, false, false) or 0) + (self.inFlightPurchases[reagentID] or 0)
        local buyQty = math.max(0, rawNeeded - have)
        if buyQty > 0 then
            toBuy[reagentID] = buyQty
            totalReagentsToBuy = totalReagentsToBuy + buyQty
            table.insert(toBuyList, {
                itemID = reagentID,
                qty = buyQty,
                have = have,
                raw = rawNeeded,
            })
        end
    end

    -- Direct vendor-bought Rogue supplies (e.g., Flash Powder for Vanish)
    local directCounts = {}
    local directMissing = {}
    for _, key in ipairs(PC.Data.DirectRestockOrder) do
        local item = PC.Data.DirectRestockItems[key]
        if item then
            local bagHave = PC.GetItemCount(item.itemID, false, false) or 0
            local have = bagHave + (self.inFlightPurchases[item.itemID] or 0)
            local target = self:GetTarget(key)
            local missing = math.max(0, target - have)
            directCounts[key] = bagHave
            directMissing[key] = missing

            if missing > 0 then
                toBuy[item.itemID] = (toBuy[item.itemID] or 0) + missing
                totalReagentsToBuy = totalReagentsToBuy + missing
                table.insert(toBuyList, {
                    itemID = item.itemID,
                    qty = missing,
                    have = have,
                    raw = target,
                })
            end
        end
    end

    table.sort(toBuyList, function(a, b)
        return a.itemID < b.itemID
    end)

    return {
        currentPoisons = currentPoisons,
        missingPoisons = missingPoisons,
        totalMissingPoisons = totalMissingPoisons,
        directCounts = directCounts,
        directMissing = directMissing,
        rawReagentsNeeded = rawReagentsNeeded,
        toBuy = toBuy,
        toBuyList = toBuyList,
        totalReagentsToBuy = totalReagentsToBuy,
        craftPlan = craftPlan,
        totalCraftableNow = totalCraftableNow,
    }
end

-- Inspect open merchant inventory and detect whether it sells any poison reagent
function Stock:ScanMerchant()
    wipe(self.vendorItems)
    self.atPoisonVendor = false

    if not (MerchantFrame and MerchantFrame:IsShown()) then
        return false
    end

    local numItems = GetMerchantNumItems() or 0
    for i = 1, numItems do
        local itemID = (GetMerchantItemID and GetMerchantItemID(i))
            or PC:GetItemIDFromLink(GetMerchantItemLink(i))
        local isReagent = itemID and PC.Data:IsReagent(itemID)
        local isPoisonSignature = itemID and (
            PC.Data.VendorTriggerItems[itemID]
            or (isReagent and not PC.Data.GenericVialItems[itemID])
        )

        if isReagent or isPoisonSignature then
            if isReagent then
                local _, _, price, quantity, numAvailable = PC.GetMerchantItemInfo(i)
                local maxStack = GetMerchantItemMaxStack and GetMerchantItemMaxStack(i) or nil
                if not maxStack or maxStack < 1 then
                    maxStack = select(8, PC.GetItemInfo(itemID)) or 20
                end
                if maxStack < 1 then
                    maxStack = 20
                end

                self.vendorItems[itemID] = {
                    index = i,
                    itemID = itemID,
                    price = price or 0,
                    quantity = (quantity and quantity > 0) and quantity or 1,
                    numAvailable = numAvailable or -1,
                    maxStack = maxStack,
                }
            end
            if isPoisonSignature then
                self.atPoisonVendor = true
            end
        end
    end

    if not self.atPoisonVendor then
        wipe(self.vendorItems)
    end

    return self.atPoisonVendor
end

-- Purchase missing reagents in compatible maxStack batches via BuyMerchantItem
function Stock:BuyMissingReagents(isManual)
    if not (MerchantFrame and MerchantFrame:IsShown()) then
        return 0
    end

    if not isManual and (GetTime() - (self.lastAutoBuyTime or 0)) < 1.5 then
        return 0
    end

    if not self:ScanMerchant() then
        return 0
    end

    local needs = self:CalculateNeeds()
    if #needs.toBuyList == 0 then
        if isManual then
            PC:Print(PC:L("MSG_NOTHING_TO_BUY"))
        end
        return 0
    end

    local availableMoney = GetMoney() or 0
    local outOfMoney = false
    local boughtParts = {}
    local totalBoughtCount = 0

    for _, entry in ipairs(needs.toBuyList) do
        local vItem = self.vendorItems[entry.itemID]
        if vItem then
            local remaining = entry.qty
            if vItem.numAvailable == 0 then
                remaining = 0
            elseif vItem.numAvailable > 0 then
                local maxUnits = vItem.numAvailable * vItem.quantity
                if remaining > maxUnits then
                    remaining = maxUnits
                end
            end

            local purchasedThisItem = 0
            if remaining > 0 then
                -- Note: BuyMerchantItem(index, count) always takes exact item count (up to maxStack),
                -- even for items sold by default in stacks of 5 (Empty/Leaded/Crystal Vials).
                local unitPrice = (vItem.price > 0) and (vItem.price / vItem.quantity) or 0
                while remaining > 0 do
                    local batch = math.min(remaining, vItem.maxStack)
                    if unitPrice > 0 then
                        local maxAffordable = math.floor(availableMoney / unitPrice)
                        if maxAffordable <= 0 then
                            outOfMoney = true
                            break
                        end
                        if batch > maxAffordable then
                            batch = maxAffordable
                            outOfMoney = true
                        end
                    end

                    BuyMerchantItem(vItem.index, batch)
                    availableMoney = availableMoney - math.ceil(unitPrice * batch)
                    purchasedThisItem = purchasedThisItem + batch
                    remaining = remaining - batch

                    if outOfMoney then
                        break
                    end
                end
            end

            if purchasedThisItem > 0 then
                totalBoughtCount = totalBoughtCount + purchasedThisItem
                self.inFlightPurchases[entry.itemID] = (self.inFlightPurchases[entry.itemID] or 0) + purchasedThisItem
                self.inFlightClearAt = GetTime() + 2.0
                local itemName = PC.Data:GetItemDisplayName(entry.itemID)
                table.insert(
                    boughtParts,
                    PC.Colors.HEX_TOXIC .. purchasedThisItem .. "x " .. itemName .. PC.Colors.HEX_RESET
                )
            end

            if outOfMoney then
                break
            end
        end
    end

    if #boughtParts > 0 then
        if not isManual then
            self.lastAutoBuyTime = GetTime()
        end
        PC:Print(PC:L("MSG_BOUGHT_SUMMARY", table.concat(boughtParts, ", ")))
    elseif isManual and not outOfMoney then
        PC:Print(PC:L("MSG_NOTHING_TO_BUY"))
    end

    if outOfMoney then
        PC:Print(PC:L("MSG_NOT_ENOUGH_MONEY"))
    end

    C_Timer.After(0.25, function()
        if PC.UI and PC.UI.UpdateStockDrawer then
            PC.UI:UpdateStockDrawer()
        end
    end)

    return totalBoughtCount
end

-- Register the SecureAction Craft button
function Stock:RegisterCraftButton(button)
    self.craftButton = button
    button:RegisterForClicks("LeftButtonUp")
    self:UpdateCraftButtonAttributes()

    button:SetScript("PostClick", function()
        if self:IsPoisonsWindowOpen() then
            self:ScanTradeSkill(false)
            self:CraftNextMissing()
        else
            self.craftPendingUntil = GetTime() + 1.5
        end
    end)
end

-- Keep the Craft button combat-safe:
-- * When Poisons window is closed: secure macro casts Poisons (spell 2842)
-- * When Poisons window is open: clears secure action so click only triggers DoTradeSkill
function Stock:UpdateCraftButtonAttributes()
    local btn = self.craftButton
    if not btn then
        return
    end

    if InCombatLockdown() then
        self.pendingCraftAttrUpdate = true
        return
    end

    self.pendingCraftAttrUpdate = false
    btn:SetAttribute("useOnKeyDown", false)

    if self:IsPoisonsWindowOpen() then
        btn:SetAttribute("type", nil)
        btn:SetAttribute("macrotext", nil)
    else
        local spellName = PC.Data:GetPoisonsSpellName()
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("macrotext", "/cast " .. spellName)
    end
end

-- Craft the next missing poison batch via DoTradeSkill
function Stock:CraftNextMissing()
    if not self:IsPoisonsWindowOpen() then
        return false
    end

    if next(self.openSkillIndexByItemID) == nil then
        self:ScanTradeSkill(false)
    end

    local needs = self:CalculateNeeds()
    if #needs.craftPlan == 0 then
        return false
    end

    local foundRecipeNotCraftable = false
    for _, entry in ipairs(needs.craftPlan) do
        local skillIndex = self.openSkillIndexByItemID[entry.itemID]

        -- Fallback: if exact itemID wasn't found in open skills, try any known rank of the family
        if not skillIndex then
            local family = PC.Data.Families[entry.family]
            if family then
                for _, rankInfo in ipairs(family.ranks) do
                    if self.openSkillIndexByItemID[rankInfo.itemID] then
                        skillIndex = self.openSkillIndexByItemID[rankInfo.itemID]
                        entry.itemID = rankInfo.itemID
                        break
                    end
                end
            end
        end

        if skillIndex then
            local numAvailable = 0
            if DoTradeSkill and GetTradeSkillInfo and TradeSkillFrame and TradeSkillFrame:IsShown() then
                local _, _, avail = GetTradeSkillInfo(skillIndex)
                numAvailable = avail or 0
            elseif C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo then
                local rInfo = C_TradeSkillUI.GetRecipeInfo(skillIndex)
                numAvailable = (rInfo and rInfo.numAvailable) or entry.canCraftNow or 0
            end

            local craftCount = math.min(entry.craftsNeeded, numAvailable)
            if craftCount > 0 then
                if DoTradeSkill and TradeSkillFrame and TradeSkillFrame:IsShown() then
                    DoTradeSkill(skillIndex, craftCount)
                elseif C_TradeSkillUI and C_TradeSkillUI.CraftRecipe then
                    C_TradeSkillUI.CraftRecipe(skillIndex, craftCount)
                end
                PC:Print(PC:L("MSG_CRAFTING", craftCount, PC.Data:GetItemDisplayName(entry.itemID)))
                return true
            else
                foundRecipeNotCraftable = true
            end
        end
    end

    if foundRecipeNotCraftable then
        PC:Print(PC:L("MSG_CRAFT_NEED_MATS"))
    else
        PC:Print(PC:L("MSG_CRAFT_NO_SKILL"))
    end
    return false
end

function Stock:Init()
    PC:RegisterEventHandler("TRADE_SKILL_SHOW", function()
        if not self:IsPoisonsWindowOpen() then
            self:UpdateCraftButtonAttributes()
            return
        end

        self:ScanTradeSkill(true)
        self:UpdateCraftButtonAttributes()

        if PC.UI and PC.UI.UpdateStockDrawer then
            PC.UI:UpdateStockDrawer()
        end

        if self.craftPendingUntil > GetTime() then
            self.craftPendingUntil = 0
            C_Timer.After(0.05, function()
                if self:IsPoisonsWindowOpen() then
                    pcall(self.CraftNextMissing, self)
                end
            end)
        end
    end)

    local function OnTradeSkillRefresh()
        if self:IsPoisonsWindowOpen() then
            self:ScanTradeSkill(false)
            self:UpdateCraftButtonAttributes()
            if PC.UI and PC.UI.UpdateStockDrawer then
                PC.UI:UpdateStockDrawer()
            end
        end
    end

    PC:RegisterEventHandler("TRADE_SKILL_UPDATE", OnTradeSkillRefresh)
    PC:RegisterEventHandler("TRADE_SKILL_LIST_UPDATE", OnTradeSkillRefresh)
    PC:RegisterEventHandler("TRADE_SKILL_DATA_SOURCE_CHANGED", OnTradeSkillRefresh)

    PC:RegisterEventHandler("TRADE_SKILL_CLOSE", function()
        wipe(self.openSkillIndexByItemID)
        self.craftPendingUntil = 0
        self:UpdateCraftButtonAttributes()
        if PC.UI and PC.UI.UpdateStockDrawer then
            PC.UI:UpdateStockDrawer()
        end
    end)

    local function TryAutoBuy(visitID, attempt)
        if visitID ~= self.vendorVisitID then
            return
        end
        if not (MerchantFrame and MerchantFrame:IsShown()) then
            return
        end
        if self.didAutoBuyThisVisit or not (PC.db and PC.db.autoBuy) then
            return
        end

        local isVendor = self:ScanMerchant()
        if not isVendor then
            if attempt < 3 then
                C_Timer.After(0.35, function()
                    TryAutoBuy(visitID, attempt + 1)
                end)
            end
            return
        end

        local needs = self:CalculateNeeds()
        if #needs.toBuyList == 0 then
            self.didAutoBuyThisVisit = true
            return
        end

        local bought = self:BuyMissingReagents(false)
        if bought > 0 then
            self.didAutoBuyThisVisit = true
        elseif attempt < 3 then
            -- Vendor inventory links/slots may still be populating; retry briefly
            C_Timer.After(0.45, function()
                TryAutoBuy(visitID, attempt + 1)
            end)
        end
    end

    local function HandlePoisonVendorOpen(visitID)
        if visitID and visitID ~= self.vendorVisitID then
            return
        end
        if not (MerchantFrame and MerchantFrame:IsShown()) then
            return
        end

        local isVendor = self:ScanMerchant()
        if not isVendor then
            return
        end

        if not self.openedUIThisVisit then
            self.openedUIThisVisit = true
            if PC.UI and PC.UI.OpenStockDrawerForVendor then
                PC.UI:OpenStockDrawerForVendor()
            end
        end

        if PC.UI and PC.UI.UpdateStockDrawer then
            PC.UI:UpdateStockDrawer()
        end

        if PC.db and PC.db.autoBuy and not self.didAutoBuyThisVisit and not self.autoBuyScheduled then
            local currentVisit = self.vendorVisitID
            self.autoBuyScheduled = true
            C_Timer.After(0.35, function()
                self.autoBuyScheduled = false
                TryAutoBuy(currentVisit, 1)
            end)
        end
    end

    PC:RegisterEventHandler("BAG_UPDATE_DELAYED", function()
        if self.inFlightClearAt > 0 then
            wipe(self.inFlightPurchases)
            self.inFlightClearAt = 0
        end
    end)

    PC:RegisterEventHandler("MERCHANT_SHOW", function()
        self.vendorVisitID = (self.vendorVisitID or 0) + 1
        local visitID = self.vendorVisitID
        self.didAutoBuyThisVisit = false
        self.openedUIThisVisit = false
        self.autoBuyScheduled = false
        HandlePoisonVendorOpen(visitID)
        C_Timer.After(0.20, function()
            HandlePoisonVendorOpen(visitID)
        end)
    end)

    PC:RegisterEventHandler("MERCHANT_UPDATE", function()
        HandlePoisonVendorOpen(self.vendorVisitID)
    end)

    PC:RegisterEventHandler("MERCHANT_CLOSED", function()
        self.vendorVisitID = (self.vendorVisitID or 0) + 1
        self.atPoisonVendor = false
        self.didAutoBuyThisVisit = false
        self.openedUIThisVisit = false
        self.autoBuyScheduled = false
        wipe(self.vendorItems)
        if PC.UI and PC.UI.OnVendorClosed then
            PC.UI:OnVendorClosed()
        elseif PC.UI and PC.UI.UpdateStockDrawer then
            PC.UI:UpdateStockDrawer()
        end
    end)
end
