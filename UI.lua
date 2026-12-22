local _, PC = ...
if not PC.isRogue then
    return
end

local UI = {}
PC.UI = UI

local C = PC.Colors

local MINI_WIDTH = 136
local MINI_HEIGHT = 60
local MINI_HEIGHT_STONES = 86

local CONFIG_WIDTH = 276
local PAD = 8
local INNER_WIDTH = CONFIG_WIDTH - (PAD * 2) -- 260px
local LOGO_TEXTURE = "Interface\\AddOns\\PoisonCraft\\Media\\logo"
local MINIMAP_TEXTURE = "Interface\\AddOns\\PoisonCraft\\Media\\minimap"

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

local function SetColor(obj, color)
    obj:SetTextColor(color[1], color[2], color[3], color[4] or 1)
end

local function SetBorderColor(frame, color)
    frame:SetBackdropBorderColor(color[1], color[2], color[3], color[4] or 1)
end

local function SetBgColor(frame, color)
    frame:SetBackdropColor(color[1], color[2], color[3], color[4] or 1)
end

-- Create a sleek flat Dark Rogue button with 1px border
local function CreateDarkButton(parent, width, height, text, fontSize, template)
    local templates = template and (template .. ", BackdropTemplate") or "BackdropTemplate"
    local btn = CreateFrame("Button", nil, parent, templates)
    btn:SetSize(width, height)
    ApplyBackdrop(btn, C.BG_BUTTON, C.BORDER)

    local label = btn:CreateFontString(nil, "OVERLAY")
    label:SetFont(STANDARD_TEXT_FONT, fontSize or 11, "")
    label:SetPoint("CENTER", 0, 0)
    SetColor(label, C.TEXT_PRIMARY)
    label:SetText(text or "")
    btn.label = label

    btn.defaultBorder = C.BORDER
    btn.hoverBorder = C.VENOM
    btn.defaultBg = C.BG_BUTTON
    btn.hoverBg = C.BG_HOVER

    btn:SetScript("OnEnter", function(self)
        if not self.isDisabled then
            SetBorderColor(self, self.hoverBorder)
            SetBgColor(self, self.hoverBg)
        end
        if self.onEnterTooltip then
            self:onEnterTooltip()
        end
    end)

    btn:SetScript("OnLeave", function(self)
        SetBorderColor(self, self.activeBorder or self.defaultBorder)
        SetBgColor(self, self.activeBg or self.defaultBg)
        GameTooltip:Hide()
    end)

    return btn
end

-- Helper to create a custom Dark Rogue checkbox (zero Blizzard templates)
local function CreateDarkCheckbox(parent, width, labelText, onClick, tooltipKey)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, 20)
    row:SetScript("OnClick", onClick)

    local box = CreateFrame("Frame", nil, row, "BackdropTemplate")
    box:SetSize(14, 14)
    box:SetPoint("LEFT", row, "LEFT", 2, 0)
    ApplyBackdrop(box, C.BG_PANEL, C.BORDER)

    local fill = box:CreateTexture(nil, "OVERLAY")
    fill:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 1)
    fill:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
    fill:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 3)

    local label = row:CreateFontString(nil, "OVERLAY")
    label:SetFont(STANDARD_TEXT_FONT, 11, "")
    label:SetPoint("LEFT", box, "RIGHT", 7, 0)
    SetColor(label, C.TEXT_PRIMARY)
    label:SetText(labelText or "")

    row.box = box
    row.fill = fill
    row.label = label

    row:SetScript("OnEnter", function(self)
        SetBorderColor(self.box, C.VENOM)
        if tooltipKey then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(PC:L(tooltipKey), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1, true)
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        SetBorderColor(self.box, self.isChecked and C.VENOM or C.BORDER)
        GameTooltip:Hide()
    end)

    function row:SetCheckedVisual(checked)
        self.isChecked = checked and true or false
        if self.isChecked then
            self.fill:Show()
            SetBorderColor(self.box, C.VENOM)
        else
            self.fill:Hide()
            SetBorderColor(self.box, C.BORDER)
        end
    end

    return row
end

