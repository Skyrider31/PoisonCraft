local addonName, PC = ...

-- Restrict addon exclusively to Rogues
PC.isRogue = (select(2, UnitClass("player")) == "ROGUE")
if not PC.isRogue then
    return
end

PC.name = addonName
PC.version = "@project-version@"

-- Dark Rogue / Venom Design System Palette (Flashy Electric Lime)
PC.Colors = {
    BG_MAIN       = { 0.043, 0.051, 0.059, 0.95 }, -- #0B0D0F (95% opacity)
    BG_PANEL      = { 0.075, 0.090, 0.102, 0.95 }, -- #13171A
    BG_BUTTON     = { 0.094, 0.114, 0.129, 0.98 }, -- #181D21
    BG_HOVER      = { 0.125, 0.200, 0.085, 1.00 }, -- Dark electric-lime hover tint
    BORDER        = { 0.157, 0.227, 0.118, 1.00 }, -- #283A1E
    VENOM         = { 0.463, 1.000, 0.012, 1.00 }, -- #76FF03 (Flashy Neon Lime)
    TOXIC         = { 0.706, 1.000, 0.118, 1.00 }, -- #B4FF1E (Acid Chartreuse Lime)
    TEXT_PRIMARY  = { 0.898, 0.906, 0.922, 1.00 }, -- #E5E7EB
    TEXT_MUTED    = { 0.612, 0.639, 0.686, 1.00 }, -- #9CA3AF
    TEXT_DIM      = { 0.420, 0.447, 0.502, 1.00 }, -- #6B7280
    AMBER         = { 0.961, 0.620, 0.043, 1.00 }, -- #F59E0B
    RED           = { 0.937, 0.267, 0.267, 1.00 }, -- #EF4444

    HEX_VENOM     = "|cFF76FF03",
    HEX_TOXIC     = "|cFFB4FF1E",
    HEX_TEXT      = "|cFFE5E7EB",
    HEX_MUTED     = "|cFF9CA3AF",
    HEX_AMBER     = "|cFFF59E0B",
    HEX_RED       = "|cFFEF4444",
    HEX_RESET     = "|r",
}

-- HUD & Raid Bar scale bounds (50% to 200%, default 100%)
PC.HUD_SCALE_MIN = 0.5
PC.HUD_SCALE_MAX = 2.0
PC.HUD_SCALE_STEP = 0.05
PC.RAIDBAR_COLS_MIN = 1
PC.RAIDBAR_COLS_MAX = 12

-- Default SavedVariables
PC.Defaults = {
    DB = {
        uiVersion = 2,
        lang = nil, -- auto-detected from GetLocale() on first launch
        autoBuy = true,
        hudShown = true,
        hudLocked = false,
        hudScale = 1.0,
        showStones = true,
        configOpen = false,
        activeTab = "poisons",
        openAtAH = true,
        raidFilter = "all",
        raidPriceCache = {},
        raidBarShown = true,
        raidBarLocked = false,
        raidBarScale = 1.0,
        raidBarPerRow = 6,
        raidBarPos = {
            point = "CENTER",
            relativePoint = "CENTER",
            x = 0,
            y = -235,
        },
        lockpickEnabled = true,
        lockpickMod = "ALT", -- "ALT", "CTRL", "SHIFT", or "NONE"
        lockpickPos = {
            point = "CENTER",
            relativePoint = "CENTER",
            x = 120,
            y = -160,
        },
        hudPos = {
            point = "CENTER",
            relativePoint = "CENTER",
            x = 0,
            y = -160,
        },
        configPos = {
            point = "CENTER",
            relativePoint = "CENTER",
            x = 0,
            y = 40,
        },
        minimapAngle = 220,
    },
    CharDB = {
        targets = {
            instant = 40,
            crippling = 20,
            deadly = 40,
            mindnumbing = 0,
            wound = 0,
            flashpowder = 0,
        },
        slotPoison = {
            mh = "instant",
            oh = "deadly",
        },
        slotStone = {
            mh = nil, -- auto-picks best sharpening stone in bags until scrolled
            oh = nil,
        },
        learnedRecipes = {},
        raidConsums = {},
        raidPendingMail = {},
        raidBarOrder = {},
    },
}

