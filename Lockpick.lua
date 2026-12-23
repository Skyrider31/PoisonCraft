local _, PC = ...
if not PC.isRogue then
    return
end

local Lockpick = {}
PC.Lockpick = Lockpick

local C = PC.Colors

Lockpick.PICK_LOCK_SPELL_ID = 1804
Lockpick.PICK_LOCK_ICON = 136058 -- Interface\Icons\Spell_Nature_MoonKey
Lockpick.TRADE_ENCHANT_SLOT = 7

Lockpick.pendingUpdate = false
Lockpick.lastCastTarget = nil     -- { bag, slot, itemID, at }
Lockpick.unlockedToOpen = {}      -- ["bag:slot"] = { bag, slot, itemID, name, icon, at }
Lockpick.currentTarget = nil      -- { mode = "trade"|"open"|"lock", bag, slot, itemID, name, icon, reqSkill }
Lockpick.lockedCount = 0
Lockpick.skippedCount = 0
Lockpick.tradeTarget = nil
Lockpick.hoveredBagInfo = nil     -- { owner, bag, slot, itemID, name, reqSkill, tooHigh }

local BACKDROP_1PX = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    tile = false,
    edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}

local function ApplyBackdrop(frame, bgColor, borderColor)
    frame:SetBackdrop(BACKDROP_1PX)
    frame:SetBackdropColor(bgColor[1], bgColor[2], bgColor[3], bgColor[4] or 1)
    frame:SetBackdropBorderColor(borderColor[1], borderColor[2], borderColor[3], borderColor[4] or 1)
end

function Lockpick:IsEnabled()
    return not (PC.db and PC.db.lockpickEnabled == false)
end

function Lockpick:GetPickLockSpellName()
    return PC.GetSpellName(self.PICK_LOCK_SPELL_ID) or "Pick Lock"
end

function Lockpick:KnowsPickLock()
    if IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, self.PICK_LOCK_SPELL_ID)
        if ok and known then
            return true
        end
    end
    if IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, self.PICK_LOCK_SPELL_ID)
        if ok and known then
            return true
        end
    end
    if C_SpellBook and C_SpellBook.IsSpellInSpellBook then
        local ok, known = pcall(C_SpellBook.IsSpellInSpellBook, self.PICK_LOCK_SPELL_ID)
        if ok and known then
            return true
        end
    end
    -- Fallback: check skill line or level >= 16
    local rank = self:GetLockpickingSkill()
    if rank and rank > 0 then
        return true
    end
    return (UnitLevel("player") or 0) >= 16
end

-- Read current Lockpicking skill rank & max rank (Classic / TBC / Forever)
function Lockpick:GetLockpickingSkill()
    if not (GetNumSkillLines and GetSkillLineInfo) then
        return nil, nil
    end
    local spellLower = string.lower(self:GetPickLockSpellName() or "")
    local numSkills = GetNumSkillLines() or 0
    for i = 1, numSkills do
        local name, isHeader, _, skillRank, _, skillModifier, skillMaxRank = GetSkillLineInfo(i)
        if name and not isHeader then
            local lower = string.lower(name)
            if lower == spellLower
                or lower == "lockpicking"
                or lower == "crochetage"
                or string.find(lower, "lockpick", 1, true)
                or string.find(lower, "crochet", 1, true) then
                return (skillRank or 0) + (skillModifier or 0), (skillMaxRank or 300)
            end
        end
    end
    return nil, nil
end

-- Hidden scanning GameTooltip fallback for Classic Era clients without C_TooltipInfo
function Lockpick:GetScanTooltip()
    if not self.scanTooltip then
        local tt = CreateFrame("GameTooltip", "PoisonCraftLockScanTooltip", UIParent, "GameTooltipTemplate")
        tt:SetOwner(WorldFrame, "ANCHOR_NONE")
        self.scanTooltip = tt
    end
    return self.scanTooltip
end

local function IsRedColor(r, g, b)
    return r and g and b and (r >= 0.80) and (g <= 0.28) and (b <= 0.28)
end

