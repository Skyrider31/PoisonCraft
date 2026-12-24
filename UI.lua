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
local RAID_WIDTH = 536
local RAID_HEIGHT = 566
local TAB_BAR_HEIGHT = 24
local CONTENT_TOP_OFFSET = 53 -- 3px top accent + 26px titleBar + 24px tabBar
local PAD = 8
local INNER_WIDTH = CONFIG_WIDTH - (PAD * 2) -- 260px
local RAID_INNER_WIDTH = RAID_WIDTH - (PAD * 2) -- 520px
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

-- Create a sleek Dark Rogue inline numeric EditBox that replaces a clickable text label on click
local function CreateInlineNumberInput(parent, width, height, fontSize, getVal, commitVal)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetSize(width, height)
    ApplyBackdrop(box, C.BG_MAIN, C.VENOM)
    box:SetFont(STANDARD_TEXT_FONT, fontSize or 10, "OUTLINE")
    box:SetTextColor(C.TOXIC[1], C.TOXIC[2], C.TOXIC[3], 1)
    box:SetJustifyH("CENTER")
    box:SetAutoFocus(false)
    box:SetNumeric(true)
    box:SetMaxLetters(3)
    box:SetTextInsets(2, 2, 0, 0)
    box:Hide()

    function box:BeginEdit(triggerBtn)
        self.triggerBtn = triggerBtn
        self.cancelled = false
        self.committed = false
        if triggerBtn then
            triggerBtn:Hide()
        end
        self:SetText(tostring(getVal() or 0))
        self:Show()
        self:SetFocus()
        self:HighlightText()
    end

    function box:CancelEdit()
        self.cancelled = true
        self.committed = false
        self:ClearFocus()
        self:Hide()
        if self.triggerBtn then
            self.triggerBtn:Show()
        end
    end

    box:SetScript("OnEnterPressed", function(self)
        self.committed = true
        local num = tonumber(self:GetText()) or 0
        self:ClearFocus()
        commitVal(num)
    end)

    box:SetScript("OnEscapePressed", function(self)
        self.cancelled = true
        self:ClearFocus()
    end)

    box:SetScript("OnEditFocusLost", function(self)
        if not self.cancelled and not self.committed then
            self.committed = true
            local num = tonumber(self:GetText()) or 0
            commitVal(num)
        end
        self.cancelled = false
        self.committed = false
        self:Hide()
        if self.triggerBtn then
            self.triggerBtn:Show()
        end
    end)

    return box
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
    -- Sleek 2-Tab Navigation Bar: [ Poisons ]  [ Conso Raid (HV) ]
    -- =====================================================================
    local tabBar = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    tabBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -29)
    tabBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -1, -29)
    tabBar:SetHeight(TAB_BAR_HEIGHT)
    tabBar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    SetBgColor(tabBar, C.BG_PANEL)

    local tabSep = tabBar:CreateTexture(nil, "OVERLAY")
    tabSep:SetColorTexture(C.BORDER[1], C.BORDER[2], C.BORDER[3], 1)
    tabSep:SetPoint("BOTTOMLEFT", tabBar, "BOTTOMLEFT", 0, 0)
    tabSep:SetPoint("BOTTOMRIGHT", tabBar, "BOTTOMRIGHT", 0, 0)
    tabSep:SetHeight(1)

    local function CreateTabButton(tabKey, labelText)
        local btn = CreateFrame("Button", nil, tabBar, "BackdropTemplate")
        btn:SetHeight(TAB_BAR_HEIGHT - 1)
        btn:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
        SetBgColor(btn, C.BG_PANEL)
        btn.tabKey = tabKey

        local lbl = btn:CreateFontString(nil, "OVERLAY")
        lbl:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
        lbl:SetPoint("CENTER", 0, 1)
        SetColor(lbl, C.TEXT_MUTED)
        lbl:SetText(labelText or "")
        btn.label = lbl

        local underline = btn:CreateTexture(nil, "OVERLAY")
        underline:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 1)
        underline:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0)
        underline:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
        underline:SetHeight(2)
        underline:Hide()
        btn.underline = underline

        btn:SetScript("OnClick", function()
            UI:SetActiveTab(tabKey)
        end)
        btn:SetScript("OnEnter", function(self)
            if UI.activeTab ~= self.tabKey then
                SetBgColor(self, C.BG_HOVER)
                SetColor(self.label, C.TEXT_PRIMARY)
            end
        end)
        btn:SetScript("OnLeave", function(self)
            if UI.activeTab ~= self.tabKey then
                SetBgColor(self, C.BG_PANEL)
                SetColor(self.label, C.TEXT_MUTED)
            end
        end)
        return btn
    end

    local tabPoisonsBtn = CreateTabButton("poisons", PC:L("TAB_POISONS"))
    tabPoisonsBtn:SetPoint("TOPLEFT", tabBar, "TOPLEFT", 0, 0)
    local tabRaidBtn = CreateTabButton("raid", PC:L("TAB_RAID"))
    tabRaidBtn:SetPoint("TOPRIGHT", tabBar, "TOPRIGHT", 0, 0)

    local tabMidSep = tabBar:CreateTexture(nil, "OVERLAY")
    tabMidSep:SetColorTexture(C.BORDER[1], C.BORDER[2], C.BORDER[3], 1)
    tabMidSep:SetPoint("TOP", tabBar, "TOP", 0, -2)
    tabMidSep:SetPoint("BOTTOM", tabBar, "BOTTOM", 0, 2)
    tabMidSep:SetWidth(1)

    self.tabBar = tabBar
    self.tabButtons = {
        poisons = tabPoisonsBtn,
        raid = tabRaidBtn,
    }

    -- Tab 1 Content Container: Poisons Config & Stock
    local poisonsContent = CreateFrame("Frame", nil, panel)
    poisonsContent:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -CONTENT_TOP_OFFSET)
    poisonsContent:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
    self.poisonsTabContent = poisonsContent

    -- =====================================================================
    -- Section 1: Mini-Bar MH / OH Poison Assignment
    -- =====================================================================
    local weaponsHeader = poisonsContent:CreateFontString(nil, "OVERLAY")
    weaponsHeader:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    weaponsHeader:SetPoint("TOPLEFT", poisonsContent, "TOPLEFT", PAD, -7)
    SetColor(weaponsHeader, C.TOXIC)
    weaponsHeader:SetText(PC:L("SECTION_WEAPONS"))
    self.weaponsHeader = weaponsHeader

    local selectorBox = CreateFrame("Frame", nil, poisonsContent, "BackdropTemplate")
    selectorBox:SetSize(INNER_WIDTH, 74)
    selectorBox:SetPoint("TOPLEFT", poisonsContent, "TOPLEFT", PAD, -22)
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
    local quotasHeader = poisonsContent:CreateFontString(nil, "OVERLAY")
    quotasHeader:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    quotasHeader:SetPoint("TOPLEFT", poisonsContent, "TOPLEFT", PAD, -104)
    SetColor(quotasHeader, C.TOXIC)
    quotasHeader:SetText(PC:L("SECTION_QUOTAS"))
    self.quotasHeader = quotasHeader

    self.quotaRows = {}
    local rowHeight = 25
    local rowGap = 4
    local rowsStartY = -119

    for idx, familyKey in ipairs(PC.Data.FamilyOrder) do
        local family = PC.Data.Families[familyKey]
        local y = rowsStartY - ((idx - 1) * (rowHeight + rowGap))

        local row = CreateFrame("Frame", nil, poisonsContent, "BackdropTemplate")
        row:SetSize(INNER_WIDTH, rowHeight)
        row:SetPoint("TOPLEFT", poisonsContent, "TOPLEFT", PAD, y)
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

        local ratioBtn = CreateFrame("Button", nil, row)
        ratioBtn:SetSize(56, 18)
        ratioBtn:SetPoint("RIGHT", minusBtn, "LEFT", -4, 0)

        local ratioHover = ratioBtn:CreateTexture(nil, "HIGHLIGHT")
        ratioHover:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 0.16)
        ratioHover:SetAllPoints(ratioBtn)

        local ratioText = ratioBtn:CreateFontString(nil, "OVERLAY")
        ratioText:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
        ratioText:SetPoint("RIGHT", ratioBtn, "RIGHT", -4, 0)
        ratioText:SetJustifyH("RIGHT")
        SetColor(ratioText, C.TOXIC)
        row.ratioText = ratioText

        local ratioInput = CreateInlineNumberInput(row, 52, 18, 11, function()
            return PC.Stock:GetTarget(familyKey)
        end, function(val)
            PC.Stock:SetTarget(familyKey, val)
        end)
        ratioInput:SetPoint("RIGHT", minusBtn, "LEFT", -4, 0)
        row.ratioInput = ratioInput

        ratioBtn:SetScript("OnClick", function(self)
            ratioInput:BeginEdit(self)
        end)
        ratioBtn:SetScript("OnEnter", function()
            row:GetScript("OnEnter")(row)
        end)
        ratioBtn:SetScript("OnLeave", function()
            row:GetScript("OnLeave")(row)
        end)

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

            local row = CreateFrame("Frame", nil, poisonsContent, "BackdropTemplate")
            row:SetSize(INNER_WIDTH, rowHeight)
            row:SetPoint("TOPLEFT", poisonsContent, "TOPLEFT", PAD, y)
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

            local ratioBtn = CreateFrame("Button", nil, row)
            ratioBtn:SetSize(56, 18)
            ratioBtn:SetPoint("RIGHT", minusBtn, "LEFT", -4, 0)

            local ratioHover = ratioBtn:CreateTexture(nil, "HIGHLIGHT")
            ratioHover:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 0.16)
            ratioHover:SetAllPoints(ratioBtn)

            local ratioText = ratioBtn:CreateFontString(nil, "OVERLAY")
            ratioText:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
            ratioText:SetPoint("RIGHT", ratioBtn, "RIGHT", -4, 0)
            ratioText:SetJustifyH("RIGHT")
            SetColor(ratioText, C.TOXIC)
            row.ratioText = ratioText

            local ratioInput = CreateInlineNumberInput(row, 52, 18, 11, function()
                return PC.Stock:GetTarget(directKey)
            end, function(val)
                PC.Stock:SetTarget(directKey, val)
            end)
            ratioInput:SetPoint("RIGHT", minusBtn, "LEFT", -4, 0)
            row.ratioInput = ratioInput

            ratioBtn:SetScript("OnClick", function(self)
                ratioInput:BeginEdit(self)
            end)
            ratioBtn:SetScript("OnEnter", function()
                row:GetScript("OnEnter")(row)
            end)
            ratioBtn:SetScript("OnLeave", function()
                row:GetScript("OnLeave")(row)
            end)

            self.directQuotaRows[directKey] = row
        end
    end

    local afterRowsY = rowsStartY - (totalQuotaRows * (rowHeight + rowGap)) - 4

    -- Missing Reagents Panel (dynamically sized)
    local reagentPanel = CreateFrame("Frame", nil, poisonsContent, "BackdropTemplate")
    reagentPanel:SetWidth(INNER_WIDTH)
    reagentPanel:SetPoint("TOPLEFT", poisonsContent, "TOPLEFT", PAD, afterRowsY)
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
    local autoBuyRow = CreateDarkCheckbox(poisonsContent, INNER_WIDTH, PC:L("STOCK_AUTOBUY_LABEL"), function()
        PC:ToggleAutoBuy()
    end, "STOCK_AUTOBUY_TIP")
    autoBuyRow:SetPoint("TOPLEFT", reagentPanel, "BOTTOMLEFT", 0, -6)
    self.autoBuyRow = autoBuyRow

    local showBarRow = CreateDarkCheckbox(poisonsContent, INNER_WIDTH, PC:L("STOCK_SHOWBAR_LABEL"), function()
        UI:ToggleHUD()
    end, "STOCK_SHOWBAR_TIP")
    showBarRow:SetPoint("TOPLEFT", autoBuyRow, "BOTTOMLEFT", 0, -2)
    self.showBarRow = showBarRow

    local showStonesRow = CreateDarkCheckbox(poisonsContent, INNER_WIDTH, PC:L("STOCK_STONES_LABEL"), function()
        PC:ToggleShowStones()
    end, "STOCK_STONES_TIP")
    showStonesRow:SetPoint("TOPLEFT", showBarRow, "BOTTOMLEFT", 0, -2)
    self.showStonesRow = showStonesRow

    local lockRow = CreateDarkCheckbox(poisonsContent, INNER_WIDTH, PC:L("STOCK_LOCK_LABEL"), function()
        PC:ToggleHUDLock()
    end, "STOCK_LOCK_TIP")
    lockRow:SetPoint("TOPLEFT", showStonesRow, "BOTTOMLEFT", 0, -2)
    self.lockRow = lockRow

    -- Quick Lockpicking toggle + direct bag-click modifier selector (Alt / Ctrl / Shift / Off)
    local lockpickRow = CreateDarkCheckbox(poisonsContent, INNER_WIDTH - 68, PC:L("STOCK_LOCKPICK_LABEL"), function()
        PC:ToggleLockpick()
    end, "STOCK_LOCKPICK_TIP")
    lockpickRow:SetPoint("TOPLEFT", lockRow, "BOTTOMLEFT", 0, -2)
    self.lockpickRow = lockpickRow

    local lockpickModBtn = CreateDarkButton(poisonsContent, 64, 18, "Alt", 9)
    lockpickModBtn:SetPoint("RIGHT", lockRow, "RIGHT", 0, -22)
    SetColor(lockpickModBtn.label, C.TOXIC)
    lockpickModBtn:SetScript("OnClick", function()
        PC:CycleLockpickMod()
    end)
    lockpickModBtn.onEnterTooltip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(PC:L("STOCK_LOCKPICK_MOD_TIP"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1, true)
        GameTooltip:Show()
    end
    self.lockpickModBtn = lockpickModBtn

    -- Floating Mini-Bar Scale Modifier (Dark Rogue custom slider + +/- + wheel + right-click reset)
    local scaleBox = CreateFrame("Frame", nil, poisonsContent, "BackdropTemplate")
    scaleBox:SetSize(INNER_WIDTH, 40)
    scaleBox:SetPoint("TOPLEFT", lockpickRow, "BOTTOMLEFT", 0, -6)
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

    local buyBtn = CreateDarkButton(poisonsContent, btnWidth, 26, PC:L("BTN_BUY"), 10)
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

    local craftBtn = CreateDarkButton(poisonsContent, btnWidth, 26, PC:L("BTN_CRAFT", 0), 10, "SecureActionButtonTemplate")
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

    -- Tab 2 Content Container: Raid Consumables (Auction House)
    self:CreateRaidTab(panel)

    -- Restore saved active tab
    local initialTab = (PC.db and PC.db.activeTab == "raid") and "raid" or "poisons"
    self:SetActiveTab(initialTab, true)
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
    if self.lockpickRow then
        local lpOn = not (PC.db and PC.db.lockpickEnabled == false)
        self.lockpickRow:SetCheckedVisual(lpOn)
        if self.lockpickModBtn then
            local mod = (PC.db and PC.db.lockpickMod) or "ALT"
            local modText = (mod == "NONE") and "Off" or (mod == "SHIFT" and "Shift" or (mod == "CTRL" and "Ctrl" or "Alt"))
            self.lockpickModBtn.label:SetText(modText)
            if lpOn and mod ~= "NONE" then
                self.lockpickModBtn.activeBorder = C.BORDER
                SetBorderColor(self.lockpickModBtn, C.BORDER)
                SetColor(self.lockpickModBtn.label, C.TOXIC)
            else
                self.lockpickModBtn.activeBorder = C.BORDER
                SetBorderColor(self.lockpickModBtn, C.BORDER)
                SetColor(self.lockpickModBtn.label, C.TEXT_DIM)
            end
        end
    end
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

    -- Resize config window tightly around dynamic contents (when Poisons tab is active)
    local poisonsContentHeight = math.abs(self.reagentPanelTopY) + reagentPanelHeight + 6 + 20 + 2 + 20 + 2 + 20 + 2 + 20 + 2 + 20 + 6 + 40 + 6 + 26 + PAD
    self.poisonsTotalHeight = CONTENT_TOP_OFFSET + poisonsContentHeight
    if self.activeTab ~= "raid" and not InCombatLockdown() then
        self.stockDrawer:SetSize(CONFIG_WIDTH, self.poisonsTotalHeight)
    end
    if self.activeTab == "raid" and self.UpdateRaidTab then
        self:UpdateRaidTab()
    end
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

-- =========================================================================
-- 2B. Raid Consumables Tab (Auction House Checker & Manual Refill)
-- =========================================================================
local RAID_SCROLL_WIDTH = RAID_INNER_WIDTH - 14 -- 506px (leaves 14px for sleek scrollbar)
local RAID_CAT_HEIGHT = 20
local RAID_ROW_HEIGHT = 24
local RAID_ROW_GAP = 2
local RAID_FOOTER_HEIGHT = 54
local RAID_CONFIRM_HEIGHT = 56

function UI:SetActiveTab(tabKey, silent)
    if tabKey ~= "raid" then
        tabKey = "poisons"
    end
    if not silent and InCombatLockdown() then
        PC:Print(PC:L("MSG_IN_COMBAT"))
        return
    end

    self.activeTab = tabKey
    if PC.db then
        PC.db.activeTab = tabKey
    end

    local isRaid = (tabKey == "raid")
    if self.poisonsTabContent then
        if isRaid then
            self.poisonsTabContent:Hide()
        else
            self.poisonsTabContent:Show()
        end
    end
    if self.raidTabContent then
        if isRaid then
            self.raidTabContent:Show()
        else
            self.raidTabContent:Hide()
        end
    end

    local targetW = isRaid and RAID_WIDTH or CONFIG_WIDTH
    local targetH = isRaid and RAID_HEIGHT or (self.poisonsTotalHeight or 420)
    if self.stockDrawer and not InCombatLockdown() then
        self.stockDrawer:SetSize(targetW, targetH)
    end

    -- Resize equal-width tab buttons to fill the new window width cleanly
    if self.tabButtons then
        local halfW = math.floor((targetW - 2) / 2)
        for key, btn in pairs(self.tabButtons) do
            btn:SetWidth(halfW)
            local active = (key == tabKey)
            if active then
                SetBgColor(btn, C.BG_MAIN)
                SetColor(btn.label, C.TOXIC)
                btn.underline:Show()
            else
                SetBgColor(btn, C.BG_PANEL)
                SetColor(btn.label, C.TEXT_MUTED)
                btn.underline:Hide()
            end
        end
    end

    if isRaid then
        self:UpdateRaidTab()
        if not silent and self.stockDrawer and self.stockDrawer:IsShown() and PC.Raid and PC.Raid.MaybeAutoScan then
            PC.Raid:MaybeAutoScan(0.15)
        end
    else
        self:UpdateStockDrawer()
    end
    if self.UpdateRaidBarLayout and not InCombatLockdown() then
        self:UpdateRaidBarLayout()
    end
end

function UI:CreateRaidTab(panel)
    local content = CreateFrame("Frame", nil, panel)
    content:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -CONTENT_TOP_OFFSET)
    content:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
    content:Hide()
    self.raidTabContent = content

    -- ---------------------------------------------------------------------
    -- Top Bar Row 1: AH Connection Status + "Open at AH" Toggle
    -- ---------------------------------------------------------------------
    local statusBar = CreateFrame("Frame", nil, content, "BackdropTemplate")
    statusBar:SetSize(RAID_INNER_WIDTH, 24)
    statusBar:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, -8)
    ApplyBackdrop(statusBar, C.BG_PANEL, C.BORDER)

    local ahDot = CreateFrame("Frame", nil, statusBar, "BackdropTemplate")
    ahDot:SetSize(8, 8)
    ahDot:SetPoint("LEFT", statusBar, "LEFT", 8, 0)
    ApplyBackdrop(ahDot, C.TEXT_DIM, C.BORDER)
    self.raidAhDot = ahDot

    local ahStatusText = statusBar:CreateFontString(nil, "OVERLAY")
    ahStatusText:SetFont(STANDARD_TEXT_FONT, 10, "")
    ahStatusText:SetPoint("LEFT", ahDot, "RIGHT", 6, 0)
    ahStatusText:SetPoint("RIGHT", statusBar, "RIGHT", -144, 0)
    ahStatusText:SetJustifyH("LEFT")
    ahStatusText:SetWordWrap(false)
    SetColor(ahStatusText, C.TEXT_MUTED)
    self.raidAhStatusText = ahStatusText

    local openAtAHRow = CreateDarkCheckbox(statusBar, 136, PC:L("RAID_OPEN_AT_AH"), function()
        PC:ToggleOpenAtAH()
    end, "RAID_OPEN_AT_AH_TIP")
    openAtAHRow:SetPoint("RIGHT", statusBar, "RIGHT", -4, 0)
    openAtAHRow.label:SetFont(STANDARD_TEXT_FONT, 10, "")
    self.raidOpenAtAHRow = openAtAHRow

    -- ---------------------------------------------------------------------
    -- Top Bar Row 2: Filter Pills (All / Selected / Missing) + Clear Mail
    -- ---------------------------------------------------------------------
    local filterBar = CreateFrame("Frame", nil, content)
    filterBar:SetSize(RAID_INNER_WIDTH, 20)
    filterBar:SetPoint("TOPLEFT", statusBar, "BOTTOMLEFT", 0, -5)
    self.raidFilterBar = filterBar

    self.raidFilterButtons = {}
    local filterOrder = {
        { key = "all",      labelKey = "RAID_FILTER_ALL",      width = 58 },
        { key = "selected", labelKey = "RAID_FILTER_SELECTED", width = 76 },
        { key = "missing",  labelKey = "RAID_FILTER_MISSING",  width = 80 },
    }
    local fx = 0
    for _, fInfo in ipairs(filterOrder) do
        local fbtn = CreateDarkButton(filterBar, fInfo.width, 19, PC:L(fInfo.labelKey), 10)
        fbtn:SetPoint("LEFT", filterBar, "LEFT", fx, 0)
        fbtn.filterKey = fInfo.key
        fbtn.labelKey = fInfo.labelKey
        fbtn:SetScript("OnClick", function()
            if PC.db then
                PC.db.raidFilter = fInfo.key
            end
            UI:UpdateRaidTab()
        end)
        self.raidFilterButtons[fInfo.key] = fbtn
        fx = fx + fInfo.width + 4
    end

    local clearMailBtn = CreateDarkButton(filterBar, 116, 19, PC:L("RAID_BTN_CLEAR_MAIL", 0), 9)
    clearMailBtn:SetPoint("RIGHT", filterBar, "RIGHT", 0, 0)
    clearMailBtn.hoverBorder = C.AMBER
    SetColor(clearMailBtn.label, C.AMBER)
    clearMailBtn:SetScript("OnClick", function()
        if PC.Raid then
            PC.Raid:ClearPendingMail()
        end
    end)
    clearMailBtn.onEnterTooltip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(PC:L("RAID_BTN_CLEAR_MAIL_TIP"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1, true)
        GameTooltip:Show()
    end
    clearMailBtn:Hide()
    self.raidClearMailBtn = clearMailBtn

    -- ---------------------------------------------------------------------
    -- Top Bar Row 2B: Floating Raid Consums & Explosives Bar Controls
    -- ---------------------------------------------------------------------
    local raidBarControls = CreateFrame("Frame", nil, content, "BackdropTemplate")
    raidBarControls:SetSize(RAID_INNER_WIDTH, 24)
    raidBarControls:SetPoint("TOPLEFT", filterBar, "BOTTOMLEFT", 0, -5)
    ApplyBackdrop(raidBarControls, C.BG_PANEL, C.BORDER)
    self.raidBarControls = raidBarControls

    local rbShowRow = CreateDarkCheckbox(raidBarControls, 118, PC:L("RAIDBAR_SHOW_LABEL"), function()
        PC:ToggleRaidBar()
    end, "RAIDBAR_SHOW_TIP")
    rbShowRow:SetPoint("LEFT", raidBarControls, "LEFT", 4, 0)
    rbShowRow.label:SetFont(STANDARD_TEXT_FONT, 10, "")
    self.raidBarShowRow = rbShowRow

    local rbLockRow = CreateDarkCheckbox(raidBarControls, 94, PC:L("RAIDBAR_LOCK_LABEL"), function()
        PC:ToggleRaidBarLock()
    end, "RAIDBAR_LOCK_TIP")
    rbLockRow:SetPoint("LEFT", rbShowRow, "RIGHT", 4, 0)
    rbLockRow.label:SetFont(STANDARD_TEXT_FONT, 10, "")
    self.raidBarLockRow = rbLockRow

    -- Columns selector (1..12 icons per row)
    local rbColsBox = CreateFrame("Frame", nil, raidBarControls)
    rbColsBox:SetSize(112, 20)
    rbColsBox:SetPoint("LEFT", rbLockRow, "RIGHT", 6, 0)
    rbColsBox:EnableMouse(true)
    rbColsBox:EnableMouseWheel(true)
    rbColsBox:SetScript("OnMouseWheel", function(_, delta)
        PC:SetRaidBarPerRow(PC:GetRaidBarPerRow() + (delta > 0 and 1 or -1))
    end)
    rbColsBox:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(PC:L("RAIDBAR_COLS_TIP"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1, true)
        GameTooltip:Show()
    end)
    rbColsBox:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    local rbColsLabel = rbColsBox:CreateFontString(nil, "OVERLAY")
    rbColsLabel:SetFont(STANDARD_TEXT_FONT, 10, "")
    rbColsLabel:SetPoint("LEFT", rbColsBox, "LEFT", 0, 0)
    SetColor(rbColsLabel, C.TEXT_MUTED)
    rbColsLabel:SetText(PC:L("RAIDBAR_COLS_LABEL"))
    self.raidBarColsLabel = rbColsLabel

    local rbColsPlus = CreateDarkButton(rbColsBox, 16, 16, "+", 11)
    rbColsPlus:SetPoint("RIGHT", rbColsBox, "RIGHT", 0, 0)
    rbColsPlus:SetScript("OnClick", function()
        PC:SetRaidBarPerRow(PC:GetRaidBarPerRow() + 1)
    end)

    local rbColsVal = rbColsBox:CreateFontString(nil, "OVERLAY")
    rbColsVal:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    rbColsVal:SetPoint("RIGHT", rbColsPlus, "LEFT", -2, 0)
    rbColsVal:SetWidth(22)
    rbColsVal:SetJustifyH("CENTER")
    SetColor(rbColsVal, C.TOXIC)
    rbColsVal:SetText("6")
    self.raidBarColsVal = rbColsVal

    local rbColsMinus = CreateDarkButton(rbColsBox, 16, 16, "-", 11)
    rbColsMinus:SetPoint("RIGHT", rbColsVal, "LEFT", -2, 0)
    rbColsMinus:SetScript("OnClick", function()
        PC:SetRaidBarPerRow(PC:GetRaidBarPerRow() - 1)
    end)

    -- Scale selector (50%..200%, wheel + right-click reset)
    local rbScaleBox = CreateFrame("Frame", nil, raidBarControls)
    rbScaleBox:SetSize(156, 20)
    rbScaleBox:SetPoint("RIGHT", raidBarControls, "RIGHT", -6, 0)
    rbScaleBox:EnableMouse(true)
    rbScaleBox:EnableMouseWheel(true)
    rbScaleBox:SetScript("OnMouseWheel", function(_, delta)
        if InCombatLockdown() then
            PC:Print(PC:L("MSG_IN_COMBAT"))
            return
        end
        local step = IsShiftKeyDown() and 0.01 or PC.HUD_SCALE_STEP
        PC:SetRaidBarScale(PC:GetRaidBarScale() + (delta > 0 and step or -step), true)
    end)
    rbScaleBox:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then
            if InCombatLockdown() then
                PC:Print(PC:L("MSG_IN_COMBAT"))
                return
            end
            PC:SetRaidBarScale(PC.Defaults.DB.raidBarScale, true)
        end
    end)
    rbScaleBox:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(PC:L("RAIDBAR_SCALE_TIP"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1, true)
        GameTooltip:Show()
    end)
    rbScaleBox:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    local rbScaleLabel = rbScaleBox:CreateFontString(nil, "OVERLAY")
    rbScaleLabel:SetFont(STANDARD_TEXT_FONT, 10, "")
    rbScaleLabel:SetPoint("LEFT", rbScaleBox, "LEFT", 0, 0)
    SetColor(rbScaleLabel, C.TEXT_MUTED)
    rbScaleLabel:SetText(PC:L("RAIDBAR_SCALE_LABEL"))
    self.raidBarScaleLabel = rbScaleLabel

    local rbScalePlus = CreateDarkButton(rbScaleBox, 16, 16, "+", 11)
    rbScalePlus:SetPoint("RIGHT", rbScaleBox, "RIGHT", 0, 0)
    rbScalePlus:SetScript("OnClick", function()
        if InCombatLockdown() then
            PC:Print(PC:L("MSG_IN_COMBAT"))
            return
        end
        local step = IsShiftKeyDown() and 0.01 or PC.HUD_SCALE_STEP
        PC:SetRaidBarScale(PC:GetRaidBarScale() + step, true)
    end)

    local rbScaleVal = rbScaleBox:CreateFontString(nil, "OVERLAY")
    rbScaleVal:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    rbScaleVal:SetPoint("RIGHT", rbScalePlus, "LEFT", -2, 0)
    rbScaleVal:SetWidth(36)
    rbScaleVal:SetJustifyH("CENTER")
    SetColor(rbScaleVal, C.TOXIC)
    rbScaleVal:SetText("100%")
    self.raidBarScaleVal = rbScaleVal

    local rbScaleMinus = CreateDarkButton(rbScaleBox, 16, 16, "-", 11)
    rbScaleMinus:SetPoint("RIGHT", rbScaleVal, "LEFT", -2, 0)
    rbScaleMinus:SetScript("OnClick", function()
        if InCombatLockdown() then
            PC:Print(PC:L("MSG_IN_COMBAT"))
            return
        end
        local step = IsShiftKeyDown() and 0.01 or PC.HUD_SCALE_STEP
        PC:SetRaidBarScale(PC:GetRaidBarScale() - step, true)
    end)

    -- ---------------------------------------------------------------------
    -- Conflict Error Banner (shown ONLY when non-stackable conflict exists)
    -- ---------------------------------------------------------------------
    local conflictBanner = CreateFrame("Frame", nil, content, "BackdropTemplate")
    conflictBanner:SetSize(RAID_INNER_WIDTH, 24)
    conflictBanner:SetPoint("TOPLEFT", raidBarControls, "BOTTOMLEFT", 0, -5)
    ApplyBackdrop(conflictBanner, { 0.22, 0.04, 0.04, 0.96 }, C.RED)
    conflictBanner:Hide()

    local conflictText = conflictBanner:CreateFontString(nil, "OVERLAY")
    conflictText:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    conflictText:SetPoint("LEFT", conflictBanner, "LEFT", 8, 0)
    conflictText:SetPoint("RIGHT", conflictBanner, "RIGHT", -8, 0)
    conflictText:SetJustifyH("LEFT")
    conflictText:SetWordWrap(false)
    SetColor(conflictText, C.RED)
    conflictBanner.text = conflictText
    self.raidConflictBanner = conflictBanner

    -- ---------------------------------------------------------------------
    -- Column Headers Strip
    -- ---------------------------------------------------------------------
    local colHeader = CreateFrame("Frame", nil, content, "BackdropTemplate")
    colHeader:SetSize(RAID_INNER_WIDTH, 18)
    colHeader:SetPoint("TOPLEFT", raidBarControls, "BOTTOMLEFT", 0, -5)
    ApplyBackdrop(colHeader, C.BG_PANEL, C.BORDER)
    self.raidColHeader = colHeader

    local colItem = colHeader:CreateFontString(nil, "OVERLAY")
    colItem:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    colItem:SetPoint("LEFT", colHeader, "LEFT", 26, 0)
    SetColor(colItem, C.TEXT_MUTED)
    colItem:SetText(PC:L("RAID_COL_ITEM"))
    self.raidColItem = colItem

    local colStock = colHeader:CreateFontString(nil, "OVERLAY")
    colStock:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    colStock:SetPoint("LEFT", colHeader, "LEFT", 260, 0)
    colStock:SetWidth(110)
    colStock:SetJustifyH("CENTER")
    SetColor(colStock, C.TEXT_MUTED)
    colStock:SetText(PC:L("RAID_COL_STOCK"))
    self.raidColStock = colStock

    local colPrice = colHeader:CreateFontString(nil, "OVERLAY")
    colPrice:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    colPrice:SetPoint("LEFT", colHeader, "LEFT", 374, 0)
    colPrice:SetWidth(72)
    colPrice:SetJustifyH("RIGHT")
    SetColor(colPrice, C.TEXT_MUTED)
    colPrice:SetText(PC:L("RAID_COL_PRICE"))
    self.raidColPrice = colPrice

    local colAction = colHeader:CreateFontString(nil, "OVERLAY")
    colAction:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    colAction:SetPoint("LEFT", colHeader, "LEFT", 452, 0)
    colAction:SetWidth(50)
    colAction:SetJustifyH("CENTER")
    SetColor(colAction, C.TEXT_MUTED)
    colAction:SetText(PC:L("RAID_COL_ACTION"))
    self.raidColAction = colAction

    -- ---------------------------------------------------------------------
    -- Footer Summary & Main Actions (Scan AH + Refill Table)
    -- ---------------------------------------------------------------------
    local footer = CreateFrame("Frame", nil, content, "BackdropTemplate")
    footer:SetSize(RAID_INNER_WIDTH, RAID_FOOTER_HEIGHT)
    footer:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", PAD, PAD)
    ApplyBackdrop(footer, C.BG_PANEL, C.BORDER)
    self.raidFooter = footer

    local summaryLine1 = footer:CreateFontString(nil, "OVERLAY")
    summaryLine1:SetFont(STANDARD_TEXT_FONT, 10, "")
    summaryLine1:SetPoint("TOPLEFT", footer, "TOPLEFT", 8, -9)
    summaryLine1:SetPoint("RIGHT", footer, "RIGHT", -232, 0)
    summaryLine1:SetJustifyH("LEFT")
    summaryLine1:SetWordWrap(false)
    SetColor(summaryLine1, C.TEXT_PRIMARY)
    self.raidSummaryLine1 = summaryLine1

    local summaryLine2 = footer:CreateFontString(nil, "OVERLAY")
    summaryLine2:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    summaryLine2:SetPoint("BOTTOMLEFT", footer, "BOTTOMLEFT", 8, 9)
    summaryLine2:SetPoint("RIGHT", footer, "RIGHT", -232, 0)
    summaryLine2:SetJustifyH("LEFT")
    summaryLine2:SetWordWrap(false)
    SetColor(summaryLine2, C.TOXIC)
    self.raidSummaryLine2 = summaryLine2

    local refillTableBtn = CreateDarkButton(footer, 128, 28, PC:L("RAID_BTN_REFILL_TABLE"), 10)
    refillTableBtn:SetPoint("RIGHT", footer, "RIGHT", -6, 0)
    refillTableBtn:SetScript("OnClick", function()
        if PC.Raid then
            PC.Raid:BeginTableRefill()
        end
    end)
    refillTableBtn.onEnterTooltip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local summary = PC.Raid and PC.Raid:CalculateSummary()
        if summary and summary.conflicts.hasConflicts then
            GameTooltip:AddLine(
                PC:L("RAID_CONFLICT_BANNER", summary.conflicts.summaryText),
                C.RED[1], C.RED[2], C.RED[3], true
            )
        else
            GameTooltip:AddLine(PC:L("RAID_BTN_REFILL_TABLE_TIP"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], true)
        end
        GameTooltip:Show()
    end
    self.raidRefillTableBtn = refillTableBtn

    local scanBtn = CreateDarkButton(footer, 88, 28, PC:L("RAID_BTN_SCAN"), 10)
    scanBtn:SetPoint("RIGHT", refillTableBtn, "LEFT", -6, 0)
    scanBtn:SetScript("OnClick", function()
        if not PC.Raid then
            return
        end
        if PC.Raid.scanState.active then
            PC.Raid:StopScan(false)
        else
            local mode = IsShiftKeyDown() and "all" or "needed"
            PC.Raid:StartScan(mode, false)
        end
    end)
    scanBtn.onEnterTooltip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(PC:L("RAID_BTN_SCAN_TIP"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1, true)
        GameTooltip:Show()
    end
    self.raidScanBtn = scanBtn

    -- ---------------------------------------------------------------------
    -- Dynamic Manual Confirmation Bar (NEVER auto-buys!)
    -- ---------------------------------------------------------------------
    local confirmBar = CreateFrame("Frame", nil, content, "BackdropTemplate")
    confirmBar:SetSize(RAID_INNER_WIDTH, RAID_CONFIRM_HEIGHT)
    confirmBar:SetPoint("BOTTOMLEFT", footer, "TOPLEFT", 0, 5)
    ApplyBackdrop(confirmBar, { 0.06, 0.10, 0.07, 0.98 }, C.VENOM)
    confirmBar:Hide()
    self.raidConfirmBar = confirmBar

    local confirmIcon = confirmBar:CreateTexture(nil, "ARTWORK")
    confirmIcon:SetSize(22, 22)
    confirmIcon:SetPoint("TOPLEFT", confirmBar, "TOPLEFT", 8, -8)
    confirmIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    confirmBar.icon = confirmIcon

    local confirmTitle = confirmBar:CreateFontString(nil, "OVERLAY")
    confirmTitle:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    confirmTitle:SetPoint("TOPLEFT", confirmIcon, "TOPRIGHT", 7, -1)
    confirmTitle:SetPoint("RIGHT", confirmBar, "RIGHT", -206, 0)
    confirmTitle:SetJustifyH("LEFT")
    confirmTitle:SetWordWrap(false)
    SetColor(confirmTitle, C.TEXT_PRIMARY)
    confirmBar.title = confirmTitle

    local confirmSub = confirmBar:CreateFontString(nil, "OVERLAY")
    confirmSub:SetFont(STANDARD_TEXT_FONT, 10, "")
    confirmSub:SetPoint("BOTTOMLEFT", confirmBar, "BOTTOMLEFT", 8, 8)
    confirmSub:SetPoint("RIGHT", confirmBar, "RIGHT", -206, 0)
    confirmSub:SetJustifyH("LEFT")
    confirmSub:SetWordWrap(false)
    SetColor(confirmSub, C.TOXIC)
    confirmBar.sub = confirmSub

    local cancelBtn = CreateDarkButton(confirmBar, 54, 24, PC:L("RAID_CONFIRM_BTN_CANCEL"), 10)
    cancelBtn:SetPoint("RIGHT", confirmBar, "RIGHT", -6, 0)
    cancelBtn.hoverBorder = C.RED
    cancelBtn:SetScript("OnClick", function()
        if PC.Raid then
            PC.Raid:CancelPurchase()
        end
    end)
    confirmBar.cancelBtn = cancelBtn

    local skipBtn = CreateDarkButton(confirmBar, 52, 24, PC:L("RAID_CONFIRM_BTN_SKIP"), 10)
    skipBtn:SetPoint("RIGHT", cancelBtn, "LEFT", -4, 0)
    skipBtn.hoverBorder = C.AMBER
    skipBtn:SetScript("OnClick", function()
        if PC.Raid then
            PC.Raid:SkipCurrentPurchase()
        end
    end)
    confirmBar.skipBtn = skipBtn

    local buyConfirmBtn = CreateDarkButton(confirmBar, 82, 24, PC:L("RAID_CONFIRM_BTN_BUY"), 10)
    buyConfirmBtn:SetPoint("RIGHT", skipBtn, "LEFT", -4, 0)
    buyConfirmBtn:SetScript("OnClick", function()
        if PC.Raid then
            PC.Raid:ConfirmCurrentPurchase()
        end
    end)
    confirmBar.buyConfirmBtn = buyConfirmBtn

    -- ---------------------------------------------------------------------
    -- Custom Dark Rogue Scrollable Table (Zero Blizzard Templates!)
    -- ---------------------------------------------------------------------
    local scrollContainer = CreateFrame("Frame", nil, content, "BackdropTemplate")
    scrollContainer:SetPoint("TOPLEFT", colHeader, "BOTTOMLEFT", 0, -2)
    scrollContainer:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", 0, 5)
    ApplyBackdrop(scrollContainer, C.BG_MAIN, C.BORDER)
    self.raidScrollContainer = scrollContainer

    local scrollFrame = CreateFrame("ScrollFrame", "PoisonCraftRaidScrollFrame", scrollContainer)
    scrollFrame:SetPoint("TOPLEFT", scrollContainer, "TOPLEFT", 2, -2)
    scrollFrame:SetPoint("BOTTOMRIGHT", scrollContainer, "BOTTOMRIGHT", -12, 2)
    scrollFrame:EnableMouseWheel(true)
    self.raidScrollFrame = scrollFrame

    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetWidth(RAID_SCROLL_WIDTH)
    scrollChild:SetHeight(1)
    scrollFrame:SetScrollChild(scrollChild)
    self.raidScrollChild = scrollChild

    -- Custom thin dark vertical scrollbar
    local scrollBar = CreateFrame("Slider", nil, scrollContainer, "BackdropTemplate")
    scrollBar:SetOrientation("VERTICAL")
    scrollBar:SetPoint("TOPRIGHT", scrollContainer, "TOPRIGHT", -2, -2)
    scrollBar:SetPoint("BOTTOMRIGHT", scrollContainer, "BOTTOMRIGHT", -2, 2)
    scrollBar:SetWidth(8)
    scrollBar:SetMinMaxValues(0, 0)
    scrollBar:SetValueStep(1)
    scrollBar:SetValue(0)
    ApplyBackdrop(scrollBar, C.BG_PANEL, C.BORDER)

    local thumb = scrollBar:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 0.75)
    thumb:SetSize(6, 36)
    scrollBar:SetThumbTexture(thumb)
    scrollBar.thumb = thumb

    scrollBar:SetScript("OnValueChanged", function(_, value)
        scrollFrame:SetVerticalScroll(value or 0)
    end)

    scrollFrame:SetScript("OnMouseWheel", function(_, delta)
        local minV, maxV = scrollBar:GetMinMaxValues()
        if maxV <= minV then
            return
        end
        local cur = scrollBar:GetValue() or 0
        local step = (RAID_ROW_HEIGHT + RAID_ROW_GAP) * 2
        local nextV = math.max(minV, math.min(maxV, cur - (delta * step)))
        scrollBar:SetValue(nextV)
    end)

    scrollFrame:SetScript("OnSizeChanged", function(_, _, h)
        if not (UI.raidScrollChild and UI.raidScrollBar) then
            return
        end
        local contentH = UI.raidScrollChild:GetHeight() or 1
        local viewH = (h and h >= 50) and h or 330
        local maxS = math.max(0, contentH - viewH)
        UI.raidScrollBar:SetMinMaxValues(0, maxS)
        local curS = UI.raidScrollBar:GetValue() or 0
        if curS > maxS then
            UI.raidScrollBar:SetValue(maxS)
        end
        if maxS <= 0 then
            UI.raidScrollBar.thumb:Hide()
        else
            UI.raidScrollBar.thumb:Show()
        end
    end)

    self.raidScrollBar = scrollBar
    self.raidCatPool = {}
    self.raidRowPool = {}

    -- Compact Rogue Flask Auto-Detection & Guide Hint Box (shown inside the Flasks category)
    local flaskHint = CreateFrame("Frame", nil, scrollChild, "BackdropTemplate")
    flaskHint:SetSize(RAID_SCROLL_WIDTH - 4, 36)
    ApplyBackdrop(flaskHint, { 0.055, 0.088, 0.068, 0.96 }, C.BORDER)
    flaskHint:EnableMouse(true)
    flaskHint:Hide()

    local fhBar = flaskHint:CreateTexture(nil, "OVERLAY")
    fhBar:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 0.9)
    fhBar:SetPoint("TOPLEFT", flaskHint, "TOPLEFT", 1, -1)
    fhBar:SetPoint("BOTTOMLEFT", flaskHint, "BOTTOMLEFT", 1, 1)
    fhBar:SetWidth(2)

    local fhApplyBtn = CreateDarkButton(flaskHint, 54, 22, PC:L("RAID_FLASK_BTN_APPLY"), 9)
    fhApplyBtn:SetPoint("RIGHT", flaskHint, "RIGHT", -5, 0)
    fhApplyBtn.activeBorder = C.VENOM
    SetBorderColor(fhApplyBtn, C.VENOM)
    SetColor(fhApplyBtn.label, C.TOXIC)
    fhApplyBtn:SetScript("OnClick", function()
        if PC.Raid then
            PC.Raid:ApplyRecommendedFlask()
        end
    end)
    fhApplyBtn.onEnterTooltip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(PC:L("RAID_FLASK_BTN_APPLY_TIP"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], 1, true)
        GameTooltip:Show()
    end
    flaskHint.applyBtn = fhApplyBtn

    local fhLine1 = flaskHint:CreateFontString(nil, "OVERLAY")
    fhLine1:SetFont(STANDARD_TEXT_FONT, 9, "")
    fhLine1:SetPoint("TOPLEFT", flaskHint, "TOPLEFT", 7, -5)
    fhLine1:SetPoint("RIGHT", fhApplyBtn, "LEFT", -6, 0)
    fhLine1:SetJustifyH("LEFT")
    fhLine1:SetWordWrap(false)
    SetColor(fhLine1, C.TEXT_PRIMARY)
    flaskHint.line1 = fhLine1

    local fhLine2 = flaskHint:CreateFontString(nil, "OVERLAY")
    fhLine2:SetFont(STANDARD_TEXT_FONT, 9, "")
    fhLine2:SetPoint("BOTTOMLEFT", flaskHint, "BOTTOMLEFT", 7, 5)
    fhLine2:SetPoint("RIGHT", fhApplyBtn, "LEFT", -6, 0)
    fhLine2:SetJustifyH("LEFT")
    fhLine2:SetWordWrap(false)
    SetColor(fhLine2, C.TEXT_MUTED)
    flaskHint.line2 = fhLine2

    flaskHint:SetScript("OnEnter", function(self)
        SetBorderColor(self, C.VENOM)
        local rec = PC.Raid and PC.Raid:GetRecommendedFlask()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(PC:L("RAID_FLASK_HINT_TIP_T"), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
        if rec then
            GameTooltip:AddLine(
                PC:L("RAID_FLASK_HINT_TIP_STATS", rec.hitPct, rec.expPct),
                C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], true
            )
            GameTooltip:AddLine(
                PC:L("RAID_FLASK_HINT_TIP_REC", rec.fullName),
                C.VENOM[1], C.VENOM[2], C.VENOM[3], true
            )
            GameTooltip:AddLine(" ")
        end
        GameTooltip:AddLine(PC:L("RAID_FLASK_HINT_TIP_1"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], true)
        GameTooltip:AddLine(PC:L("RAID_FLASK_HINT_TIP_2"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], true)
        GameTooltip:AddLine(PC:L("RAID_FLASK_HINT_TIP_3"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3], true)
        GameTooltip:AddLine(PC:L("RAID_FLASK_HINT_TIP_4"), C.AMBER[1], C.AMBER[2], C.AMBER[3], true)
        GameTooltip:Show()
    end)
    flaskHint:SetScript("OnLeave", function(self)
        SetBorderColor(self, C.BORDER)
        GameTooltip:Hide()
    end)
    self.raidFlaskHint = flaskHint
