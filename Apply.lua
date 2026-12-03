local _, PC = ...
if not PC.isRogue then
    return
end

local Apply = {}
PC.Apply = Apply

Apply.slotButtons = {}
Apply.pendingSecureUpdate = false
Apply.itemRefreshScheduled = false

Apply.weaponState = {
    mh = {
        slot = 16,
        hasWeapon = false,
        hasEnchant = false,
        seconds = 0,
        charges = 0,
        enchantID = nil,
        poison = nil,
        status = "none", -- "ok", "warn", "none"
        displayText = "",
        shortText = "",
        icon = nil,
    },
    oh = {
        slot = 17,
        hasWeapon = false,
        hasEnchant = false,
        seconds = 0,
        charges = 0,
        enchantID = nil,
        poison = nil,
        status = "none",
        displayText = "",
        shortText = "",
        icon = nil,
    },
}

local POLL_INTERVAL = 0.5
local WARN_SECONDS = 180 -- 3 minutes
local WARN_CHARGES = 10

local function FormatRemainingTime(seconds)
    if seconds <= 0 then
        return "0s"
    elseif seconds < 60 then
        return string.format("%ds", math.ceil(seconds))
    else
        return string.format("%dm", math.ceil(seconds / 60))
    end
end

function Apply:FormatExactTime(seconds)
    if seconds <= 0 then
        return "0:00"
    end
    local mins = math.floor(seconds / 60)
    local secs = math.floor(seconds % 60)
    return string.format("%d:%02d", mins, secs)
end

-- Per-character assigned poison family for Main Hand ("mh") / Off-Hand ("oh")
function Apply:GetSlotPoison(slotKey)
    local defaultFamily = (slotKey == "mh") and "instant" or "deadly"
    if PC.charDB and PC.charDB.slotPoison and PC.charDB.slotPoison[slotKey] then
        local fam = PC.charDB.slotPoison[slotKey]
        if PC.Data.Families[fam] then
            return fam
        end
    end
    return defaultFamily
end

function Apply:SetSlotPoison(slotKey, familyKey)
    if not PC.Data.Families[familyKey] then
        return
    end
    if PC.charDB then
        PC.charDB.slotPoison = PC.charDB.slotPoison or {}
        PC.charDB.slotPoison[slotKey] = familyKey
    end
    self:UpdateSlotButton(slotKey)
    if PC.UI and PC.UI.UpdateWeaponSelectors then
        PC.UI:UpdateWeaponSelectors()
    end
end