-- Inspect tooltip lines to determine: isLocked, reqSkill, tooHigh
function Lockpick:ParseLockLines(lines, currentSkill)
    local isLocked = false
    local reqSkill = nil
    local tooHigh = false

    local lockedWord = LOCKED and string.lower(LOCKED) or "locked"

    for _, line in ipairs(lines) do
        local text = line.text
        if text and text ~= "" then
            local lower = string.lower(text)
            if lower == lockedWord or lower == "locked" or lower == "verrouillé" then
                isLocked = true
            else
                -- Check skill requirement line (e.g. "Requires Lockpicking (250)" / "Requiert Crochetage (250)")
                if string.find(lower, "lockpick", 1, true) or string.find(lower, "crochet", 1, true) then
                    local num = string.match(text, "%((%d+)%)") or string.match(text, "(%d+)")
                    if num then
                        reqSkill = tonumber(num)
                    end
                    if IsRedColor(line.r, line.g, line.b) then
                        tooHigh = true
                    end
                end
            end
        end
    end

    if isLocked and reqSkill and currentSkill and reqSkill > currentSkill then
        tooHigh = true
    end

    return isLocked, reqSkill, tooHigh
end

function Lockpick:ExtractLinesFromTooltipData(data)
    local lines = {}
    if not (data and data.lines) then
        return lines
    end
    for _, line in ipairs(data.lines) do
        local col = line.leftColor
        local r, g, b
        if col then
            if col.GetRGB then
                r, g, b = col:GetRGB()
            else
                r, g, b = col.r, col.g, col.b
            end
        end
        table.insert(lines, { text = line.leftText, r = r, g = g, b = b })
    end
    return lines
end

function Lockpick:ExtractLinesFromHiddenTooltip(tt)
    local lines = {}
    local num = tt:NumLines() or 0
    local prefix = tt:GetName() .. "TextLeft"
    for i = 1, num do
        local fs = _G[prefix .. i]
        if fs then
            local text = fs:GetText()
            local r, g, b = fs:GetTextColor()
            if text then
                table.insert(lines, { text = text, r = r, g = g, b = b })
            end
        end
    end
    return lines
end

function Lockpick:InspectBagSlot(bag, slot, currentSkill)
    local itemID = PC.GetContainerItemID(bag, slot)
    if not itemID then
        return false, nil, false, nil
    end

    local lines
    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        local data = C_TooltipInfo.GetBagItem(bag, slot)
        lines = self:ExtractLinesFromTooltipData(data)
    else
        local tt = self:GetScanTooltip()
        tt:ClearLines()
        tt:SetBagItem(bag, slot)
        lines = self:ExtractLinesFromHiddenTooltip(tt)
    end

    local isLocked, reqSkill, tooHigh = self:ParseLockLines(lines, currentSkill)
    return isLocked, reqSkill, tooHigh, itemID
end

function Lockpick:InspectTradeSlot(currentSkill)
    if not (TradeFrame and TradeFrame:IsShown()) then
        return nil
    end
    local name, texture = GetTradeTargetItemInfo and GetTradeTargetItemInfo(self.TRADE_ENCHANT_SLOT)
    if not name then
        return nil
    end
    local link = GetTradeTargetItemLink and GetTradeTargetItemLink(self.TRADE_ENCHANT_SLOT)
    local itemID = PC:GetItemIDFromLink(link)

    local lines
    if C_TooltipInfo and C_TooltipInfo.GetTradeTargetItem then
        local data = C_TooltipInfo.GetTradeTargetItem(self.TRADE_ENCHANT_SLOT)
        lines = self:ExtractLinesFromTooltipData(data)
    else
        local tt = self:GetScanTooltip()
        tt:ClearLines()
        tt:SetTradeTargetItem(self.TRADE_ENCHANT_SLOT)
        lines = self:ExtractLinesFromHiddenTooltip(tt)
    end

    local isLocked, reqSkill, tooHigh = self:ParseLockLines(lines, currentSkill)
    if not isLocked then
        return nil
    end

    return {
        mode = "trade",
        itemID = itemID,
        name = name,
        icon = texture or (itemID and PC.Data:GetItemIcon(itemID, self.PICK_LOCK_ICON)) or self.PICK_LOCK_ICON,
        reqSkill = reqSkill,
        tooHigh = tooHigh,
    }
