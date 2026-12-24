local _, PC = ...
if not PC.isRogue then
    return
end

local Raid = {}
PC.Raid = Raid

local MIN_TARGET = 0
local MAX_TARGET = 200
local SCAN_ITEM_TIMEOUT = 2.5
local PRICE_CHECK_TIMEOUT = 3.0
local MAX_STORED_TIERS = 25

-- Rogue PvE Raid Boss (lvl 63) caps on WoW Forever
Raid.ROGUE_HIT_CAP = 8.0
Raid.ROGUE_EXP_CAP = 6.5
Raid.FLASK_IDS = {
    accuracy   = 274273, -- Flask of Natural Accuracy (Hit)
    precision  = 274275, -- Flask of Natural Precision (Expertise / Dodge-Parry)
    aggression = 274274, -- Flask of Natural Aggression (Crit)
    swiftness  = 274276, -- Flask of Natural Swiftness (Haste)
    titans     = 13510,  -- Flask of the Titans (HP / outside Hyjal)
}

Raid.atAH = false
Raid.ahVisitID = 0
Raid.lastAutoScanVisitID = 0
Raid.sessionPrices = {} -- [itemID] = fresh price table from current AH visit

-- Price scanner state (strictly read-only, never auto-buys)
Raid.scanState = {
    active = false,
    token = 0,
    queue = {},
    index = 0,
    total = 0,
    done = 0,
    waitingItemID = nil,
    waitingSend = false,
}

-- Manual purchase / confirmation queue state (100% user-confirmed, zero auto-buy)
Raid.purchaseState = {
    active = false,
    mode = nil, -- "single" or "table"
    queue = {},
    index = 0,
    completedCount = 0,
    token = 0,
    step = "idle", -- "idle", "searching", "pricing", "need_prepare", "ready", "confirming", "error"
    itemID = nil,
    requestedQty = 0,
    buyQty = 0,
    isPartial = false,
    isCommodity = true,
    verifiedUnitPrice = nil,
    verifiedTotalPrice = nil,
    scanEstimatedTotal = nil,
    priceIncreased = false,
    auctionID = nil,
    legacyIndex = nil,
    errorMsg = nil,
}

-- =========================================================================
-- Formatting & API Helpers
-- =========================================================================
function Raid:IsModernAH()
    return (C_AuctionHouse ~= nil) and (C_AuctionHouse.SendSearchQuery ~= nil)
end

function Raid:IsAHOpen()
    if self.atAH then
        return true
    end
    if AuctionHouseFrame and AuctionHouseFrame:IsShown() then
        return true
    end
    if AuctionFrame and AuctionFrame:IsShown() then
        return true
    end
    return false
end

function Raid:GetCacheRealmKey()
    local realm = GetRealmName and GetRealmName() or "Default"
    local faction = UnitFactionGroup and UnitFactionGroup("player") or "Neutral"
    return tostring(realm) .. "-" .. tostring(faction)
end

function Raid:GetPriceCacheTable()
    if not PC.db then
        return nil
    end
    PC.db.raidPriceCache = PC.db.raidPriceCache or {}
    local key = self:GetCacheRealmKey()
    PC.db.raidPriceCache[key] = PC.db.raidPriceCache[key] or {}
    return PC.db.raidPriceCache[key]
end

function Raid:FormatMoney(copper)
    if type(copper) ~= "number" or copper < 0 then
        return "—"
    end
    copper = math.floor(copper + 0.5)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100

    local parts = {}
    if g > 0 then
        table.insert(parts, string.format("%d|cFFFFD700g|r", g))
    end
    if s > 0 or g > 0 then
        if g > 0 then
            table.insert(parts, string.format("%02d|cFFC7C7CFs|r", s))
        else
            table.insert(parts, string.format("%d|cFFC7C7CFs|r", s))
        end
    end
    if c > 0 or (g == 0 and s == 0) then
        if g > 0 or s > 0 then
            table.insert(parts, string.format("%02d|cFFEDA55Fc|r", c))
        else
            table.insert(parts, string.format("%d|cFFEDA55Fc|r", c))
        end
    end
    return table.concat(parts, " ")
end

function Raid:FormatMoneyCompact(copper)
    if type(copper) ~= "number" or copper < 0 then
        return "—"
    end
    copper = math.floor(copper + 0.5)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100

    if g >= 100 then
        return string.format("%d|cFFFFD700g|r", g)
    elseif g > 0 then
        if s > 0 then
            return string.format("%d|cFFFFD700g|r%02d|cFFC7C7CFs|r", g, s)
        end
        return string.format("%d|cFFFFD700g|r", g)
    elseif s > 0 then
        if c > 0 then
            return string.format("%d|cFFC7C7CFs|r%02d|cFFEDA55Fc|r", s, c)
        end
        return string.format("%d|cFFC7C7CFs|r", s)
    else
        return string.format("%d|cFFEDA55Fc|r", c)
    end
end

function Raid:FormatScanAge(scannedAt)
    if not scannedAt or scannedAt <= 0 then
        return ""
    end
    local delta = math.max(0, (time() or 0) - scannedAt)
    if delta < 60 then
        return string.format("%ds", delta)
    elseif delta < 3600 then
        return string.format("%dm", math.floor(delta / 60))
    elseif delta < 86400 then
        return string.format("%dh", math.floor(delta / 3600))
    else
        return string.format("%dd", math.floor(delta / 86400))
    end
end

function Raid:IsItemBoP(itemID)
    if not itemID then
        return false
    end
    local bindType = select(14, PC.GetItemInfo(itemID))
    if bindType == 1 then -- Enum.ItemBind.OnAcquire / LE_ITEM_BIND_ON_ACQUIRE
        return true
    end
    return false
end

function Raid:NotifyUI()
    if PC.UI and PC.UI.UpdateRaidTab then
        PC.UI:UpdateRaidTab()
    end
end

function Raid:ReportError(msg)
    if not msg or msg == "" then
        return
    end
    PC:Print(PC.Colors.HEX_RED .. msg .. PC.Colors.HEX_RESET)
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage(msg, 1.0, 0.2, 0.2)
    end
    if PlaySound then
        local soundID = (SOUNDKIT and SOUNDKIT.IG_QUEST_LOG_ABANDON_QUEST) or 847
        pcall(PlaySound, soundID)
    end
end

-- =========================================================================
-- Loadout Configuration & Inventory / Pending Mail Tracking
-- =========================================================================
function Raid:GetItemConfig(itemID)
    if PC.charDB and PC.charDB.raidConsums and PC.charDB.raidConsums[itemID] then
        local cfg = PC.charDB.raidConsums[itemID]
        return cfg.enabled and true or false, math.max(MIN_TARGET, math.min(MAX_TARGET, math.floor(cfg.target or 0)))
    end
    return false, 0
end

function Raid:EnsureItemConfig(itemID)
    if not PC.charDB then
        return nil
    end
    PC.charDB.raidConsums = PC.charDB.raidConsums or {}
    if not PC.charDB.raidConsums[itemID] then
        PC.charDB.raidConsums[itemID] = { enabled = false, target = 0 }
    end
    return PC.charDB.raidConsums[itemID]
end

function Raid:SetItemEnabled(itemID, enabled)
    local cfg = self:EnsureItemConfig(itemID)
    if not cfg then
        return
    end
    local info = PC.Data.RaidConsumByItemID[itemID]
    cfg.enabled = enabled and true or false
    -- When checking an item that still has target 0, give it a sensible starter target
    if cfg.enabled and (cfg.target or 0) == 0 then
        cfg.target = (info and info.defaultStep) or 5
    end
    self:NotifyUI()
    if PC.UI and PC.UI.UpdateRaidBarLayout then
        PC.UI:UpdateRaidBarLayout()
    end
end

