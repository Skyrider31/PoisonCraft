local _, PC = ...
if not PC.isRogue then
    return
end

local Apply = {}
PC.Apply = Apply

Apply.slotButtons = {}
Apply.stoneButtons = {}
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
        stone = nil,
        stoneLabel = nil,
        hasStone = false,
        stoneSeconds = 0,
        stoneStatus = "none", -- "ok", "warn", "none"
        stoneText = "0m",
        status = "none",      -- "ok", "warn", "none"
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
        stone = nil,
        stoneLabel = nil,
        hasStone = false,
        stoneSeconds = 0,
        stoneStatus = "none",
        stoneText = "0m",
        status = "none",
        displayText = "",
        shortText = "",
        icon = nil,
    },
}

local POLL_INTERVAL = 0.5
local WARN_SECONDS = 180 -- 3 minutes
local WARN_CHARGES = 10

-- Restricted environment snippet: runs securely EVEN IN COMBAT on mouse wheel!
local SECURE_MOUSEWHEEL_SNIPPET = [[
    local count = self:GetAttribute("pc_count") or 5
    local idx = self:GetAttribute("pc_idx") or 1
    local step = (delta > 0) and -1 or 1
    idx = ((idx - 1 + step) % count) + 1
    self:SetAttribute("pc_idx", idx)
    local macro = self:GetAttribute("pc_macro_" .. idx) or ""
    self:SetAttribute("macrotext1", macro)
]]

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