end

-- =========================================================================
-- Scanning & Target Prioritization (Trade > Recently Unlocked to Open > Locked)
-- =========================================================================
function Lockpick:ScanTargets()
    local currentSkill = self:GetLockpickingSkill()
    local now = GetTime()

    -- 1) Check Trade "Will not be traded" slot first
    self.tradeTarget = self:InspectTradeSlot(currentSkill)

    -- 2) Reconcile any box recently picked (if it's now unlocked & still in the same slot -> queue to open!)
    if self.lastCastTarget and (now - self.lastCastTarget.at) <= 6.0 then
        local lt = self.lastCastTarget
        local isLocked, _, _, curID = self:InspectBagSlot(lt.bag, lt.slot, currentSkill)
        if curID == lt.itemID and not isLocked then
            local key = lt.bag .. ":" .. lt.slot
            local icon = PC.GetContainerItemInfo(lt.bag, lt.slot)
            self.unlockedToOpen[key] = {
                mode = "open",
                bag = lt.bag,
                slot = lt.slot,
                itemID = curID,
                name = PC.Data:GetItemDisplayName(curID),
                icon = icon or PC.Data:GetItemIcon(curID, self.PICK_LOCK_ICON),
                at = now,
            }
            self.lastCastTarget = nil
        end
    end

    -- Prune opened/moved/stale entries from unlockedToOpen
    local firstOpen = nil
    for key, entry in pairs(self.unlockedToOpen) do
        local curID = PC.GetContainerItemID(entry.bag, entry.slot)
        local isLocked = curID and (self:InspectBagSlot(entry.bag, entry.slot, currentSkill)) or false
        if (not curID) or (curID ~= entry.itemID) or isLocked or ((now - entry.at) > 120) then
            self.unlockedToOpen[key] = nil
        elseif not firstOpen then
            firstOpen = entry
        end
    end

    -- 3) Scan all player bags (0..NUM_BAG_SLOTS) for locked boxes
    local numBags = NUM_BAG_SLOTS or 4
    local lockedCount = 0
    local skippedCount = 0
    local firstLocked = nil

    for bag = 0, numBags do
        local numSlots = PC.GetContainerNumSlots and (PC.GetContainerNumSlots(bag) or 0) or 0
        for slot = 1, numSlots do
            local isLocked, reqSkill, tooHigh, itemID = self:InspectBagSlot(bag, slot, currentSkill)
            if isLocked and itemID then
                if tooHigh then
                    skippedCount = skippedCount + 1
                else
                    lockedCount = lockedCount + 1
                    if not firstLocked then
                        local icon = PC.GetContainerItemInfo(bag, slot)
                        firstLocked = {
                            mode = "lock",
                            bag = bag,
                            slot = slot,
                            itemID = itemID,
                            name = PC.Data:GetItemDisplayName(itemID),
                            icon = icon or PC.Data:GetItemIcon(itemID, self.PICK_LOCK_ICON),
                            reqSkill = reqSkill,
                        }
                    end
                end
            end
        end
    end

    self.lockedCount = lockedCount
    self.skippedCount = skippedCount

    -- Priority: Trade locked box (if pickable) > Unlocked box ready to open > Next locked box in bags
    if self.tradeTarget and not self.tradeTarget.tooHigh then
        self.currentTarget = self.tradeTarget
    elseif firstOpen then
        self.currentTarget = firstOpen
    elseif firstLocked then
        self.currentTarget = firstLocked
    else
        self.currentTarget = nil
    end
end