local function CopyDefaults(src, dst)
    if type(dst) ~= "table" then
        dst = {}
    end
    for k, v in pairs(src) do
        if type(v) == "table" then
            dst[k] = CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end

-- Chat print helper with Venom Green prefix
function PC:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage(
        self.Colors.HEX_VENOM .. "[PoisonCraft]" .. self.Colors.HEX_RESET .. " " .. tostring(msg)
    )
end

-- Cross-patch API compatibility wrappers (WoW Forever 1.60.x, Classic Era 1.15.x & TBC Anniversary)
PC.GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
PC.GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
PC.GetItemCount = (C_Item and C_Item.GetItemCount) or GetItemCount
PC.GetItemIcon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
PC.GetItemSpell = (C_Item and C_Item.GetItemSpell) or GetItemSpell
PC.GetItemCooldown = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
PC.GetContainerNumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
PC.GetContainerItemLink = (C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink

function PC.GetContainerItemID(bag, slot)
    if C_Container and C_Container.GetContainerItemID then
        return C_Container.GetContainerItemID(bag, slot)
    elseif GetContainerItemID then
        return GetContainerItemID(bag, slot)
    end
    local link = PC.GetContainerItemLink and PC.GetContainerItemLink(bag, slot)
    return PC:GetItemIDFromLink(link)
end

function PC.GetContainerItemInfo(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local info = C_Container.GetContainerItemInfo(bag, slot)
        if info then
            return info.iconFileID, info.stackCount, info.isLocked, info.quality, info.isReadable, info.hasLoot, info.hyperlink, info.isFiltered, info.hasNoValue, info.itemID
        end
        return nil
    elseif GetContainerItemInfo then
        return GetContainerItemInfo(bag, slot)
    end
    return nil
end

function PC.GetSpellName(spellID)
    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(spellID)
    elseif C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spellID)
        return info and info.name or nil
    elseif GetSpellInfo then
        return (GetSpellInfo(spellID))
    end
    return nil
end

function PC.GetMerchantItemInfo(index)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local info = C_MerchantFrame.GetItemInfo(index)
        if info then
            return info.name, info.texture, info.price, info.stackCount, info.numAvailable, info.isUsable, info.hasExtendedCost
        end
        return nil
    elseif GetMerchantItemInfo then
        return GetMerchantItemInfo(index)
    end
    return nil
end

-- Extract itemID from any WoW item link
function PC:GetItemIDFromLink(link)
    if not link then
        return nil
    end
    local id = string.match(link, "item:(%d+)")
    return id and tonumber(id) or nil
end

-- Initialize SavedVariables safely
function PC:InitDB()
    local needsV2Migration = (type(PoisonCraftDB) == "table") and ((PoisonCraftDB.uiVersion or 1) < 2)

    PoisonCraftDB = CopyDefaults(self.Defaults.DB, PoisonCraftDB)
    PoisonCraftCharDB = CopyDefaults(self.Defaults.CharDB, PoisonCraftCharDB)

    if needsV2Migration then
        PoisonCraftDB.uiVersion = 2
        PoisonCraftDB.hudShown = true
        PoisonCraftDB.hudLocked = false
        PoisonCraftDB.hudPos = {
            point = "CENTER",
            relativePoint = "CENTER",
            x = 0,
            y = -160,
        }
    end

    if PoisonCraftDB.lang ~= "fr" and PoisonCraftDB.lang ~= "en" then
        PoisonCraftDB.lang = (GetLocale() == "frFR") and "fr" or "en"
    end

    if type(PoisonCraftDB.hudScale) ~= "number" or PoisonCraftDB.hudScale ~= PoisonCraftDB.hudScale then
        PoisonCraftDB.hudScale = self.Defaults.DB.hudScale
    else
        PoisonCraftDB.hudScale = math.max(self.HUD_SCALE_MIN, math.min(self.HUD_SCALE_MAX, PoisonCraftDB.hudScale))
    end

    if type(PoisonCraftDB.raidBarScale) ~= "number" or PoisonCraftDB.raidBarScale ~= PoisonCraftDB.raidBarScale then
        PoisonCraftDB.raidBarScale = self.Defaults.DB.raidBarScale
    else
        PoisonCraftDB.raidBarScale = math.max(self.HUD_SCALE_MIN, math.min(self.HUD_SCALE_MAX, PoisonCraftDB.raidBarScale))
    end

    if type(PoisonCraftDB.raidBarPerRow) ~= "number" or PoisonCraftDB.raidBarPerRow ~= PoisonCraftDB.raidBarPerRow then
        PoisonCraftDB.raidBarPerRow = self.Defaults.DB.raidBarPerRow
    else
        PoisonCraftDB.raidBarPerRow = math.max(self.RAIDBAR_COLS_MIN, math.min(self.RAIDBAR_COLS_MAX, math.floor(PoisonCraftDB.raidBarPerRow)))
    end

    self.db = PoisonCraftDB
    self.charDB = PoisonCraftCharDB
end

-- Switch language on the fly without /reload
function PC:SetLanguage(lang, silent)
    if not self.db then
        return
    end

    if lang == nil or lang == "" then
        lang = (self.db.lang == "fr") and "en" or "fr"
    else
        lang = string.lower(lang)
    end

    if lang ~= "fr" and lang ~= "en" then
        self:Print(self:L("ERR_INVALID_LANG"))
        return
    end

    self.db.lang = lang

    if self.UI and self.UI.RefreshLocale then
        self.UI:RefreshLocale()
    end
    if self.Lockpick and self.Lockpick.RefreshLocale then
        self.Lockpick:RefreshLocale()
    end

    if not silent then
        self:Print(self:L("MSG_LANG_CHANGED"))
    end
end

-- Toggle EasyLockpick-style quick lockpicking module
function PC:ToggleLockpick(forceValue)
    if not self.db then
        return
    end
    if InCombatLockdown() then
        self:Print(self:L("MSG_IN_COMBAT"))
        return
    end
    if forceValue ~= nil then
        self.db.lockpickEnabled = forceValue and true or false
    else
        self.db.lockpickEnabled = not (self.db.lockpickEnabled ~= false)
    end
    if self.Lockpick and self.Lockpick.RefreshAll then
        self.Lockpick:RefreshAll()
    end
    if self.UI and self.UI.UpdateStockDrawer then
        self.UI:UpdateStockDrawer()
    end
    self:Print(self:L(self.db.lockpickEnabled and "MSG_LOCKPICK_ON" or "MSG_LOCKPICK_OFF"))
end

-- Cycle direct bag-click modifier: ALT -> CTRL -> SHIFT -> NONE
function PC:CycleLockpickMod()
    if not self.db then
        return
    end
    local order = { "ALT", "CTRL", "SHIFT", "NONE" }
    local cur = self.db.lockpickMod or "ALT"
    local nextIdx = 1
    for i, v in ipairs(order) do
        if v == cur then
            nextIdx = (i % #order) + 1
            break
        end
    end
    self.db.lockpickMod = order[nextIdx]
    if self.Lockpick and self.Lockpick.HideBagOverlay then
        self.Lockpick:HideBagOverlay()
    end
    if self.UI and self.UI.UpdateStockDrawer then
        self.UI:UpdateStockDrawer()
    end
end

-- Toggle auto-open Raid tab at Auction House
function PC:ToggleOpenAtAH(forceValue)
    if not self.db then
        return
    end
    if forceValue ~= nil then
        self.db.openAtAH = forceValue and true or false
    else
        self.db.openAtAH = not (self.db.openAtAH ~= false)
    end
    if self.UI and self.UI.UpdateRaidTab then
        self.UI:UpdateRaidTab()
    end
    self:Print(self:L(self.db.openAtAH and "MSG_OPEN_AT_AH_ON" or "MSG_OPEN_AT_AH_OFF"))
end

-- Toggle auto-buy at vendor
function PC:ToggleAutoBuy(forceValue)
    if not self.db then
        return
    end

    if forceValue ~= nil then
        self.db.autoBuy = forceValue and true or false
    else
        self.db.autoBuy = not self.db.autoBuy
    end

    if self.UI and self.UI.UpdateStockDrawer then
        self.UI:UpdateStockDrawer()
    end

    local stateKey = self.db.autoBuy and "MSG_AUTOBUY_ON" or "MSG_AUTOBUY_OFF"
    self:Print(self:L(stateKey))
end

-- Toggle sharpening stones row on the floating mini-bar
function PC:ToggleShowStones(forceValue)
    if not self.db then
        return
    end
    if InCombatLockdown() then
        self:Print(self:L("MSG_IN_COMBAT"))
        return
    end

    if forceValue ~= nil then
        self.db.showStones = forceValue and true or false
    else
        self.db.showStones = not self.db.showStones
    end

    if self.UI then
        if self.UI.UpdateHUDLayout then
            self.UI:UpdateHUDLayout()
        end
        if self.UI.UpdateStockDrawer then
            self.UI:UpdateStockDrawer()
        end
    end
end

-- Toggle mini-bar lock
function PC:ToggleHUDLock(forceValue)
    if not self.db then
        return
    end

    if forceValue ~= nil then
        self.db.hudLocked = forceValue and true or false
    else
        self.db.hudLocked = not self.db.hudLocked
    end

    if self.UI and self.UI.UpdateStockDrawer then
        self.UI:UpdateStockDrawer()
    end

    local stateKey = self.db.hudLocked and "MSG_LOCK_ON" or "MSG_LOCK_OFF"
    self:Print(self:L(stateKey))
end

-- Get clamped floating mini-bar scale (0.5 - 2.0)
function PC:GetHUDScale()
    local val = (self.db and type(self.db.hudScale) == "number") and self.db.hudScale or self.Defaults.DB.hudScale
    return math.max(self.HUD_SCALE_MIN, math.min(self.HUD_SCALE_MAX, val))
end

-- Set floating mini-bar scale (combat-safe: blocked while in combat lockdown)
function PC:SetHUDScale(scale, silent)
    if not self.db then
        return false
    end
    if InCombatLockdown() then
        if not silent then
            self:Print(self:L("MSG_IN_COMBAT"))
        end
        return false
    end
    if type(scale) ~= "number" or scale ~= scale then
        return false
    end

    local clamped = math.max(self.HUD_SCALE_MIN, math.min(self.HUD_SCALE_MAX, scale))
    local rounded = math.floor((clamped * 100) + 0.5) / 100
    self.db.hudScale = rounded

    if self.UI then
        if self.UI.ApplyHUDScale then
            self.UI:ApplyHUDScale(rounded, true)
        end
        if self.UI.UpdateScaleControl then
            self.UI:UpdateScaleControl()
        end
    end

    if not silent then
        self:Print(self:L("MSG_SCALE_CHANGED", math.floor((rounded * 100) + 0.5)))
    end
    return true
end

-- Floating Raid Consumables & Explosives Bar helpers
function PC:GetRaidBarScale()
    local val = (self.db and type(self.db.raidBarScale) == "number") and self.db.raidBarScale or self.Defaults.DB.raidBarScale
    return math.max(self.HUD_SCALE_MIN, math.min(self.HUD_SCALE_MAX, val))
end

function PC:SetRaidBarScale(scale, silent)
    if not self.db then
        return false
    end
    if InCombatLockdown() then
        if not silent then
            self:Print(self:L("MSG_IN_COMBAT"))
        end
        return false
    end
    if type(scale) ~= "number" or scale ~= scale then
        return false
    end

    local clamped = math.max(self.HUD_SCALE_MIN, math.min(self.HUD_SCALE_MAX, scale))
    local rounded = math.floor((clamped * 100) + 0.5) / 100
    self.db.raidBarScale = rounded

    if self.UI then
        if self.UI.ApplyRaidBarScale then
            self.UI:ApplyRaidBarScale(rounded, true)
        end
        if self.UI.UpdateRaidBarControls then
            self.UI:UpdateRaidBarControls()
        end
    end

    if not silent then
        self:Print(self:L("MSG_RAIDBAR_SCALE", math.floor((rounded * 100) + 0.5)))
    end
    return true
end

function PC:GetRaidBarPerRow()
    local val = (self.db and type(self.db.raidBarPerRow) == "number") and self.db.raidBarPerRow or self.Defaults.DB.raidBarPerRow
    return math.max(self.RAIDBAR_COLS_MIN, math.min(self.RAIDBAR_COLS_MAX, math.floor(val)))
end

function PC:SetRaidBarPerRow(perRow)
    if not self.db then
        return false
    end
    if InCombatLockdown() then
        self:Print(self:L("MSG_IN_COMBAT"))
        return false
    end
    local clamped = math.max(self.RAIDBAR_COLS_MIN, math.min(self.RAIDBAR_COLS_MAX, math.floor(perRow or self.Defaults.DB.raidBarPerRow)))
    self.db.raidBarPerRow = clamped

    if self.UI then
        if self.UI.UpdateRaidBarLayout then
            self.UI:UpdateRaidBarLayout()
        end
        if self.UI.UpdateRaidBarControls then
            self.UI:UpdateRaidBarControls()
        end
    end
    return true
end

function PC:ToggleRaidBar(forceValue)
    if not self.db then
        return
    end
    if InCombatLockdown() then
        self:Print(self:L("MSG_IN_COMBAT"))
        return
    end
    if forceValue ~= nil then
        self.db.raidBarShown = forceValue and true or false
    else
        self.db.raidBarShown = not (self.db.raidBarShown ~= false)
    end
    if self.UI then
        if self.UI.UpdateRaidBarLayout then
            self.UI:UpdateRaidBarLayout()
        end
        if self.UI.UpdateRaidBarControls then
            self.UI:UpdateRaidBarControls()
        end
    end
    self:Print(self:L(self.db.raidBarShown and "MSG_RAIDBAR_ON" or "MSG_RAIDBAR_OFF"))
end

function PC:ToggleRaidBarLock(forceValue)
    if not self.db then
        return
    end
    if forceValue ~= nil then
        self.db.raidBarLocked = forceValue and true or false
    else
        self.db.raidBarLocked = not (self.db.raidBarLocked == true)
    end
    if self.UI and self.UI.UpdateRaidBarControls then
        self.UI:UpdateRaidBarControls()
    end
    self:Print(self:L(self.db.raidBarLocked and "MSG_RAIDBAR_LOCK_ON" or "MSG_RAIDBAR_LOCK_OFF"))
end

-- Reset HUD, config panel, and minimap button positions
function PC:ResetPositions()
    if not self.db then
        return
    end

    self.db.hudPos = {
        point = self.Defaults.DB.hudPos.point,
        relativePoint = self.Defaults.DB.hudPos.relativePoint,
        x = self.Defaults.DB.hudPos.x,
        y = self.Defaults.DB.hudPos.y,
    }
    self.db.configPos = {
        point = self.Defaults.DB.configPos.point,
        relativePoint = self.Defaults.DB.configPos.relativePoint,
        x = self.Defaults.DB.configPos.x,
        y = self.Defaults.DB.configPos.y,
    }
    self.db.lockpickPos = {
        point = self.Defaults.DB.lockpickPos.point,
        relativePoint = self.Defaults.DB.lockpickPos.relativePoint,
        x = self.Defaults.DB.lockpickPos.x,
        y = self.Defaults.DB.lockpickPos.y,
    }
    self.db.raidBarPos = {
        point = self.Defaults.DB.raidBarPos.point,
        relativePoint = self.Defaults.DB.raidBarPos.relativePoint,
        x = self.Defaults.DB.raidBarPos.x,
        y = self.Defaults.DB.raidBarPos.y,
    }
    self.db.minimapAngle = self.Defaults.DB.minimapAngle
    self.db.hudScale = self.Defaults.DB.hudScale
    self.db.raidBarScale = self.Defaults.DB.raidBarScale
    self.db.raidBarPerRow = self.Defaults.DB.raidBarPerRow
    self.db.raidBarLocked = false
    self.db.hudShown = true
    self.db.hudLocked = false

    if self.UI and self.UI.ApplySavedPositions then
        self.UI:ApplySavedPositions()
        self.UI:SetHUDShown(true)
        if self.UI.UpdateRaidBarLayout then
            self.UI:UpdateRaidBarLayout()
        end
        if self.UI.UpdateStockDrawer then
            self.UI:UpdateStockDrawer()
        end
        if self.UI.UpdateRaidTab then
            self.UI:UpdateRaidTab()
        end
    end
    if self.Lockpick and self.Lockpick.ApplySavedPosition then
        self.Lockpick:ApplySavedPosition()
    end

    self:Print(self:L("MSG_POS_RESET"))
end

-- Slash command handler (/pc and /poison)
local function HandleSlashCommand(input)
    local trimmed = string.match(input or "", "^%s*(.-)%s*$")
    local cmd, arg = string.match(trimmed, "^(%S+)%s*(.-)$")
    cmd = cmd and string.lower(cmd) or ""

    if cmd == "" or cmd == "stock" or cmd == "config" then
        if PC.UI and PC.UI.ToggleStockDrawer then
            PC.UI:ToggleStockDrawer()
        end
    elseif cmd == "raid" or cmd == "hv" or cmd == "ah" then
        if PC.UI and PC.UI.OpenRaidTab then
            PC.UI:OpenRaidTab()
        end
    elseif cmd == "raidbar" or cmd == "rb" then
        local sub, subArg = string.match(arg or "", "^(%S+)%s*(.-)$")
        sub = sub and string.lower(sub) or ""
        if sub == "" then
            PC:ToggleRaidBar()
        elseif sub == "lock" then
            PC:ToggleRaidBarLock()
        elseif sub == "scale" then
            local lowerSub = string.lower(subArg or "")
            if lowerSub == "" then
                PC:Print(PC:L("MSG_RAIDBAR_SCALE", math.floor((PC:GetRaidBarScale() * 100) + 0.5)))
            elseif lowerSub == "reset" or lowerSub == "default" then
                PC:SetRaidBarScale(PC.Defaults.DB.raidBarScale)
            else
                local cleaned = string.gsub(lowerSub, "%%", "")
                cleaned = string.gsub(cleaned, ",", ".")
                local num = tonumber(cleaned)
                if not num or num <= 0 then
                    PC:Print(PC:L("ERR_INVALID_SCALE"))
                else
                    if num > PC.HUD_SCALE_MAX then
                        num = num / 100
                    end
                    PC:SetRaidBarScale(num)
                end
            end
        elseif sub == "cols" or sub == "col" then
            local num = tonumber(subArg or "")
            if num then
                PC:SetRaidBarPerRow(num)
            end
        elseif sub == "reset" then
            if PC.charDB then
                PC.charDB.raidBarOrder = {}
            end
            if PC.db then
                PC.db.raidBarPos = {
                    point = PC.Defaults.DB.raidBarPos.point,
                    relativePoint = PC.Defaults.DB.raidBarPos.relativePoint,
                    x = PC.Defaults.DB.raidBarPos.x,
                    y = PC.Defaults.DB.raidBarPos.y,
                }
                PC.db.raidBarScale = PC.Defaults.DB.raidBarScale
                PC.db.raidBarPerRow = PC.Defaults.DB.raidBarPerRow
                PC.db.raidBarLocked = false
            end
            if PC.UI then
                if PC.UI.ApplySavedPositions then
                    PC.UI:ApplySavedPositions()
                end
                if PC.UI.UpdateRaidBarLayout then
                    PC.UI:UpdateRaidBarLayout()
                end
                if PC.UI.UpdateRaidBarControls then
                    PC.UI:UpdateRaidBarControls()
                end
            end
            PC:Print(PC:L("MSG_RAIDBAR_RESET"))
        else
            PC:ToggleRaidBar()
        end
    elseif cmd == "lockpick" or cmd == "lp" then
        PC:ToggleLockpick()
    elseif cmd == "bar" or cmd == "hud" then
        if PC.UI and PC.UI.ToggleHUD then
            PC.UI:ToggleHUD()
        end
    elseif cmd == "lock" then
        PC:ToggleHUDLock()
    elseif cmd == "scale" then
        local lowerArg = string.lower(arg or "")
        if lowerArg == "" then
            PC:Print(PC:L("MSG_SCALE_CURRENT", math.floor((PC:GetHUDScale() * 100) + 0.5)))
        elseif lowerArg == "reset" or lowerArg == "default" then
            PC:SetHUDScale(PC.Defaults.DB.hudScale)
        else
            local cleaned = string.gsub(lowerArg, "%%", "")
            cleaned = string.gsub(cleaned, ",", ".")
            local num = tonumber(cleaned)
            if not num or num <= 0 then
                PC:Print(PC:L("ERR_INVALID_SCALE"))
            else
                if num > PC.HUD_SCALE_MAX then
                    num = num / 100
                end
                PC:SetHUDScale(num)
            end
        end
    elseif cmd == "autobuy" then
        PC:ToggleAutoBuy()
    elseif cmd == "autoah" then
        PC:ToggleOpenAtAH()
    elseif cmd == "lang" then
        PC:SetLanguage(arg)
    elseif cmd == "reset" then
        PC:ResetPositions()
    else
        PC:Print(PC:L("HELP_HEADER"))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. PC.Colors.HEX_TOXIC .. "/pc" .. PC.Colors.HEX_RESET .. " - " .. PC:L("HELP_STOCK"))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. PC.Colors.HEX_TOXIC .. "/pc raid" .. PC.Colors.HEX_RESET .. " - " .. PC:L("HELP_RAID"))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. PC.Colors.HEX_TOXIC .. "/pc raidbar" .. PC.Colors.HEX_RESET .. " - " .. PC:L("HELP_RAIDBAR"))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. PC.Colors.HEX_TOXIC .. "/pc lockpick" .. PC.Colors.HEX_RESET .. " - " .. PC:L("HELP_LOCKPICK"))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. PC.Colors.HEX_TOXIC .. "/pc bar" .. PC.Colors.HEX_RESET .. " - " .. PC:L("HELP_TOGGLE"))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. PC.Colors.HEX_TOXIC .. "/pc lock" .. PC.Colors.HEX_RESET .. " - " .. PC:L("HELP_LOCK"))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. PC.Colors.HEX_TOXIC .. "/pc scale [50-200]" .. PC.Colors.HEX_RESET .. " - " .. PC:L("HELP_SCALE"))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. PC.Colors.HEX_TOXIC .. "/pc autobuy" .. PC.Colors.HEX_RESET .. " - " .. PC:L("HELP_AUTOBUY"))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. PC.Colors.HEX_TOXIC .. "/pc lang [fr|en]" .. PC.Colors.HEX_RESET .. " - " .. PC:L("HELP_LANG"))
        DEFAULT_CHAT_FRAME:AddMessage("  " .. PC.Colors.HEX_TOXIC .. "/pc reset" .. PC.Colors.HEX_RESET .. " - " .. PC:L("HELP_RESET"))
    end