function Raid:ToggleItemEnabled(itemID)
    local enabled = self:GetItemConfig(itemID)
    self:SetItemEnabled(itemID, not enabled)
end

function Raid:SetItemTarget(itemID, value)
    local cfg = self:EnsureItemConfig(itemID)
    if not cfg then
        return
    end
    local prevEnabled = cfg.enabled and true or false
    local prevTarget = cfg.target or 0
    local clamped = math.max(MIN_TARGET, math.min(MAX_TARGET, math.floor(value or 0)))
    cfg.target = clamped
    if clamped > 0 and prevTarget == 0 then
        cfg.enabled = true
    elseif clamped == 0 then
        cfg.enabled = false
    end
    self:NotifyUI()
    if prevEnabled ~= (cfg.enabled and true or false) and PC.UI and PC.UI.UpdateRaidBarLayout then
        PC.UI:UpdateRaidBarLayout()
    end
end

function Raid:AdjustItemTarget(itemID, delta)
    local _, target = self:GetItemConfig(itemID)
    self:SetItemTarget(itemID, target + (delta or 0))
end

function Raid:GetBagCount(itemID)
    return PC.GetItemCount(itemID, false, false) or 0
end

function Raid:GetTotalWithBankCount(itemID)
    return PC.GetItemCount(itemID, true, false) or 0
end

function Raid:GetPendingMailCount(itemID)
    if not (PC.charDB and PC.charDB.raidPendingMail) then
        return 0
    end
    local entry = PC.charDB.raidPendingMail[itemID]
    if entry and entry.qty and entry.qty > 0 then
        return entry.qty
    end
    return 0
end

function Raid:GetTotalPendingMailItems()
    if not (PC.charDB and PC.charDB.raidPendingMail) then
        return 0
    end
    local total = 0
    for _, entry in pairs(PC.charDB.raidPendingMail) do
        if entry and entry.qty and entry.qty > 0 then
            total = total + entry.qty
        end
    end
    return total
end

function Raid:AddPendingMail(itemID, qty)
    if not PC.charDB or not itemID or not qty or qty <= 0 then
        return
    end
    PC.charDB.raidPendingMail = PC.charDB.raidPendingMail or {}
    local bagNow = self:GetBagCount(itemID)
    local existing = PC.charDB.raidPendingMail[itemID]
    if existing then
        existing.qty = (existing.qty or 0) + qty
        existing.lastBag = bagNow
        existing.at = time() or 0
    else
        PC.charDB.raidPendingMail[itemID] = {
            qty = qty,
            lastBag = bagNow,
            at = time() or 0,
        }
    end
end

function Raid:ClearPendingMail(itemID)
    if not (PC.charDB and PC.charDB.raidPendingMail) then
        return
    end
    if itemID then
        PC.charDB.raidPendingMail[itemID] = nil
    else
        wipe(PC.charDB.raidPendingMail)
    end
    self:NotifyUI()
end

-- Automatically reduce pending-mail counter when player loots bought items from mailbox
function Raid:ReconcilePendingMail()
    if not (PC.charDB and PC.charDB.raidPendingMail) then
        return
    end
    local changed = false
    for itemID, entry in pairs(PC.charDB.raidPendingMail) do
        local bagNow = self:GetBagCount(itemID)
        local lastBag = entry.lastBag or bagNow
        if bagNow > lastBag then
            local gained = bagNow - lastBag
            entry.qty = math.max(0, (entry.qty or 0) - gained)
            changed = true
        end
        entry.lastBag = bagNow
        if (entry.qty or 0) <= 0 then
            PC.charDB.raidPendingMail[itemID] = nil
            changed = true
        end
    end
    if changed then
        self:NotifyUI()
    end
end

function Raid:GetEffectiveCount(itemID)
    return self:GetBagCount(itemID) + self:GetPendingMailCount(itemID)
end

function Raid:GetMissingCount(itemID)
    local _, target = self:GetItemConfig(itemID)
    if target <= 0 then
        return 0
    end
    return math.max(0, target - self:GetEffectiveCount(itemID))
end

-- =========================================================================
-- Live Rogue Stat Detection & Automatic Flask Recommendation (Hyjal)
-- =========================================================================
function Raid:GetPlayerCombatStats()
    local hitMod = 0
    if GetHitModifier then
        local ok, val = pcall(GetHitModifier)
        if ok and type(val) == "number" then
            hitMod = val
        end
    end

    local hitRatingBonus = 0
    if GetCombatRatingBonus and CR_HIT_MELEE then
        local ok, val = pcall(GetCombatRatingBonus, CR_HIT_MELEE)
        if ok and type(val) == "number" then
            hitRatingBonus = val
        end
    end

    local hitPct = math.max(0, hitMod + hitRatingBonus)

    local expPct = 0
    local hasExpAPI = false
    if GetExpertisePercent then
        local ok, mhExp = pcall(GetExpertisePercent)
        if ok and type(mhExp) == "number" then
            expPct = math.max(0, mhExp)
            hasExpAPI = true
        end
    end
    if not hasExpAPI and GetExpertise then
        local ok, mhVal = pcall(GetExpertise)
        if ok and type(mhVal) == "number" then
            expPct = math.max(0, mhVal * 0.25)
            hasExpAPI = true
        end
    end
    if not hasExpAPI and GetCombatRatingBonus and CR_EXPERTISE then
        local ok, val = pcall(GetCombatRatingBonus, CR_EXPERTISE)
        if ok and type(val) == "number" then
            expPct = math.max(0, val * 0.25)
            hasExpAPI = true
        end
    end

    return hitPct, expPct, hasExpAPI
end

function Raid:GetRecommendedFlask()
    local hitPct, expPct, hasExpAPI = self:GetPlayerCombatStats()
    local hitCapped = (hitPct >= (self.ROGUE_HIT_CAP - 0.05))
    local expCapped = (not hasExpAPI) or (expPct >= (self.ROGUE_EXP_CAP - 0.05))

    local itemID, shortName, reason
    if not hitCapped then
        itemID = self.FLASK_IDS.accuracy
        shortName = "Natural Accuracy"
        reason = PC:L("RAID_FLASK_REASON_HIT", hitPct)
    elseif hasExpAPI and not expCapped then
        itemID = self.FLASK_IDS.precision
        shortName = "Natural Precision"
        reason = PC:L("RAID_FLASK_REASON_EXP", expPct)
    else
        itemID = self.FLASK_IDS.aggression
        shortName = "Natural Aggression"
        reason = PC:L("RAID_FLASK_REASON_CAP")
    end

    return {
        itemID = itemID,
        shortName = shortName,
        fullName = PC.Data:GetItemDisplayName(itemID),
        reason = reason,
        hitPct = hitPct,
        expPct = expPct,
        hasExpAPI = hasExpAPI,
        hitCapped = hitCapped,
        expCapped = expCapped,
    }
end

-- Select the auto-recommended flask in the table (unchecking other flasks to prevent conflicts)
function Raid:ApplyRecommendedFlask()
    local rec = self:GetRecommendedFlask()
    local flaskCat = PC.Data.RaidCategoryByKey and PC.Data.RaidCategoryByKey.flask
    if not (rec and rec.itemID and flaskCat) then
        return
    end

    -- Preserve an existing flask target if one was already set
    local preservedTarget = 0
    for _, item in ipairs(flaskCat.items) do
        local enabled, target = self:GetItemConfig(item.itemID)
        if enabled and target > preservedTarget then
            preservedTarget = target
        end
    end

    for _, item in ipairs(flaskCat.items) do
        local cfg = self:EnsureItemConfig(item.itemID)
        if cfg then
            if item.itemID == rec.itemID then
                cfg.enabled = true
                if (cfg.target or 0) == 0 then
                    cfg.target = (preservedTarget > 0) and preservedTarget or (flaskCat.defaultStep or 1)
                end
            else
                cfg.enabled = false
            end
        end
    end

    PC:Print(PC:L("RAID_FLASK_MSG_APPLIED", rec.fullName, rec.reason))
    self:NotifyUI()
    if PC.UI and PC.UI.UpdateRaidBarLayout then
        PC.UI:UpdateRaidBarLayout()
    end