-- =========================================================================
-- 1. Ultra-Minimalist Floating MH / OH Mini-Bar (Under Player Portrait)
-- =========================================================================
function UI:CreateHUD()
    local hud = CreateFrame("Frame", "PoisonCraftHUD", UIParent, "BackdropTemplate")
    hud:SetSize(MINI_WIDTH, MINI_HEIGHT)
    hud:SetFrameStrata("MEDIUM")
    hud:SetFrameLevel(20)
    hud:SetClampedToScreen(true)
    hud:SetMovable(true)
    hud:EnableMouse(true)
    hud:RegisterForDrag("LeftButton")
    ApplyBackdrop(hud, { C.BG_MAIN[1], C.BG_MAIN[2], C.BG_MAIN[3], 0.88 }, C.BORDER)

    local function StartHUDDrag()
        if not InCombatLockdown() and not (PC.db and PC.db.hudLocked) then
            hud:StartMoving()
        end
    end

    local function StopHUDDrag()
        hud:StopMovingOrSizing()
        local point, _, relativePoint, x, y = hud:GetPoint(1)
        if PC.db then
            PC.db.hudPos = {
                point = point or "CENTER",
                relativePoint = relativePoint or "CENTER",
                x = math.floor((x or 0) + 0.5),
                y = math.floor((y or 0) + 0.5),
            }
        end
    end

    hud:SetScript("OnDragStart", StartHUDDrag)
    hud:SetScript("OnDragStop", StopHUDDrag)

    -- Subtle 2px flashy lime accent strip on the left edge
    local leftAccent = hud:CreateTexture(nil, "OVERLAY")
    leftAccent:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 1)
    leftAccent:SetPoint("TOPLEFT", hud, "TOPLEFT", 1, -1)
    leftAccent:SetPoint("BOTTOMLEFT", hud, "BOTTOMLEFT", 1, 1)
    leftAccent:SetWidth(2)

    -- Slim left logo handle: Click = open config & restock | Drag = reposition bar
    local handle = CreateFrame("Button", "PoisonCraftMiniHandle", hud, "BackdropTemplate")
    handle:SetSize(22, MINI_HEIGHT - 8)
    handle:SetPoint("LEFT", hud, "LEFT", 5, 0)
    handle:SetFrameLevel(22)
    handle:SetHitRectInsets(0, 0, 0, 0)
    ApplyBackdrop(handle, C.BG_PANEL, C.BORDER)
    handle:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    handle:RegisterForDrag("LeftButton")

    local handleHover = handle:CreateTexture(nil, "HIGHLIGHT")
    handleHover:SetColorTexture(1, 1, 1, 0.12)
    handleHover:SetPoint("TOPLEFT", handle, "TOPLEFT", 1, -1)
    handleHover:SetPoint("BOTTOMRIGHT", handle, "BOTTOMRIGHT", -1, 1)

    local handleIcon = handle:CreateTexture(nil, "ARTWORK")
    handleIcon:SetSize(18, 18)
    handleIcon:SetPoint("CENTER", 0, 0)
    handleIcon:SetTexture(LOGO_TEXTURE)
    handleIcon:SetTexCoord(0, 1, 0, 1)

    handle:SetScript("OnClick", function()
        UI:ToggleStockDrawer()
    end)
    handle:SetScript("OnDragStart", StartHUDDrag)
    handle:SetScript("OnDragStop", StopHUDDrag)
    handle:SetScript("OnEnter", function(self)
        SetBorderColor(self, C.VENOM)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(C.HEX_TEXT .. "Poison" .. C.HEX_TOXIC .. "Craft" .. C.HEX_RESET)
        GameTooltip:AddLine(PC:L("HANDLE_TIP_CLICK"), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
        if PC.db and PC.db.hudLocked then
            GameTooltip:AddLine(PC:L("HANDLE_TIP_LOCKED"), C.AMBER[1], C.AMBER[2], C.AMBER[3])
        else
            GameTooltip:AddLine(PC:L("HANDLE_TIP_DRAG"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        end
        GameTooltip:Show()
    end)
    handle:SetScript("OnLeave", function(self)
        SetBorderColor(self, C.BORDER)
        GameTooltip:Hide()
    end)
    self.miniHandle = handle

    -- 2 Ultra-Compact 1-Click Weapon Slot Buttons: Main Hand (MD/MH) & Off-Hand (MG/OH)
    self.weaponSlots = {}

    local function CreateMinimalSlot(slotKey, xOffset)
        local btn = CreateFrame(
            "Button",
            "PoisonCraftSlotBtn_" .. slotKey,
            hud,
            "SecureActionButtonTemplate, SecureHandlerMouseWheelTemplate, BackdropTemplate"
        )
        btn:SetSize(44, 40)
        btn:SetPoint("TOPLEFT", hud, "TOPLEFT", xOffset, -4)
        btn:SetFrameLevel(22)
        btn:SetHitRectInsets(0, 0, 0, 0)
        ApplyBackdrop(btn, C.BG_PANEL, C.BORDER)
        btn:EnableMouseWheel(true)

        local icon = btn:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
        icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        icon:SetTexture(132273)
        btn.icon = icon

        -- Native Blizzard HIGHLIGHT layer: instant zero-flicker hover sheen, never conflicts with status border!
        local hoverTex = btn:CreateTexture(nil, "HIGHLIGHT")
        hoverTex:SetColorTexture(1, 1, 1, 0.16)
        hoverTex:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
        hoverTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)

        -- Top-left tiny hand badge ("MD"/"MH" or "MG"/"OH")
        local tagBg = btn:CreateTexture(nil, "OVERLAY")
        tagBg:SetColorTexture(0.043, 0.051, 0.059, 0.82)
        tagBg:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
        tagBg:SetSize(20, 11)

        local tagText = btn:CreateFontString(nil, "OVERLAY")
        tagText:SetFont(STANDARD_TEXT_FONT, 8, "OUTLINE")
        tagText:SetPoint("CENTER", tagBg, "CENTER", 0, 0)
        SetColor(tagText, C.TEXT_PRIMARY)
        btn.tagText = tagText

        -- Compact single-line remaining time directly underneath the icon
        local timerText = hud:CreateFontString(nil, "OVERLAY")
        timerText:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
        timerText:SetPoint("TOP", btn, "BOTTOM", 0, -2)
        timerText:SetWidth(46)
        timerText:SetWordWrap(false)
        timerText:SetJustifyH("CENTER")
        SetColor(timerText, C.RED)
        btn.timerText = timerText

        -- Note: Mouse wheel switching is handled securely in combat by SecureHandlerMouseWheelTemplate
        -- (_onmousewheel snippet registered in Apply:RegisterSlotButton), never overwritten here!

        function btn:RefreshTooltip()
            local st = PC.Apply.weaponState[self.slotKey]
            local handKey = (self.slotKey == "mh") and "MH_FULL" or "OH_FULL"
            local handName = PC:L(handKey)
            local assignedFam = PC.Apply:GetSlotPoison(self.slotKey)
            local assignedName = self.bestRank and PC.Data:GetItemDisplayName(self.bestRank.itemID)
                or PC:L("FAMILY_" .. assignedFam)

            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(handName, C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])

            if not st.hasWeapon then
                GameTooltip:AddLine(PC:L("WEAPON_TIP_NO_WEAPON"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
            elseif st.hasEnchant then
                local activeName = (st.poison and PC.Data:GetItemDisplayName(st.poison.itemID))
                    or (st.stone and PC.Data:GetItemDisplayName(st.stone.itemID))
                    or PC:L("ENCHANT_UNKNOWN")
                local isMatching = st.poison and (st.poison.family == assignedFam)
                local activeCol = isMatching and C.TOXIC or C.AMBER
                GameTooltip:AddLine(PC:L("WEAPON_TIP_ACTIVE", activeName), activeCol[1], activeCol[2], activeCol[3])
                GameTooltip:AddLine(
                    PC:L("WEAPON_TIP_TIME", PC.Apply:FormatExactTime(st.seconds)),
                    C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3]
                )
                if st.charges and st.charges > 0 then
                    GameTooltip:AddLine(
                        PC:L("WEAPON_TIP_CHARGES", st.charges),
                        C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3]
                    )
                end
                if not isMatching then
                    GameTooltip:AddLine(PC:L("WEAPON_TIP_MISMATCH"), C.AMBER[1], C.AMBER[2], C.AMBER[3], true)
                end
            else
                GameTooltip:AddLine(PC:L("WEAPON_TIP_NONE"), C.RED[1], C.RED[2], C.RED[3])
            end

            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(
                PC:L("SLOT_ASSIGNED", assignedName),
                C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3]
            )
            GameTooltip:AddLine(
                PC:L("APPLY_TIP_STOCK", self.totalCount or 0, PC.Stock:GetTarget(assignedFam)),
                C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3]
            )
            if (self.totalCount or 0) == 0 then
                GameTooltip:AddLine(PC:L("APPLY_TIP_EMPTY"), C.RED[1], C.RED[2], C.RED[3], true)
            end
            if PC.Apply.pendingSecureUpdate then
                GameTooltip:AddLine(PC:L("APPLY_TIP_COMBAT"), C.AMBER[1], C.AMBER[2], C.AMBER[3])
            end

            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(PC:L("SLOT_CLICK_APPLY", handName), C.VENOM[1], C.VENOM[2], C.VENOM[3])
            GameTooltip:AddLine(PC:L("SLOT_WHEEL_CYCLE"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
            GameTooltip:Show()
        end

        btn:SetScript("OnEnter", function(self)
            self:RefreshTooltip()
        end)

        btn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        UI.weaponSlots[slotKey] = btn
        PC.Apply:RegisterSlotButton(slotKey, btn)
    end

    CreateMinimalSlot("mh", 33)
    CreateMinimalSlot("oh", 85)

    -- 2 Smaller Sharpening Stone Buttons directly underneath MD & MG
    self.stoneSlots = {}

    local function CreateMinimalStoneSlot(slotKey, xOffset)
        local btn = CreateFrame(
            "Button",
            "PoisonCraftStoneBtn_" .. slotKey,
            hud,
            "SecureActionButtonTemplate, SecureHandlerMouseWheelTemplate, BackdropTemplate"
        )
        btn:SetSize(44, 22)
        btn:SetPoint("TOPLEFT", hud, "TOPLEFT", xOffset, -60)
        btn:SetFrameLevel(22)
        btn:SetHitRectInsets(0, 0, 0, 0)
        ApplyBackdrop(btn, C.BG_PANEL, C.BORDER)
        btn:EnableMouseWheel(true)

        local hoverTex = btn:CreateTexture(nil, "HIGHLIGHT")
        hoverTex:SetColorTexture(1, 1, 1, 0.16)
        hoverTex:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
        hoverTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)

        local icon = btn:CreateTexture(nil, "ARTWORK")
        icon:SetSize(12, 12)
        icon:SetPoint("LEFT", btn, "LEFT", 3, 0)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        icon:SetTexture(135252)
        btn.icon = icon

        local timeText = btn:CreateFontString(nil, "OVERLAY")
        timeText:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
        timeText:SetPoint("LEFT", icon, "RIGHT", 1, 0)
        timeText:SetPoint("RIGHT", btn, "RIGHT", -1, 0)
        timeText:SetWordWrap(false)
        timeText:SetJustifyH("CENTER")
        SetColor(timeText, C.RED)
        btn.timeText = timeText

        function btn:RefreshTooltip()
            local st = PC.Apply.weaponState[self.slotKey]
            local handKey = (self.slotKey == "mh") and "MH_FULL" or "OH_FULL"
            local handName = PC:L(handKey)
            local stoneInfo = self.stoneInfo or PC.Apply:GetSlotStone(self.slotKey)
            local stoneName = stoneInfo and PC.Data:GetItemDisplayName(stoneInfo.itemID) or ""
            local count = self.stoneCount or 0

            local titleKey = (stoneInfo and stoneInfo.kind == "blunt") and "WEIGHTSTONE_TITLE" or "STONE_TITLE"
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:AddLine(PC:L(titleKey, handName), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])

            if st.hasStone then
                local activeStoneName = (st.stone and PC.Data:GetItemDisplayName(st.stone.itemID))
                    or st.stoneLabel
                    or PC:L("ENCHANT_UNKNOWN")
                local isMatching = (not st.stone) or (stoneInfo and st.stone.itemID == stoneInfo.itemID)
                local col = isMatching and C.TOXIC or C.AMBER
                GameTooltip:AddLine(PC:L("WEAPON_TIP_ACTIVE", activeStoneName), col[1], col[2], col[3])
                GameTooltip:AddLine(
                    PC:L("WEAPON_TIP_TIME", PC.Apply:FormatExactTime(st.stoneSeconds)),
                    C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3]
                )
            else
                GameTooltip:AddLine(PC:L("WEAPON_TIP_NONE"), C.RED[1], C.RED[2], C.RED[3])
            end

            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(PC:L("STONE_ASSIGNED", stoneName), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
            GameTooltip:AddLine(PC:L("STONE_STOCK", count), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
            if count == 0 then
                GameTooltip:AddLine(PC:L("STONE_EMPTY"), C.RED[1], C.RED[2], C.RED[3], true)
            end

            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(PC:L("SLOT_CLICK_APPLY", handName), C.VENOM[1], C.VENOM[2], C.VENOM[3])
            GameTooltip:AddLine(PC:L("STONE_WHEEL_CYCLE"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
            GameTooltip:Show()
        end

        btn:SetScript("OnEnter", function(self)
            self:RefreshTooltip()
        end)

        btn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        UI.stoneSlots[slotKey] = btn
        PC.Apply:RegisterStoneButton(slotKey, btn)
    end

    CreateMinimalStoneSlot("mh", 33)
    CreateMinimalStoneSlot("oh", 85)

    self.hud = hud
    self:UpdateHUDLayout()
end

-- Resize floating mini-bar cleanly depending on whether sharpening stones are shown
function UI:UpdateHUDLayout()
    if not self.hud or InCombatLockdown() then
        return
    end
    local showStones = not (PC.db and PC.db.showStones == false)
    local h = showStones and MINI_HEIGHT_STONES or MINI_HEIGHT
    self.hud:SetSize(MINI_WIDTH, h)
    if self.miniHandle then
        self.miniHandle:SetHeight(h - 8)
    end
    if self.stoneSlots then
        for _, slotKey in ipairs({ "mh", "oh" }) do
            local sbtn = self.stoneSlots[slotKey]
            if sbtn then
                if showStones then
                    sbtn:Show()
                else
                    sbtn:Hide()
                end
            end
        end
    end
end

-- Apply scale to the floating mini-bar while keeping its visual center anchored in place
function UI:ApplyHUDScale(scale, preserveCenter)
    if not self.hud or InCombatLockdown() then
        return
    end

    local newScale = math.max(PC.HUD_SCALE_MIN, math.min(PC.HUD_SCALE_MAX, scale or PC:GetHUDScale()))
    local oldScale = self.hud:GetScale() or 1

    if preserveCenter and math.abs(newScale - oldScale) > 0.0001 then
        local cx, cy = self.hud:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if cx and cy and ux and uy then
            local dxUI = (cx * oldScale) - ux
            local dyUI = (cy * oldScale) - uy
            local newX = math.floor(((dxUI / newScale) * 100) + 0.5) / 100
            local newY = math.floor(((dyUI / newScale) * 100) + 0.5) / 100

            self.hud:SetScale(newScale)
            self.hud:ClearAllPoints()
            self.hud:SetPoint("CENTER", UIParent, "CENTER", newX, newY)

            if PC.db then
                PC.db.hudPos = {
                    point = "CENTER",
                    relativePoint = "CENTER",
                    x = newX,
                    y = newY,
                }
            end
            return
        end
    end

    self.hud:SetScale(newScale)
end

-- Update the 2 minimalist MH / OH slot buttons (icon, border status, bag count, timer/charges)
function UI:UpdateWeaponIndicators()
    if not self.weaponSlots then
        return
    end

    for _, slotKey in ipairs({ "mh", "oh" }) do
        local btn = self.weaponSlots[slotKey]
        local st = PC.Apply.weaponState[slotKey]
        if btn and st then
            local shortTag = (slotKey == "mh") and PC:L("MH_SHORT") or PC:L("OH_SHORT")
            btn.tagText:SetText(shortTag)

            local assignedFam = PC.Apply:GetSlotPoison(slotKey)
            local familyData = PC.Data.Families[assignedFam]
            local total = btn.totalCount or 0
            local target = PC.Stock:GetTarget(assignedFam)

            -- Always show the assigned poison icon so mouse-wheel cycling & config changes reflect immediately
            if btn.bestRank then
                btn.icon:SetTexture(PC.Data:GetItemIcon(btn.bestRank.itemID, btn.bestRank.icon))
            else
                btn.icon:SetTexture(familyData and familyData.icon or 132273)
            end

            -- Track Poison (top row) and Sharpening Stone (bottom row) independently!
            -- Supports stacked Poison + Sharpening Stone on WoW Forever as well as Classic Era.
            local sbtn = self.stoneSlots and self.stoneSlots[slotKey]
            local selectedStone = sbtn and (sbtn.stoneInfo or PC.Apply:GetSlotStone(slotKey)) or nil
            local stoneCount = sbtn and (sbtn.stoneCount or 0) or 0

            local isMatchingPoison = st.hasEnchant and st.poison and (st.poison.family == assignedFam)
            local isOnlyStone = st.hasEnchant and (not st.poison) and st.hasStone

            -- Top row: Poison slot visual & timer
            if isMatchingPoison then
                btn.timerText:SetText(st.shortText or st.displayText)
                btn.icon:SetDesaturated(false)
                btn.icon:SetAlpha(1.0)
                if st.status == "warn" then
                    SetColor(btn.timerText, C.AMBER)
                    SetBorderColor(btn, C.AMBER)
                else
                    SetColor(btn.timerText, C.TOXIC)
                    SetBorderColor(btn, C.VENOM)
                end
            elseif st.hasEnchant and not isOnlyStone then
                -- Different poison or other enchant active than the selected poison
                btn.timerText:SetText(PC:L("POISON_OTHER"))
                btn.icon:SetDesaturated(total == 0)
                btn.icon:SetAlpha(total == 0 and 0.45 or 0.82)
                SetColor(btn.timerText, C.AMBER)
                SetBorderColor(btn, C.AMBER)
            else
                -- No poison active on this weapon
                btn.timerText:SetText(PC:L("POISON_NONE"))
                btn.icon:SetDesaturated(total == 0)
                btn.icon:SetAlpha(total == 0 and 0.45 or 0.78)
                SetColor(btn.timerText, C.RED)
                SetBorderColor(btn, C.RED)
            end

            -- Bottom row: Independent Sharpening Stone visual & remaining time
            if sbtn and selectedStone then
                sbtn.icon:SetTexture(PC.Data:GetItemIcon(selectedStone.itemID, selectedStone.icon))

                local isMatchingStone = st.hasStone and ((not st.stone) or (st.stone.itemID == selectedStone.itemID))

                if isMatchingStone then
                    sbtn.icon:SetDesaturated(false)
                    sbtn.icon:SetAlpha(1.0)
                    sbtn.timeText:SetText(st.stoneText or "0m")
                    if st.stoneStatus == "warn" then
                        SetColor(sbtn.timeText, C.AMBER)
                        SetBorderColor(sbtn, C.AMBER)
                    else
                        SetColor(sbtn.timeText, C.TOXIC)
                        SetBorderColor(sbtn, C.VENOM)
                    end
                elseif st.hasStone then
                    -- Different sharpening stone active than the one scrolled to
                    sbtn.icon:SetDesaturated(stoneCount == 0)
                    sbtn.icon:SetAlpha(stoneCount == 0 and 0.40 or 0.85)
                    sbtn.timeText:SetText("0m")
                    SetColor(sbtn.timeText, C.AMBER)
                    SetBorderColor(sbtn, C.AMBER)
                else
                    -- No sharpening stone active on this hand -> clear visual red alert!
                    sbtn.icon:SetDesaturated(stoneCount == 0)
                    sbtn.icon:SetAlpha(stoneCount == 0 and 0.40 or 0.82)
                    sbtn.timeText:SetText("0m")
                    SetColor(sbtn.timeText, C.RED)
                    SetBorderColor(sbtn, C.RED)
                end
            end
        end
    end
end

-- =========================================================================
-- 2. Independent Configuration & Stock Window (MH/OH picker, Quotas, Auto-Buy, Craft)
-- =========================================================================
function UI:CreateStockDrawer()
    local panel = CreateFrame("Frame", "PoisonCraftConfigFrame", UIParent, "BackdropTemplate")
    panel:SetSize(CONFIG_WIDTH, 380)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    ApplyBackdrop(panel, C.BG_MAIN, C.BORDER)
    panel:Hide()

    panel:SetScript("OnDragStart", function(self)
        if not InCombatLockdown() then
            self:StartMoving()
        end
    end)

    panel:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint(1)
        if PC.db then
            PC.db.configPos = {
                point = point or "CENTER",
                relativePoint = relativePoint or "CENTER",
                x = math.floor((x or 0) + 0.5),
                y = math.floor((y or 0) + 0.5),
            }
        end
    end)

    -- Top 2px flashy electric lime accent bar
    local accent = panel:CreateTexture(nil, "OVERLAY")
    accent:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 1)
    accent:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -1)
    accent:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -1, -1)
    accent:SetHeight(2)

    -- Title bar
    local titleBar = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    titleBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -3)
    titleBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -1, -3)
    titleBar:SetHeight(26)
    titleBar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    SetBgColor(titleBar, C.BG_PANEL)

    local titleSep = titleBar:CreateTexture(nil, "OVERLAY")
    titleSep:SetColorTexture(C.BORDER[1], C.BORDER[2], C.BORDER[3], 1)
    titleSep:SetPoint("BOTTOMLEFT", titleBar, "BOTTOMLEFT", 0, 0)
    titleSep:SetPoint("BOTTOMRIGHT", titleBar, "BOTTOMRIGHT", 0, 0)
    titleSep:SetHeight(1)

    local titleIcon = titleBar:CreateTexture(nil, "ARTWORK")
    titleIcon:SetSize(18, 18)
    titleIcon:SetPoint("LEFT", titleBar, "LEFT", 7, 0)
    titleIcon:SetTexture(LOGO_TEXTURE)
    titleIcon:SetTexCoord(0, 1, 0, 1)

    local titleText = titleBar:CreateFontString(nil, "OVERLAY")
    titleText:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    titleText:SetPoint("LEFT", titleIcon, "RIGHT", 6, 0)
    titleText:SetText(C.HEX_TEXT .. "Poison" .. C.HEX_TOXIC .. "Craft" .. C.HEX_RESET)

    -- Close button (x)
    local closeBtn = CreateDarkButton(titleBar, 19, 18, "x", 11)
    closeBtn:SetPoint("RIGHT", titleBar, "RIGHT", -6, 0)
    closeBtn.hoverBorder = C.RED
    closeBtn.label:SetText("×")
    closeBtn:SetScript("OnClick", function()
        UI:SetStockDrawerOpen(false)
    end)
    closeBtn.onEnterTooltip = function(self)
        SetColor(self.label, C.RED)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(PC:L("BTN_CLOSE_TIP"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1, true)
        GameTooltip:Show()
    end
    closeBtn:HookScript("OnLeave", function(self)
        SetColor(self.label, C.TEXT_PRIMARY)
    end)

    -- Language toggle button (FR / EN)
    local langBtn = CreateDarkButton(titleBar, 28, 18, PC:L("LANG_CODE"), 10)
    langBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
    SetColor(langBtn.label, C.TOXIC)
    langBtn:SetScript("OnClick", function()
        PC:SetLanguage()
    end)
    langBtn.onEnterTooltip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(PC:L("BTN_LANG_TIP"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1, true)
        GameTooltip:Show()
    end
    self.langBtn = langBtn

    -- Recipe sync indicator dot
    local syncDot = CreateFrame("Frame", nil, titleBar, "BackdropTemplate")
    syncDot:SetSize(8, 8)
    syncDot:SetPoint("RIGHT", langBtn, "LEFT", -7, 0)
    syncDot:EnableMouse(true)
    ApplyBackdrop(syncDot, C.AMBER, C.BORDER)
    syncDot:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if PC.Data:HasSyncedRecipes() then
            GameTooltip:SetText(PC:L("STOCK_RECIPE_SCANNED"), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3], 1, true)
        else
            GameTooltip:SetText(PC:L("STOCK_RECIPE_FALLBACK"), C.AMBER[1], C.AMBER[2], C.AMBER[3], 1, true)
        end
        GameTooltip:Show()
    end)
    syncDot:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    self.syncDot = syncDot

    -- =====================================================================
    -- Section 1: Mini-Bar MH / OH Poison Assignment
    -- =====================================================================
    local weaponsHeader = panel:CreateFontString(nil, "OVERLAY")
    weaponsHeader:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    weaponsHeader:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -36)
    SetColor(weaponsHeader, C.TOXIC)
    weaponsHeader:SetText(PC:L("SECTION_WEAPONS"))
    self.weaponsHeader = weaponsHeader

    local selectorBox = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    selectorBox:SetSize(INNER_WIDTH, 74)
    selectorBox:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -51)
    ApplyBackdrop(selectorBox, C.BG_PANEL, C.BORDER)

    self.selectorButtons = { mh = {}, oh = {} }
    self.selectorRowLabels = {}

    local function CreateSelectorRow(slotKey, yOffset)
        local rowLabel = selectorBox:CreateFontString(nil, "OVERLAY")
        rowLabel:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
        rowLabel:SetPoint("LEFT", selectorBox, "TOPLEFT", 8, yOffset - 15)
        rowLabel:SetWidth(28)
        rowLabel:SetJustifyH("LEFT")
        SetColor(rowLabel, C.TEXT_PRIMARY)
        UI.selectorRowLabels[slotKey] = rowLabel

        local iconSize = 28
        local iconGap = 7
        local startX = 44

        for idx, familyKey in ipairs(PC.Data.FamilyOrder) do
            local family = PC.Data.Families[familyKey]
            local x = startX + ((idx - 1) * (iconSize + iconGap))

            local btn = CreateFrame("Button", nil, selectorBox, "BackdropTemplate")
            btn:SetSize(iconSize, iconSize)
            btn:SetPoint("TOPLEFT", selectorBox, "TOPLEFT", x, yOffset - 1)
            ApplyBackdrop(btn, C.BG_MAIN, C.BORDER)
            btn.slotKey = slotKey
            btn.familyKey = familyKey

            local tex = btn:CreateTexture(nil, "ARTWORK")
            tex:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
            tex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
            tex:SetTexture(family.icon)
            tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            btn.icon = tex

            local cnt = btn:CreateFontString(nil, "OVERLAY")
            cnt:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
            cnt:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 1)
            SetColor(cnt, C.TOXIC)
            btn.countText = cnt

            btn:SetScript("OnClick", function(self)
                if InCombatLockdown() then
                    PC:Print(PC:L("MSG_IN_COMBAT"))
                    return
                end
                PC.Apply:SetSlotPoison(self.slotKey, self.familyKey)
            end)

            btn:SetScript("OnEnter", function(self)
                SetBorderColor(self, C.TOXIC)
                local handName = PC:L((self.slotKey == "mh") and "MH_FULL" or "OH_FULL")
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(PC:L("FAMILY_" .. self.familyKey), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
                GameTooltip:AddLine(PC:L("ASSIGN_TIP", handName), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
                GameTooltip:Show()
            end)

            btn:SetScript("OnLeave", function()
                UI:UpdateWeaponSelectors()
                GameTooltip:Hide()
            end)

            UI.selectorButtons[slotKey][familyKey] = btn
        end
    end

    CreateSelectorRow("mh", -6)
    CreateSelectorRow("oh", -40)

    -- =====================================================================
    -- Section 2: Quotas & Auto-Restock
    -- =====================================================================
    local quotasHeader = panel:CreateFontString(nil, "OVERLAY")
    quotasHeader:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    quotasHeader:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -133)
    SetColor(quotasHeader, C.TOXIC)
    quotasHeader:SetText(PC:L("SECTION_QUOTAS"))
    self.quotasHeader = quotasHeader

    self.quotaRows = {}
    local rowHeight = 25
    local rowGap = 4
    local rowsStartY = -148

    for idx, familyKey in ipairs(PC.Data.FamilyOrder) do
        local family = PC.Data.Families[familyKey]
        local y = rowsStartY - ((idx - 1) * (rowHeight + rowGap))

        local row = CreateFrame("Frame", nil, panel, "BackdropTemplate")
        row:SetSize(INNER_WIDTH, rowHeight)
        row:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, y)
        ApplyBackdrop(row, C.BG_PANEL, C.BORDER)
        row:EnableMouse(true)
        row:EnableMouseWheel(true)
        row.familyKey = familyKey

        row:SetScript("OnMouseWheel", function(self, delta)
            local step = IsShiftKeyDown() and 1 or 5
            PC.Stock:AdjustTarget(self.familyKey, delta > 0 and step or -step)
        end)

        row:SetScript("OnEnter", function(self)
            SetBorderColor(self, C.VENOM)
            local recipe = PC.Data:GetTargetRecipe(self.familyKey)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(PC:L("FAMILY_" .. self.familyKey), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
            if recipe then
                GameTooltip:AddLine(
                    PC:L("APPLY_TIP_ACTIVE_RANK", PC.Data:GetItemDisplayName(recipe.itemID)),
                    C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3]
                )
            end
            GameTooltip:AddLine(PC:L("STOCK_WHEEL_HINT"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3], true)
            GameTooltip:Show()
        end)

        row:SetScript("OnLeave", function(self)
            SetBorderColor(self, C.BORDER)
            GameTooltip:Hide()
        end)

        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(18, 18)
        icon:SetPoint("LEFT", row, "LEFT", 5, 0)
        icon:SetTexture(family.icon)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.icon = icon

        local nameText = row:CreateFontString(nil, "OVERLAY")
        nameText:SetFont(STANDARD_TEXT_FONT, 11, "")
        nameText:SetPoint("LEFT", icon, "RIGHT", 6, 0)
        SetColor(nameText, C.TEXT_PRIMARY)
        nameText:SetText(PC:L("FAMILY_" .. familyKey))
        row.nameText = nameText

        local plusBtn = CreateDarkButton(row, 18, 18, "+", 12)
        plusBtn:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        plusBtn:SetScript("OnClick", function()
            local step = IsShiftKeyDown() and 1 or 5
            PC.Stock:AdjustTarget(familyKey, step)
        end)

        local minusBtn = CreateDarkButton(row, 18, 18, "-", 12)
        minusBtn:SetPoint("RIGHT", plusBtn, "LEFT", -3, 0)
        minusBtn:SetScript("OnClick", function()
            local step = IsShiftKeyDown() and 1 or 5
            PC.Stock:AdjustTarget(familyKey, -step)
        end)

        local ratioText = row:CreateFontString(nil, "OVERLAY")
        ratioText:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
        ratioText:SetPoint("RIGHT", minusBtn, "LEFT", -8, 0)
        ratioText:SetJustifyH("RIGHT")
        SetColor(ratioText, C.TOXIC)
        row.ratioText = ratioText

        self.quotaRows[familyKey] = row
    end

    -- Direct vendor-bought Rogue supplies (e.g., Flash Powder / Poudre éclipsante)
    self.directQuotaRows = {}
    local totalQuotaRows = #PC.Data.FamilyOrder

    for _, directKey in ipairs(PC.Data.DirectRestockOrder) do
        local item = PC.Data.DirectRestockItems[directKey]
        if item then
            totalQuotaRows = totalQuotaRows + 1
            local y = rowsStartY - ((totalQuotaRows - 1) * (rowHeight + rowGap))

            local row = CreateFrame("Frame", nil, panel, "BackdropTemplate")
            row:SetSize(INNER_WIDTH, rowHeight)
            row:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, y)
            ApplyBackdrop(row, C.BG_PANEL, C.BORDER)
            row:EnableMouse(true)
            row:EnableMouseWheel(true)
            row.directKey = directKey
            row.itemID = item.itemID

            row:SetScript("OnMouseWheel", function(self, delta)
                local step = IsShiftKeyDown() and 1 or 5
                PC.Stock:AdjustTarget(self.directKey, delta > 0 and step or -step)
            end)

            row:SetScript("OnEnter", function(self)
                SetBorderColor(self, C.VENOM)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(PC.Data:GetItemDisplayName(self.itemID), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
                GameTooltip:AddLine(PC:L("DIRECT_TIP_BUY_ONLY"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], true)
                GameTooltip:AddLine(PC:L("STOCK_WHEEL_HINT"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3], true)
                GameTooltip:Show()
            end)

            row:SetScript("OnLeave", function(self)
                SetBorderColor(self, C.BORDER)
                GameTooltip:Hide()
            end)

            local icon = row:CreateTexture(nil, "ARTWORK")
            icon:SetSize(18, 18)
            icon:SetPoint("LEFT", row, "LEFT", 5, 0)
            icon:SetTexture(PC.Data:GetItemIcon(item.itemID, item.icon))
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.icon = icon

            local nameText = row:CreateFontString(nil, "OVERLAY")
            nameText:SetFont(STANDARD_TEXT_FONT, 11, "")
            nameText:SetPoint("LEFT", icon, "RIGHT", 6, 0)
            SetColor(nameText, C.TEXT_PRIMARY)
            nameText:SetText(PC:L("DIRECT_" .. directKey))
            row.nameText = nameText

            local plusBtn = CreateDarkButton(row, 18, 18, "+", 12)
            plusBtn:SetPoint("RIGHT", row, "RIGHT", -4, 0)
            plusBtn:SetScript("OnClick", function()
                local step = IsShiftKeyDown() and 1 or 5
                PC.Stock:AdjustTarget(directKey, step)
            end)

            local minusBtn = CreateDarkButton(row, 18, 18, "-", 12)
            minusBtn:SetPoint("RIGHT", plusBtn, "LEFT", -3, 0)
            minusBtn:SetScript("OnClick", function()
                local step = IsShiftKeyDown() and 1 or 5
                PC.Stock:AdjustTarget(directKey, -step)
            end)

            local ratioText = row:CreateFontString(nil, "OVERLAY")
            ratioText:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
            ratioText:SetPoint("RIGHT", minusBtn, "LEFT", -8, 0)
            ratioText:SetJustifyH("RIGHT")
            SetColor(ratioText, C.TOXIC)
            row.ratioText = ratioText

            self.directQuotaRows[directKey] = row
        end
    end

    local afterRowsY = rowsStartY - (totalQuotaRows * (rowHeight + rowGap)) - 4

    -- Missing Reagents Panel (dynamically sized)
    local reagentPanel = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    reagentPanel:SetWidth(INNER_WIDTH)
    reagentPanel:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, afterRowsY)
    ApplyBackdrop(reagentPanel, C.BG_PANEL, C.BORDER)
    self.reagentPanel = reagentPanel
    self.reagentPanelTopY = afterRowsY

    local reagentHeader = reagentPanel:CreateFontString(nil, "OVERLAY")
    reagentHeader:SetFont(STANDARD_TEXT_FONT, 10, "")
    reagentHeader:SetPoint("TOPLEFT", reagentPanel, "TOPLEFT", 6, -6)
    reagentHeader:SetPoint("RIGHT", reagentPanel, "RIGHT", -6, 0)
    reagentHeader:SetJustifyH("LEFT")
    SetColor(reagentHeader, C.TEXT_MUTED)
    self.reagentHeader = reagentHeader

    self.reagentLinePool = {}

    -- Checkboxes: Auto-buy at vendor + Show mini-bar + Lock mini-bar
    local autoBuyRow = CreateDarkCheckbox(panel, INNER_WIDTH, PC:L("STOCK_AUTOBUY_LABEL"), function()
        PC:ToggleAutoBuy()
    end, "STOCK_AUTOBUY_TIP")
    autoBuyRow:SetPoint("TOPLEFT", reagentPanel, "BOTTOMLEFT", 0, -6)
    self.autoBuyRow = autoBuyRow

    local showBarRow = CreateDarkCheckbox(panel, INNER_WIDTH, PC:L("STOCK_SHOWBAR_LABEL"), function()
        UI:ToggleHUD()
    end, "STOCK_SHOWBAR_TIP")
    showBarRow:SetPoint("TOPLEFT", autoBuyRow, "BOTTOMLEFT", 0, -2)
    self.showBarRow = showBarRow

    local showStonesRow = CreateDarkCheckbox(panel, INNER_WIDTH, PC:L("STOCK_STONES_LABEL"), function()
        PC:ToggleShowStones()
    end, "STOCK_STONES_TIP")
    showStonesRow:SetPoint("TOPLEFT", showBarRow, "BOTTOMLEFT", 0, -2)
    self.showStonesRow = showStonesRow

    local lockRow = CreateDarkCheckbox(panel, INNER_WIDTH, PC:L("STOCK_LOCK_LABEL"), function()
        PC:ToggleHUDLock()
    end, "STOCK_LOCK_TIP")
    lockRow:SetPoint("TOPLEFT", showStonesRow, "BOTTOMLEFT", 0, -2)
    self.lockRow = lockRow

    -- Floating Mini-Bar Scale Modifier (Dark Rogue custom slider + +/- + wheel + right-click reset)
    local scaleBox = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    scaleBox:SetSize(INNER_WIDTH, 40)
    scaleBox:SetPoint("TOPLEFT", lockRow, "BOTTOMLEFT", 0, -6)
    ApplyBackdrop(scaleBox, C.BG_PANEL, C.BORDER)
    scaleBox:EnableMouse(true)
    scaleBox:EnableMouseWheel(true)

    local function ShowScaleTooltip(owner)
        SetBorderColor(scaleBox, C.VENOM)
        GameTooltip:SetOwner(owner, "ANCHOR_TOP")
        GameTooltip:SetText(PC:L("STOCK_SCALE_TIP"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1, true)
        GameTooltip:Show()
    end

    local function HideScaleTooltip()
        SetBorderColor(scaleBox, C.BORDER)
        GameTooltip:Hide()
    end

    local function AdjustScaleBy(deltaSign)
        if InCombatLockdown() then
            PC:Print(PC:L("MSG_IN_COMBAT"))
            return
        end
        local step = IsShiftKeyDown() and 0.01 or PC.HUD_SCALE_STEP
        PC:SetHUDScale(PC:GetHUDScale() + (deltaSign * step), true)
    end

    scaleBox:SetScript("OnEnter", function(self)
        ShowScaleTooltip(self)
    end)
    scaleBox:SetScript("OnLeave", HideScaleTooltip)
    scaleBox:SetScript("OnMouseWheel", function(_, delta)
        AdjustScaleBy(delta > 0 and 1 or -1)
    end)
    scaleBox:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then
            if InCombatLockdown() then
                PC:Print(PC:L("MSG_IN_COMBAT"))
                return
            end
            PC:SetHUDScale(PC.Defaults.DB.hudScale, true)
        end
    end)

    local scaleLabel = scaleBox:CreateFontString(nil, "OVERLAY")
    scaleLabel:SetFont(STANDARD_TEXT_FONT, 11, "")
    scaleLabel:SetPoint("TOPLEFT", scaleBox, "TOPLEFT", 7, -5)
    SetColor(scaleLabel, C.TEXT_PRIMARY)
    scaleLabel:SetText(PC:L("STOCK_SCALE_LABEL"))
    self.scaleLabel = scaleLabel

    local scalePlusBtn = CreateDarkButton(scaleBox, 16, 16, "+", 11)
    scalePlusBtn:SetPoint("TOPRIGHT", scaleBox, "TOPRIGHT", -5, -4)
    scalePlusBtn:SetScript("OnClick", function()
        AdjustScaleBy(1)
    end)

    local scaleValueText = scaleBox:CreateFontString(nil, "OVERLAY")
    scaleValueText:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    scaleValueText:SetPoint("RIGHT", scalePlusBtn, "LEFT", -2, 0)
    scaleValueText:SetWidth(38)
    scaleValueText:SetJustifyH("CENTER")
    SetColor(scaleValueText, C.TOXIC)
    scaleValueText:SetText("100%")
    self.scaleValueText = scaleValueText

    local scaleMinusBtn = CreateDarkButton(scaleBox, 16, 16, "-", 11)
    scaleMinusBtn:SetPoint("RIGHT", scaleValueText, "LEFT", -2, 0)
    scaleMinusBtn:SetScript("OnClick", function()
        AdjustScaleBy(-1)
    end)

    local sliderWidth = INNER_WIDTH - 14
    local scaleSlider = CreateFrame("Slider", nil, scaleBox)
    scaleSlider:SetSize(sliderWidth, 12)
    scaleSlider:SetPoint("BOTTOMLEFT", scaleBox, "BOTTOMLEFT", 7, 5)
    scaleSlider:SetOrientation("HORIZONTAL")
    scaleSlider:SetMinMaxValues(PC.HUD_SCALE_MIN, PC.HUD_SCALE_MAX)
    scaleSlider:SetValueStep(0.01)
    if scaleSlider.SetObeyStepOnDrag then
        scaleSlider:SetObeyStepOnDrag(true)
    end
    scaleSlider:EnableMouse(true)
    scaleSlider:EnableMouseWheel(true)

    local trackBorder = scaleSlider:CreateTexture(nil, "BACKGROUND")
    trackBorder:SetColorTexture(C.BORDER[1], C.BORDER[2], C.BORDER[3], 1)
    trackBorder:SetPoint("LEFT", scaleSlider, "LEFT", 0, 0)
    trackBorder:SetPoint("RIGHT", scaleSlider, "RIGHT", 0, 0)
    trackBorder:SetHeight(4)

    local trackBg = scaleSlider:CreateTexture(nil, "BORDER")
    trackBg:SetColorTexture(C.BG_MAIN[1], C.BG_MAIN[2], C.BG_MAIN[3], 1)
    trackBg:SetPoint("LEFT", scaleSlider, "LEFT", 1, 0)
    trackBg:SetPoint("RIGHT", scaleSlider, "RIGHT", -1, 0)
    trackBg:SetHeight(2)

    local trackFill = scaleSlider:CreateTexture(nil, "ARTWORK")
    trackFill:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 0.9)
    trackFill:SetPoint("LEFT", scaleSlider, "LEFT", 1, 0)
    trackFill:SetHeight(2)
    trackFill:SetWidth(1)
    self.scaleTrackFill = trackFill
    self.scaleSliderWidth = sliderWidth

    local thumb = scaleSlider:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(C.TOXIC[1], C.TOXIC[2], C.TOXIC[3], 1)
    thumb:SetSize(10, 12)
    scaleSlider:SetThumbTexture(thumb)
    self.scaleThumb = thumb

    scaleSlider:SetScript("OnEnter", function(self)
        thumb:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 1)
        ShowScaleTooltip(self)
    end)
    scaleSlider:SetScript("OnLeave", function()
        thumb:SetColorTexture(C.TOXIC[1], C.TOXIC[2], C.TOXIC[3], 1)
        HideScaleTooltip()
    end)
    scaleSlider:SetScript("OnMouseWheel", function(_, delta)
        AdjustScaleBy(delta > 0 and 1 or -1)
    end)
    scaleSlider:SetScript("OnMouseDown", function(_, button)
        if button == "RightButton" then
            if InCombatLockdown() then
                PC:Print(PC:L("MSG_IN_COMBAT"))
                return
            end
            PC:SetHUDScale(PC.Defaults.DB.hudScale, true)
        elseif InCombatLockdown() then
            PC:Print(PC:L("MSG_IN_COMBAT"))
        end
    end)
    scaleSlider:SetScript("OnValueChanged", function(self, value, userInput)
        if UI.updatingScaleSlider or not userInput then
            return
        end
        if InCombatLockdown() then
            UI:UpdateScaleControl()
            return
        end
        local step = IsShiftKeyDown() and 0.01 or PC.HUD_SCALE_STEP
        local snapped = math.floor((value / step) + 0.5) * step
        snapped = math.max(PC.HUD_SCALE_MIN, math.min(PC.HUD_SCALE_MAX, snapped))
        if math.abs(snapped - PC:GetHUDScale()) >= 0.005 then
            PC:SetHUDScale(snapped, true)
        else
            UI:UpdateScaleControl()
        end
    end)

    self.scaleSlider = scaleSlider
    self.scaleBox = scaleBox

    -- Footer Action Buttons (Buy Reagents & Craft (X))
    local btnWidth = math.floor((INNER_WIDTH - 6) / 2) -- 127px

    local buyBtn = CreateDarkButton(panel, btnWidth, 26, PC:L("BTN_BUY"), 10)
    buyBtn:SetPoint("TOPLEFT", scaleBox, "BOTTOMLEFT", 0, -6)
    buyBtn:SetScript("OnClick", function()
        PC.Stock:BuyMissingReagents(true)
    end)
    buyBtn.onEnterTooltip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if PC.Stock.atPoisonVendor then
            GameTooltip:SetText(PC:L("BTN_BUY_TIP"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1, true)
        else
            GameTooltip:SetText(PC:L("BTN_BUY_NEED_VENDOR"), C.AMBER[1], C.AMBER[2], C.AMBER[3], 1, true)
        end
        GameTooltip:Show()
    end
    self.buyBtn = buyBtn

    local craftBtn = CreateDarkButton(panel, btnWidth, 26, PC:L("BTN_CRAFT", 0), 10, "SecureActionButtonTemplate")
    craftBtn:SetPoint("LEFT", buyBtn, "RIGHT", 6, 0)
    craftBtn.onEnterTooltip = function(self)
        local needs = PC.Stock:CalculateNeeds()
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if needs.totalMissingPoisons == 0 then
            GameTooltip:AddLine(PC:L("BTN_CRAFT_NONE_TIP"), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3], true)
        else
            GameTooltip:AddLine(PC:L("CRAFT_QUEUE_HEADER"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
            for _, entry in ipairs(needs.craftPlan) do
                local pName = PC.Data:GetItemDisplayName(entry.itemID)
                local col = (entry.canCraftNow > 0) and C.TOXIC or C.AMBER
                GameTooltip:AddDoubleLine(
                    pName,
                    string.format("%d", entry.missing),
                    C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3],
                    col[1], col[2], col[3]
                )
            end
            GameTooltip:AddLine(" ")
            if needs.totalCraftableNow == 0 then
                GameTooltip:AddLine(PC:L("BTN_CRAFT_NO_REAGENTS"), C.AMBER[1], C.AMBER[2], C.AMBER[3], true)
            elseif PC.Stock:IsPoisonsWindowOpen() then
                GameTooltip:AddLine(PC:L("BTN_CRAFT_RUN_TIP"), C.VENOM[1], C.VENOM[2], C.VENOM[3], true)
            else
                GameTooltip:AddLine(PC:L("BTN_CRAFT_OPEN_TIP"), C.VENOM[1], C.VENOM[2], C.VENOM[3], true)
            end
        end
        GameTooltip:Show()
    end
    PC.Stock:RegisterCraftButton(craftBtn)
    self.craftBtn = craftBtn

    self.stockDrawer = panel
end

function UI:UpdateWeaponSelectors()
    if not self.selectorButtons then
        return
    end

    for _, slotKey in ipairs({ "mh", "oh" }) do
        local label = self.selectorRowLabels[slotKey]
        if label then
            label:SetText(PC:L((slotKey == "mh") and "MH_SHORT" or "OH_SHORT"))
        end

        local selectedFamily = PC.Apply:GetSlotPoison(slotKey)
        for _, familyKey in ipairs(PC.Data.FamilyOrder) do
            local btn = self.selectorButtons[slotKey][familyKey]
            if btn then
                local count = PC.Data:GetFamilyBagCount(familyKey)
                btn.countText:SetText(tostring(count))
                local isSelected = (familyKey == selectedFamily)

                if isSelected then
                    SetBorderColor(btn, C.VENOM)
                    SetBgColor(btn, C.BG_HOVER)
                    btn.icon:SetDesaturated(false)
                    btn.icon:SetAlpha(1.0)
                else
                    SetBorderColor(btn, C.BORDER)
                    SetBgColor(btn, C.BG_MAIN)
                    btn.icon:SetDesaturated(count == 0)
                    btn.icon:SetAlpha(count == 0 and 0.40 or 0.80)
                end

                if count == 0 then
                    SetColor(btn.countText, C.TEXT_DIM)
                else
                    SetColor(btn.countText, C.TOXIC)
                end
            end
        end
    end
end

function UI:GetOrCreateReagentLine(index)
    local line = self.reagentLinePool[index]
    if line then
        return line
    end

    line = CreateFrame("Frame", nil, self.reagentPanel)
    line:SetSize(INNER_WIDTH - 12, 16)

    local icon = line:CreateTexture(nil, "ARTWORK")
    icon:SetSize(14, 14)
    icon:SetPoint("LEFT", line, "LEFT", 0, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    line.icon = icon

    local nameText = line:CreateFontString(nil, "OVERLAY")
    nameText:SetFont(STANDARD_TEXT_FONT, 10, "")
    nameText:SetPoint("LEFT", icon, "RIGHT", 5, 0)
    nameText:SetPoint("RIGHT", line, "RIGHT", -38, 0)
    nameText:SetJustifyH("LEFT")
    SetColor(nameText, C.TEXT_PRIMARY)
    line.nameText = nameText

    local qtyText = line:CreateFontString(nil, "OVERLAY")
    qtyText:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    qtyText:SetPoint("RIGHT", line, "RIGHT", 0, 0)
    qtyText:SetJustifyH("RIGHT")
    SetColor(qtyText, C.AMBER)
    line.qtyText = qtyText

    self.reagentLinePool[index] = line
    return line
end

function UI:UpdateStockDrawer()
    if not self.stockDrawer then
        return
    end

    self:UpdateWeaponSelectors()

    local needs = PC.Stock:CalculateNeeds()

    -- Recipe sync dot
    if PC.Data:HasSyncedRecipes() then
        SetBgColor(self.syncDot, C.VENOM)
    else
        SetBgColor(self.syncDot, C.AMBER)
    end

    -- Update 5 poison quota rows
    for _, familyKey in ipairs(PC.Data.FamilyOrder) do
        local row = self.quotaRows[familyKey]
        if row then
            local inBag = needs.currentPoisons[familyKey] or 0
            local target = PC.Stock:GetTarget(familyKey)
            row.nameText:SetText(PC:L("FAMILY_" .. familyKey))
            row.ratioText:SetText(string.format("%d / %d", inBag, target))

            if target == 0 then
                SetColor(row.ratioText, C.TEXT_MUTED)
            elseif inBag >= target then
                SetColor(row.ratioText, C.TOXIC)
            else
                SetColor(row.ratioText, C.AMBER)
            end
        end
    end

    -- Update direct vendor-bought Rogue supply rows (e.g., Flash Powder)
    if self.directQuotaRows then
        for _, directKey in ipairs(PC.Data.DirectRestockOrder) do
            local row = self.directQuotaRows[directKey]
            local item = PC.Data.DirectRestockItems[directKey]
            if row and item then
                local inBag = (needs.directCounts and needs.directCounts[directKey]) or 0
                local target = PC.Stock:GetTarget(directKey)
                row.icon:SetTexture(PC.Data:GetItemIcon(item.itemID, item.icon))
                row.nameText:SetText(PC:L("DIRECT_" .. directKey))
                row.ratioText:SetText(string.format("%d / %d", inBag, target))

                if target == 0 then
                    SetColor(row.ratioText, C.TEXT_MUTED)
                elseif inBag >= target then
                    SetColor(row.ratioText, C.TOXIC)
                else
                    SetColor(row.ratioText, C.AMBER)
                end
            end
        end
    end

    -- Hide all pooled reagent lines before populating
    for _, line in ipairs(self.reagentLinePool) do
        line:Hide()
    end

    local reagentPanelHeight = 24
    if needs.totalMissingPoisons == 0 and #needs.toBuyList == 0 then
        self.reagentHeader:SetText(PC:L("STOCK_ALL_MET"))
        SetColor(self.reagentHeader, C.TOXIC)
    elseif #needs.toBuyList == 0 then
        self.reagentHeader:SetText(PC:L("STOCK_REAGENTS_READY"))
        SetColor(self.reagentHeader, C.TOXIC)
    else
        self.reagentHeader:SetText(PC:L("STOCK_REAGENTS_HEADER"))
        SetColor(self.reagentHeader, C.TEXT_MUTED)

        for idx, item in ipairs(needs.toBuyList) do
            local line = self:GetOrCreateReagentLine(idx)
            line:ClearAllPoints()
            line:SetPoint("TOPLEFT", self.reagentPanel, "TOPLEFT", 6, -21 - ((idx - 1) * 18))
            line.icon:SetTexture(PC.Data:GetItemIcon(item.itemID))
            line.nameText:SetText(PC.Data:GetItemDisplayName(item.itemID))
            line.qtyText:SetText("x" .. tostring(item.qty))
            line:Show()
        end
        reagentPanelHeight = 24 + (#needs.toBuyList * 18) + 2
    end

    self.reagentPanel:SetHeight(reagentPanelHeight)

    -- Checkboxes & Scale modifier
    self.autoBuyRow:SetCheckedVisual(PC.db and PC.db.autoBuy)
    self.showBarRow:SetCheckedVisual(self.hud and self.hud:IsShown())
    self.showStonesRow:SetCheckedVisual(not (PC.db and PC.db.showStones == false))
    self.lockRow:SetCheckedVisual(PC.db and PC.db.hudLocked)
    self:UpdateScaleControl()

    -- Buy Reagents button state
    local canBuy = PC.Stock.atPoisonVendor and (needs.totalReagentsToBuy > 0)
    self.buyBtn.label:SetText(PC:L("BTN_BUY"))
    if canBuy then
        self.buyBtn.activeBorder = C.VENOM
        SetBorderColor(self.buyBtn, C.VENOM)
        SetColor(self.buyBtn.label, C.TOXIC)
    else
        self.buyBtn.activeBorder = C.BORDER
        SetBorderColor(self.buyBtn, C.BORDER)
        SetColor(self.buyBtn.label, PC.Stock.atPoisonVendor and C.TEXT_MUTED or C.TEXT_DIM)
    end

    -- Craft (X) button state
    self.craftBtn.label:SetText(PC:L("BTN_CRAFT", needs.totalMissingPoisons))
    if needs.totalMissingPoisons > 0 and needs.totalCraftableNow > 0 then
        self.craftBtn.activeBorder = C.VENOM
        SetBorderColor(self.craftBtn, C.VENOM)
        SetColor(self.craftBtn.label, C.TOXIC)
    elseif needs.totalMissingPoisons > 0 then
        self.craftBtn.activeBorder = C.AMBER
        SetBorderColor(self.craftBtn, C.AMBER)
        SetColor(self.craftBtn.label, C.AMBER)
    else
        self.craftBtn.activeBorder = C.BORDER
        SetBorderColor(self.craftBtn, C.BORDER)
        SetColor(self.craftBtn.label, C.TEXT_DIM)
    end

    -- Resize config window tightly around dynamic contents
    local totalHeight = math.abs(self.reagentPanelTopY) + reagentPanelHeight + 6 + 20 + 2 + 20 + 2 + 20 + 2 + 20 + 6 + 40 + 6 + 26 + PAD
    self.stockDrawer:SetHeight(totalHeight)
end

function UI:UpdateScaleControl()
    if not self.scaleSlider then
        return
    end
    local scale = PC:GetHUDScale()
    local pctText = string.format("%d%%", math.floor((scale * 100) + 0.5))
    if self.scaleValueText then
        self.scaleValueText:SetText(pctText)
    end

    self.updatingScaleSlider = true
    self.scaleSlider:SetValue(scale)
    self.updatingScaleSlider = false

    if self.scaleTrackFill then
        local span = PC.HUD_SCALE_MAX - PC.HUD_SCALE_MIN
        local pct = (span > 0) and ((scale - PC.HUD_SCALE_MIN) / span) or 0
        pct = math.max(0, math.min(1, pct))
        if pct <= 0.001 then
            self.scaleTrackFill:Hide()
        else
            local w = math.max(1, math.floor((pct * ((self.scaleSliderWidth or 246) - 10) + 4) + 0.5))
            self.scaleTrackFill:SetWidth(w)
            self.scaleTrackFill:Show()
        end
    end
end

-- =========================================================================
-- 3. Dark Rogue Minimap Button (Custom Cel-Shaded Logo)
-- =========================================================================
function UI:UpdateMinimapButtonPosition()
    if not self.minimapBtn then
        return
    end
    local angle = (PC.db and PC.db.minimapAngle) or PC.Defaults.DB.minimapAngle
    local rad = math.rad(angle)
    local radius = ((Minimap:GetWidth() or 140) / 2) + 8
    local x = math.cos(rad) * radius
    local y = math.sin(rad) * radius
    self.minimapBtn:ClearAllPoints()
    self.minimapBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function UI:CreateMinimapButton()
    local btn = CreateFrame("Button", "PoisonCraftMinimapButton", Minimap)
    btn:SetSize(32, 32)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)

    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(btn)
    icon:SetTexture(MINIMAP_TEXTURE)
    icon:SetTexCoord(0, 1, 0, 1)
    btn.icon = icon

    local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(btn)
    highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    highlight:SetBlendMode("ADD")
    highlight:SetVertexColor(C.VENOM[1], C.VENOM[2], C.VENOM[3], 0.55)

    btn:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "RightButton" then
            UI:ToggleHUD()
        else
            UI:ToggleStockDrawer()
        end
    end)

    btn:SetScript("OnDragStart", function(self)
        self.isDragging = true
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            local angle = math.deg(math.atan2(cy - my, cx - mx))
            if PC.db then
                PC.db.minimapAngle = angle
            end
            UI:UpdateMinimapButtonPosition()
        end)
    end)

    btn:SetScript("OnDragStop", function(self)
        self.isDragging = false
        self:SetScript("OnUpdate", nil)
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(C.HEX_TEXT .. "Poison" .. C.HEX_TOXIC .. "Craft" .. C.HEX_RESET)
        GameTooltip:AddLine(PC:L("MINIMAP_TIP_LEFT"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
        GameTooltip:AddLine(PC:L("MINIMAP_TIP_RIGHT"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
        GameTooltip:AddLine(PC:L("MINIMAP_TIP_DRAG"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    self.minimapBtn = btn
    self:UpdateMinimapButtonPosition()
end

-- =========================================================================
-- 4. Visibility, Positioning & Instant Locale Hot-Swap
-- =========================================================================
function UI:SetHUDShown(shown)
    if not self.hud then
        return
    end
    if InCombatLockdown() then
        PC:Print(PC:L("MSG_IN_COMBAT"))
        return
    end

    if PC.db then
        PC.db.hudShown = shown and true or false
    end

    if shown then
        self.hud:Show()
    else
        self.hud:Hide()
    end
    if self.showBarRow then
        self.showBarRow:SetCheckedVisual(shown)
    end
end

function UI:ToggleHUD()
    local isShown = self.hud and self.hud:IsShown()
    self:SetHUDShown(not isShown)
end

function UI:SetStockDrawerOpen(open)
    if not self.stockDrawer then
        return
    end
    if InCombatLockdown() then
        PC:Print(PC:L("MSG_IN_COMBAT"))
        return
    end

    if PC.db then
        PC.db.configOpen = open and true or false
    end

    if open then
        self:UpdateStockDrawer()
        self.stockDrawer:Show()
    else
        self.stockDrawer:Hide()
    end
end

function UI:ToggleStockDrawer()
    local isOpen = self.stockDrawer and self.stockDrawer:IsShown()
    self:SetStockDrawerOpen(not isOpen)
end

function UI:OpenStockDrawerForVendor()
    if InCombatLockdown() then
        return
    end
    local wasAlreadyOpen = self.stockDrawer and self.stockDrawer:IsShown()
    self.openedByVendor = not wasAlreadyOpen
    self:SetStockDrawerOpen(true)
end

function UI:OnVendorClosed()
    if self.openedByVendor and not InCombatLockdown() then
        local needs = PC.Stock:CalculateNeeds()
        -- Keep open if poisons still need to be crafted; otherwise close neatly
        if needs.totalMissingPoisons == 0 then
            self.openedByVendor = false
            self:SetStockDrawerOpen(false)
            return
        end
    end
    self.openedByVendor = false
    self:UpdateStockDrawer()
end

function UI:ApplySavedPositions()
    if not InCombatLockdown() then
        if self.hud then
            self.hud:SetScale(PC:GetHUDScale())
            local pos = (PC.db and PC.db.hudPos) or PC.Defaults.DB.hudPos
            self.hud:ClearAllPoints()
            self.hud:SetPoint(pos.point or "CENTER", UIParent, pos.relativePoint or "CENTER", pos.x or 0, pos.y or -180)
        end
        if self.stockDrawer then
            local cpos = (PC.db and PC.db.configPos) or PC.Defaults.DB.configPos
            self.stockDrawer:ClearAllPoints()
            self.stockDrawer:SetPoint(cpos.point or "CENTER", UIParent, cpos.relativePoint or "CENTER", cpos.x or 0, cpos.y or 40)
        end
    end
    self:UpdateMinimapButtonPosition()
end

-- Refresh every visible label immediately on FR/EN switch (no /reload)
function UI:RefreshLocale()
    if self.langBtn then
        self.langBtn.label:SetText(PC:L("LANG_CODE"))
    end
    if self.weaponsHeader then
        self.weaponsHeader:SetText(PC:L("SECTION_WEAPONS"))
    end
    if self.quotasHeader then
        self.quotasHeader:SetText(PC:L("SECTION_QUOTAS"))
    end
    if self.autoBuyRow then
        self.autoBuyRow.label:SetText(PC:L("STOCK_AUTOBUY_LABEL"))
    end
    if self.showBarRow then
        self.showBarRow.label:SetText(PC:L("STOCK_SHOWBAR_LABEL"))
    end
    if self.showStonesRow then
        self.showStonesRow.label:SetText(PC:L("STOCK_STONES_LABEL"))
    end
    if self.lockRow then
        self.lockRow.label:SetText(PC:L("STOCK_LOCK_LABEL"))
    end
    if self.scaleLabel then
        self.scaleLabel:SetText(PC:L("STOCK_SCALE_LABEL"))
    end

    if PC.Apply and PC.Apply.PollWeaponEnchants then
        PC.Apply:PollWeaponEnchants()
    end

    if self.UpdateStockDrawer then
        self:UpdateStockDrawer()
    end
end

function UI:Init()
    self:CreateHUD()
    self:CreateStockDrawer()
    self:CreateMinimapButton()
    self:ApplySavedPositions()

    local showHUD = (PC.db and PC.db.hudShown ~= false)
    if showHUD then
        self.hud:Show()
    else
        self.hud:Hide()
    end

    if PC.db and PC.db.configOpen then
        self:SetStockDrawerOpen(true)
    else
        self.stockDrawer:Hide()
    end

    self:RefreshLocale()
    PC.Apply:UpdateAllButtons()
end