-- =========================================================================
-- 1. Floating 1-Click / 1-Key Lockpick Button (SecureActionButton)
-- =========================================================================
function Lockpick:CreateFloatingButton()
    local btn = CreateFrame("Button", "PoisonCraftLockpickBtn", UIParent, "SecureActionButtonTemplate, BackdropTemplate")
    btn:SetSize(46, 46)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(24)
    btn:SetClampedToScreen(true)
    btn:SetMovable(true)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp")
    btn:RegisterForDrag("LeftButton")
    ApplyBackdrop(btn, C.BG_MAIN, C.VENOM)
    btn:Hide()

    btn:SetScript("OnDragStart", function(self)
        if not InCombatLockdown() and (IsShiftKeyDown() or not (PC.db and PC.db.hudLocked)) then
            self:StartMoving()
        end
    end)

    btn:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint(1)
        if PC.db then
            PC.db.lockpickPos = {
                point = point or "CENTER",
                relativePoint = relativePoint or "CENTER",
                x = math.floor((x or 0) + 0.5),
                y = math.floor((y or 0) + 0.5),
            }
        end
    end)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 3, -3)
    icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, 3)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetTexture(self.PICK_LOCK_ICON)
    btn.icon = icon

    local hover = btn:CreateTexture(nil, "HIGHLIGHT")
    hover:SetColorTexture(1, 1, 1, 0.16)
    hover:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    hover:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)

    -- Top-left mode badge ("LOCK" / "OPEN" / "TRADE")
    local badgeBg = btn:CreateTexture(nil, "OVERLAY")
    badgeBg:SetColorTexture(0.043, 0.051, 0.059, 0.85)
    badgeBg:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
    badgeBg:SetSize(34, 11)

    local badgeText = btn:CreateFontString(nil, "OVERLAY")
    badgeText:SetFont(STANDARD_TEXT_FONT, 8, "OUTLINE")
    badgeText:SetPoint("CENTER", badgeBg, "CENTER", 0, 0)
    badgeText:SetTextColor(C.TOXIC[1], C.TOXIC[2], C.TOXIC[3], 1)
    btn.badgeText = badgeText

    -- Bottom-right count badge
    local countText = btn:CreateFontString(nil, "OVERLAY")
    countText:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    countText:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, 2)
    countText:SetTextColor(C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1)
    btn.countText = countText

    -- Track bag/slot right before click so we detect when Pick Lock finishes and switch to Open!
    btn:HookScript("PreClick", function()
        local tgt = Lockpick.currentTarget
        if tgt and tgt.mode == "lock" and tgt.bag and tgt.slot then
            Lockpick.lastCastTarget = {
                bag = tgt.bag,
                slot = tgt.slot,
                itemID = tgt.itemID,
                at = GetTime(),
            }
        end
    end)

    btn:SetScript("OnEnter", function(self)
        local tgt = Lockpick.currentTarget
        local skill, maxSkill = Lockpick:GetLockpickingSkill()
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(PC:L("LP_TITLE"), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
        if tgt then
            if tgt.mode == "trade" then
                GameTooltip:AddLine(PC:L("LP_TIP_TRADE", tgt.name), C.AMBER[1], C.AMBER[2], C.AMBER[3], true)
            elseif tgt.mode == "open" then
                GameTooltip:AddLine(PC:L("LP_TIP_OPEN", tgt.name), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3], true)
            else
                GameTooltip:AddLine(PC:L("LP_TIP_PICK", tgt.name), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], true)
                if tgt.reqSkill then
                    GameTooltip:AddLine(PC:L("LP_TIP_REQ", tgt.reqSkill), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
                end
            end
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(PC:L("LP_TIP_QUEUED", Lockpick.lockedCount), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
        if Lockpick.skippedCount > 0 then
            GameTooltip:AddLine(PC:L("LP_TIP_SKIPPED", Lockpick.skippedCount), C.RED[1], C.RED[2], C.RED[3])
        end
        if skill and maxSkill then
            GameTooltip:AddLine(PC:L("LP_TIP_SKILL", skill, maxSkill), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(PC:L("LP_TIP_DRAG"), C.TEXT_DIM[1], C.TEXT_DIM[2], C.TEXT_DIM[3])
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    self.floatingBtn = btn
    self:ApplySavedPosition()
end

function Lockpick:ApplySavedPosition()
    if not self.floatingBtn or InCombatLockdown() then
        return
    end
    local pos = (PC.db and PC.db.lockpickPos) or PC.Defaults.DB.lockpickPos
    self.floatingBtn:ClearAllPoints()
    self.floatingBtn:SetPoint(pos.point or "CENTER", UIParent, pos.relativePoint or "CENTER", pos.x or 120, pos.y or -160)
end

-- =========================================================================
-- 2. Dedicated Taint-Free Trade Window Lockpick Button
-- =========================================================================
function Lockpick:CreateTradeButton()
    if not TradeFrame then
        return
    end
    local btn = CreateFrame("Button", "PoisonCraftTradeLockBtn", TradeFrame, "SecureActionButtonTemplate, BackdropTemplate")
    btn:SetSize(86, 22)
    btn:SetFrameStrata("HIGH")
    btn:RegisterForClicks("LeftButtonUp")
    ApplyBackdrop(btn, C.BG_BUTTON, C.VENOM)
    btn:Hide()

    if TradeRecipientItem7 then
        btn:SetPoint("TOPLEFT", TradeRecipientItem7, "BOTTOMLEFT", 0, -4)
    else
        btn:SetPoint("BOTTOMRIGHT", TradeFrame, "BOTTOMRIGHT", -12, 42)
    end

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(14, 14)
    icon:SetPoint("LEFT", btn, "LEFT", 4, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetTexture(self.PICK_LOCK_ICON)
    btn.icon = icon

    local label = btn:CreateFontString(nil, "OVERLAY")
    label:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    label:SetPoint("LEFT", icon, "RIGHT", 4, 0)
    label:SetPoint("RIGHT", btn, "RIGHT", -3, 0)
    label:SetJustifyH("CENTER")
    label:SetWordWrap(false)
    label:SetTextColor(C.TOXIC[1], C.TOXIC[2], C.TOXIC[3], 1)
    label:SetText(PC:L("LP_BTN_TRADE"))
    btn.label = label

    local hover = btn:CreateTexture(nil, "HIGHLIGHT")
    hover:SetColorTexture(1, 1, 1, 0.14)
    hover:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    hover:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)

    btn:SetScript("OnEnter", function(self)
        local tt = Lockpick.tradeTarget
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(PC:L("LP_TITLE"), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
        if tt then
            if tt.tooHigh then
                GameTooltip:AddLine(PC:L("LP_TIP_TOO_HIGH", tt.reqSkill or 0), C.RED[1], C.RED[2], C.RED[3], true)
            else
                GameTooltip:AddLine(PC:L("LP_TIP_TRADE", tt.name), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], true)
            end
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    self.tradeBtn = btn
end

-- =========================================================================
-- 3. Direct Bag-Click Secure Overlay (Modifier + Click on any Bag Addon!)
-- =========================================================================
function Lockpick:IsBagModifierDown()
    local mod = (PC.db and PC.db.lockpickMod) or "ALT"
    if mod == "NONE" then
        return false
    elseif mod == "ALT" then
        return IsAltKeyDown()
    elseif mod == "CTRL" then
        return IsControlKeyDown()
    elseif mod == "SHIFT" then
        return IsShiftKeyDown()
    end
    return false
end

function Lockpick:CreateBagOverlay()
    local ov = CreateFrame("Button", "PoisonCraftBagLockOverlay", UIParent, "SecureActionButtonTemplate, BackdropTemplate")
    ov:SetFrameStrata("TOOLTIP")
    ov:SetFrameLevel(100)
    ov:RegisterForClicks("LeftButtonUp")
    ApplyBackdrop(ov, { 0.463, 1.0, 0.012, 0.14 }, C.VENOM)
    ov:Hide()

    local icon = ov:CreateTexture(nil, "OVERLAY")
    icon:SetSize(14, 14)
    icon:SetPoint("TOPLEFT", ov, "TOPLEFT", 2, -2)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetTexture(self.PICK_LOCK_ICON)

    ov:HookScript("PreClick", function(self)
        if self.targetBag and self.targetSlot and self.targetItemID then
            Lockpick.lastCastTarget = {
                bag = self.targetBag,
                slot = self.targetSlot,
                itemID = self.targetItemID,
                at = GetTime(),
            }
        end
    end)

    ov:SetScript("OnLeave", function()
        Lockpick:HideBagOverlay()
        GameTooltip:Hide()
    end)

    self.bagOverlay = ov
end

function Lockpick:HideBagOverlay()
    self.hoveredBagInfo = nil
    if self.bagOverlay and not InCombatLockdown() then
        self.bagOverlay:Hide()
        self.bagOverlay:ClearAllPoints()
    end
end

-- Universal (bag, slot) extraction compatible with Blizzard bags, Bagnon, ElvUI, BetterBags, Baganator, etc.
function Lockpick:ResolveOwnerBagSlot(owner, expectedItemID)
    if not owner or type(owner) ~= "table" then
        return nil, nil
    end

    local candidates = {}

    if owner.GetBagID and owner.GetID then
        local okB, b = pcall(owner.GetBagID, owner)
        local okS, s = pcall(owner.GetID, owner)
        if okB and okS and type(b) == "number" and type(s) == "number" then
            table.insert(candidates, { b, s })
        end
    end
    if type(owner.bagID) == "number" and type(owner.slotID) == "number" then
        table.insert(candidates, { owner.bagID, owner.slotID })
    end
    if type(owner.bag) == "number" and type(owner.slot) == "number" then
        table.insert(candidates, { owner.bag, owner.slot })
    end
    if owner.GetParent and owner.GetID then
        local parent = owner:GetParent()
        if parent and parent.GetID then
            local okB, b = pcall(parent.GetID, parent)
            local okS, s = pcall(owner.GetID, owner)
            if okB and okS and type(b) == "number" and type(s) == "number" then
                table.insert(candidates, { b, s })
            end
        end
    end

    local maxBag = NUM_BAG_SLOTS or 4
    for _, pair in ipairs(candidates) do
        local bag, slot = pair[1], pair[2]
        if bag >= 0 and bag <= maxBag and slot >= 1 then
            local numSlots = PC.GetContainerNumSlots and (PC.GetContainerNumSlots(bag) or 0) or 0
            if slot <= numSlots then
                local actualID = PC.GetContainerItemID(bag, slot)
                if actualID and ((not expectedItemID) or actualID == expectedItemID) then
                    return bag, slot, actualID
                end
            end
        end
    end

    return nil, nil, nil
end

function Lockpick:ShowBagOverlayForHover()
    if InCombatLockdown() or not self:IsEnabled() or not self:KnowsPickLock() then
        return
    end
    local info = self.hoveredBagInfo
    if not (info and info.owner and info.owner:IsShown() and not info.tooHigh) then
        if self.bagOverlay and not InCombatLockdown() then
            self.bagOverlay:Hide()
        end
        return
    end
    if not self:IsBagModifierDown() then
        if self.bagOverlay and not InCombatLockdown() then
            self.bagOverlay:Hide()
        end
        return
    end

    local ov = self.bagOverlay
    if not ov then
        return
    end

    local spellName = self:GetPickLockSpellName()
    ov.targetBag = info.bag
    ov.targetSlot = info.slot
    ov.targetItemID = info.itemID
    ov:SetAttribute("type", "macro")
    ov:SetAttribute("useOnKeyDown", false)
    ov:SetAttribute("macrotext", "/cast " .. spellName .. "\n/use " .. tostring(info.bag) .. " " .. tostring(info.slot))

    ov:ClearAllPoints()
    ov:SetAllPoints(info.owner)
    ov:Show()
end

function Lockpick:OnItemTooltipShown(tooltip, tooltipItemID)
    if not self:IsEnabled() or not self:KnowsPickLock() or InCombatLockdown() then
        return
    end
    if tooltip ~= GameTooltip then
        return
    end
    local owner = tooltip:GetOwner()
    if not owner or owner == self.bagOverlay or owner == self.floatingBtn or owner == self.tradeBtn then
        return
    end

    local bag, slot, itemID = self:ResolveOwnerBagSlot(owner, tooltipItemID)
    if not (bag and slot and itemID) then
        return
    end

    local currentSkill = self:GetLockpickingSkill()
    local isLocked, reqSkill, tooHigh = self:InspectBagSlot(bag, slot, currentSkill)
    if not isLocked then
        return
    end

    self.hoveredBagInfo = {
        owner = owner,
        bag = bag,
        slot = slot,
        itemID = itemID,
        reqSkill = reqSkill,
        tooHigh = tooHigh,
    }

    local mod = (PC.db and PC.db.lockpickMod) or "ALT"
    if not tooHigh and mod ~= "NONE" then
        tooltip:AddLine(" ")
        tooltip:AddLine(PC:L("LP_TIP_BAG_MOD", mod), C.VENOM[1], C.VENOM[2], C.VENOM[3])
        tooltip:Show()
        self:ShowBagOverlayForHover()
    end
end

-- =========================================================================
-- Secure Button Updates & Event Wiring
-- =========================================================================
function Lockpick:RefreshAll()
    if InCombatLockdown() then
        self.pendingUpdate = true
        return
    end
    self.pendingUpdate = false

    local enabled = self:IsEnabled() and self:KnowsPickLock()
    if not enabled then
        if self.floatingBtn then
            self.floatingBtn:Hide()
        end
        if self.tradeBtn then
            self.tradeBtn:Hide()
        end
        self:HideBagOverlay()
        return
    end

    self:ScanTargets()

    local spellName = self:GetPickLockSpellName()

    -- Update floating 1-click / 1-key button
    local fbtn = self.floatingBtn
    if fbtn then
        local tgt = self.currentTarget
        if tgt then
            fbtn:SetAttribute("type", "macro")
            fbtn:SetAttribute("useOnKeyDown", false)
            fbtn.icon:SetTexture(tgt.icon or self.PICK_LOCK_ICON)

            if tgt.mode == "trade" then
                fbtn:SetAttribute("macrotext", "/cast " .. spellName .. "\n/click TradeRecipientItem7ItemButton")
                fbtn:SetBackdropBorderColor(C.AMBER[1], C.AMBER[2], C.AMBER[3], 1)
                fbtn.badgeText:SetText(PC:L("LP_BADGE_TRADE"))
                fbtn.badgeText:SetTextColor(C.AMBER[1], C.AMBER[2], C.AMBER[3], 1)
                fbtn.countText:SetText("")
            elseif tgt.mode == "open" then
                fbtn:SetAttribute("macrotext", "/use " .. tostring(tgt.bag) .. " " .. tostring(tgt.slot))
                fbtn:SetBackdropBorderColor(C.TOXIC[1], C.TOXIC[2], C.TOXIC[3], 1)
                fbtn.badgeText:SetText(PC:L("LP_BADGE_OPEN"))
                fbtn.badgeText:SetTextColor(C.TOXIC[1], C.TOXIC[2], C.TOXIC[3], 1)
                fbtn.countText:SetText(self.lockedCount > 0 and tostring(self.lockedCount) or "")
            else
                fbtn:SetAttribute("macrotext", "/cast " .. spellName .. "\n/use " .. tostring(tgt.bag) .. " " .. tostring(tgt.slot))
                fbtn:SetBackdropBorderColor(C.VENOM[1], C.VENOM[2], C.VENOM[3], 1)
                fbtn.badgeText:SetText(PC:L("LP_BADGE_LOCK"))
                fbtn.badgeText:SetTextColor(C.VENOM[1], C.VENOM[2], C.VENOM[3], 1)
                fbtn.countText:SetText(self.lockedCount > 1 and ("x" .. tostring(self.lockedCount)) or "")
            end
            fbtn:Show()
        else
            fbtn:SetAttribute("macrotext", "")
            fbtn:Hide()
        end
    end

    -- Update Trade Window button
    local tbtn = self.tradeBtn
    if tbtn then
        local tt = self.tradeTarget
        if tt and TradeFrame and TradeFrame:IsShown() then
            tbtn.label:SetText(PC:L("LP_BTN_TRADE"))
            if tt.tooHigh then
                tbtn:SetAttribute("type", nil)
                tbtn:SetAttribute("macrotext", nil)
                tbtn:SetBackdropBorderColor(C.RED[1], C.RED[2], C.RED[3], 1)
                tbtn.label:SetTextColor(C.RED[1], C.RED[2], C.RED[3], 1)
            else
                tbtn:SetAttribute("type", "macro")
                tbtn:SetAttribute("useOnKeyDown", false)
                tbtn:SetAttribute("macrotext", "/cast " .. spellName .. "\n/click TradeRecipientItem7ItemButton")
                tbtn:SetBackdropBorderColor(C.VENOM[1], C.VENOM[2], C.VENOM[3], 1)
                tbtn.label:SetTextColor(C.TOXIC[1], C.TOXIC[2], C.TOXIC[3], 1)
            end
            tbtn:Show()
        else
            tbtn:Hide()
        end
    end
end

function Lockpick:RefreshLocale()
    BINDING_HEADER_POISONCRAFT = "PoisonCraft"
    _G["BINDING_NAME_CLICK PoisonCraftLockpickBtn:LeftButton"] = PC:L("LP_BINDING_NAME")
    self:RefreshAll()
end

function Lockpick:Init()
    BINDING_HEADER_POISONCRAFT = "PoisonCraft"
    _G["BINDING_NAME_CLICK PoisonCraftLockpickBtn:LeftButton"] = PC:L("LP_BINDING_NAME")

    self:CreateFloatingButton()
    self:CreateTradeButton()
    self:CreateBagOverlay()

    -- Hook bag item tooltips (Modern TooltipDataProcessor + Classic fallback)
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            local itemID = data and data.id or nil
            self:OnItemTooltipShown(tooltip, itemID)
        end)
    elseif GameTooltip and GameTooltip.HookScript then
        GameTooltip:HookScript("OnTooltipSetItem", function(tooltip)
            local _, link = tooltip:GetItem()
            local itemID = PC:GetItemIDFromLink(link)
            self:OnItemTooltipShown(tooltip, itemID)
        end)
    end

    if GameTooltip and GameTooltip.HookScript then
        GameTooltip:HookScript("OnHide", function()
            if not (self.bagOverlay and self.bagOverlay:IsMouseOver()) then
                self:HideBagOverlay()
            end
        end)
    end

    local function ScheduleRefresh(delay)
        if self.refreshScheduled then
            return
        end
        self.refreshScheduled = true
        C_Timer.After(delay or 0.12, function()
            self.refreshScheduled = false
            self:RefreshAll()
        end)
    end

    PC:RegisterEventHandler("PLAYER_ENTERING_WORLD", function()
        ScheduleRefresh(0.4)
    end)

    PC:RegisterEventHandler("BAG_UPDATE_DELAYED", function()
        ScheduleRefresh(0.1)
    end)

    PC:RegisterEventHandler("SKILL_LINES_CHANGED", function()
        ScheduleRefresh(0.2)
    end)

    PC:RegisterEventHandler("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, _, spellID)
        if unit == "player" and spellID == self.PICK_LOCK_SPELL_ID then
            ScheduleRefresh(0.25)
        end
    end)

    PC:RegisterEventHandler("LOOT_CLOSED", function()
        ScheduleRefresh(0.15)
    end)

    PC:RegisterEventHandler("TRADE_SHOW", function()
        ScheduleRefresh(0.1)
    end)

    PC:RegisterEventHandler("TRADE_TARGET_ITEM_CHANGED", function()
        ScheduleRefresh(0.1)
    end)

    PC:RegisterEventHandler("TRADE_CLOSED", function()
        self.tradeTarget = nil
        ScheduleRefresh(0.05)
    end)

    PC:RegisterEventHandler("MODIFIER_STATE_CHANGED", function()
        if self.hoveredBagInfo then
            self:ShowBagOverlayForHover()
        end
    end)

    PC:RegisterEventHandler("PLAYER_REGEN_DISABLED", function()
        self:HideBagOverlay()
    end)

    PC:RegisterEventHandler("PLAYER_REGEN_ENABLED", function()
        if self.pendingUpdate then
            self:RefreshAll()
        end
    end)
end