end

-- =========================================================================
-- Non-Stackable Category Conflict Detection
-- =========================================================================
function Raid:GetConflicts()
    local byCategory = {}
    local conflictingItems = {}
    local conflictCatNames = {}
    local hasConflicts = false

    for _, cat in ipairs(PC.Data.RaidConsumCategories) do
        if not cat.stackable then
            local activeList = {}
            for _, item in ipairs(cat.items) do
                local enabled = self:GetItemConfig(item.itemID)
                if enabled then
                    table.insert(activeList, item.itemID)
                end
            end

            if #activeList > 1 then
                hasConflicts = true
                byCategory[cat.key] = activeList
                table.insert(conflictCatNames, PC:L("RAID_CAT_" .. cat.key))
                for _, id in ipairs(activeList) do
                    conflictingItems[id] = cat.key
                end
            end
        end
    end

    return {
        hasConflicts = hasConflicts,
        byCategory = byCategory,
        conflictingItems = conflictingItems,
        catNames = conflictCatNames,
        summaryText = table.concat(conflictCatNames, ", "),
    }
end

-- Check if player has another non-stackable item in bags (informational tooltip warning only)
function Raid:GetOtherBagItemInCategory(itemID)
    local info = PC.Data.RaidConsumByItemID[itemID]
    if not info or info.stackable then
        return nil, 0
    end
    for _, other in ipairs(info.category.items) do
        if other.itemID ~= itemID then
            local cnt = self:GetBagCount(other.itemID)
            if cnt > 0 then
                return other.itemID, cnt
            end
        end
    end
    return nil, 0
end

-- Strict validation for single-item refill: errors if non-stackable conflict exists
function Raid:ValidateItemRefill(itemID)
    local info = PC.Data.RaidConsumByItemID[itemID]
    if not info or info.stackable then
        return true, nil
    end

    local cat = info.category
    local catName = PC:L("RAID_CAT_" .. cat.key)

    -- 1) Check if category already has multiple checked items
    local conflicts = self:GetConflicts()
    if conflicts.byCategory[cat.key] then
        local names = {}
        for _, cid in ipairs(conflicts.byCategory[cat.key]) do
            table.insert(names, PC.Data:GetItemDisplayName(cid))
        end
        return false, PC:L("RAID_ERR_CONFLICT_CAT", catName, table.concat(names, " + "))
    end

    -- 2) Check if another item in the same non-stackable category is enabled OR already bought at AH this session
    for _, other in ipairs(cat.items) do
        if other.itemID ~= itemID then
            local otherEnabled, otherTarget = self:GetItemConfig(other.itemID)
            local otherPending = self:GetPendingMailCount(other.itemID)
            if (otherEnabled and otherTarget > 0) or otherPending > 0 then
                return false, PC:L(
                    "RAID_ERR_CONFLICT_ITEM",
                    PC.Data:GetItemDisplayName(itemID),
                    PC.Data:GetItemDisplayName(other.itemID),
                    catName
                )
            end
        end
    end

    return true, nil
end

-- Strict validation for table refill: errors if any non-stackable category has conflicts
function Raid:ValidateTableRefill()
    local conflicts = self:GetConflicts()
    if conflicts.hasConflicts then
        local firstCatKey = nil
        for _, cat in ipairs(PC.Data.RaidConsumCategories) do
            if conflicts.byCategory[cat.key] then
                firstCatKey = cat.key
                break
            end
        end
        if firstCatKey then
            local names = {}
            for _, cid in ipairs(conflicts.byCategory[firstCatKey]) do
                table.insert(names, PC.Data:GetItemDisplayName(cid))
            end
            return false, PC:L("RAID_ERR_CONFLICT_CAT", PC:L("RAID_CAT_" .. firstCatKey), table.concat(names, " + "))
        end
    end

    -- Also check if an enabled missing item conflicts with a different item already purchased at AH in the same non-stackable category
    for _, cat in ipairs(PC.Data.RaidConsumCategories) do
        if not cat.stackable then
            local activeToBuy = nil
            local boughtOther = nil
            for _, item in ipairs(cat.items) do
                local enabled = self:GetItemConfig(item.itemID)
                if enabled and self:GetMissingCount(item.itemID) > 0 then
                    activeToBuy = item.itemID
                end
            end
            if activeToBuy then
                for _, item in ipairs(cat.items) do
                    if item.itemID ~= activeToBuy and self:GetPendingMailCount(item.itemID) > 0 then
                        boughtOther = item.itemID
                        break
                    end
                end
                if boughtOther then
                    return false, PC:L(
                        "RAID_ERR_CONFLICT_ITEM",
                        PC.Data:GetItemDisplayName(activeToBuy),
                        PC.Data:GetItemDisplayName(boughtOther),
                        PC:L("RAID_CAT_" .. cat.key)
                    )
                end
            end
        end
    end

    return true, nil
end