end

function UI:GetOrCreateRaidCategoryHeader(index)
    local hdr = self.raidCatPool[index]
    if hdr then
        return hdr
    end

    hdr = CreateFrame("Frame", nil, self.raidScrollChild, "BackdropTemplate")
    hdr:SetSize(RAID_SCROLL_WIDTH - 4, RAID_CAT_HEIGHT)
    ApplyBackdrop(hdr, { 0.065, 0.082, 0.094, 0.95 }, C.BORDER)
    hdr:EnableMouse(true)

    local leftBar = hdr:CreateTexture(nil, "OVERLAY")
    leftBar:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 0.85)
    leftBar:SetPoint("TOPLEFT", hdr, "TOPLEFT", 1, -1)
    leftBar:SetPoint("BOTTOMLEFT", hdr, "BOTTOMLEFT", 1, 1)
    leftBar:SetWidth(2)
    hdr.leftBar = leftBar

    local title = hdr:CreateFontString(nil, "OVERLAY")
    title:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    title:SetPoint("LEFT", hdr, "LEFT", 8, 0)
    SetColor(title, C.TOXIC)
    hdr.title = title

    local badge = hdr:CreateFontString(nil, "OVERLAY")
    badge:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    badge:SetPoint("RIGHT", hdr, "RIGHT", -8, 0)
    SetColor(badge, C.TEXT_MUTED)
    hdr.badge = badge

    hdr:SetScript("OnEnter", function(self)
        if not self.catInfo then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(PC:L("RAID_CAT_" .. self.catInfo.key), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
        if self.catInfo.stackable then
            GameTooltip:AddLine(PC:L("RAID_TIP_STACK_CAT"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3], true)
        else
            GameTooltip:AddLine(PC:L("RAID_TIP_NONSTACK_CAT"), C.AMBER[1], C.AMBER[2], C.AMBER[3], true)
        end
        if self.isConflict then
            GameTooltip:AddLine(PC:L("RAID_CONFLICT_BANNER", PC:L("RAID_CAT_" .. self.catInfo.key)), C.RED[1], C.RED[2], C.RED[3], true)
        end
        GameTooltip:Show()
    end)
    hdr:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    self.raidCatPool[index] = hdr
    return hdr
end

function UI:GetOrCreateRaidItemRow(index)
    local row = self.raidRowPool[index]
    if row then
        return row
    end

    row = CreateFrame("Frame", nil, self.raidScrollChild, "BackdropTemplate")
    row:SetSize(RAID_SCROLL_WIDTH - 4, RAID_ROW_HEIGHT)
    ApplyBackdrop(row, C.BG_PANEL, C.BORDER)
    row:EnableMouse(true)

    -- Checkbox
    local checkBtn = CreateFrame("Button", nil, row, "BackdropTemplate")
    checkBtn:SetSize(14, 14)
    checkBtn:SetPoint("LEFT", row, "LEFT", 5, 0)
    ApplyBackdrop(checkBtn, C.BG_MAIN, C.BORDER)

    local checkFill = checkBtn:CreateTexture(nil, "OVERLAY")
    checkFill:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 1)
    checkFill:SetPoint("TOPLEFT", checkBtn, "TOPLEFT", 3, -3)
    checkFill:SetPoint("BOTTOMRIGHT", checkBtn, "BOTTOMRIGHT", -3, 3)
    checkBtn.fill = checkFill
    checkBtn:SetScript("OnClick", function()
        if row.itemID and PC.Raid then
            PC.Raid:ToggleItemEnabled(row.itemID)
        end
    end)
    row.checkBtn = checkBtn

    -- Icon
    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("LEFT", checkBtn, "RIGHT", 5, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.icon = icon

    -- Item name (+ optional tag)
    local nameText = row:CreateFontString(nil, "OVERLAY")
    nameText:SetFont(STANDARD_TEXT_FONT, 10, "")
    nameText:SetPoint("LEFT", icon, "RIGHT", 5, 0)
    nameText:SetPoint("RIGHT", row, "LEFT", 256, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    SetColor(nameText, C.TEXT_PRIMARY)
    row.nameText = nameText

    -- Quantity controls container (handles wheel adjustment locally without blocking table scrolling!)
    local qtyBox = CreateFrame("Frame", nil, row)
    qtyBox:SetSize(110, 20)
    qtyBox:SetPoint("LEFT", row, "LEFT", 258, 0)
    qtyBox:EnableMouse(true)
    qtyBox:EnableMouseWheel(true)

    local minusBtn = CreateDarkButton(qtyBox, 16, 16, "-", 11)
    minusBtn:SetPoint("LEFT", qtyBox, "LEFT", 0, 0)
    minusBtn:SetScript("OnClick", function()
        if row.itemID and PC.Raid then
            local step = IsShiftKeyDown() and 1 or (row.defaultStep or 5)
            PC.Raid:AdjustItemTarget(row.itemID, -step)
        end
    end)

    local plusBtn = CreateDarkButton(qtyBox, 16, 16, "+", 11)
    plusBtn:SetPoint("RIGHT", qtyBox, "RIGHT", 0, 0)
    plusBtn:SetScript("OnClick", function()
        if row.itemID and PC.Raid then
            local step = IsShiftKeyDown() and 1 or (row.defaultStep or 5)
            PC.Raid:AdjustItemTarget(row.itemID, step)
        end
    end)

    local qtyClickBtn = CreateFrame("Button", nil, qtyBox)
    qtyClickBtn:SetPoint("LEFT", minusBtn, "RIGHT", 2, 0)
    qtyClickBtn:SetPoint("RIGHT", plusBtn, "LEFT", -2, 0)
    qtyClickBtn:SetHeight(18)

    local qtyHover = qtyClickBtn:CreateTexture(nil, "HIGHLIGHT")
    qtyHover:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 0.16)
    qtyHover:SetAllPoints(qtyClickBtn)

    local qtyText = qtyClickBtn:CreateFontString(nil, "OVERLAY")
    qtyText:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    qtyText:SetAllPoints(qtyClickBtn)
    qtyText:SetJustifyH("CENTER")
    qtyText:SetWordWrap(false)
    SetColor(qtyText, C.TEXT_MUTED)
    row.qtyText = qtyText
    row.qtyClickBtn = qtyClickBtn

    local qtyInput = CreateInlineNumberInput(qtyBox, 74, 18, 10, function()
        if row.itemID and PC.Raid then
            local _, target = PC.Raid:GetItemConfig(row.itemID)
            return target
        end
        return 0
    end, function(val)
        if row.itemID and PC.Raid then
            PC.Raid:SetItemTarget(row.itemID, val)
        end
    end)
    qtyInput:SetPoint("LEFT", minusBtn, "RIGHT", 2, 0)
    qtyInput:SetPoint("RIGHT", plusBtn, "LEFT", -2, 0)
    row.qtyInput = qtyInput

    qtyClickBtn:SetScript("OnClick", function(self)
        if row.itemID then
            qtyInput:BeginEdit(self)
        end
    end)
    qtyClickBtn:SetScript("OnEnter", function()
        row:ShowItemTooltip()
    end)
    qtyClickBtn:SetScript("OnLeave", function()
        SetBorderColor(row, row.baseBorder or C.BORDER)
        GameTooltip:Hide()
    end)

    qtyBox:SetScript("OnMouseWheel", function(_, delta)
        if row.itemID and PC.Raid then
            local step = IsShiftKeyDown() and 1 or (row.defaultStep or 5)
            PC.Raid:AdjustItemTarget(row.itemID, delta > 0 and step or -step)
        end
    end)
    qtyBox:SetScript("OnEnter", function()
        row:ShowItemTooltip()
    end)
    qtyBox:SetScript("OnLeave", function()
        SetBorderColor(row, row.baseBorder or C.BORDER)
        GameTooltip:Hide()
    end)
    row.qtyBox = qtyBox

    -- AH Price Text
    local priceText = row:CreateFontString(nil, "OVERLAY")
    priceText:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    priceText:SetPoint("LEFT", row, "LEFT", 372, 0)
    priceText:SetWidth(72)
    priceText:SetJustifyH("RIGHT")
    priceText:SetWordWrap(false)
    SetColor(priceText, C.TEXT_MUTED)
    row.priceText = priceText

    -- Per-item Refill button (Left-Click: manual refill with confirm | Right-Click: search in AH frame)
    local refillBtn = CreateDarkButton(row, 48, 18, PC:L("RAID_BTN_REFILL_ROW"), 9)
    refillBtn:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    refillBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    refillBtn:SetScript("OnClick", function(_, mouseButton)
        if not (row.itemID and PC.Raid) then
            return
        end
        if mouseButton == "RightButton" then
            PC.Raid:SearchItemInBlizzardAH(row.itemID)
        else
            PC.Raid:BeginSingleRefill(row.itemID)
        end
    end)
    refillBtn.onEnterTooltip = function()
        row:ShowItemTooltip()
    end
    row.refillBtn = refillBtn

    function row:ShowItemTooltip()
        if not (self.itemID and PC.Raid) then
            return
        end
        SetBorderColor(self, self.isConflict and C.RED or C.VENOM)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local okSet = pcall(GameTooltip.SetItemByID, GameTooltip, self.itemID)
        if not okSet or GameTooltip:NumLines() == 0 then
            GameTooltip:SetText(PC.Data:GetItemDisplayName(self.itemID), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
        end

        local inBag = PC.Raid:GetBagCount(self.itemID)
        local withBank = PC.Raid:GetTotalWithBankCount(self.itemID)
        local pending = PC.Raid:GetPendingMailCount(self.itemID)
        local _, target = PC.Raid:GetItemConfig(self.itemID)
        local missing = PC.Raid:GetMissingCount(self.itemID)
        local est = PC.Raid:EstimateItemCost(self.itemID, missing)

        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(PC:L("RAID_TIP_IN_BAGS", inBag, withBank), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
        if pending > 0 then
            GameTooltip:AddLine(PC:L("RAID_TIP_PENDING_MAIL", pending), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
        end
        GameTooltip:AddLine(PC:L("RAID_TIP_TARGET", target, missing), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])

        if est.status == "bop" then
            GameTooltip:AddLine(PC:L("RAID_TIP_BOP_INFO"), C.AMBER[1], C.AMBER[2], C.AMBER[3], true)
        elseif est.status == "unscanned" then
            GameTooltip:AddLine(PC:L("RAID_TIP_UNSCANNED"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3], true)
        elseif est.status == "none" then
            GameTooltip:AddLine(PC:L("RAID_TIP_AH_AVAIL", 0), C.RED[1], C.RED[2], C.RED[3])
            if est.scannedAt then
                GameTooltip:AddLine(PC:L("RAID_TIP_SCAN_AGE", PC.Raid:FormatScanAge(est.scannedAt)), C.TEXT_DIM[1], C.TEXT_DIM[2], C.TEXT_DIM[3])
            end
        else
            GameTooltip:AddLine(PC:L("RAID_TIP_UNIT_PRICE", PC.Raid:FormatMoney(est.unitPrice)), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
            GameTooltip:AddLine(PC:L("RAID_TIP_AH_AVAIL", est.available), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
            if missing > 0 then
                GameTooltip:AddLine(PC:L("RAID_TIP_EST_COST", est.coveredQty, PC.Raid:FormatMoney(est.totalCopper)), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
                if est.status == "partial" then
                    GameTooltip:AddLine(PC:L("RAID_TIP_PARTIAL_WARN", est.coveredQty, missing), C.AMBER[1], C.AMBER[2], C.AMBER[3], true)
                end
            end
            if est.scannedAt then
                GameTooltip:AddLine(PC:L("RAID_TIP_SCAN_AGE", PC.Raid:FormatScanAge(est.scannedAt)), C.TEXT_DIM[1], C.TEXT_DIM[2], C.TEXT_DIM[3])
            end
        end

        if self.isConflict then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(PC:L("RAID_TIP_NONSTACK_CAT"), C.RED[1], C.RED[2], C.RED[3], true)
        else
            local otherID, otherCnt = PC.Raid:GetOtherBagItemInCategory(self.itemID)
            if otherID and otherCnt > 0 then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(
                    PC:L("RAID_TIP_BAG_OTHER_WARN", otherCnt, PC.Data:GetItemDisplayName(otherID)),
                    C.AMBER[1], C.AMBER[2], C.AMBER[3], true
                )
            end
        end

        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(PC:L("RAID_TIP_QTY_HINT"), C.TEXT_DIM[1], C.TEXT_DIM[2], C.TEXT_DIM[3], true)
        GameTooltip:AddLine(PC:L("RAID_TIP_ROW_ACTIONS"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3], true)
        GameTooltip:Show()
    end

    row:SetScript("OnEnter", function(self)
        self:ShowItemTooltip()
    end)
    row:SetScript("OnLeave", function(self)
        SetBorderColor(self, self.baseBorder or C.BORDER)
        GameTooltip:Hide()
    end)

    self.raidRowPool[index] = row
    return row
end

function UI:UpdateRaidTab()
    if not (self.raidTabContent and PC.Raid) then
        return
    end

    local ahOpen = PC.Raid:IsAHOpen()
    local summary = PC.Raid:CalculateSummary()
    local conflicts = summary.conflicts
    local filter = (PC.db and PC.db.raidFilter) or "all"
    local ps = PC.Raid.purchaseState

    -- 1) AH Status Bar
    if ahOpen then
        SetBgColor(self.raidAhDot, C.VENOM)
        self.raidAhStatusText:SetText(PC:L("RAID_AH_OPEN"))
        SetColor(self.raidAhStatusText, C.TOXIC)
    else
        SetBgColor(self.raidAhDot, C.AMBER)
        self.raidAhStatusText:SetText(PC:L("RAID_AH_CLOSED"))
        SetColor(self.raidAhStatusText, C.TEXT_MUTED)
    end
    self.raidOpenAtAHRow.label:SetText(PC:L("RAID_OPEN_AT_AH"))
    self.raidOpenAtAHRow:SetCheckedVisual(not (PC.db and PC.db.openAtAH == false))
    self:UpdateRaidBarControls()

    -- 2) Filter Pills & Clear Pending Mail Button
    for fKey, fbtn in pairs(self.raidFilterButtons) do
        fbtn.label:SetText(PC:L(fbtn.labelKey))
        if fKey == filter then
            fbtn.activeBorder = C.VENOM
            fbtn.activeBg = C.BG_HOVER
            SetBorderColor(fbtn, C.VENOM)
            SetBgColor(fbtn, C.BG_HOVER)
            SetColor(fbtn.label, C.TOXIC)
        else
            fbtn.activeBorder = C.BORDER
            fbtn.activeBg = C.BG_BUTTON
            SetBorderColor(fbtn, C.BORDER)
            SetBgColor(fbtn, C.BG_BUTTON)
            SetColor(fbtn.label, C.TEXT_MUTED)
        end
    end

    local totalPendingMail = PC.Raid:GetTotalPendingMailItems()
    if totalPendingMail > 0 then
        self.raidClearMailBtn.label:SetText(PC:L("RAID_BTN_CLEAR_MAIL", totalPendingMail))
        self.raidClearMailBtn:Show()
    else
        self.raidClearMailBtn:Hide()
    end

    -- 3) Non-Stackable Conflict Error Banner & Dynamic Top Anchor for Column Headers
    self.raidColHeader:ClearAllPoints()
    if conflicts.hasConflicts then
        self.raidConflictBanner.text:SetText(PC:L("RAID_CONFLICT_BANNER", conflicts.summaryText))
        self.raidConflictBanner:Show()
        self.raidColHeader:SetPoint("TOPLEFT", self.raidConflictBanner, "BOTTOMLEFT", 0, -5)
    else
        self.raidConflictBanner:Hide()
        self.raidColHeader:SetPoint("TOPLEFT", self.raidBarControls, "BOTTOMLEFT", 0, -5)
    end

    self.raidColItem:SetText(PC:L("RAID_COL_ITEM"))
    self.raidColStock:SetText(PC:L("RAID_COL_STOCK"))
    self.raidColPrice:SetText(PC:L("RAID_COL_PRICE"))
    self.raidColAction:SetText(PC:L("RAID_COL_ACTION"))

    -- 4) Manual Confirmation Bar (shown when single or table refill is active)
    self.raidScrollContainer:ClearAllPoints()
    self.raidScrollContainer:SetPoint("TOPLEFT", self.raidColHeader, "BOTTOMLEFT", 0, -2)

    if ps.active and ps.itemID then
        local cb = self.raidConfirmBar
        cb:Show()
        self.raidScrollContainer:SetPoint("BOTTOMRIGHT", cb, "TOPRIGHT", 0, 5)

        local itemName = PC.Data:GetItemDisplayName(ps.itemID)
        cb.icon:SetTexture(PC.Data:GetItemIcon(ps.itemID))

        if ps.mode == "table" and #ps.queue > 1 then
            cb.title:SetText(PC:L("RAID_CONFIRM_TITLE_QUEUE", ps.index, #ps.queue, ps.buyQty, itemName))
            cb.skipBtn:Show()
            cb.buyConfirmBtn:ClearAllPoints()
            cb.buyConfirmBtn:SetPoint("RIGHT", cb.skipBtn, "LEFT", -4, 0)
        else
            cb.title:SetText(PC:L("RAID_CONFIRM_TITLE_SINGLE", ps.buyQty, itemName))
            cb.skipBtn:Hide()
            cb.buyConfirmBtn:ClearAllPoints()
            cb.buyConfirmBtn:SetPoint("RIGHT", cb.cancelBtn, "LEFT", -4, 0)
        end

        cb.skipBtn.label:SetText(PC:L("RAID_CONFIRM_BTN_SKIP"))
        cb.cancelBtn.label:SetText(PC:L("RAID_CONFIRM_BTN_CANCEL"))

        local buyBtn = cb.buyConfirmBtn
        if ps.step == "searching" or ps.step == "pricing" or ps.step == "confirming" then
            SetBorderColor(cb, C.AMBER)
            cb.sub:SetText(PC:L("RAID_CONFIRM_CHECKING"))
            SetColor(cb.sub, C.AMBER)
            buyBtn.label:SetText("...")
            buyBtn.isDisabled = true
            buyBtn.activeBorder = C.BORDER
            SetBorderColor(buyBtn, C.BORDER)
            SetColor(buyBtn.label, C.TEXT_DIM)
        elseif ps.step == "ready" then
            local totalMoney = PC.Raid:FormatMoney(ps.verifiedTotalPrice or 0)
            local unitMoney = PC.Raid:FormatMoney(ps.verifiedUnitPrice or 0)
            local enoughGold = (GetMoney and GetMoney() or 0) >= (ps.verifiedTotalPrice or 0)

            if not enoughGold then
                SetBorderColor(cb, C.RED)
                cb.sub:SetText(PC:L("RAID_ERR_NOT_ENOUGH_GOLD", ps.buyQty, itemName, totalMoney))
                SetColor(cb.sub, C.RED)
            elseif ps.isPartial then
                SetBorderColor(cb, C.AMBER)
                cb.sub:SetText(PC:L("RAID_CONFIRM_PARTIAL", totalMoney, ps.buyQty, ps.requestedQty))
                SetColor(cb.sub, C.AMBER)
            elseif ps.priceIncreased then
                SetBorderColor(cb, C.AMBER)
                cb.sub:SetText(PC:L("RAID_CONFIRM_PRICE", totalMoney, unitMoney) .. "  |cFFF59E0B(!)|r")
                SetColor(cb.sub, C.AMBER)
            else
                SetBorderColor(cb, C.VENOM)
                cb.sub:SetText(PC:L("RAID_CONFIRM_PRICE", totalMoney, unitMoney))
                SetColor(cb.sub, C.TOXIC)
            end

            buyBtn.label:SetText(PC:L("RAID_CONFIRM_BTN_BUY"))
            buyBtn.isDisabled = not enoughGold
            if enoughGold then
                buyBtn.activeBorder = C.VENOM
                SetBorderColor(buyBtn, C.VENOM)
                SetColor(buyBtn.label, C.TOXIC)
            else
                buyBtn.activeBorder = C.RED
                SetBorderColor(buyBtn, C.RED)
                SetColor(buyBtn.label, C.RED)
            end
        else
            -- "need_prepare" or "error"
            SetBorderColor(cb, ps.step == "error" and C.RED or C.AMBER)
            if ps.step == "error" then
                cb.sub:SetText(ps.errorMsg or PC:L("RAID_CONFIRM_CHECKING"))
                SetColor(cb.sub, C.RED)
            elseif ps.scanEstimatedTotal and ps.scanEstimatedTotal > 0 then
                cb.sub:SetText(PC:L("RAID_CONFIRM_LOCK_EST", PC.Raid:FormatMoney(ps.scanEstimatedTotal)))
                SetColor(cb.sub, C.AMBER)
            else
                cb.sub:SetText(PC:L("RAID_CONFIRM_LOCK_REQ"))
                SetColor(cb.sub, C.AMBER)
            end
            buyBtn.label:SetText(PC:L("RAID_CONFIRM_BTN_CHECK"))
            buyBtn.isDisabled = false
            buyBtn.activeBorder = C.AMBER
            SetBorderColor(buyBtn, C.AMBER)
            SetColor(buyBtn.label, C.AMBER)
        end
    else
        self.raidConfirmBar:Hide()
        self.raidScrollContainer:SetPoint("BOTTOMRIGHT", self.raidFooter, "TOPRIGHT", 0, 5)
    end

    -- 5) Populate Scrollable Consumables Table
    for _, hdr in ipairs(self.raidCatPool) do
        hdr:Hide()
    end
    if self.raidFlaskHint then
        self.raidFlaskHint:Hide()
    end

    local catPoolIdx = 0
    local rowPoolIdx = 0
    local y = -2
    local flaskRec = PC.Raid:GetRecommendedFlask()

    for _, cat in ipairs(PC.Data.RaidConsumCategories) do
        local visibleItems = {}
        for _, item in ipairs(cat.items) do
            local enabled, target = PC.Raid:GetItemConfig(item.itemID)
            local missing = PC.Raid:GetMissingCount(item.itemID)
            local showItem = true
            if filter == "selected" then
                showItem = enabled
            elseif filter == "missing" then
                showItem = enabled and (missing > 0)
            end
            if showItem then
                table.insert(visibleItems, item)
            end
        end

        if #visibleItems > 0 then
            catPoolIdx = catPoolIdx + 1
            local hdr = self:GetOrCreateRaidCategoryHeader(catPoolIdx)
            local catConflict = conflicts.byCategory[cat.key]
            hdr.catInfo = cat
            hdr.isConflict = (catConflict ~= nil)
            hdr:ClearAllPoints()
            hdr:SetPoint("TOPLEFT", self.raidScrollChild, "TOPLEFT", 2, y)
            hdr.title:SetText(PC:L("RAID_CAT_" .. cat.key))

            if catConflict then
                SetBorderColor(hdr, C.RED)
                SetBgColor(hdr, { 0.22, 0.05, 0.05, 0.96 })
                hdr.leftBar:SetColorTexture(C.RED[1], C.RED[2], C.RED[3], 1)
                SetColor(hdr.title, C.RED)
                hdr.badge:SetText(PC:L("RAID_BADGE_CONFLICT", #catConflict))
                SetColor(hdr.badge, C.RED)
            else
                SetBorderColor(hdr, C.BORDER)
                SetBgColor(hdr, { 0.065, 0.082, 0.094, 0.95 })
                hdr.leftBar:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 0.85)
                SetColor(hdr.title, C.TOXIC)
                if cat.stackable then
                    hdr.badge:SetText(PC:L("RAID_BADGE_STACK"))
                    SetColor(hdr.badge, C.TEXT_DIM)
                else
                    hdr.badge:SetText(PC:L("RAID_BADGE_NONSTACK"))
                    SetColor(hdr.badge, C.TEXT_MUTED)
                end
            end
            hdr:Show()
            y = y - (RAID_CAT_HEIGHT + RAID_ROW_GAP)

            for _, item in ipairs(visibleItems) do
                rowPoolIdx = rowPoolIdx + 1
                local row = self:GetOrCreateRaidItemRow(rowPoolIdx)
                local itemID = item.itemID
                local enabled, target = PC.Raid:GetItemConfig(itemID)
                local inBag = PC.Raid:GetBagCount(itemID)
                local pending = PC.Raid:GetPendingMailCount(itemID)
                local effective = inBag + pending
                local missing = PC.Raid:GetMissingCount(itemID)
                local isConflict = (conflicts.conflictingItems[itemID] ~= nil)
                local est = PC.Raid:EstimateItemCost(itemID, missing)

                if row.qtyInput and row.qtyInput:IsShown() and row.itemID ~= itemID then
                    row.qtyInput:CancelEdit()
                end
                row.itemID = itemID
                row.defaultStep = item.defaultStep or 5
                row.isConflict = isConflict
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", self.raidScrollChild, "TOPLEFT", 2, y)

                if isConflict then
                    row.baseBorder = C.RED
                    SetBorderColor(row, C.RED)
                    SetBgColor(row, { 0.18, 0.05, 0.05, 0.95 })
                else
                    row.baseBorder = C.BORDER
                    SetBorderColor(row, C.BORDER)
                    SetBgColor(row, enabled and { 0.085, 0.112, 0.098, 0.96 } or C.BG_PANEL)
                end

                -- Checkbox visual
                if enabled then
                    row.checkBtn.fill:Show()
                    if isConflict then
                        row.checkBtn.fill:SetColorTexture(C.RED[1], C.RED[2], C.RED[3], 1)
                        SetBorderColor(row.checkBtn, C.RED)
                    else
                        row.checkBtn.fill:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 1)
                        SetBorderColor(row.checkBtn, C.VENOM)
                    end
                else
                    row.checkBtn.fill:Hide()
                    SetBorderColor(row.checkBtn, C.BORDER)
                end

                -- Icon & Name
                row.icon:SetTexture(PC.Data:GetItemIcon(itemID, 134400))
                local displayName = PC.Data:GetItemDisplayName(itemID)
                if item.tagKey then
                    displayName = displayName .. " |cFF9CA3AF[" .. PC:L(item.tagKey) .. "]|r"
                end
                if flaskRec and itemID == flaskRec.itemID then
                    displayName = displayName .. " |cFF76FF03[" .. PC:L("RAID_FLASK_REC_TAG") .. "]|r"
                end
                row.nameText:SetText(displayName)
                if isConflict then
                    SetColor(row.nameText, C.RED)
                elseif enabled then
                    SetColor(row.nameText, C.TEXT_PRIMARY)
                else
                    SetColor(row.nameText, C.TEXT_MUTED)
                end

                -- Stock / Target display
                if pending > 0 then
                    row.qtyText:SetText(string.format("%d(+%d)/%d", inBag, pending, target))
                else
                    row.qtyText:SetText(string.format("%d / %d", inBag, target))
                end
                if target == 0 then
                    SetColor(row.qtyText, C.TEXT_DIM)
                elseif effective >= target then
                    SetColor(row.qtyText, C.TOXIC)
                else
                    SetColor(row.qtyText, C.AMBER)
                end

                -- Price Column
                if est.status == "bop" then
                    row.priceText:SetText(PC:L("RAID_STATUS_BOP"))
                    SetColor(row.priceText, C.TEXT_DIM)
                elseif target == 0 then
                    if est.unitPrice then
                        row.priceText:SetText(PC.Raid:FormatMoneyCompact(est.unitPrice))
                        SetColor(row.priceText, C.TEXT_DIM)
                    else
                        row.priceText:SetText("—")
                        SetColor(row.priceText, C.TEXT_DIM)
                    end
                elseif missing == 0 then
                    row.priceText:SetText(PC:L("RAID_STATUS_OK"))
                    SetColor(row.priceText, C.TOXIC)
                elseif est.status == "unscanned" then
                    row.priceText:SetText(PC:L("RAID_STATUS_UNSCANNED"))
                    SetColor(row.priceText, C.TEXT_MUTED)
                elseif est.status == "none" then
                    row.priceText:SetText(PC:L("RAID_STATUS_NONE"))
                    SetColor(row.priceText, C.RED)
                elseif est.status == "partial" then
                    row.priceText:SetText(PC.Raid:FormatMoneyCompact(est.totalCopper) .. "*")
                    SetColor(row.priceText, C.AMBER)
                else
                    row.priceText:SetText(PC.Raid:FormatMoneyCompact(est.totalCopper))
                    SetColor(row.priceText, C.TEXT_PRIMARY)
                end

                -- Per-item Refill button visual state
                local canRowRefill = ahOpen and (missing > 0) and (est.status ~= "bop") and (not isConflict)
                row.refillBtn.label:SetText(PC:L("RAID_BTN_REFILL_ROW"))
                if isConflict and missing > 0 then
                    row.refillBtn.activeBorder = C.RED
                    SetBorderColor(row.refillBtn, C.RED)
                    SetColor(row.refillBtn.label, C.RED)
                elseif canRowRefill then
                    row.refillBtn.activeBorder = C.VENOM
                    SetBorderColor(row.refillBtn, C.VENOM)
                    SetColor(row.refillBtn.label, C.TOXIC)
                else
                    row.refillBtn.activeBorder = C.BORDER
                    SetBorderColor(row.refillBtn, C.BORDER)
                    SetColor(row.refillBtn.label, C.TEXT_DIM)
                end

                row:Show()
                y = y - (RAID_ROW_HEIGHT + RAID_ROW_GAP)
            end

            if cat.key == "flask" and self.raidFlaskHint then
                self.raidFlaskHint:ClearAllPoints()
                self.raidFlaskHint:SetPoint("TOPLEFT", self.raidScrollChild, "TOPLEFT", 2, y)

                if flaskRec then
                    local hitHex = flaskRec.hitCapped and C.HEX_TOXIC or C.HEX_AMBER
                    local expHex = flaskRec.expCapped and C.HEX_TOXIC or C.HEX_AMBER
                    local hitStr = string.format("%s%.1f%%/8%%|r", hitHex, flaskRec.hitPct)
                    local expStr = string.format("%s%.1f%%/6.5%%|r", expHex, flaskRec.expPct)
                    local recStr = C.HEX_VENOM .. flaskRec.shortName .. C.HEX_RESET

                    if flaskRec.hasExpAPI then
                        self.raidFlaskHint.line1:SetText(PC:L("RAID_FLASK_REC_LINE", hitStr, expStr, recStr))
                    else
                        self.raidFlaskHint.line1:SetText(PC:L("RAID_FLASK_REC_NOEXP", hitStr, recStr))
                    end
                else
                    self.raidFlaskHint.line1:SetText(PC:L("RAID_FLASK_HINT_L1"))
                end

                self.raidFlaskHint.line2:SetText(PC:L("RAID_FLASK_HINT_L2"))
                self.raidFlaskHint.applyBtn.label:SetText(PC:L("RAID_FLASK_BTN_APPLY"))
                self.raidFlaskHint:Show()
                y = y - (36 + RAID_ROW_GAP)
            end

            y = y - 4
        end
    end

    for i = rowPoolIdx + 1, #self.raidRowPool do
        local unusedRow = self.raidRowPool[i]
        if unusedRow then
            if unusedRow.qtyInput and unusedRow.qtyInput:IsShown() then
                unusedRow.qtyInput:CancelEdit()
            end
            unusedRow:Hide()
        end
    end

    local totalContentHeight = math.max(1, math.abs(y) + 4)
    self.raidScrollChild:SetHeight(totalContentHeight)

    local viewportHeight = self.raidScrollFrame:GetHeight()
    if not viewportHeight or viewportHeight < 50 then
        viewportHeight = 330
    end
    local maxScroll = math.max(0, totalContentHeight - viewportHeight)
    self.raidScrollBar:SetMinMaxValues(0, maxScroll)
    local curScroll = self.raidScrollBar:GetValue() or 0
    if curScroll > maxScroll then
        self.raidScrollBar:SetValue(maxScroll)
    end
    if maxScroll <= 0 then
        self.raidScrollBar.thumb:Hide()
    else
        self.raidScrollBar.thumb:Show()
    end

    -- 6) Footer Summary & Total AH Refill Cost
    if summary.selectedCount == 0 then
        self.raidSummaryLine1:SetText(PC:L("RAID_SUMMARY_NONE_SEL"))
        SetColor(self.raidSummaryLine1, C.TEXT_MUTED)
        self.raidSummaryLine2:SetText(PC:L("RAID_TOTAL_COST_NA"))
        SetColor(self.raidSummaryLine2, C.TEXT_DIM)
    elseif summary.missingItemsCount == 0 then
        self.raidSummaryLine1:SetText(PC:L("RAID_SUMMARY_ALL_OK"))
        SetColor(self.raidSummaryLine1, C.TOXIC)
        self.raidSummaryLine2:SetText(PC:L("RAID_TOTAL_COST", PC.Raid:FormatMoney(0)))
        SetColor(self.raidSummaryLine2, C.TOXIC)
    else
        self.raidSummaryLine1:SetText(PC:L("RAID_SUMMARY_MISSING", summary.missingItemsCount, summary.missingUnitsCount))
        SetColor(self.raidSummaryLine1, C.TEXT_PRIMARY)

        local costStr = PC:L("RAID_TOTAL_COST", PC.Raid:FormatMoney(summary.totalCopper))
        local notes = {}
        if summary.unscannedMissingCount > 0 then
            table.insert(notes, PC:L("RAID_TOTAL_UNSCANNED", summary.unscannedMissingCount))
        end
        if summary.unavailableMissingCount > 0 then
            table.insert(notes, PC:L("RAID_TOTAL_UNAVAIL", summary.unavailableMissingCount))
        end
        if summary.partialMissingCount > 0 then
            table.insert(notes, PC:L("RAID_TOTAL_PARTIAL"))
        end

        local playerGold = GetMoney and GetMoney() or 0
        local lowGold = (summary.totalCopper > 0) and (playerGold < summary.totalCopper)
        if lowGold then
            table.insert(notes, PC:L("RAID_TOTAL_LOW_GOLD"))
        end

        if #notes > 0 then
            costStr = costStr .. "  |cFFF59E0B" .. table.concat(notes, " ") .. "|r"
        end
        self.raidSummaryLine2:SetText(costStr)
        if lowGold then
            SetColor(self.raidSummaryLine2, C.RED)
        elseif summary.unscannedMissingCount > 0 or summary.partialMissingCount > 0 or summary.unavailableMissingCount > 0 then
            SetColor(self.raidSummaryLine2, C.AMBER)
        else
            SetColor(self.raidSummaryLine2, C.TOXIC)
        end
    end

    -- Scan AH button
    if PC.Raid.scanState.active then
        self.raidScanBtn.label:SetText(PC:L("RAID_BTN_SCANNING", PC.Raid.scanState.done, PC.Raid.scanState.total))
        self.raidScanBtn.activeBorder = C.AMBER
        SetBorderColor(self.raidScanBtn, C.AMBER)
        SetColor(self.raidScanBtn.label, C.AMBER)
    else
        self.raidScanBtn.label:SetText(PC:L("RAID_BTN_SCAN"))
        if ahOpen then
            self.raidScanBtn.activeBorder = C.VENOM
            SetBorderColor(self.raidScanBtn, C.VENOM)
            SetColor(self.raidScanBtn.label, C.TOXIC)
        else
            self.raidScanBtn.activeBorder = C.BORDER
            SetBorderColor(self.raidScanBtn, C.BORDER)
            SetColor(self.raidScanBtn.label, C.TEXT_DIM)
        end
    end

    -- Refill Table button
    if summary.purchasableMissingCount > 0 then
        self.raidRefillTableBtn.label:SetText(PC:L("RAID_BTN_REFILL_TABLE_COUNT", summary.purchasableMissingCount))
    else
        self.raidRefillTableBtn.label:SetText(PC:L("RAID_BTN_REFILL_TABLE"))
    end

    if conflicts.hasConflicts then
        self.raidRefillTableBtn.activeBorder = C.RED
        SetBorderColor(self.raidRefillTableBtn, C.RED)
        SetColor(self.raidRefillTableBtn.label, C.RED)
    elseif ahOpen and summary.purchasableMissingCount > 0 then
        self.raidRefillTableBtn.activeBorder = C.VENOM
        SetBorderColor(self.raidRefillTableBtn, C.VENOM)
        SetColor(self.raidRefillTableBtn.label, C.TOXIC)
    else
        self.raidRefillTableBtn.activeBorder = C.BORDER
        SetBorderColor(self.raidRefillTableBtn, C.BORDER)
        SetColor(self.raidRefillTableBtn.label, C.TEXT_DIM)
    end
end

function UI:OpenRaidTab()
    if InCombatLockdown() then
        PC:Print(PC:L("MSG_IN_COMBAT"))
        return
    end
    self:SetActiveTab("raid")
    self:SetStockDrawerOpen(true)
end

function UI:OpenForAuctionHouse()
    if InCombatLockdown() then
        return
    end
    if PC.db and PC.db.openAtAH == false then
        self:UpdateRaidTab()
        return
    end
    local wasAlreadyOpen = self.stockDrawer and self.stockDrawer:IsShown()
    self.openedByAH = not wasAlreadyOpen
    self:SetActiveTab("raid")
    self:SetStockDrawerOpen(true)
end

function UI:OnAuctionHouseClosed()
    if self.openedByAH and not InCombatLockdown() then
        self.openedByAH = false
        self:SetStockDrawerOpen(false)
        return
    end
    self.openedByAH = false
    self:UpdateRaidTab()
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
        if PC.Raid and PC.Raid:IsAHOpen() and not self.openedByVendor and self.activeTab ~= "raid" then
            self:SetActiveTab("raid", true)
        end
        self:UpdateStockDrawer()
        if self.activeTab == "raid" then
            self:UpdateRaidTab()
        end
        self.stockDrawer:Show()
        if self.activeTab == "raid" and PC.Raid and PC.Raid.MaybeAutoScan then
            PC.Raid:MaybeAutoScan(0.15)
        end
    else
        self.stockDrawer:Hide()
    end
    if self.UpdateRaidBarLayout and not InCombatLockdown() then
        self:UpdateRaidBarLayout()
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
    self:SetActiveTab("poisons")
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

-- =========================================================================
-- 2C. Floating 1-Click Raid Consumables & Explosives Bar (Combat-Safe)
-- =========================================================================
local RAIDBAR_BTN_SIZE = 34
local RAIDBAR_GAP = 4
local RAIDBAR_PAD = 5
local RAIDBAR_WARN_SECONDS = 180

local RAIDBAR_BUFF_CATS = {
    agility = true,
    strength = true,
    ap = true,
    flask = true,
    food = true,
    add_food = true,
    stamina = true,
}

local function FormatShortBuffTime(sec)
    if not sec or sec <= 0 then
        return ""
    elseif sec < 60 then
        return string.format("%ds", math.ceil(sec))
    elseif sec < 3600 then
        return string.format("%dm", math.ceil(sec / 60))
    else
        return string.format("%dh", math.ceil(sec / 3600))
    end
end

local function ScanPlayerBuffs()
    local bySpellID = {}
    local byName = {}
    local wellFedSec = nil
    local now = GetTime()

    local function RecordAura(name, expirationTime, spellID)
        if not name then
            return
        end
        local rem = (expirationTime and expirationTime > 0) and math.max(0, expirationTime - now) or 99999
        if spellID then
            bySpellID[spellID] = rem
        end
        local lower = string.lower(name)
        byName[lower] = rem
        if string.find(lower, "well fed", 1, true) or string.find(lower, "bien nourri", 1, true) then
            if not wellFedSec or rem > wellFedSec then
                wellFedSec = rem
            end
        end
    end

    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local i = 1
        while true do
            local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
            if not aura then
                break
            end
            RecordAura(aura.name, aura.expirationTime, aura.spellId)
            i = i + 1
        end
    elseif UnitBuff then
        local i = 1
        while true do
            local name, _, _, _, _, expirationTime, _, _, _, spellID = UnitBuff("player", i)
            if not name then
                break
            end
            RecordAura(name, expirationTime, spellID)
            i = i + 1
        end
    end

    return bySpellID, byName, wellFedSec
end

function UI:UpdateRaidBarControls()
    if self.raidBarShowRow then
        self.raidBarShowRow.label:SetText(PC:L("RAIDBAR_SHOW_LABEL"))
        self.raidBarShowRow:SetCheckedVisual(not (PC.db and PC.db.raidBarShown == false))
    end
    if self.raidBarLockRow then
        self.raidBarLockRow.label:SetText(PC:L("RAIDBAR_LOCK_LABEL"))
        self.raidBarLockRow:SetCheckedVisual(PC.db and PC.db.raidBarLocked == true)
    end
    if self.raidBarColsLabel then
        self.raidBarColsLabel:SetText(PC:L("RAIDBAR_COLS_LABEL"))
    end
    if self.raidBarColsVal then
        self.raidBarColsVal:SetText(tostring(PC:GetRaidBarPerRow()))
    end
    if self.raidBarScaleLabel then
        self.raidBarScaleLabel:SetText(PC:L("RAIDBAR_SCALE_LABEL"))
    end
    if self.raidBarScaleVal then
        self.raidBarScaleVal:SetText(string.format("%d%%", math.floor((PC:GetRaidBarScale() * 100) + 0.5)))
    end
end

function UI:CreateRaidBar()
    local bar = CreateFrame("Frame", "PoisonCraftRaidBar", UIParent, "BackdropTemplate")
    bar:SetSize(180, 44)
    bar:SetFrameStrata("MEDIUM")
    bar:SetFrameLevel(20)
    bar:SetClampedToScreen(true)
    bar:SetMovable(true)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    ApplyBackdrop(bar, { C.BG_MAIN[1], C.BG_MAIN[2], C.BG_MAIN[3], 0.88 }, C.BORDER)
    bar:Hide()

    local function StartBarDrag()
        if not InCombatLockdown() and not (PC.db and PC.db.raidBarLocked) then
            bar:StartMoving()
        end
    end

    local function StopBarDrag()
        bar:StopMovingOrSizing()
        local point, _, relativePoint, x, y = bar:GetPoint(1)
        if PC.db then
            PC.db.raidBarPos = {
                point = point or "CENTER",
                relativePoint = relativePoint or "CENTER",
                x = math.floor((x or 0) + 0.5),
                y = math.floor((y or 0) + 0.5),
            }
        end
    end

    bar:SetScript("OnDragStart", StartBarDrag)
    bar:SetScript("OnDragStop", StopBarDrag)

    -- 2px Electric Lime accent strip (re-anchored left or top depending on layout)
    local accent = bar:CreateTexture(nil, "OVERLAY")
    accent:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 1)
    bar.accent = accent

    -- Slim logo handle: Left-Click opens Raid tab | Right-Click locks | Drag moves | Shift+Wheel resizes
    local handle = CreateFrame("Button", "PoisonCraftRaidBarHandle", bar, "BackdropTemplate")
    handle:SetSize(16, 36)
    handle:SetFrameLevel(22)
    ApplyBackdrop(handle, C.BG_PANEL, C.BORDER)
    handle:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    handle:RegisterForDrag("LeftButton")
    handle:EnableMouseWheel(true)

    local handleHover = handle:CreateTexture(nil, "HIGHLIGHT")
    handleHover:SetColorTexture(1, 1, 1, 0.12)
    handleHover:SetPoint("TOPLEFT", handle, "TOPLEFT", 1, -1)
    handleHover:SetPoint("BOTTOMRIGHT", handle, "BOTTOMRIGHT", -1, 1)

    local handleIcon = handle:CreateTexture(nil, "ARTWORK")
    handleIcon:SetSize(13, 13)
    handleIcon:SetPoint("CENTER", 0, 0)
    handleIcon:SetTexture(LOGO_TEXTURE)
    handleIcon:SetTexCoord(0, 1, 0, 1)

    handle:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "RightButton" then
            PC:ToggleRaidBarLock()
        else
            UI:OpenRaidTab()
        end
    end)
    handle:SetScript("OnDragStart", StartBarDrag)
    handle:SetScript("OnDragStop", StopBarDrag)
    handle:SetScript("OnMouseWheel", function(_, delta)
        if not IsShiftKeyDown() then
            return
        end
        if InCombatLockdown() then
            PC:Print(PC:L("MSG_IN_COMBAT"))
            return
        end
        PC:SetRaidBarScale(PC:GetRaidBarScale() + (delta > 0 and PC.HUD_SCALE_STEP or -PC.HUD_SCALE_STEP), true)
    end)
    handle:SetScript("OnEnter", function(self)
        SetBorderColor(self, C.VENOM)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(C.HEX_TEXT .. "Poison" .. C.HEX_TOXIC .. "Craft" .. C.HEX_RESET .. " — " .. PC:L("RAIDBAR_TITLE"))
        GameTooltip:AddLine(PC:L("RAIDBAR_HANDLE_CLICK"), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
        GameTooltip:AddLine(PC:L("RAIDBAR_HANDLE_RIGHT"), C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
        if PC.db and PC.db.raidBarLocked then
            GameTooltip:AddLine(PC:L("RAIDBAR_HANDLE_LOCKED"), C.AMBER[1], C.AMBER[2], C.AMBER[3])
        else
            GameTooltip:AddLine(PC:L("RAIDBAR_HANDLE_DRAG"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        end
        GameTooltip:AddLine(PC:L("RAIDBAR_HANDLE_WHEEL"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        GameTooltip:Show()
    end)
    handle:SetScript("OnLeave", function(self)
        SetBorderColor(self, C.BORDER)
        GameTooltip:Hide()
    end)
    bar.handle = handle

    -- Compact empty-state helper button (only visible when Raid tab is open & 0 items checked)
    local emptyBtn = CreateDarkButton(bar, 134, 22, PC:L("RAIDBAR_EMPTY_BTN"), 10)
    emptyBtn:SetPoint("LEFT", handle, "RIGHT", 5, 0)
    SetColor(emptyBtn.label, C.TEXT_MUTED)
    emptyBtn:SetScript("OnClick", function()
        UI:OpenRaidTab()
    end)
    emptyBtn:Hide()
    bar.emptyBtn = emptyBtn

    -- Lightweight 1s buff timer refresh while the Raid Bar is visible
    bar.elapsed = 0
    bar:SetScript("OnUpdate", function(self, dt)
        self.elapsed = self.elapsed + dt
        if self.elapsed >= 1.0 then
            self.elapsed = 0
            UI:UpdateRaidBarVisuals()
        end
    end)

    self.raidBar = bar
    self.raidBarButtons = {}
    self.raidBarVisibleItems = {}
    self.pendingRaidBarUpdate = false
    self.raidBarDragSource = nil
    self.raidBarDragTarget = nil

    -- Floating ghost icon shown while drag-reordering Raid Bar icons
    local ghost = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    ghost:SetSize(RAIDBAR_BTN_SIZE, RAIDBAR_BTN_SIZE)
    ghost:SetFrameStrata("TOOLTIP")
    ghost:SetAlpha(0.85)
    ghost:EnableMouse(false)
    ApplyBackdrop(ghost, C.BG_PANEL, C.VENOM)
    local ghostIcon = ghost:CreateTexture(nil, "ARTWORK")
    ghostIcon:SetPoint("TOPLEFT", ghost, "TOPLEFT", 2, -2)
    ghostIcon:SetPoint("BOTTOMRIGHT", ghost, "BOTTOMRIGHT", -2, 2)
    ghostIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ghost.icon = ghostIcon
    ghost:Hide()

    ghost:SetScript("OnUpdate", function(self)
        if not UI.raidBarDragSource or InCombatLockdown() then
            UI:CancelRaidBarIconDrag()
            return
        end
        local cx, cy = GetCursorPosition()
        local gs = self:GetEffectiveScale()
        if gs and gs > 0 then
            self:ClearAllPoints()
            self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx / gs, cy / gs)
        end

        local hoveredBtn = nil
        for _, btn in ipairs(UI.raidBarButtons) do
            if btn:IsShown() and btn.itemID then
                local bs = btn:GetEffectiveScale()
                if bs and bs > 0 then
                    local bx, by = cx / bs, cy / bs
                    local l, r, b, t = btn:GetLeft(), btn:GetRight(), btn:GetBottom(), btn:GetTop()
                    if l and r and b and t and bx >= l and bx <= r and by >= b and by <= t then
                        hoveredBtn = btn
                        break
                    end
                end
            end
        end

        if UI.raidBarDragTarget ~= hoveredBtn then
            if UI.raidBarDragTarget and UI.raidBarDragTarget.dropHighlight then
                UI.raidBarDragTarget.dropHighlight:Hide()
            end
            UI.raidBarDragTarget = hoveredBtn
            if hoveredBtn and hoveredBtn ~= UI.raidBarDragSource and hoveredBtn.dropHighlight then
                hoveredBtn.dropHighlight:Show()
            end
        end
    end)
    self.raidBarDragGhost = ghost

    PC:RegisterEventHandler("PLAYER_ENTERING_WORLD", function()
        self:UpdateRaidBarLayout()
    end)
    PC:RegisterEventHandler("BAG_UPDATE_DELAYED", function()
        self:UpdateRaidBarVisuals()
        self:UpdateRaidBarCooldowns()
    end)
    PC:RegisterEventHandler("BAG_UPDATE_COOLDOWN", function()
        self:UpdateRaidBarCooldowns()
    end)
    PC:RegisterEventHandler("SPELL_UPDATE_COOLDOWN", function()
        self:UpdateRaidBarCooldowns()
    end)
    PC:RegisterEventHandler("UNIT_AURA", function(_, unit)
        if unit == "player" then
            self:UpdateRaidBarVisuals()
        end
    end)
    PC:RegisterEventHandler("PLAYER_REGEN_DISABLED", function()
        self:CancelRaidBarIconDrag()
    end)
    PC:RegisterEventHandler("PLAYER_REGEN_ENABLED", function()
        if self.pendingRaidBarUpdate then
            self.pendingRaidBarUpdate = false
            self:UpdateRaidBarLayout()
        end
    end)
end

function UI:CancelRaidBarIconDrag()
    if self.raidBarDragSource then
        self.raidBarDragSource:SetAlpha(1.0)
        self.raidBarDragSource = nil
    end
    if self.raidBarDragTarget and self.raidBarDragTarget.dropHighlight then
        self.raidBarDragTarget.dropHighlight:Hide()
    end
    self.raidBarDragTarget = nil
    if self.raidBarDragGhost then
        self.raidBarDragGhost:Hide()
    end
end

function UI:MoveRaidBarItem(srcItemID, dstItemID)
    if not srcItemID or not dstItemID or srcItemID == dstItemID or not PC.charDB then
        return
    end
    -- Build current ordered itemID list from visible items
    local order = {}
    local seen = {}
    for _, item in ipairs(self.raidBarVisibleItems or {}) do
        if item.itemID and not seen[item.itemID] then
            seen[item.itemID] = true
            table.insert(order, item.itemID)
        end
    end

    local srcIdx, dstIdx = nil, nil
    for i, id in ipairs(order) do
        if id == srcItemID then
            srcIdx = i
        elseif id == dstItemID then
            dstIdx = i
        end
    end
    if not srcIdx or not dstIdx then
        return
    end

    table.remove(order, srcIdx)
    table.insert(order, dstIdx, srcItemID)

    -- Preserve any currently unchecked items that had custom positions at the end
    local saved = PC.charDB.raidBarOrder
    if type(saved) == "table" then
        for _, id in ipairs(saved) do
            if not seen[id] then
                seen[id] = true
                table.insert(order, id)
            end
        end
    end

    PC.charDB.raidBarOrder = order
    self:UpdateRaidBarLayout()
end

function UI:GetOrCreateRaidBarButton(index)
    local btn = self.raidBarButtons[index]
    if btn then
        return btn
    end

    btn = CreateFrame(
        "Button",
        "PoisonCraftRaidBtn_" .. index,
        self.raidBar,
        "SecureActionButtonTemplate, BackdropTemplate"
    )
    btn:SetSize(RAIDBAR_BTN_SIZE, RAIDBAR_BTN_SIZE)
    btn:SetFrameLevel(22)
    btn:RegisterForClicks("LeftButtonUp")
    btn:RegisterForDrag("RightButton", "LeftButton")
    ApplyBackdrop(btn, C.BG_PANEL, C.BORDER)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn.icon = icon

    local hoverTex = btn:CreateTexture(nil, "HIGHLIGHT")
    hoverTex:SetColorTexture(1, 1, 1, 0.16)
    hoverTex:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    hoverTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)

    local dropHighlight = btn:CreateTexture(nil, "OVERLAY")
    dropHighlight:SetColorTexture(C.VENOM[1], C.VENOM[2], C.VENOM[3], 0.35)
    dropHighlight:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    dropHighlight:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    dropHighlight:Hide()
    btn.dropHighlight = dropHighlight

    btn:SetScript("OnDragStart", function(self, mouseButton)
        if InCombatLockdown() or (PC.db and PC.db.raidBarLocked) or not self.itemID then
            return
        end
        if mouseButton ~= "RightButton" and not IsShiftKeyDown() then
            return
        end
        UI.raidBarDragSource = self
        UI.raidBarDragTarget = nil
        self:SetAlpha(0.35)
        if UI.raidBarDragGhost then
            UI.raidBarDragGhost.icon:SetTexture(PC.Data:GetItemIcon(self.itemID, 134400))
            UI.raidBarDragGhost:SetScale(PC:GetRaidBarScale())
            UI.raidBarDragGhost:Show()
        end
        GameTooltip:Hide()
    end)

    btn:SetScript("OnDragStop", function(self)
        if UI.raidBarDragSource ~= self then
            return
        end
        local srcID = self.itemID
        local dstID = UI.raidBarDragTarget and UI.raidBarDragTarget.itemID or nil
        UI:CancelRaidBarIconDrag()
        if srcID and dstID and srcID ~= dstID and not InCombatLockdown() then
            UI:MoveRaidBarItem(srcID, dstID)
        end
    end)

    local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
    cd:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
    cd:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
    if cd.SetDrawEdge then
        cd:SetDrawEdge(false)
    end
    btn.cd = cd

    -- High-visibility 2px pulsing alert border + subtle tint for missing / expiring raid buffs
    local alertFrame = CreateFrame("Frame", nil, btn, "BackdropTemplate")
    alertFrame:SetAllPoints(btn)
    alertFrame:SetFrameLevel(btn:GetFrameLevel() + 1)
    alertFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        edgeSize = 2,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    alertFrame:Hide()

    local alertAnim = alertFrame:CreateAnimationGroup()
    alertAnim:SetLooping("BOUNCE")
    local alphaAnim = alertAnim:CreateAnimation("Alpha")
    alphaAnim:SetFromAlpha(0.35)
    alphaAnim:SetToAlpha(1.0)
    alphaAnim:SetDuration(0.65)
    alphaAnim:SetSmoothing("IN_OUT")
    btn.alertFrame = alertFrame
    btn.alertAnim = alertAnim

    -- Keep text overlay above the pulsing alert border so timer / OFF / count stay razor-sharp
    local textLayer = CreateFrame("Frame", nil, btn)
    textLayer:SetAllPoints(btn)
    textLayer:SetFrameLevel(btn:GetFrameLevel() + 2)

    local timerBg = textLayer:CreateTexture(nil, "ARTWORK")
    timerBg:SetColorTexture(0.043, 0.051, 0.059, 0.80)
    timerBg:SetPoint("TOPLEFT", textLayer, "TOPLEFT", 2, -2)
    timerBg:SetPoint("TOPRIGHT", textLayer, "TOPRIGHT", -2, -2)
    timerBg:SetHeight(11)
    timerBg:Hide()
    btn.timerBg = timerBg

    local timerText = textLayer:CreateFontString(nil, "OVERLAY")
    timerText:SetFont(STANDARD_TEXT_FONT, 8, "OUTLINE")
    timerText:SetPoint("CENTER", timerBg, "CENTER", 0, 0)
    timerText:SetJustifyH("CENTER")
    SetColor(timerText, C.TOXIC)
    btn.timerText = timerText

    local countText = textLayer:CreateFontString(nil, "OVERLAY")
    countText:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    countText:SetPoint("BOTTOMRIGHT", textLayer, "BOTTOMRIGHT", -2, 2)
    countText:SetJustifyH("RIGHT")
    SetColor(countText, C.TEXT_PRIMARY)
    btn.countText = countText

    btn:SetScript("OnEnter", function(self)
        if not self.itemID then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local okSet = pcall(GameTooltip.SetItemByID, GameTooltip, self.itemID)
        if not okSet or GameTooltip:NumLines() == 0 then
            GameTooltip:SetText(PC.Data:GetItemDisplayName(self.itemID), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
        end
        GameTooltip:AddLine(" ")
        local cnt = PC.GetItemCount(self.itemID, false, false) or 0
        if self.activeBuffSec and self.activeBuffSec > 0 then
            local remStr = (self.activeBuffSec >= 90000) and "OK" or FormatShortBuffTime(self.activeBuffSec)
            GameTooltip:AddLine(PC:L("RAIDBAR_TIP_BUFF_ON", remStr), C.TOXIC[1], C.TOXIC[2], C.TOXIC[3])
        elseif RAIDBAR_BUFF_CATS[self.categoryKey] then
            GameTooltip:AddLine(PC:L("RAIDBAR_TIP_BUFF_OFF"), C.AMBER[1], C.AMBER[2], C.AMBER[3])
        end
        if cnt == 0 then
            GameTooltip:AddLine(PC:L("RAIDBAR_TIP_EMPTY"), C.RED[1], C.RED[2], C.RED[3])
        else
            GameTooltip:AddLine(PC:L("STONE_STOCK", cnt), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
            GameTooltip:AddLine(PC:L("RAIDBAR_TIP_USE"), C.VENOM[1], C.VENOM[2], C.VENOM[3])
        end
        if not (PC.db and PC.db.raidBarLocked) then
            GameTooltip:AddLine(PC:L("RAIDBAR_TIP_REORDER"), C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    self.raidBarButtons[index] = btn
    return btn
end

function UI:ApplyRaidBarScale(scale, preserveCenter)
    if not self.raidBar or InCombatLockdown() then
        return
    end

    local newScale = math.max(PC.HUD_SCALE_MIN, math.min(PC.HUD_SCALE_MAX, scale or PC:GetRaidBarScale()))
    local oldScale = self.raidBar:GetScale() or 1

    if preserveCenter and math.abs(newScale - oldScale) > 0.0001 then
        local cx, cy = self.raidBar:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if cx and cy and ux and uy then
            local dxUI = (cx * oldScale) - ux
            local dyUI = (cy * oldScale) - uy
            local newX = math.floor(((dxUI / newScale) * 100) + 0.5) / 100
            local newY = math.floor(((dyUI / newScale) * 100) + 0.5) / 100

            self.raidBar:SetScale(newScale)
            self.raidBar:ClearAllPoints()
            self.raidBar:SetPoint("CENTER", UIParent, "CENTER", newX, newY)

            if PC.db then
                PC.db.raidBarPos = {
                    point = "CENTER",
                    relativePoint = "CENTER",
                    x = newX,
                    y = newY,
                }
            end
            return
        end
    end

    self.raidBar:SetScale(newScale)
end

function UI:UpdateRaidBarCooldowns()
    if not self.raidBar or not self.raidBar:IsShown() or not self.raidBarButtons then
        return
    end
    for _, btn in ipairs(self.raidBarButtons) do
        if btn:IsShown() and btn.itemID and btn.cd and PC.GetItemCooldown then
            local start, duration, enable = PC.GetItemCooldown(btn.itemID)
            if start and duration and duration > 0 and enable == 1 then
                if CooldownFrame_Set then
                    CooldownFrame_Set(btn.cd, start, duration, enable)
                else
                    btn.cd:SetCooldown(start, duration)
                end
            else
                if btn.cd.Clear then
                    btn.cd:Clear()
                else
                    btn.cd:SetCooldown(0, 0)
                end
            end
        end
    end
end

function UI:UpdateRaidBarVisuals()
    if not self.raidBar or not self.raidBar:IsShown() or not self.raidBarButtons then
        return
    end
    local bySpellID, byName, wellFedSec = ScanPlayerBuffs()

    for _, btn in ipairs(self.raidBarButtons) do
        if btn:IsShown() and btn.itemID then
            local count = PC.GetItemCount(btn.itemID, false, false) or 0
            btn.countText:SetText(tostring(count))

            -- Refresh icon in case item cache finished loading
            btn.icon:SetTexture(PC.Data:GetItemIcon(btn.itemID, 134400))

            local buffSec = nil
            if PC.GetItemSpell then
                local spName, spID = PC.GetItemSpell(btn.itemID)
                if spID and bySpellID[spID] then
                    buffSec = bySpellID[spID]
                elseif spName and byName[string.lower(spName)] then
                    buffSec = byName[string.lower(spName)]
                end
            end
            if not buffSec and btn.categoryKey == "food" and wellFedSec then
                buffSec = wellFedSec
            end
            btn.activeBuffSec = buffSec

            if count == 0 then
                btn.icon:SetDesaturated(true)
                btn.icon:SetAlpha(0.32)
                SetColor(btn.countText, C.RED)
            else
                btn.icon:SetDesaturated(false)
                btn.icon:SetAlpha(1.0)
                SetColor(btn.countText, C.TEXT_PRIMARY)
            end

            local function SetAlertVisual(active, color, bgAlpha)
                if not btn.alertFrame then
                    return
                end
                if active then
                    btn.alertFrame:SetBackdropColor(color[1], color[2], color[3], bgAlpha or 0.22)
                    btn.alertFrame:SetBackdropBorderColor(color[1], color[2], color[3], 1)
                    btn.alertFrame:Show()
                    if btn.alertAnim and not btn.alertAnim:IsPlaying() then
                        btn.alertAnim:Play()
                    end
                else
                    if btn.alertAnim and btn.alertAnim:IsPlaying() then
                        btn.alertAnim:Stop()
                    end
                    btn.alertFrame:Hide()
                end
            end

            if buffSec and buffSec > 0 then
                local low = (buffSec <= RAIDBAR_WARN_SECONDS)
                local tStr = (buffSec >= 90000) and "" or FormatShortBuffTime(buffSec)
                btn.timerText:SetText(tStr)
                if btn.timerBg then
                    if tStr ~= "" then
                        btn.timerBg:Show()
                    else
                        btn.timerBg:Hide()
                    end
                end
                SetColor(btn.timerText, low and C.AMBER or C.TOXIC)
                SetBorderColor(btn, low and C.AMBER or C.VENOM)
                SetAlertVisual(low, C.AMBER, 0.16)
            else
                if count == 0 then
                    btn.timerText:SetText("")
                    if btn.timerBg then
                        btn.timerBg:Hide()
                    end
                    SetBorderColor(btn, C.RED)
                    SetAlertVisual(false)
                elseif RAIDBAR_BUFF_CATS[btn.categoryKey] then
                    -- Missing pre-pull raid buff: unmistakable pulsing red 2px frame + tint + OFF badge!
                    btn.icon:SetAlpha(0.72)
                    btn.timerText:SetText("OFF")
                    if btn.timerBg then
                        btn.timerBg:Show()
                    end
                    SetColor(btn.timerText, C.RED)
                    SetBorderColor(btn, C.RED)
                    SetAlertVisual(true, C.RED, 0.24)
                else
                    btn.timerText:SetText("")
                    if btn.timerBg then
                        btn.timerBg:Hide()
                    end
                    SetBorderColor(btn, C.BORDER)
                    SetAlertVisual(false)
                end
            end
        end
    end
end

function UI:UpdateRaidBarLayout()
    if not self.raidBar then
        return
    end
    if InCombatLockdown() then
        self.pendingRaidBarUpdate = true
        self:UpdateRaidBarVisuals()
        self:UpdateRaidBarCooldowns()
        return
    end

    self.pendingRaidBarUpdate = false

    local bar = self.raidBar
    if PC.db and PC.db.raidBarShown == false then
        bar:Hide()
        return
    end

    -- Gather enabled Raid consumables & explosives (exclude stones already on MH/OH mini-bar)
    -- Respect per-character custom icon order saved in PoisonCraftCharDB.raidBarOrder
    local enabledByID = {}
    if PC.Raid and PC.Data and PC.Data.RaidConsumList then
        for _, item in ipairs(PC.Data.RaidConsumList) do
            if item.categoryKey ~= "stones" then
                local enabled = PC.Raid:GetItemConfig(item.itemID)
                if enabled then
                    enabledByID[item.itemID] = item
                end
            end
        end
    end

    local items = {}
    local added = {}
    local savedOrder = PC.charDB and PC.charDB.raidBarOrder
    if type(savedOrder) == "table" then
        for _, id in ipairs(savedOrder) do
            if enabledByID[id] and not added[id] then
                added[id] = true
                table.insert(items, enabledByID[id])
            end
        end
    end
    if PC.Data and PC.Data.RaidConsumList then
        for _, item in ipairs(PC.Data.RaidConsumList) do
            if enabledByID[item.itemID] and not added[item.itemID] then
                added[item.itemID] = true
                table.insert(items, item)
            end
        end
    end
    self.raidBarVisibleItems = items

    for _, btn in ipairs(self.raidBarButtons) do
        btn:Hide()
    end

    if #items == 0 then
        local raidTabVisible = self.stockDrawer and self.stockDrawer:IsShown() and self.activeTab == "raid"
        if not raidTabVisible then
            bar:Hide()
            return
        end
        bar:SetSize(166, 30)
        bar.accent:ClearAllPoints()
        bar.accent:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
        bar.accent:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 1, 1)
        bar.accent:SetWidth(2)
        bar.handle:ClearAllPoints()
        bar.handle:SetSize(16, 22)
        bar.handle:SetPoint("LEFT", bar, "LEFT", 5, 0)
        bar.emptyBtn.label:SetText(PC:L("RAIDBAR_EMPTY_BTN"))
        bar.emptyBtn:Show()
        bar:Show()
        return
    end

    bar.emptyBtn:Hide()

    local perRow = PC:GetRaidBarPerRow()
    local isVertical = (perRow == 1)
    local cols = math.min(#items, perRow)
    local rows = math.ceil(#items / perRow)

    local startX, startY, barW, barH
    if isVertical then
        barW = (RAIDBAR_PAD * 2) + RAIDBAR_BTN_SIZE
        barH = 25 + (rows * RAIDBAR_BTN_SIZE) + ((rows - 1) * RAIDBAR_GAP) + RAIDBAR_PAD
        startX = RAIDBAR_PAD
        startY = -25

        bar.accent:ClearAllPoints()
        bar.accent:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
        bar.accent:SetPoint("TOPRIGHT", bar, "TOPRIGHT", -1, -1)
        bar.accent:SetHeight(2)

        bar.handle:ClearAllPoints()
        bar.handle:SetSize(barW - 10, 16)
        bar.handle:SetPoint("TOP", bar, "TOP", 0, -5)
    else
        barW = 25 + (cols * RAIDBAR_BTN_SIZE) + ((cols - 1) * RAIDBAR_GAP) + RAIDBAR_PAD
        barH = (RAIDBAR_PAD * 2) + (rows * RAIDBAR_BTN_SIZE) + ((rows - 1) * RAIDBAR_GAP)
        startX = 25
        startY = -RAIDBAR_PAD

        bar.accent:ClearAllPoints()
        bar.accent:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
        bar.accent:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 1, 1)
        bar.accent:SetWidth(2)

        bar.handle:ClearAllPoints()
        bar.handle:SetSize(16, barH - 8)
        bar.handle:SetPoint("LEFT", bar, "LEFT", 5, 0)
    end

    bar:SetSize(barW, barH)

    for idx, itemInfo in ipairs(items) do
        local btn = self:GetOrCreateRaidBarButton(idx)
        local r = math.floor((idx - 1) / perRow)
        local c = (idx - 1) % perRow
        local x = startX + (c * (RAIDBAR_BTN_SIZE + RAIDBAR_GAP))
        local y = startY - (r * (RAIDBAR_BTN_SIZE + RAIDBAR_GAP))

        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", bar, "TOPLEFT", x, y)
        btn.itemID = itemInfo.itemID
        btn.categoryKey = itemInfo.categoryKey
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("useOnKeyDown", false)
        btn:SetAttribute("macrotext", "/use item:" .. tostring(itemInfo.itemID))
        btn.icon:SetTexture(PC.Data:GetItemIcon(itemInfo.itemID, 134400))
        btn:Show()
    end

    bar:Show()
    self:UpdateRaidBarVisuals()
    self:UpdateRaidBarCooldowns()
end

function UI:ApplySavedPositions()
    if not InCombatLockdown() then
        if self.hud then
            self.hud:SetScale(PC:GetHUDScale())
            local pos = (PC.db and PC.db.hudPos) or PC.Defaults.DB.hudPos
            self.hud:ClearAllPoints()
            self.hud:SetPoint(pos.point or "CENTER", UIParent, pos.relativePoint or "CENTER", pos.x or 0, pos.y or -180)
        end
        if self.raidBar then
            self.raidBar:SetScale(PC:GetRaidBarScale())
            local rpos = (PC.db and PC.db.raidBarPos) or PC.Defaults.DB.raidBarPos
            self.raidBar:ClearAllPoints()
            self.raidBar:SetPoint(rpos.point or "CENTER", UIParent, rpos.relativePoint or "CENTER", rpos.x or 0, rpos.y or -235)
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
    if self.lockpickRow then
        self.lockpickRow.label:SetText(PC:L("STOCK_LOCKPICK_LABEL"))
    end
    if self.scaleLabel then
        self.scaleLabel:SetText(PC:L("STOCK_SCALE_LABEL"))
    end
    if self.tabButtons then
        if self.tabButtons.poisons then
            self.tabButtons.poisons.label:SetText(PC:L("TAB_POISONS"))
        end
        if self.tabButtons.raid then
            self.tabButtons.raid.label:SetText(PC:L("TAB_RAID"))
        end
    end

    if PC.Apply and PC.Apply.PollWeaponEnchants then
        PC.Apply:PollWeaponEnchants()
    end

    if self.UpdateStockDrawer then
        self:UpdateStockDrawer()
    end
    if self.UpdateRaidTab then
        self:UpdateRaidTab()
    end
    if self.UpdateRaidBarControls then
        self:UpdateRaidBarControls()
    end
    if self.UpdateRaidBarLayout and not InCombatLockdown() then
        self:UpdateRaidBarLayout()
    end
end

function UI:Init()
    self:CreateHUD()
    self:CreateRaidBar()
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