local function GetFamilyIndex(familyKey)
    for i, key in ipairs(PC.Data.FamilyOrder) do
        if key == familyKey then
            return i
        end
    end
    return 1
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
    local currentIdx = GetFamilyIndex(self:GetSlotPoison(slotKey))
    local step = (delta and delta > 0) and -1 or 1
    local nextIdx = ((currentIdx - 1 + step) % #order) + 1
    self:SetSlotPoison(slotKey, order[nextIdx])
end

-- Called from OnAttributeChanged("pc_idx") — 100% safe IN COMBAT (no SetAttribute calls)
function Apply:OnSlotIndexChanged(slotKey, idx)
    local familyKey = PC.Data.FamilyOrder[idx]
    if not familyKey then
        return
    end

    if PC.charDB then
        PC.charDB.slotPoison = PC.charDB.slotPoison or {}
        PC.charDB.slotPoison[slotKey] = familyKey
    end

    local btn = self.slotButtons[slotKey]
    if btn then
        local bestRank, rankCount, totalCount = PC.Data:GetHighestBagRank(familyKey)
        btn.familyKey = familyKey
        btn.bestRank = bestRank
        btn.rankCount = rankCount
        btn.totalCount = totalCount
    end

    if PC.UI then
        if PC.UI.UpdateWeaponIndicators then
            PC.UI:UpdateWeaponIndicators()
        end
        if PC.UI.UpdateWeaponSelectors then
            PC.UI:UpdateWeaponSelectors()
        end
        if btn and GameTooltip:IsOwned(btn) and btn.RefreshTooltip then
            btn:RefreshTooltip()
        end
    end
end

-- Register a minimalist 1-click SecureActionButton + SecureHandlerMouseWheel for MH / OH
function Apply:RegisterSlotButton(slotKey, button)
    self.slotButtons[slotKey] = button
    button.slotKey = slotKey
    button.invSlot = (slotKey == "mh") and 16 or 17
    button:RegisterForClicks("LeftButtonUp")

    button:HookScript("OnAttributeChanged", function(self, name, value)
        if name == "pc_idx" and type(value) == "number" then
            Apply:OnSlotIndexChanged(self.slotKey, value)
        end
    end)

    if not InCombatLockdown() then
        button:SetAttribute("useOnKeyDown", false)
        button:SetAttribute("_onmousewheel", SECURE_MOUSEWHEEL_SNIPPET)
    else
        self.pendingSecureUpdate = true
    end

    self:UpdateSlotButton(slotKey)
end

-- Pre-populate all 5 poison macros on the button out of combat so mouse-wheel switching works IN COMBAT!
function Apply:UpdateSlotButton(slotKey)
    local btn = self.slotButtons[slotKey]
    if not btn then
        return
    end

    local familyKey = self:GetSlotPoison(slotKey)
    local currentIdx = GetFamilyIndex(familyKey)
    local bestRank, rankCount, totalCount = PC.Data:GetHighestBagRank(familyKey)
    btn.familyKey = familyKey
    btn.bestRank = bestRank
    btn.rankCount = rankCount
    btn.totalCount = totalCount

    if not InCombatLockdown() then
        local order = PC.Data.FamilyOrder
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("useOnKeyDown", false)
        btn:SetAttribute("_onmousewheel", SECURE_MOUSEWHEEL_SNIPPET)
        btn:SetAttribute("pc_count", #order)

        local activeMacro = ""
        for idx, famKey in ipairs(order) do
            local rankInfo = PC.Data:GetHighestBagRank(famKey)
            local macro = ""
            if rankInfo then
                local localizedName = PC.GetItemInfo(rankInfo.itemID)
                local useTarget = (localizedName and localizedName ~= "") and localizedName or ("item:" .. rankInfo.itemID)
                macro = "/use " .. useTarget .. "\n/use " .. tostring(btn.invSlot) .. "\n/click StaticPopup1Button1"
            end
            btn:SetAttribute("pc_macro_" .. idx, macro)
            if idx == currentIdx then
                activeMacro = macro
            end
        end

        btn:SetAttribute("pc_idx", currentIdx)
        btn:SetAttribute("macrotext1", activeMacro)
    else
        self.pendingSecureUpdate = true
    end

    if PC.UI and PC.UI.UpdateWeaponIndicators then
        PC.UI:UpdateWeaponIndicators()
    end
end

-- Detect equipped weapon category for stone compatibility ("sharp", "blunt", or nil for unknown/none)
local SHARP_SUBCLASSES = {
    [0] = true,  -- One-Handed Axes
    [1] = true,  -- Two-Handed Axes
    [6] = true,  -- Polearms
    [7] = true,  -- One-Handed Swords
    [8] = true,  -- Two-Handed Swords
    [15] = true, -- Daggers
}

local BLUNT_SUBCLASSES = {
    [4] = true,  -- One-Handed Maces
    [5] = true,  -- Two-Handed Maces
    [10] = true, -- Staves
}

function Apply:GetWeaponKind(slotKey)
    local invSlot = (slotKey == "mh") and 16 or 17
    local itemID = GetInventoryItemID("player", invSlot)
    if not itemID or not PC.GetItemInfoInstant then
        return nil
    end
    local _, _, _, _, _, classID, subClassID = PC.GetItemInfoInstant(itemID)
    if classID ~= 2 then
        return nil
    end
    if BLUNT_SUBCLASSES[subClassID] then
        return "blunt"
    elseif SHARP_SUBCLASSES[subClassID] then
        return "sharp"
    end
    return nil
end

-- Per-character assigned sharpening stone / weightstone for MH / OH
-- Auto-matches equipped weapon kind (sharp vs blunt) and remembers choice per kind
function Apply:GetSlotStone(slotKey, weaponKind)
    local kind = weaponKind
    if kind == nil then
        kind = self:GetWeaponKind(slotKey)
    end

    local function MatchesKind(info)
        return info ~= nil and ((not kind) or (info.kind == kind))
    end

    if PC.charDB and PC.charDB.slotStone then
        if kind then
            local savedKindID = PC.charDB.slotStone[slotKey .. "_" .. kind]
            local kindInfo = savedKindID and PC.Data.StoneByItemID[savedKindID] or nil
            if MatchesKind(kindInfo) then
                return kindInfo
            end
        end

        local savedID = PC.charDB.slotStone[slotKey]
        local info = savedID and PC.Data.StoneByItemID[savedID] or nil
        if MatchesKind(info) then
            return info
        end
    end

    local bestInBag = PC.Data:GetBestBagStone(kind)
    if bestInBag then
        return bestInBag
    end

    local list = PC.Data:GetStonesForKind(kind)
    return list[1] or PC.Data.SharpeningStones[1]
end

-- Called from OnAttributeChanged("pc_idx") on stone buttons — 100% safe IN COMBAT
function Apply:OnStoneIndexChanged(slotKey, idx)
    if self.syncingStoneAttr then
        return
    end
    local btn = self.stoneButtons[slotKey]
    local list = (btn and btn.stoneList) or PC.Data.SharpeningStones
    local stoneInfo = list[idx]
    if not stoneInfo then
        return
    end

    if PC.charDB then
        PC.charDB.slotStone = PC.charDB.slotStone or {}
        PC.charDB.slotStone[slotKey] = stoneInfo.itemID
        if stoneInfo.kind then
            PC.charDB.slotStone[slotKey .. "_" .. stoneInfo.kind] = stoneInfo.itemID
        end
    end

    if btn then
        btn.stoneInfo = stoneInfo
        btn.stoneCount = PC.GetItemCount(stoneInfo.itemID, false, false) or 0
    end

    if PC.UI and PC.UI.UpdateWeaponIndicators then
        PC.UI:UpdateWeaponIndicators()
    end
    if btn and GameTooltip:IsOwned(btn) and btn.RefreshTooltip then
        btn:RefreshTooltip()
    end
end

-- Register a compact 1-click SecureActionButton + SecureHandlerMouseWheel for Sharpening Stones & Weightstones
function Apply:RegisterStoneButton(slotKey, button)
    self.stoneButtons[slotKey] = button
    button.slotKey = slotKey
    button.invSlot = (slotKey == "mh") and 16 or 17
    button:RegisterForClicks("LeftButtonUp")

    button:HookScript("OnAttributeChanged", function(self, name, value)
        if name == "pc_idx" and type(value) == "number" then
            Apply:OnStoneIndexChanged(self.slotKey, value)
        end
    end)

    if not InCombatLockdown() then
        button:SetAttribute("useOnKeyDown", false)
        button:SetAttribute("_onmousewheel", SECURE_MOUSEWHEEL_SNIPPET)
    else
        self.pendingSecureUpdate = true
    end

    self:UpdateStoneButton(slotKey)
end

-- Pre-populate compatible stone macros out of combat so mouse-wheel switching works IN COMBAT!
function Apply:UpdateStoneButton(slotKey)
    local btn = self.stoneButtons[slotKey]
    if not btn then
        return
    end

    if not InCombatLockdown() then
        local weaponKind = self:GetWeaponKind(slotKey)
        local stones = PC.Data:GetStonesForKind(weaponKind)
        local stoneInfo = self:GetSlotStone(slotKey, weaponKind)
        local stoneCount = stoneInfo and (PC.GetItemCount(stoneInfo.itemID, false, false) or 0) or 0

        btn.weaponKind = weaponKind
        btn.stoneList = stones
        btn.stoneInfo = stoneInfo
        btn.stoneCount = stoneCount

        btn:SetAttribute("type", "macro")
        btn:SetAttribute("useOnKeyDown", false)
        btn:SetAttribute("_onmousewheel", SECURE_MOUSEWHEEL_SNIPPET)
        btn:SetAttribute("pc_count", #stones)

        local activeIdx = 1
        local activeMacro = ""
        for idx, stInfo in ipairs(stones) do
            local count = PC.GetItemCount(stInfo.itemID, false, false) or 0
            local macro = ""
            if count > 0 then
                local localizedName = PC.GetItemInfo(stInfo.itemID)
                local useTarget = (localizedName and localizedName ~= "") and localizedName or ("item:" .. stInfo.itemID)
                macro = "/use " .. useTarget .. "\n/use " .. tostring(btn.invSlot) .. "\n/click StaticPopup1Button1"
            end
            btn:SetAttribute("pc_macro_" .. idx, macro)
            if stoneInfo and stInfo.itemID == stoneInfo.itemID then
                activeIdx = idx
                activeMacro = macro
            end
        end

        self.syncingStoneAttr = true
        btn:SetAttribute("pc_idx", activeIdx)
        btn:SetAttribute("macrotext1", activeMacro)
        self.syncingStoneAttr = false
    else
        if btn.stoneInfo then
            btn.stoneCount = PC.GetItemCount(btn.stoneInfo.itemID, false, false) or 0
        end
        self.pendingSecureUpdate = true
    end

    if PC.UI and PC.UI.UpdateWeaponIndicators then
        PC.UI:UpdateWeaponIndicators()
    end
end

function Apply:UpdateAllButtons()
    self:UpdateSlotButton("mh")
    self:UpdateSlotButton("oh")
    self:UpdateStoneButton("mh")
    self:UpdateStoneButton("oh")
    if not InCombatLockdown() then
        self.pendingSecureUpdate = false
    end
    if PC.UI and PC.UI.UpdateWeaponSelectors then
        PC.UI:UpdateWeaponSelectors()
    end
end

-- Parse stacked sharpening stone from weapon tooltip (WoW Forever stacks stones + poisons!)
local function ParseDurationSeconds(text)
    local h = string.match(text, "%((%d+)%s*h")
    if h then
        return tonumber(h) * 3600
    end
    local m = string.match(text, "%((%d+)%s*min") or string.match(text, "%((%d+)%s*m%)")
    if m then
        return tonumber(m) * 60
    end
    local s = string.match(text, "%((%d+)%s*sec") or string.match(text, "%((%d+)%s*s%)")
    if s then
        return tonumber(s)
    end
    return nil
end

local function MatchDamageBonusStone(text, weaponKind)
    local isBlunt = (weaponKind == "blunt")
    if string.find(text, "+8", 1, true) then
        return PC.Data.StoneByItemID[isBlunt and 12643 or 12404]
    elseif string.find(text, "+6", 1, true) then
        return PC.Data.StoneByItemID[isBlunt and 7965 or 7964]
    elseif string.find(text, "+4", 1, true) then
        return PC.Data.StoneByItemID[isBlunt and 3241 or 2871]
    elseif string.find(text, "+3", 1, true) then
        return PC.Data.StoneByItemID[isBlunt and 3240 or 2863]
    elseif string.find(text, "+2", 1, true) then
        return PC.Data.StoneByItemID[isBlunt and 3239 or 2862]
    end
    return nil
end

local function IsGreenTooltipLine(line)
    local col = line and line.leftColor
    if not col then
        return false
    end
    local r, g, b
    if col.GetRGB then
        r, g, b = col:GetRGB()
    else
        r, g, b = col.r, col.g, col.b
    end
    return r and g and b and (r <= 0.25) and (g >= 0.80) and (b <= 0.25)
end

local function IsExcludedTempBuff(lower)
    return string.find(lower, "poison", 1, true)
        or string.find(lower, "cooldown", 1, true)
        or string.find(lower, "recharge", 1, true)
        or string.find(lower, "use:", 1, true)
        or string.find(lower, "utiliser", 1, true)
        or string.find(lower, "chance on hit", 1, true)
        or string.find(lower, "chances quand", 1, true)
        or string.find(lower, "totem", 1, true)
        or string.find(lower, "windfury", 1, true)
        or string.find(lower, "furie des vents", 1, true)
        or string.find(lower, "flametongue", 1, true)
        or string.find(lower, "langue de feu", 1, true)
        or string.find(lower, "rockbiter", 1, true)
        or string.find(lower, "croque%-roc")
        or string.find(lower, "frostbrand", 1, true)
        or string.find(lower, "arme de givre", 1, true)
        or string.find(lower, "oil", 1, true)
        or string.find(lower, "huile", 1, true)
end

local function MatchStoneFromLine(text, weaponKind, line)
    local lower = string.lower(text)
    -- Skip poisons, weapon Use/cooldown lines, Shaman imbues, and wizard/mana oils
    if IsExcludedTempBuff(lower) then
        return nil, false
    end

    local isSharpened = string.find(lower, "aiguis", 1, true) or string.find(lower, "sharpen", 1, true)
    if isSharpened then
        if string.find(lower, "élémentaire", 1, true) or string.find(lower, "elemental", 1, true) then
            return PC.Data.StoneByItemID[18262], true
        elseif string.find(lower, "consacr", 1, true) or string.find(lower, "consecrat", 1, true) then
            return PC.Data.StoneByItemID[23122], true
        end
        return MatchDamageBonusStone(text, "sharp"), true
    end

    local isWeighted = string.find(lower, "weight", 1, true)
        or string.find(lower, "caillou", 1, true)
        or string.find(lower, "lest", 1, true)
        or string.find(lower, "contrepoids", 1, true)
        or string.find(lower, "alourdi", 1, true)
        or string.find(lower, "contondant", 1, true)
        or string.find(lower, "blunt", 1, true)
        or string.find(lower, "équilibr", 1, true)
        or string.find(lower, "equilibr", 1, true)
        or string.find(lower, "poids", 1, true)
        or string.find(lower, "balanc", 1, true)
        or string.find(lower, "renforc", 1, true)
    if isWeighted then
        if string.find(text, "+8", 1, true) or string.find(lower, "dense", 1, true) then
            return PC.Data.StoneByItemID[12643], true
        elseif string.find(text, "+6", 1, true) or string.find(lower, "solid", 1, true) then
            return PC.Data.StoneByItemID[7965], true
        elseif string.find(text, "+4", 1, true) or string.find(lower, "lourd", 1, true) or string.find(lower, "heavy", 1, true) then
            return PC.Data.StoneByItemID[3241], true
        elseif string.find(text, "+3", 1, true) or string.find(lower, "grossi", 1, true) or string.find(lower, "coarse", 1, true) then
            return PC.Data.StoneByItemID[3240], true
        elseif string.find(text, "+2", 1, true) or string.find(lower, "brut", 1, true) or string.find(lower, "rough", 1, true) then
            return PC.Data.StoneByItemID[3239], true
        end
        return nil, true
    end

    if string.find(lower, "consacr", 1, true) or string.find(lower, "consecrat", 1, true)
        or (string.find(lower, "morts%-vivants") and string.find(text, "100", 1, true))
        or (string.find(lower, "undead", 1, true) and string.find(text, "100", 1, true)) then
        return PC.Data.StoneByItemID[23122], true
    end

    if (string.find(lower, "critique", 1, true) or string.find(lower, "critical", 1, true))
        and string.find(text, "2%%") then
        return PC.Data.StoneByItemID[18262], true
    end

    -- Generic +2/+3/+4/+6/+8 temporary weapon damage line (e.g. "Weapon Damage +8 (30 min)" / "Dégâts +8 (30 min)")
    local bonusStone = MatchDamageBonusStone(text, weaponKind)
    if bonusStone then
        return bonusStone, true
    end

    -- Universal fallback: any green temporary weapon enchant line with duration not excluded above
    if IsGreenTooltipLine(line) then
        return nil, true
    end

    return nil, false
end

local function ScanStackedStoneFromTooltip(slot, weaponKind)
    if not (C_TooltipInfo and C_TooltipInfo.GetInventoryItem) then
        return nil, nil, nil
    end
    local data = C_TooltipInfo.GetInventoryItem("player", slot)
    if not (data and data.lines) then
        return nil, nil, nil
    end

    for _, line in ipairs(data.lines) do
        local text = line.leftText
        if text and string.find(text, "(", 1, true) then
            local sec = ParseDurationSeconds(text)
            if sec and sec > 0 then
                local stoneInfo, isStone = MatchStoneFromLine(text, weaponKind, line)
                if isStone then
                    local cleanLabel = string.match(text, "^(.-)%s*%(") or text
                    return stoneInfo, sec, cleanLabel
                end
            end
        end
    end
    return nil, nil, nil
end

-- Poll GetWeaponEnchantInfo() + weapon tooltip (for stacked WoW Forever sharpening stones)
local function UpdateSingleWeapon(state, hasEnchant, expirationMs, charges, enchantID)
    local slot = state.slot
    local equippedID = GetInventoryItemID("player", slot)
    state.hasWeapon = (equippedID ~= nil)
    state.hasEnchant = (hasEnchant == true)
    state.enchantID = enchantID
    state.charges = charges or 0

    -- Reset stone state before scanning
    state.hasStone = false
    state.stone = nil
    state.stoneLabel = nil
    state.stoneSeconds = 0
    state.stoneStatus = "none"
    state.stoneText = "0m"

    if hasEnchant then
        local seconds = (expirationMs or 0) / 1000
        state.seconds = seconds
        local poisonInfo = enchantID and PC.Data.EnchantToPoison[enchantID] or nil
        local stoneInfo = (not poisonInfo) and enchantID and PC.Data.EnchantToStone[enchantID] or nil
        state.poison = poisonInfo

        if poisonInfo then
            state.icon = PC.Data:GetItemIcon(poisonInfo.itemID, poisonInfo.icon)
        elseif stoneInfo then
            state.icon = PC.Data:GetItemIcon(stoneInfo.itemID, stoneInfo.icon)
            state.hasStone = true
            state.stone = stoneInfo
            state.stoneLabel = PC.Data:GetItemDisplayName(stoneInfo.itemID)
            state.stoneSeconds = seconds
            state.stoneText = FormatRemainingTime(seconds)
            state.stoneStatus = (seconds <= WARN_SECONDS) and "warn" or "ok"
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

    -- Also scan weapon tooltip for a stacked sharpening stone / weightstone (WoW Forever allows Poison + Stone together!)
    if state.hasWeapon and not state.hasStone then
        local slotKey = (slot == 16) and "mh" or "oh"
        local weaponKind = Apply:GetWeaponKind(slotKey)
        local ttStone, ttSec, ttLabel = ScanStackedStoneFromTooltip(slot, weaponKind)
        if ttSec and ttSec > 0 then
            state.hasStone = true
            state.stone = ttStone
            state.stoneLabel = (ttStone and PC.Data:GetItemDisplayName(ttStone.itemID)) or ttLabel
            state.stoneSeconds = ttSec
            state.stoneText = FormatRemainingTime(ttSec)
            state.stoneStatus = (ttSec <= WARN_SECONDS) and "warn" or "ok"
        end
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
            for _, slotKey in ipairs({ "mh", "oh" }) do
                local btn = self.stoneButtons[slotKey]
                if btn and btn.weaponKind ~= self:GetWeaponKind(slotKey) then
                    self:UpdateStoneButton(slotKey)
                end
            end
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