-- =========================================================================
-- AH Price Data & Orderbook Cost Estimation
-- =========================================================================
function Raid:StorePriceData(itemID, minUnitPrice, totalAvailable, tiers, isCommodity)
    local storedTiers = {}
    if tiers then
        local limit = math.min(#tiers, MAX_STORED_TIERS)
        for i = 1, limit do
            storedTiers[i] = {
                unitPrice = tiers[i].unitPrice,
                quantity = tiers[i].quantity,
            }
        end
    end

    local entry = {
        minUnitPrice = minUnitPrice,
        totalAvailable = totalAvailable or 0,
        tiers = storedTiers,
        isCommodity = (isCommodity ~= false),
        scannedAt = time() or 0,
        ahVisitID = self.ahVisitID,
    }

    self.sessionPrices[itemID] = entry
    local cache = self:GetPriceCacheTable()
    if cache then
        cache[itemID] = entry
    end
end

function Raid:GetPriceData(itemID)
    local fresh = self.sessionPrices[itemID]
    if fresh then
        return fresh, true
    end
    local cache = self:GetPriceCacheTable()
    local cached = cache and cache[itemID] or nil
    if cached then
        local isFresh = self.atAH and (cached.ahVisitID == self.ahVisitID)
        return cached, isFresh
    end
    return nil, false
end

-- Exact orderbook cost calculation for buying `qty` units of `itemID`
function Raid:EstimateItemCost(itemID, qty)
    if self:IsItemBoP(itemID) then
        return {
            status = "bop",
            totalCopper = 0,
            coveredQty = 0,
            missingOnAH = qty or 0,
            unitPrice = nil,
            available = 0,
            isFresh = false,
            scannedAt = nil,
        }
    end

    local data, isFresh = self:GetPriceData(itemID)
    if not data then
        return {
            status = "unscanned",
            totalCopper = 0,
            coveredQty = 0,
            missingOnAH = qty or 0,
            unitPrice = nil,
            available = 0,
            isFresh = false,
            scannedAt = nil,
        }
    end

    local available = data.totalAvailable or 0
    if available <= 0 or not data.minUnitPrice then
        return {
            status = "none",
            totalCopper = 0,
            coveredQty = 0,
            missingOnAH = qty or 0,
            unitPrice = nil,
            available = 0,
            isFresh = isFresh,
            scannedAt = data.scannedAt,
        }
    end

    local needed = math.max(0, qty or 0)
    if needed == 0 then
        return {
            status = "ok",
            totalCopper = 0,
            coveredQty = 0,
            missingOnAH = 0,
            unitPrice = data.minUnitPrice,
            available = available,
            isFresh = isFresh,
            scannedAt = data.scannedAt,
        }
    end

    local remaining = needed
    local totalCopper = 0
    local covered = 0

    if data.tiers and #data.tiers > 0 then
        for _, tier in ipairs(data.tiers) do
            if remaining <= 0 then
                break
            end
            local take = math.min(remaining, tier.quantity or 0)
            if take > 0 then
                totalCopper = totalCopper + (take * (tier.unitPrice or 0))
                covered = covered + take
                remaining = remaining - take
            end
        end
        -- If there is still more supply beyond MAX_STORED_TIERS, estimate remainder at last known tier price
        if remaining > 0 and available > covered then
            local extraAvail = math.min(remaining, available - covered)
            local lastPrice = data.tiers[#data.tiers].unitPrice or data.minUnitPrice
            totalCopper = totalCopper + (extraAvail * lastPrice)
            covered = covered + extraAvail
            remaining = remaining - extraAvail
        end
    else
        local take = math.min(remaining, available)
        totalCopper = take * data.minUnitPrice
        covered = take
        remaining = remaining - take
    end

    return {
        status = (remaining > 0) and "partial" or "ok",
        totalCopper = totalCopper,
        coveredQty = covered,
        missingOnAH = remaining,
        unitPrice = data.minUnitPrice,
        available = available,
        isFresh = isFresh,
        scannedAt = data.scannedAt,
    }
end

function Raid:CalculateSummary()
    local conflicts = self:GetConflicts()
    local selectedCount = 0
    local missingItemsCount = 0
    local missingUnitsCount = 0
    local totalCopper = 0
    local unscannedMissingCount = 0
    local unavailableMissingCount = 0
    local partialMissingCount = 0
    local bopMissingCount = 0
    local missingQueue = {}

    for _, item in ipairs(PC.Data.RaidConsumList) do
        local enabled, target = self:GetItemConfig(item.itemID)
        if enabled and target > 0 then
            selectedCount = selectedCount + 1
            local missing = self:GetMissingCount(item.itemID)
            if missing > 0 then
                missingItemsCount = missingItemsCount + 1
                missingUnitsCount = missingUnitsCount + missing

                local est = self:EstimateItemCost(item.itemID, missing)
                if est.status == "bop" then
                    bopMissingCount = bopMissingCount + 1
                else
                    table.insert(missingQueue, {
                        itemID = item.itemID,
                        qty = missing,
                    })
                    if est.status == "unscanned" then
                        unscannedMissingCount = unscannedMissingCount + 1
                    elseif est.status == "none" then
                        unavailableMissingCount = unavailableMissingCount + 1
                    else
                        totalCopper = totalCopper + (est.totalCopper or 0)
                        if est.status == "partial" then
                            partialMissingCount = partialMissingCount + 1
                        end
                    end
                end
            end
        end
    end

    return {
        conflicts = conflicts,
        selectedCount = selectedCount,
        missingItemsCount = missingItemsCount,
        missingUnitsCount = missingUnitsCount,
        totalCopper = totalCopper,
        unscannedMissingCount = unscannedMissingCount,
        unavailableMissingCount = unavailableMissingCount,
        partialMissingCount = partialMissingCount,
        bopMissingCount = bopMissingCount,
        missingQueue = missingQueue,
        purchasableMissingCount = #missingQueue,
    }
end

-- =========================================================================
-- Read-Only AH Price Scanner (Modern C_AuctionHouse + Legacy AuctionFrame)
-- =========================================================================
function Raid:StopScan(silent)
    local wasActive = self.scanState.active
    self.scanState.active = false
    self.scanState.token = self.scanState.token + 1
    wipe(self.scanState.queue)
    self.scanState.index = 0
    self.scanState.total = 0
    self.scanState.done = 0
    self.scanState.waitingItemID = nil
    self.scanState.waitingSend = false
    if wasActive and not silent then
        self:NotifyUI()
    end
end

function Raid:StartScan(mode, silent)
    if not self:IsAHOpen() then
        if not silent then
            self:ReportError(PC:L("RAID_ERR_NO_AH"))
        end
        return false
    end

    -- Don't interfere with an active manual purchase confirmation
    if self.purchaseState.active then
        return false
    end

    self:StopScan(true)

    local queue = {}
    if mode == "all" then
        for _, item in ipairs(PC.Data.RaidConsumList) do
            if not self:IsItemBoP(item.itemID) then
                table.insert(queue, item.itemID)
            end
        end
    else
        -- Default: scan enabled missing items first, or all enabled items if none missing
        for _, item in ipairs(PC.Data.RaidConsumList) do
            local enabled, target = self:GetItemConfig(item.itemID)
            if enabled and target > 0 and self:GetMissingCount(item.itemID) > 0 and not self:IsItemBoP(item.itemID) then
                table.insert(queue, item.itemID)
            end
        end
        if #queue == 0 then
            for _, item in ipairs(PC.Data.RaidConsumList) do
                local enabled, target = self:GetItemConfig(item.itemID)
                if enabled and target > 0 and not self:IsItemBoP(item.itemID) then
                    table.insert(queue, item.itemID)
                end
            end
        end
        if #queue == 0 then
            -- Nothing selected yet -> scan full list so player can browse prices
            for _, item in ipairs(PC.Data.RaidConsumList) do
                if not self:IsItemBoP(item.itemID) then
                    table.insert(queue, item.itemID)
                end
            end
        end
    end

    if #queue == 0 then
        return false
    end

    self.scanState.active = true
    self.scanState.token = self.scanState.token + 1
    self.scanState.queue = queue
    self.scanState.index = 1
    self.scanState.total = #queue
    self.scanState.done = 0
    self.scanState.waitingItemID = nil
    self.scanState.waitingSend = false
    self.scanState.silent = silent and true or false

    self:NotifyUI()
    self:ProcessNextScanItem(self.scanState.token)
    return true
end

function Raid:AdvanceScan(token)
    if not self.scanState.active or token ~= self.scanState.token then
        return
    end
    self.scanState.waitingItemID = nil
    self.scanState.done = self.scanState.done + 1
    self.scanState.index = self.scanState.index + 1

    if self.scanState.index > self.scanState.total then
        local totalDone = self.scanState.done
        local wasSilent = self.scanState.silent
        self:StopScan(true)
        if not wasSilent then
            PC:Print(PC:L("RAID_MSG_SCAN_DONE", totalDone))
        end
        self:NotifyUI()
        return
    end

    self:NotifyUI()
    C_Timer.After(0.12, function()
        self:ProcessNextScanItem(token)
    end)
end

function Raid:ProcessNextScanItem(token)
    if not self.scanState.active or token ~= self.scanState.token then
        return
    end
    if not self:IsAHOpen() then
        self:StopScan(false)
        return
    end

    local itemID = self.scanState.queue[self.scanState.index]
    if not itemID then
        self:StopScan(false)
        return
    end

    if self:IsModernAH() then
        if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
            self.scanState.waitingSend = true
            C_Timer.After(0.35, function()
                if self.scanState.active and self.scanState.token == token and self.scanState.waitingSend then
                    self.scanState.waitingSend = false
                    self:ProcessNextScanItem(token)
                end
            end)
            return
        end

        self.scanState.waitingSend = false
        self.scanState.waitingItemID = itemID

        local itemKey = C_AuctionHouse.MakeItemKey(itemID)
        local sorts = {}
        if Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price then
            sorts = { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }
        end
        local ok = pcall(C_AuctionHouse.SendSearchQuery, itemKey, sorts, false)
        if not ok then
            -- Retry shortly if throttled
            self.scanState.waitingItemID = nil
            C_Timer.After(0.5, function()
                self:ProcessNextScanItem(token)
            end)
            return
        end

        -- Timeout guard in case item has no AH representation / dropped packet
        C_Timer.After(SCAN_ITEM_TIMEOUT, function()
            if self.scanState.active and self.scanState.token == token and self.scanState.waitingItemID == itemID then
                self:StorePriceData(itemID, nil, 0, {}, true)
                self:AdvanceScan(token)
            end
        end)
    else
        -- Legacy Classic AuctionFrame API
        if CanSendAuctionQuery and not CanSendAuctionQuery() then
            C_Timer.After(0.35, function()
                self:ProcessNextScanItem(token)
            end)
            return
        end

        local itemName = PC.GetItemInfo(itemID)
        if not itemName or itemName == "" then
            itemName = PC.Data:GetItemDisplayName(itemID)
        end

        self.scanState.waitingItemID = itemID
        if SortAuctionSetSort then
            pcall(SortAuctionSetSort, "list", "unitprice", false)
        end
        local ok = pcall(QueryAuctionItems, itemName, nil, nil, 0, false, nil, false, true, nil)
        if not ok then
            self.scanState.waitingItemID = nil
            C_Timer.After(0.5, function()
                self:ProcessNextScanItem(token)
            end)
            return
        end

        C_Timer.After(SCAN_ITEM_TIMEOUT, function()
            if self.scanState.active and self.scanState.token == token and self.scanState.waitingItemID == itemID then
                self:StorePriceData(itemID, nil, 0, {}, true)
                self:AdvanceScan(token)
            end
        end)
    end
end

-- Parse Modern AH commodity search results for an itemID
function Raid:ReadModernCommodityResults(itemID)
    if not (C_AuctionHouse and C_AuctionHouse.GetNumCommoditySearchResults) then
        return nil, 0, {}
    end
    local num = C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0
    local tiers = {}
    local minUnitPrice = nil
    local totalQty = 0

    for i = 1, num do
        local info = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
        if info and info.unitPrice and info.unitPrice > 0 and info.quantity and info.quantity > 0 then
            if not minUnitPrice or info.unitPrice < minUnitPrice then
                minUnitPrice = info.unitPrice
            end
            totalQty = totalQty + info.quantity
            if #tiers < MAX_STORED_TIERS then
                table.insert(tiers, {
                    unitPrice = info.unitPrice,
                    quantity = info.quantity,
                })
            end
        end
    end

    if C_AuctionHouse.GetCommoditySearchResultsQuantity then
        local apiQty = C_AuctionHouse.GetCommoditySearchResultsQuantity(itemID)
        if apiQty and apiQty > totalQty then
            totalQty = apiQty
        end
    end

    self:StorePriceData(itemID, minUnitPrice, totalQty, tiers, true)
    return minUnitPrice, totalQty, tiers
end

-- Parse Modern AH non-commodity item search results for an itemKey
function Raid:ReadModernItemResults(itemKey)
    if not (itemKey and itemKey.itemID and C_AuctionHouse and C_AuctionHouse.GetNumItemSearchResults) then
        return nil, 0, {}, nil
    end
    local itemID = itemKey.itemID
    local num = C_AuctionHouse.GetNumItemSearchResults(itemKey) or 0
    local listings = {}
    local totalQty = 0

    for i = 1, num do
        local info = C_AuctionHouse.GetItemSearchResultInfo(itemKey, i)
        if info and info.buyoutAmount and info.buyoutAmount > 0 then
            local qty = (info.quantity and info.quantity > 0) and info.quantity or 1
            local unitPrice = math.ceil(info.buyoutAmount / qty)
            totalQty = totalQty + qty
            table.insert(listings, {
                auctionID = info.auctionID,
                buyoutAmount = info.buyoutAmount,
                quantity = qty,
                unitPrice = unitPrice,
            })
        end
    end

    table.sort(listings, function(a, b)
        return a.unitPrice < b.unitPrice
    end)

    local minUnitPrice = listings[1] and listings[1].unitPrice or nil
    self:StorePriceData(itemID, minUnitPrice, totalQty, listings, false)
    return minUnitPrice, totalQty, listings, listings[1]
end

-- Parse Legacy Classic AH list page for a specific itemID
function Raid:ReadLegacyAuctionResults(itemID, maxPreferredStack)
    if not (GetNumAuctionItems and GetAuctionItemInfo) then
        return nil, 0, {}, nil
    end
    local numBatch = GetNumAuctionItems("list") or 0
    local listings = {}
    local totalQty = 0

    for i = 1, numBatch do
        local _, _, count, _, _, _, _, _, _, buyoutPrice, _, _, _, _, _, saleStatus, aItemID = GetAuctionItemInfo("list", i)
        if aItemID == itemID and saleStatus ~= 1 and buyoutPrice and buyoutPrice > 0 then
            local qty = (count and count > 0) and count or 1
            local unitPrice = math.ceil(buyoutPrice / qty)
            totalQty = totalQty + qty
            table.insert(listings, {
                index = i,
                buyoutPrice = buyoutPrice,
                quantity = qty,
                unitPrice = unitPrice,
            })
        end
    end

    table.sort(listings, function(a, b)
        if a.unitPrice == b.unitPrice then
            return a.quantity < b.quantity
        end
        return a.unitPrice < b.unitPrice
    end)

    local bestListing = listings[1]
    if maxPreferredStack and maxPreferredStack > 0 then
        for _, l in ipairs(listings) do
            if l.quantity <= maxPreferredStack then
                bestListing = l
                break
            end
        end
    end

    local minUnitPrice = listings[1] and listings[1].unitPrice or nil
    self:StorePriceData(itemID, minUnitPrice, totalQty, listings, false)
    return minUnitPrice, totalQty, listings, bestListing
end

-- =========================================================================
-- Manual Refill & Guided Confirmation Queue (ZERO Auto-Buy!)
-- =========================================================================
function Raid:ResetPurchaseState()
    local ps = self.purchaseState
    if ps.active and self:IsModernAH() and C_AuctionHouse.CancelCommoditiesPurchase then
        if ps.step == "pricing" or ps.step == "ready" then
            pcall(C_AuctionHouse.CancelCommoditiesPurchase)
        end
    end
    ps.active = false
    ps.mode = nil
    wipe(ps.queue)
    ps.index = 0
    ps.completedCount = 0
    ps.token = ps.token + 1
    ps.step = "idle"
    ps.itemID = nil
    ps.requestedQty = 0
    ps.buyQty = 0
    ps.isPartial = false
    ps.isCommodity = true
    ps.verifiedUnitPrice = nil
    ps.verifiedTotalPrice = nil
    ps.scanEstimatedTotal = nil
    ps.priceIncreased = false
    ps.auctionID = nil
    ps.legacyIndex = nil
    ps.errorMsg = nil
    self:NotifyUI()
end

function Raid:CancelPurchase()
    self:ResetPurchaseState()
end

function Raid:BeginSingleRefill(itemID)
    if not self:IsAHOpen() then
        self:ReportError(PC:L("RAID_ERR_NO_AH"))
        return false
    end

    if self:IsItemBoP(itemID) then
        self:ReportError(PC:L("RAID_ERR_BOP", PC.Data:GetItemDisplayName(itemID)))
        return false
    end

    local ok, err = self:ValidateItemRefill(itemID)
    if not ok then
        self:ReportError(err)
        return false
    end

    local missing = self:GetMissingCount(itemID)
    if missing <= 0 then
        self:ReportError(PC:L("RAID_ERR_NO_MISSING"))
        return false
    end

    self:StopScan(true)
    self:ResetPurchaseState()

    local ps = self.purchaseState
    ps.active = true
    ps.mode = "single"
    ps.queue = { { itemID = itemID, qty = missing } }
    ps.index = 1
    ps.completedCount = 0
    ps.token = ps.token + 1

    self:PrepareCurrentPurchase(true)
    return true
end

function Raid:BeginTableRefill()
    if not self:IsAHOpen() then
        self:ReportError(PC:L("RAID_ERR_NO_AH"))
        return false
    end

    local ok, err = self:ValidateTableRefill()
    if not ok then
        self:ReportError(err)
        return false
    end

    local summary = self:CalculateSummary()
    if #summary.missingQueue == 0 then
        self:ReportError(PC:L("RAID_ERR_NO_MISSING"))
        return false
    end

    self:StopScan(true)
    self:ResetPurchaseState()

    local ps = self.purchaseState
    ps.active = true
    ps.mode = "table"
    ps.queue = {}
    for _, entry in ipairs(summary.missingQueue) do
        table.insert(ps.queue, { itemID = entry.itemID, qty = entry.qty })
    end
    ps.index = 1
    ps.completedCount = 0
    ps.token = ps.token + 1

    self:PrepareCurrentPurchase(true)
    return true
end

function Raid:AdvancePurchaseQueue()
    local ps = self.purchaseState
    if not ps.active then
        return
    end

    -- Cancel any lingering commodity price lock before moving on
    if self:IsModernAH() and C_AuctionHouse.CancelCommoditiesPurchase then
        if ps.step == "pricing" or ps.step == "ready" then
            pcall(C_AuctionHouse.CancelCommoditiesPurchase)
        end
    end

    ps.index = ps.index + 1
    if ps.index > #ps.queue then
        local doneCount = ps.completedCount
        local wasTable = (ps.mode == "table")
        self:ResetPurchaseState()
        if wasTable and doneCount > 0 then
            PC:Print(PC:L("RAID_MSG_QUEUE_DONE", doneCount))
        end
        return
    end

    ps.token = ps.token + 1
    self:PrepareCurrentPurchase(false)
end

function Raid:SkipCurrentPurchase()
    self:AdvancePurchaseQueue()
end

function Raid:StartModernCommodityPriceLock(itemID, buyQty, token)
    local ps = self.purchaseState
    if not ps.active or ps.token ~= token or ps.itemID ~= itemID then
        return
    end

    if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
        ps.step = "pricing"
        self:NotifyUI()
        C_Timer.After(0.35, function()
            if self.purchaseState.active and self.purchaseState.token == token and self.purchaseState.step == "pricing" then
                self:StartModernCommodityPriceLock(itemID, buyQty, token)
            end
        end)
        return
    end

    ps.step = "pricing"
    ps.buyQty = buyQty
    self:NotifyUI()

    local ok = pcall(C_AuctionHouse.StartCommoditiesPurchase, itemID, buyQty)
    if not ok then
        ps.step = "need_prepare"
        self:NotifyUI()
        return
    end

    C_Timer.After(PRICE_CHECK_TIMEOUT, function()
        if self.purchaseState.active and self.purchaseState.token == token and self.purchaseState.step == "pricing" then
            self.purchaseState.step = "need_prepare"
            self:NotifyUI()
        end
    end)
end

function Raid:PrepareCurrentPurchase(fromHardwareClick)
    local ps = self.purchaseState
    if not ps.active then
        return
    end
    if not self:IsAHOpen() then
        self:ResetPurchaseState()
        return
    end

    local entry = ps.queue[ps.index]
    if not entry then
        self:ResetPurchaseState()
        return
    end

    local itemID = entry.itemID
    local missingNow = self:GetMissingCount(itemID)
    if missingNow <= 0 then
        self:AdvancePurchaseQueue()
        return
    end

    -- Re-validate non-stackable constraint right before preparing
    local okVal, errVal = self:ValidateItemRefill(itemID)
    if not okVal then
        self:ReportError(errVal)
        self:ResetPurchaseState()
        return
    end

    local token = ps.token
    local est = self:EstimateItemCost(itemID, missingNow)
    local priceData, isFresh = self:GetPriceData(itemID)

    ps.itemID = itemID
    ps.requestedQty = missingNow
    ps.buyQty = missingNow
    ps.isPartial = false
    ps.isCommodity = (not priceData) or (priceData.isCommodity ~= false)
    ps.verifiedUnitPrice = nil
    ps.verifiedTotalPrice = nil
    ps.scanEstimatedTotal = (est.status == "ok" or est.status == "partial") and est.totalCopper or nil
    ps.priceIncreased = false
    ps.auctionID = nil
    ps.legacyIndex = nil
    ps.errorMsg = nil

    if self:IsModernAH() then
        -- If we have fresh commodity data from this AH visit, we can lock price directly
        if isFresh and priceData and priceData.isCommodity then
            local avail = priceData.totalAvailable or 0
            if avail <= 0 then
                ps.step = "error"
                ps.errorMsg = PC:L("RAID_ERR_UNAVAILABLE", PC.Data:GetItemDisplayName(itemID))
                self:NotifyUI()
                return
            end
            local qtyToBuy = math.min(missingNow, avail)
            ps.buyQty = qtyToBuy
            ps.isPartial = (qtyToBuy < missingNow)
            -- Blizzard's C_AuctionHouse.StartCommoditiesPurchase requires a hardware user click:
            -- when advancing automatically from a prior purchase, go straight to ready-to-lock (0s wait)
            if fromHardwareClick then
                self:StartModernCommodityPriceLock(itemID, qtyToBuy, token)
            else
                ps.step = "need_prepare"
                self:NotifyUI()
            end
            return
        end

        -- Otherwise run a fresh search query first so we know exact live availability & commodity type
        ps.step = "searching"
        self:NotifyUI()

        local function SendQuery()
            if not self.purchaseState.active or self.purchaseState.token ~= token then
                return
            end
            if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
                C_Timer.After(0.3, SendQuery)
                return
            end
            local itemKey = C_AuctionHouse.MakeItemKey(itemID)
            local sorts = {}
            if Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price then
                sorts = { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }
            end
            local ok = pcall(C_AuctionHouse.SendSearchQuery, itemKey, sorts, false)
            if not ok then
                self.purchaseState.step = "need_prepare"
                self:NotifyUI()
                return
            end
            C_Timer.After(PRICE_CHECK_TIMEOUT, function()
                if self.purchaseState.active and self.purchaseState.token == token and self.purchaseState.step == "searching" then
                    self.purchaseState.step = "error"
                    self.purchaseState.errorMsg = PC:L("RAID_ERR_UNAVAILABLE", PC.Data:GetItemDisplayName(itemID))
                    self:NotifyUI()
                end
            end)
        end

        SendQuery()
    else
        -- Legacy Classic AH: query exact item name and pick cheapest buyout auction
        ps.step = "searching"
        ps.isCommodity = false
        self:NotifyUI()

        local function SendLegacyQuery()
            if not self.purchaseState.active or self.purchaseState.token ~= token then
                return
            end
            if CanSendAuctionQuery and not CanSendAuctionQuery() then
                C_Timer.After(0.35, SendLegacyQuery)
                return
            end
            local itemName = PC.GetItemInfo(itemID)
            if not itemName or itemName == "" then
                itemName = PC.Data:GetItemDisplayName(itemID)
            end
            if SortAuctionSetSort then
                pcall(SortAuctionSetSort, "list", "unitprice", false)
            end
            local ok = pcall(QueryAuctionItems, itemName, nil, nil, 0, false, nil, false, true, nil)
            if not ok then
                self.purchaseState.step = "need_prepare"
                self:NotifyUI()
                return
            end
            C_Timer.After(PRICE_CHECK_TIMEOUT, function()
                if self.purchaseState.active and self.purchaseState.token == token and self.purchaseState.step == "searching" then
                    self.purchaseState.step = "error"
                    self.purchaseState.errorMsg = PC:L("RAID_ERR_UNAVAILABLE", PC.Data:GetItemDisplayName(itemID))
                    self:NotifyUI()
                end
            end)
        end

        SendLegacyQuery()
    end
end

-- MUST be called directly from the Confirm button's OnClick (hardware user click!)
function Raid:ConfirmCurrentPurchase()
    local ps = self.purchaseState
    if not ps.active then
        return false
    end
    if not self:IsAHOpen() then
        self:ReportError(PC:L("RAID_ERR_NO_AH"))
        self:ResetPurchaseState()
        return false
    end

    -- If price check needs a manual retry/trigger, do it cleanly on this click
    if ps.step == "need_prepare" or ps.step == "error" then
        ps.token = ps.token + 1
        self:PrepareCurrentPurchase(true)
        return true
    end

    if ps.step ~= "ready" then
        return false
    end

    local itemID = ps.itemID
    local buyQty = ps.buyQty or 0
    local totalPrice = ps.verifiedTotalPrice or 0

    if buyQty <= 0 or totalPrice <= 0 then
        return false
    end

    -- Safety check: verify player has enough gold before sending purchase packet
    local playerMoney = GetMoney and GetMoney() or 0
    if playerMoney < totalPrice then
        self:ReportError(PC:L("RAID_ERR_NOT_ENOUGH_GOLD", buyQty, PC.Data:GetItemDisplayName(itemID), self:FormatMoney(totalPrice)))
        return false
    end

    ps.step = "confirming"
    local token = ps.token
    self:NotifyUI()

    if self:IsModernAH() then
        if ps.isCommodity then
            local ok, err = pcall(C_AuctionHouse.ConfirmCommoditiesPurchase, itemID, buyQty)
            if not ok then
                ps.step = "error"
                ps.errorMsg = tostring(err)
                self:ReportError(PC:L("RAID_ERR_PURCHASE_FAIL", PC.Data:GetItemDisplayName(itemID)))
                self:NotifyUI()
                return false
            end
            -- Failsafe timeout if server drops confirmation event
            C_Timer.After(6.0, function()
                if self.purchaseState.active and self.purchaseState.token == token and self.purchaseState.step == "confirming" then
                    self.purchaseState.step = "error"
                    self.purchaseState.errorMsg = PC:L("RAID_ERR_PURCHASE_FAIL", PC.Data:GetItemDisplayName(itemID))
                    self:NotifyUI()
                end
            end)
            return true
        else
            if not ps.auctionID then
                ps.step = "error"
                ps.errorMsg = PC:L("RAID_ERR_UNAVAILABLE", PC.Data:GetItemDisplayName(itemID))
                self:NotifyUI()
                return false
            end
            local ok = pcall(C_AuctionHouse.PlaceBid, ps.auctionID, totalPrice)
            if not ok then
                ps.step = "error"
                ps.errorMsg = PC:L("RAID_ERR_PURCHASE_FAIL", PC.Data:GetItemDisplayName(itemID))
                self:NotifyUI()
                return false
            end
            self:OnPurchaseCompleted(itemID, buyQty, totalPrice)
            return true
        end
    else
        -- Legacy Classic AH buyout
        if not ps.legacyIndex or not PlaceAuctionBid then
            ps.step = "error"
            ps.errorMsg = PC:L("RAID_ERR_UNAVAILABLE", PC.Data:GetItemDisplayName(itemID))
            self:NotifyUI()
            return false
        end
        local ok = pcall(PlaceAuctionBid, "list", ps.legacyIndex, totalPrice)
        if not ok then
            ps.step = "error"
            ps.errorMsg = PC:L("RAID_ERR_PURCHASE_FAIL", PC.Data:GetItemDisplayName(itemID))
            self:NotifyUI()
            return false
        end
        self:OnPurchaseCompleted(itemID, buyQty, totalPrice)
        return true
    end
end

function Raid:OnPurchaseCompleted(itemID, buyQty, totalPrice)
    local ps = self.purchaseState
    self:AddPendingMail(itemID, buyQty)
    ps.completedCount = (ps.completedCount or 0) + 1

    PC:Print(PC:L(
        "RAID_MSG_BOUGHT",
        buyQty,
        PC.Data:GetItemDisplayName(itemID),
        self:FormatMoney(totalPrice)
    ))

    -- In legacy or non-commodity mode where one listing didn't cover full missing count, stay on same item
    local stillMissing = self:GetMissingCount(itemID)
    if (not ps.isCommodity) and stillMissing > 0 then
        ps.token = ps.token + 1
        C_Timer.After(0.4, function()
            if self.purchaseState.active then
                self:PrepareCurrentPurchase(false)
            end
        end)
        self:NotifyUI()
        return
    end

    -- Otherwise move cleanly to next item in queue (or finish)
    C_Timer.After(0.25, function()
        self:AdvancePurchaseQueue()
    end)
    self:NotifyUI()
end

-- Convenience: right-click a row's Refill button to open/search the item in Blizzard's native AH frame
function Raid:SearchItemInBlizzardAH(itemID)
    if not self:IsAHOpen() then
        self:ReportError(PC:L("RAID_ERR_NO_AH"))
        return
    end
    local name = PC.GetItemInfo(itemID)
    if not name or name == "" then
        name = PC.Data:GetItemDisplayName(itemID)
    end
    if self:IsModernAH() and AuctionHouseFrame and AuctionHouseFrame:IsShown() then
        if AuctionHouseFrame.SetDisplayMode and AuctionHouseFrameDisplayMode and AuctionHouseFrameDisplayMode.Buy then
            pcall(AuctionHouseFrame.SetDisplayMode, AuctionHouseFrame, AuctionHouseFrameDisplayMode.Buy)
        end
        if AuctionHouseFrame.SearchBar and AuctionHouseFrame.SearchBar.SearchBox then
            AuctionHouseFrame.SearchBar.SearchBox:SetText(name)
            if AuctionHouseFrame.SearchBar.StartSearch then
                pcall(AuctionHouseFrame.SearchBar.StartSearch, AuctionHouseFrame.SearchBar)
            end
        end
    elseif AuctionFrame and AuctionFrame:IsShown() then
        if BrowseName then
            BrowseName:SetText(name)
        end
        if CanSendAuctionQuery and CanSendAuctionQuery() and QueryAuctionItems then
            pcall(QueryAuctionItems, name, nil, nil, 0, false, nil, false, true, nil)
        end
    end
end

-- Launch a read-only live AH scan automatically once per AH visit when the Raid tab is visible
-- (Never runs in the background when the addon is closed, and NEVER buys anything automatically!)
function Raid:MaybeAutoScan(delay)
    if not self:IsAHOpen() then
        return
    end
    local visitID = self.ahVisitID or 0
    local function RunIfReady()
        if not self:IsAHOpen() or self.purchaseState.active or self.scanState.active then
            return
        end
        if not (PC.UI and PC.UI.stockDrawer and PC.UI.stockDrawer:IsShown() and PC.UI.activeTab == "raid") then
            return
        end
        local summary = self:CalculateSummary()
        local needScan = (self.lastAutoScanVisitID ~= visitID)
            or (summary.selectedCount > 0 and summary.unscannedMissingCount > 0)
        if not needScan then
            return
        end
        self.lastAutoScanVisitID = visitID
        self:StartScan("needed", true)
    end

    if delay and delay > 0 then
        C_Timer.After(delay, RunIfReady)
    else
        RunIfReady()
    end
end

-- =========================================================================
-- Event Registration
-- =========================================================================
function Raid:Init()
    PC:RegisterEventHandler("AUCTION_HOUSE_SHOW", function()
        self.atAH = true
        self.ahVisitID = (self.ahVisitID or 0) + 1
        wipe(self.sessionPrices)
        self:ReconcilePendingMail()

        if PC.UI and PC.UI.OpenForAuctionHouse then
            PC.UI:OpenForAuctionHouse()
        else
            self:NotifyUI()
        end

        -- Only auto-scan if the Raid tab is actually visible (never scan in background when auto-open is off)
        self:MaybeAutoScan(0.45)
    end)

    PC:RegisterEventHandler("AUCTION_HOUSE_CLOSED", function()
        self.atAH = false
        self:StopScan(true)
        self:ResetPurchaseState()
        if PC.UI and PC.UI.OnAuctionHouseClosed then
            PC.UI:OnAuctionHouseClosed()
        else
            self:NotifyUI()
        end
    end)

    PC:RegisterEventHandler("BAG_UPDATE_DELAYED", function()
        self:ReconcilePendingMail()
        self:NotifyUI()
    end)

    PC:RegisterEventHandler("MAIL_CLOSED", function()
        self:ReconcilePendingMail()
        self:NotifyUI()
    end)

    PC:RegisterEventHandler("PLAYER_MONEY", function()
        self:NotifyUI()
    end)

    -- Refresh auto-detected Rogue flask recommendation when gear, talents, or stats change
    local function OnStatsChanged(_, unit)
        if unit and unit ~= "player" then
            return
        end
        if PC.UI and PC.UI.activeTab == "raid" and PC.UI.stockDrawer and PC.UI.stockDrawer:IsShown() then
            self:NotifyUI()
        end
    end
    PC:RegisterEventHandler("COMBAT_RATING_UPDATE", OnStatsChanged)
    PC:RegisterEventHandler("UNIT_STATS", OnStatsChanged)
    PC:RegisterEventHandler("PLAYER_EQUIPMENT_CHANGED", function()
        OnStatsChanged()
    end)
    PC:RegisterEventHandler("CHARACTER_POINTS_CHANGED", function()
        OnStatsChanged()
    end)
    PC:RegisterEventHandler("UNIT_AURA", OnStatsChanged)

    -- Modern AH Events (WoW Forever 16001 / Retail / Modern Classic)
    PC:RegisterEventHandler("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", function()
        if self.scanState.active and self.scanState.waitingSend then
            self.scanState.waitingSend = false
            self:ProcessNextScanItem(self.scanState.token)
        end
    end)

    PC:RegisterEventHandler("COMMODITY_SEARCH_RESULTS_UPDATED", function(_, itemID)
        if not itemID or not PC.Data.RaidConsumByItemID[itemID] then
            return
        end

        local _, totalQty = self:ReadModernCommodityResults(itemID)

        if self.scanState.active and self.scanState.waitingItemID == itemID then
            self:AdvanceScan(self.scanState.token)
        elseif self.purchaseState.active and self.purchaseState.itemID == itemID and self.purchaseState.step == "searching" then
            local ps = self.purchaseState
            if totalQty <= 0 then
                ps.step = "error"
                ps.errorMsg = PC:L("RAID_ERR_UNAVAILABLE", PC.Data:GetItemDisplayName(itemID))
                self:NotifyUI()
            else
                local qtyToBuy = math.min(ps.requestedQty, totalQty)
                local est = self:EstimateItemCost(itemID, qtyToBuy)
                ps.buyQty = qtyToBuy
                ps.isPartial = (qtyToBuy < ps.requestedQty)
                ps.isCommodity = true
                ps.scanEstimatedTotal = (est.status == "ok" or est.status == "partial") and est.totalCopper or ps.scanEstimatedTotal
                -- StartCommoditiesPurchase requires a hardware click, so prompt to lock immediately (0s wait)
                ps.step = "need_prepare"
                self:NotifyUI()
            end
        else
            self:NotifyUI()
        end
    end)

    PC:RegisterEventHandler("ITEM_SEARCH_RESULTS_UPDATED", function(_, itemKey)
        local itemID = itemKey and itemKey.itemID
        if not itemID or not PC.Data.RaidConsumByItemID[itemID] then
            return
        end

        local _, totalQty, _, bestListing = self:ReadModernItemResults(itemKey)

        if self.scanState.active and self.scanState.waitingItemID == itemID then
            self:AdvanceScan(self.scanState.token)
        elseif self.purchaseState.active and self.purchaseState.itemID == itemID and self.purchaseState.step == "searching" then
            local ps = self.purchaseState
            if totalQty <= 0 or not bestListing then
                ps.step = "error"
                ps.errorMsg = PC:L("RAID_ERR_UNAVAILABLE", PC.Data:GetItemDisplayName(itemID))
                self:NotifyUI()
            else
                ps.isCommodity = false
                ps.auctionID = bestListing.auctionID
                ps.buyQty = bestListing.quantity
                ps.isPartial = (bestListing.quantity < ps.requestedQty)
                ps.verifiedUnitPrice = bestListing.unitPrice
                ps.verifiedTotalPrice = bestListing.buyoutAmount
                ps.step = "ready"
                self:NotifyUI()
            end
        else
            self:NotifyUI()
        end
    end)

    PC:RegisterEventHandler("COMMODITY_PRICE_UPDATED", function(_, updatedUnitPrice, updatedTotalPrice)
        local ps = self.purchaseState
        if not ps.active or ps.step ~= "pricing" then
            return
        end
        ps.verifiedUnitPrice = updatedUnitPrice
        ps.verifiedTotalPrice = updatedTotalPrice
        if ps.scanEstimatedTotal and ps.scanEstimatedTotal > 0 and updatedTotalPrice and updatedTotalPrice > ps.scanEstimatedTotal then
            ps.priceIncreased = true
        else
            ps.priceIncreased = false
        end
        ps.step = "ready"
        self:NotifyUI()
    end)

    PC:RegisterEventHandler("COMMODITY_PRICE_UNAVAILABLE", function()
        local ps = self.purchaseState
        if not ps.active or (ps.step ~= "pricing" and ps.step ~= "ready") then
            return
        end
        ps.step = "error"
        ps.errorMsg = PC:L("RAID_ERR_UNAVAILABLE", PC.Data:GetItemDisplayName(ps.itemID))
        self:NotifyUI()
    end)

    PC:RegisterEventHandler("COMMODITY_PURCHASE_SUCCEEDED", function()
        local ps = self.purchaseState
        if not ps.active or ps.step ~= "confirming" then
            return
        end
        self:OnPurchaseCompleted(ps.itemID, ps.buyQty, ps.verifiedTotalPrice or 0)
    end)

    PC:RegisterEventHandler("COMMODITY_PURCHASE_FAILED", function()
        local ps = self.purchaseState
        if not ps.active or ps.step ~= "confirming" then
            return
        end
        ps.step = "error"
        ps.errorMsg = PC:L("RAID_ERR_PURCHASE_FAIL", PC.Data:GetItemDisplayName(ps.itemID))
        self:ReportError(ps.errorMsg)
        self:NotifyUI()
    end)

    -- Legacy Classic AH Event
    PC:RegisterEventHandler("AUCTION_ITEM_LIST_UPDATE", function()
        if self:IsModernAH() then
            return
        end
        if self.scanState.active and self.scanState.waitingItemID then
            local itemID = self.scanState.waitingItemID
            self:ReadLegacyAuctionResults(itemID)
            self:AdvanceScan(self.scanState.token)
        elseif self.purchaseState.active and self.purchaseState.step == "searching" and self.purchaseState.itemID then
            local ps = self.purchaseState
            local _, totalQty, _, bestListing = self:ReadLegacyAuctionResults(ps.itemID, ps.requestedQty)
            if totalQty <= 0 or not bestListing then
                ps.step = "error"
                ps.errorMsg = PC:L("RAID_ERR_UNAVAILABLE", PC.Data:GetItemDisplayName(ps.itemID))
                self:NotifyUI()
            else
                ps.isCommodity = false
                ps.legacyIndex = bestListing.index
                ps.buyQty = bestListing.quantity
                ps.isPartial = (bestListing.quantity < ps.requestedQty)
                ps.verifiedUnitPrice = bestListing.unitPrice
                ps.verifiedTotalPrice = bestListing.buyoutPrice
                ps.step = "ready"
                self:NotifyUI()
            end
        end
    end)
end