end

SLASH_POISONCRAFT1 = "/pc"
SLASH_POISONCRAFT2 = "/poison"
SlashCmdList["POISONCRAFT"] = HandleSlashCommand

-- Central event dispatcher
PC.EventFrame = CreateFrame("Frame", "PoisonCraftEventFrame")
PC.eventHandlers = {}

function PC:RegisterEventHandler(event, fn)
    if not self.eventHandlers[event] then
        local ok = pcall(self.EventFrame.RegisterEvent, self.EventFrame, event)
        if not ok then
            return false
        end
        self.eventHandlers[event] = {}
    end
    table.insert(self.eventHandlers[event], fn)
    return true
end

PC.EventFrame:SetScript("OnEvent", function(_, event, ...)
    local handlers = PC.eventHandlers[event]
    if not handlers then
        return
    end
    for i = 1, #handlers do
        handlers[i](event, ...)
    end
end)

-- Bootstrap on ADDON_LOADED
local function SafeInit(label, moduleTable)
    if moduleTable and moduleTable.Init then
        local ok, err = pcall(moduleTable.Init, moduleTable)
        if not ok then
            PC:Print(PC.Colors.HEX_RED .. label .. " init error: " .. tostring(err) .. PC.Colors.HEX_RESET)
        end
    end
end

PC.initialized = false

function PC:Initialize()
    if self.initialized then
        return
    end
    self.initialized = true

    self:InitDB()

    SafeInit("Data", self.Data)
    SafeInit("Apply", self.Apply)
    SafeInit("Stock", self.Stock)
    SafeInit("Raid", self.Raid)
    SafeInit("Lockpick", self.Lockpick)
    SafeInit("UI", self.UI)

    self:Print(self:L("MSG_LOADED"))
end

PC:RegisterEventHandler("ADDON_LOADED", function(_, loadedName)
    if not loadedName or string.lower(loadedName) ~= string.lower(addonName) then
        return
    end
    PC:Initialize()
end)

PC:RegisterEventHandler("PLAYER_LOGIN", function()
    PC:Initialize()
end)