function Apply:CycleSlotPoison(slotKey, delta)
    local order = PC.Data.FamilyOrder
    local current = self:GetSlotPoison(slotKey)
    local currentIdx = 1
    for i, key in ipairs(order) do
        if key == current then
            currentIdx = i
            break
        end
    end
    local step = (delta and delta > 0) and -1 or 1
    local nextIdx = ((currentIdx - 1 + step) % #order) + 1
    self:SetSlotPoison(slotKey, order[nextIdx])
end

-- Register a minimalist 1-click SecureActionButton for Main Hand ("mh") or Off-Hand ("oh")
function Apply:RegisterSlotButton(slotKey, button)
    self.slotButtons[slotKey] = button
    button.slotKey = slotKey
    button.invSlot = (slotKey == "mh") and 16 or 17
    button:RegisterForClicks("LeftButtonUp")
    if not InCombatLockdown() then
        button:SetAttribute("useOnKeyDown", false)
    end
    self:UpdateSlotButton(slotKey)
end

-- Bind the highest available rank of the slot's assigned poison to a 1-click macro
function Apply:UpdateSlotButton(slotKey)
    local btn = self.slotButtons[slotKey]
    if not btn then
        return
    end

    local familyKey = self:GetSlotPoison(slotKey)
    local bestRank, rankCount, totalCount = PC.Data:GetHighestBagRank(familyKey)
    btn.familyKey = familyKey
    btn.bestRank = bestRank
    btn.rankCount = rankCount
    btn.totalCount = totalCount

    if not InCombatLockdown() then
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("useOnKeyDown", false)
        if bestRank then
            local localizedName = PC.GetItemInfo(bestRank.itemID)
            local useTarget = (localizedName and localizedName ~= "") and localizedName or ("item:" .. bestRank.itemID)
            local macro = "/use " .. useTarget .. "\n/use " .. tostring(btn.invSlot) .. "\n/click StaticPopup1Button1"
            btn:SetAttribute("macrotext1", macro)
        else
            btn:SetAttribute("macrotext1", "")
        end
    else
        self.pendingSecureUpdate = true
    end

    if PC.UI and PC.UI.UpdateWeaponIndicators then
        PC.UI:UpdateWeaponIndicators()
    end
end

function Apply:UpdateAllButtons()
    self:UpdateSlotButton("mh")
    self:UpdateSlotButton("oh")
    if not InCombatLockdown() then
        self.pendingSecureUpdate = false
    end
    if PC.UI and PC.UI.UpdateWeaponSelectors then
        PC.UI:UpdateWeaponSelectors()
    end
end

-- Poll GetWeaponEnchantInfo() and compute MH / OH poison state
local function UpdateSingleWeapon(state, hasEnchant, expirationMs, charges, enchantID)
    local slot = state.slot
    local equippedID = GetInventoryItemID("player", slot)
    state.hasWeapon = (equippedID ~= nil)
    state.hasEnchant = (hasEnchant == true)
    state.enchantID = enchantID
    state.charges = charges or 0

    if hasEnchant then
        local seconds = (expirationMs or 0) / 1000
        state.seconds = seconds
        local poisonInfo = enchantID and PC.Data.EnchantToPoison[enchantID] or nil
        state.poison = poisonInfo

        if poisonInfo then
            state.icon = PC.Data:GetItemIcon(poisonInfo.itemID, poisonInfo.icon)
        else
            state.icon = GetInventoryItemTexture("player", slot) or 136242
        end

        local timeStr = FormatRemainingTime(seconds)
        state.shortText = timeStr
        if state.charges > 0 then
            state.displayText = string.format("%s (%d)", timeStr, state.charges)
        else
            state.displayText = timeStr
        end

        local lowTime = (seconds <= WARN_SECONDS)
        local lowCharges = (state.charges > 0 and state.charges <= WARN_CHARGES)
        state.status = (lowTime or lowCharges) and "warn" or "ok"
    else
        state.seconds = 0
        state.charges = 0
        state.poison = nil
        state.icon = GetInventoryItemTexture("player", slot) or 136242
        state.displayText = PC:L("POISON_NONE")
        state.shortText = PC:L("POISON_NONE")
        state.status = "none"
    end
end

function Apply:PollWeaponEnchants()
    local hasMH, mhExp, mhCharges, mhID, hasOH, ohExp, ohCharges, ohID = GetWeaponEnchantInfo()
    UpdateSingleWeapon(self.weaponState.mh, hasMH, mhExp, mhCharges, mhID)
    UpdateSingleWeapon(self.weaponState.oh, hasOH, ohExp, ohCharges, ohID)

    if PC.UI and PC.UI.UpdateWeaponIndicators then
        PC.UI:UpdateWeaponIndicators()
    end
end

function Apply:Init()
    -- Lightweight 0.5s polling frame for weapon poison timers & charges
    self.pollFrame = CreateFrame("Frame", "PoisonCraftPollFrame")
    self.elapsed = 0
    self.pollFrame:SetScript("OnUpdate", function(_, dt)
        self.elapsed = self.elapsed + dt
        if self.elapsed >= POLL_INTERVAL then
            self.elapsed = 0
            self:PollWeaponEnchants()
        end
    end)

    PC:RegisterEventHandler("PLAYER_ENTERING_WORLD", function()
        PC.Data:WarmItemCache()
        self:PollWeaponEnchants()
        self:UpdateAllButtons()
        if PC.UI and PC.UI.UpdateStockDrawer then
            PC.UI:UpdateStockDrawer()
        end
    end)

    PC:RegisterEventHandler("BAG_UPDATE_DELAYED", function()
        self:UpdateAllButtons()
        if PC.UI and PC.UI.UpdateStockDrawer then
            PC.UI:UpdateStockDrawer()
        end
    end)

    PC:RegisterEventHandler("PLAYER_REGEN_ENABLED", function()
        if self.pendingSecureUpdate then
            self:UpdateAllButtons()
        end
        if PC.Stock and PC.Stock.pendingCraftAttrUpdate then
            PC.Stock:UpdateCraftButtonAttributes()
        end
    end)

    PC:RegisterEventHandler("UNIT_INVENTORY_CHANGED", function(_, unit)
        if unit == "player" then
            self:PollWeaponEnchants()
        end
    end)

    PC:RegisterEventHandler("GET_ITEM_INFO_RECEIVED", function(_, itemID, success)
        if not success or not PC.Data:IsTrackedItem(itemID) then
            return
        end
        if self.itemRefreshScheduled then
            return
        end
        self.itemRefreshScheduled = true
        C_Timer.After(0.1, function()
            self.itemRefreshScheduled = false
            self:UpdateAllButtons()
            self:PollWeaponEnchants()
            if PC.UI and PC.UI.UpdateStockDrawer then
                PC.UI:UpdateStockDrawer()
            end
        end)
    end)
end
