local _, PC = ...
if not PC.isRogue then
    return
end

local Data = {}
PC.Data = Data

-- Classic Era Poisons TradeSkill spell ID
Data.POISONS_SPELL_ID = 2842

-- Display order of the 5 Classic Era Rogue poison families
Data.FamilyOrder = {
    "instant",
    "deadly",
    "crippling",
    "mindnumbing",
    "wound",
}

-- Known Classic Era poison reagents & vendor Rogue supplies (itemID -> metadata)
Data.Reagents = {
    [3371] = { itemID = 3371, icon = 134763 }, -- Empty Vial / Fiole vide
    [3372] = { itemID = 3372, icon = 134766 }, -- Leaded Vial / Fiole plombée
    [8925] = { itemID = 8925, icon = 134765 }, -- Crystal Vial / Fiole de cristal
    [2928] = { itemID = 2928, icon = 133851 }, -- Dust of Decay / Poussière de décomposition
    [8924] = { itemID = 8924, icon = 133852 }, -- Dust of Deterioration / Poussière de détérioration
    [2930] = { itemID = 2930, icon = 134797 }, -- Essence of Pain / Essence de douleur
    [8923] = { itemID = 8923, icon = 134795 }, -- Essence of Agony / Essence d'agonie
    [5173] = { itemID = 5173, icon = 134194 }, -- Deathweed / Feuille de sauge
    [5140] = { itemID = 5140, icon = 133858 }, -- Flash Powder / Poudre éclipsante (Vanish)
}

-- Direct vendor-bought Rogue supplies with configurable quotas (no crafting required)
Data.DirectRestockOrder = {
    "flashpowder",
}

Data.DirectRestockItems = {
    flashpowder = {
        key = "flashpowder",
        itemID = 5140,
        icon = 133858, -- Interface\Icons\INV_Misc_Powder_Purple
    },
}

-- Generic vials also sold by Alchemy / Trade Supplies vendors (must NOT trigger poison-vendor detection alone)
Data.GenericVialItems = {
    [3371] = true, -- Empty Vial / Fiole vide
    [3372] = true, -- Leaded Vial / Fiole plombée
    [8925] = true, -- Crystal Vial / Fiole de cristal
}

-- Exclusive Rogue poison-vendor signature items (ensure only real poison vendors trigger auto-open & auto-buy)
Data.VendorTriggerItems = {
    [2928] = true, -- Dust of Decay / Poussière de décomposition
    [8924] = true, -- Dust of Deterioration / Poussière de détérioration
    [2930] = true, -- Essence of Pain / Essence de douleur
    [8923] = true, -- Essence of Agony / Essence d'agonie
    [5173] = true, -- Deathweed / Herbe mortelle
    [5140] = true, -- Flash Powder / Poudre éclipsante
    [5530] = true, -- Blinding Powder / Poudre aveuglante (legacy)
    [2931] = true, -- Maiden's Anguish
    [5172] = true, -- Lethargy Root
}

-- Complete Classic Era Rogue poison families, sorted from max rank to min rank
Data.Families = {
    instant = {
        key = "instant",
        icon = 132273, -- Interface\Icons\Ability_Poisons
        ranks = {
            {
                itemID = 8928, rank = 6, roman = "VI", reqLevel = 60, enchantID = 625, numMade = 1,
                reagents = {
                    { itemID = 8925, count = 1 }, -- Crystal Vial
                    { itemID = 8924, count = 4 }, -- Dust of Deterioration
                },
            },
            {
                itemID = 8927, rank = 5, roman = "V", reqLevel = 52, enchantID = 624, numMade = 1,
                reagents = {
                    { itemID = 8925, count = 1 },
                    { itemID = 8924, count = 3 },
                },
            },
            {
                itemID = 8926, rank = 4, roman = "IV", reqLevel = 44, enchantID = 623, numMade = 1,
                reagents = {
                    { itemID = 8925, count = 1 },
                    { itemID = 8924, count = 2 },
                },
            },
            {
                itemID = 6950, rank = 3, roman = "III", reqLevel = 36, enchantID = 325, numMade = 1,
                reagents = {
                    { itemID = 3372, count = 1 },
                    { itemID = 8924, count = 1 },
                },
            },
            {
                itemID = 6949, rank = 2, roman = "II", reqLevel = 28, enchantID = 324, numMade = 1,
                reagents = {
                    { itemID = 3372, count = 1 },
                    { itemID = 2928, count = 3 },
                },
            },
            {
                itemID = 6947, rank = 1, roman = "I", reqLevel = 20, enchantID = 323, numMade = 1,
                reagents = {
                    { itemID = 3371, count = 1 },
                    { itemID = 2928, count = 1 },
                },
            },
        },
    },

    deadly = {
        key = "deadly",
        icon = 132290, -- Interface\Icons\Ability_Rogue_DualWeild
        ranks = {
            {
                itemID = 20844, rank = 5, roman = "V", reqLevel = 60, enchantID = 2630, numMade = 1,
                reagents = {
                    { itemID = 8925, count = 1 }, -- Crystal Vial
                    { itemID = 5173, count = 7 }, -- Deathweed
                },
            },
            {
                itemID = 8985, rank = 4, roman = "IV", reqLevel = 54, enchantID = 627, numMade = 1,
                reagents = {
                    { itemID = 8925, count = 1 },
                    { itemID = 5173, count = 5 },
                },
            },
            {
                itemID = 8984, rank = 3, roman = "III", reqLevel = 46, enchantID = 626, numMade = 1,
                reagents = {
                    { itemID = 8925, count = 1 },
                    { itemID = 5173, count = 3 },
                },
            },
            {
                itemID = 2893, rank = 2, roman = "II", reqLevel = 38, enchantID = 8, numMade = 1,
                reagents = {
                    { itemID = 3372, count = 1 },
                    { itemID = 5173, count = 2 },
                },
            },
            {
                itemID = 2892, rank = 1, roman = "I", reqLevel = 30, enchantID = 7, numMade = 1,
                reagents = {
                    { itemID = 3372, count = 1 },
                    { itemID = 5173, count = 1 },
                },
            },
        },
    },

    crippling = {
        key = "crippling",
        icon = 132274, -- Interface\Icons\Ability_PoisonSting
        ranks = {
            {
                itemID = 3776, rank = 2, roman = "II", reqLevel = 50, enchantID = 603, numMade = 1,
                reagents = {
                    { itemID = 8925, count = 1 }, -- Crystal Vial
                    { itemID = 8923, count = 3 }, -- Essence of Agony
                },
            },
            {
                itemID = 3775, rank = 1, roman = "I", reqLevel = 20, enchantID = 22, numMade = 1,
                reagents = {
                    { itemID = 3371, count = 1 },
                    { itemID = 2930, count = 1 },
                },
            },
        },
    },

    mindnumbing = {
        key = "mindnumbing",
        icon = 136066, -- Interface\Icons\Spell_Nature_NullifyDisease
        ranks = {
            {
                itemID = 9186, rank = 3, roman = "III", reqLevel = 52, enchantID = 643, numMade = 1,
                reagents = {
                    { itemID = 8925, count = 1 }, -- Crystal Vial
                    { itemID = 8924, count = 2 }, -- Dust of Deterioration
                    { itemID = 8923, count = 2 }, -- Essence of Agony
                },
            },
            {
                itemID = 6951, rank = 2, roman = "II", reqLevel = 38, enchantID = 23, numMade = 1,
                reagents = {
                    { itemID = 3372, count = 1 },
                    { itemID = 2928, count = 4 },
                    { itemID = 2930, count = 4 },
                },
            },
            {
                itemID = 5237, rank = 1, roman = "I", reqLevel = 24, enchantID = 35, numMade = 1,
                reagents = {
                    { itemID = 3371, count = 1 },
                    { itemID = 2928, count = 1 },
                    { itemID = 2930, count = 1 },
                },
            },
        },
    },

    wound = {
        key = "wound",
        icon = 134197, -- Interface\Icons\INV_Misc_Herb_16
        ranks = {
            {
                itemID = 10922, rank = 4, roman = "IV", reqLevel = 56, enchantID = 706, numMade = 1,
                reagents = {
                    { itemID = 8925, count = 1 }, -- Crystal Vial
                    { itemID = 8923, count = 2 }, -- Essence of Agony
                    { itemID = 5173, count = 2 }, -- Deathweed
                },
            },
            {
                itemID = 10921, rank = 3, roman = "III", reqLevel = 48, enchantID = 705, numMade = 1,
                reagents = {
                    { itemID = 8925, count = 1 },
                    { itemID = 8923, count = 1 },
                    { itemID = 5173, count = 2 },
                },
            },
            {
                itemID = 10920, rank = 2, roman = "II", reqLevel = 40, enchantID = 704, numMade = 1,
                reagents = {
                    { itemID = 3372, count = 1 },
                    { itemID = 2930, count = 1 },
                    { itemID = 5173, count = 2 },
                },
            },
            {
                itemID = 10918, rank = 1, roman = "I", reqLevel = 32, enchantID = 703, numMade = 1,
                reagents = {
                    { itemID = 3372, count = 1 },
                    { itemID = 2930, count = 1 },
                    { itemID = 5173, count = 1 },
                },
            },
        },
    },
}

-- Classic Era / WoW Forever Sharpening Stones (sharp weapons) & Weightstones (blunt weapons)
-- Ordered from best to lowest within each category
Data.SharpeningStones = {
    -- Sharpening Stones (Swords, Daggers, Axes, Polearms)
    { itemID = 18262, enchantID = 2506, icon = 135252, kind = "sharp" }, -- Elemental Sharpening Stone (+2% crit)
    { itemID = 23122, enchantID = 2684, icon = 135249, kind = "sharp" }, -- Consecrated Sharpening Stone (+100 AP vs Undead)
    { itemID = 12404, enchantID = 1643, icon = 135252, kind = "sharp" }, -- Dense Sharpening Stone (+8 dmg)
    { itemID = 7964,  enchantID = 483,  icon = 135251, kind = "sharp" }, -- Solid Sharpening Stone (+6 dmg)
    { itemID = 2871,  enchantID = 14,   icon = 135250, kind = "sharp" }, -- Heavy Sharpening Stone (+4 dmg)
    { itemID = 2863,  enchantID = 13,   icon = 135249, kind = "sharp" }, -- Coarse Sharpening Stone (+3 dmg)
    { itemID = 2862,  enchantID = 40,   icon = 135248, kind = "sharp" }, -- Rough Sharpening Stone (+2 dmg)
    -- Weightstones / Cailloux (Maces, Staves)
    { itemID = 12643, enchantID = 1703, icon = 135260, kind = "blunt" }, -- Dense Weightstone (+8 dmg)
    { itemID = 7965,  enchantID = 484,  icon = 135259, kind = "blunt" }, -- Solid Weightstone (+6 dmg)
    { itemID = 3241,  enchantID = 21,   icon = 135258, kind = "blunt" }, -- Heavy Weightstone (+4 dmg)
    { itemID = 3240,  enchantID = 20,   icon = 135257, kind = "blunt" }, -- Coarse Weightstone (+3 dmg)
    { itemID = 3239,  enchantID = 19,   icon = 135256, kind = "blunt" }, -- Rough Weightstone (+2 dmg)
}
Data.WeaponStones = Data.SharpeningStones

Data.SharpStones = {}
Data.BluntStones = {}
Data.StoneByItemID = {}
Data.EnchantToStone = {}
for idx, stone in ipairs(Data.SharpeningStones) do
    stone.index = idx
    Data.StoneByItemID[stone.itemID] = stone
    if stone.enchantID then
        Data.EnchantToStone[stone.enchantID] = stone
    end
    if stone.kind == "blunt" then
        table.insert(Data.BluntStones, stone)
    else
        table.insert(Data.SharpStones, stone)
    end
end

-- Build fast reverse lookup tables
Data.PoisonByItemID = {}
Data.EnchantToPoison = {}

for _, familyKey in ipairs(Data.FamilyOrder) do
    local family = Data.Families[familyKey]
    for _, rankInfo in ipairs(family.ranks) do
        rankInfo.family = familyKey
        rankInfo.icon = family.icon
        Data.PoisonByItemID[rankInfo.itemID] = rankInfo
        if rankInfo.enchantID then
            Data.EnchantToPoison[rankInfo.enchantID] = rankInfo
        end
    end
end

-- =========================================================================
-- Raid Consumables Catalog (WoW Forever / Classic Era)
-- stackable = false -> mutually exclusive buff category (max 1 item selected)
-- stackable = true  -> multiple items can be carried / refilled together
-- =========================================================================
Data.RaidConsumCategories = {
    {
        key = "agility",
        stackable = false,
        defaultStep = 5,
        items = {
            { itemID = 13452 }, -- Elixir of the Mongoose
            { itemID = 9187 },  -- Elixir of Greater Agility
        },
    },
    {
        key = "strength",
        stackable = false,
        defaultStep = 5,
        items = {
            { itemID = 9206 }, -- Elixir of Greater Strength
        },
    },
    {
        key = "ap",
        stackable = false,
        defaultStep = 5,
        items = {
            { itemID = 12820 },  -- Winterfall Firewater
            { itemID = 246948 }, -- Distilled Firewater
        },
    },
    {
        key = "flask",
        stackable = false,
        defaultStep = 1,
        items = {
            { itemID = 274275 }, -- Flask of Natural Precision
            { itemID = 274274 }, -- Flask of Natural Aggression
            { itemID = 274273 }, -- Flask of Natural Accuracy
            { itemID = 274276 }, -- Flask of Natural Swiftness
            { itemID = 13510 },  -- Flask of the Titans
        },
    },
    {
        key = "food",
        stackable = false,
        defaultStep = 5,
        items = {
            { itemID = 13932 },  -- Poached Sunscale Salmon
            { itemID = 13934 },  -- Mightfish Steak
            { itemID = 250069 }, -- Flank au Poivre
            { itemID = 250072 }, -- Swiftstrike Steak
        },
    },
    {
        key = "add_food",
        stackable = true,
        defaultStep = 5,
        items = {
            { itemID = 12217 }, -- Dragonbreath Chili
        },
    },
    {
        key = "potions",
        stackable = true,
        defaultStep = 5,
        items = {
            { itemID = 250943, tagKey = "RAID_TAG_ST" },  -- Major Frenzy Potion (Single Target)
            { itemID = 250953, tagKey = "RAID_TAG_AOE" }, -- Dragonfire Potion (AoE)
            { itemID = 250951, tagKey = "RAID_TAG_AOE" }, -- Caustic Smog Potion (AoE)
        },
    },
    {
        key = "add_potions",
        stackable = true,
        defaultStep = 5,
        items = {
            { itemID = 250955, tagKey = "RAID_TAG_BEASTS" }, -- Potion of Beast Slaying
            { itemID = 9224,   tagKey = "RAID_TAG_DEMONS" }, -- Potion of Demon Slaying
            { itemID = 13457 },                              -- Greater Fire Protection Potion
            { itemID = 13458 },                              -- Greater Nature Protection Potion
            { itemID = 13459 },                              -- Greater Shadow Protection Potion
            { itemID = 5634 },                               -- Free Action Potion
        },
    },
    {
        key = "explosives",
        stackable = true,
        defaultStep = 5,
        items = {
            { itemID = 260814 }, -- SAF-T Clever Dynamite
            { itemID = 18641 },  -- Dense Dynamite
            { itemID = 10646 },  -- Goblin Sapper Charge
        },
    },
    {
        key = "stamina",
        stackable = false,
        defaultStep = 5,
        items = {
            { itemID = 250335 }, -- Elixir of Greater Fortitude
            { itemID = 250329 }, -- Elixir of the Phalanx
        },
    },
    {
        key = "energy",
        stackable = true,
        defaultStep = 5,
        items = {
            { itemID = 7676 }, -- Thistle Tea
        },
    },
    {
        key = "stones",
        stackable = true,
        defaultStep = 5,
        items = {
            { itemID = 18262, tagKey = "RAID_TAG_SHARP" },  -- Elemental Sharpening Stone (+2% crit)
            { itemID = 12404, tagKey = "RAID_TAG_SHARP" },  -- Dense Sharpening Stone (+8 dmg)
            { itemID = 23122, tagKey = "RAID_TAG_UNDEAD" }, -- Consecrated Sharpening Stone (+100 AP vs Undead)
            { itemID = 12643, tagKey = "RAID_TAG_BLUNT" },  -- Dense Weightstone (+8 dmg)
        },
    },
}

Data.RaidCategoryByKey = {}
Data.RaidConsumByItemID = {}
Data.RaidConsumList = {}

for catIdx, cat in ipairs(Data.RaidConsumCategories) do
    cat.index = catIdx
    Data.RaidCategoryByKey[cat.key] = cat
    for itemIdx, item in ipairs(cat.items) do
        item.categoryKey = cat.key
        item.category = cat
        item.stackable = cat.stackable
        item.defaultStep = cat.defaultStep or 5
        item.orderIndex = #Data.RaidConsumList + 1
        item.catItemIndex = itemIdx
        Data.RaidConsumByItemID[item.itemID] = item
        table.insert(Data.RaidConsumList, item)
    end
end

function Data:Init()
    self:WarmItemCache()
end

-- Request item info from server so localized names are cached
function Data:WarmItemCache()
    for itemID in pairs(self.PoisonByItemID) do
        if C_Item and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(itemID)
        end
        PC.GetItemInfo(itemID)
    end
    for itemID in pairs(self.Reagents) do
        if C_Item and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(itemID)
        end
        PC.GetItemInfo(itemID)
    end
    for _, stone in ipairs(self.SharpeningStones) do
        if C_Item and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(stone.itemID)
        end
        PC.GetItemInfo(stone.itemID)
    end
    for _, consum in ipairs(self.RaidConsumList) do
        if C_Item and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(consum.itemID)
        end
        PC.GetItemInfo(consum.itemID)
    end
end

-- Check whether an itemID is a known poison reagent (static or dynamically learned)
function Data:IsReagent(itemID)
    if not itemID then
        return false
    end
    if self.Reagents[itemID] then
        return true
    end
    if PC.charDB and PC.charDB.learnedRecipes then
        for _, recipe in pairs(PC.charDB.learnedRecipes) do
            if recipe.reagents then
                for _, r in ipairs(recipe.reagents) do
                    if r.itemID == itemID then
                        return true
                    end
                end
            end
        end
    end
    return false
end

function Data:IsTrackedItem(itemID)
    return (self.PoisonByItemID[itemID] ~= nil)
        or (self.StoneByItemID[itemID] ~= nil)
        or (self.RaidConsumByItemID[itemID] ~= nil)
        or self:IsReagent(itemID)
end

-- Return compatible stone list for a weapon kind ("sharp", "blunt", or nil for all)
function Data:GetStonesForKind(kind)
    if kind == "sharp" then
        return self.SharpStones
    elseif kind == "blunt" then
        return self.BluntStones
    end
    return self.SharpeningStones
end

-- Highest-priority sharpening stone or weightstone currently in bags (or nil if none)
function Data:GetBestBagStone(kind)
    local list = self:GetStonesForKind(kind)
    for _, stone in ipairs(list) do
        local count = PC.GetItemCount(stone.itemID, false, false) or 0
        if count > 0 then
            return stone, count
        end
    end
    return nil, 0
end

-- Localized display name by itemID (never returns nil)
function Data:GetItemDisplayName(itemID)
    if not itemID then
        return ""
    end
    local name = PC.GetItemInfo(itemID)
    if name and name ~= "" then
        return name
    end
    local poison = self.PoisonByItemID[itemID]
    if poison then
        return PC:L("FAMILY_" .. poison.family) .. " " .. (poison.roman or "")
    end
    local reagentKey = "REAGENT_" .. tostring(itemID)
    local fallback = PC:L(reagentKey)
    if fallback ~= reagentKey then
        return fallback
    end
    local stoneKey = "STONE_" .. tostring(itemID)
    local stoneFallback = PC:L(stoneKey)
    if stoneFallback ~= stoneKey then
        return stoneFallback
    end
    local raidKey = "RAID_ITEM_" .. tostring(itemID)
    local raidFallback = PC:L(raidKey)
    if raidFallback ~= raidKey then
        return raidFallback
    end
    return "Item #" .. tostring(itemID)
end

-- Item icon by itemID with fallback
function Data:GetItemIcon(itemID, fallbackIcon)
    local icon = itemID and PC.GetItemIcon(itemID)
    if icon then
        return icon
    end
    if itemID and self.PoisonByItemID[itemID] then
        return self.PoisonByItemID[itemID].icon
    end
    if itemID and self.Reagents[itemID] then
        return self.Reagents[itemID].icon
    end
    if itemID and self.StoneByItemID[itemID] then
        return self.StoneByItemID[itemID].icon
    end
    return fallbackIcon or 132273
end

-- Total vials of a poison family currently in bags (all ranks combined)
function Data:GetFamilyBagCount(familyKey)
    local family = self.Families[familyKey]
    if not family then
        return 0
    end
    local total = 0
    for _, rankInfo in ipairs(family.ranks) do
        total = total + (PC.GetItemCount(rankInfo.itemID, false, false) or 0)
    end
    return total
end

-- Highest rank of a poison family currently present in bags
function Data:GetHighestBagRank(familyKey)
    local family = self.Families[familyKey]
    if not family then
        return nil, 0, 0
    end
    local bestRank = nil
    local bestCount = 0
    local total = 0
    for _, rankInfo in ipairs(family.ranks) do
        local count = PC.GetItemCount(rankInfo.itemID, false, false) or 0
        total = total + count
        if not bestRank and count > 0 then
            bestRank = rankInfo
            bestCount = count
        end
    end
    return bestRank, bestCount, total
end

-- Preferred recipe to craft/restock for a family:
-- 1) Dynamically learned max rank from TRADE_SKILL_SHOW (PoisonCraftCharDB.learnedRecipes)
-- 2) Fallback from Data.lua based on player level
function Data:GetTargetRecipe(familyKey)
    if PC.charDB and PC.charDB.learnedRecipes then
        local learned = PC.charDB.learnedRecipes[familyKey]
        if learned and learned.itemID and learned.reagents and #learned.reagents > 0 then
            return learned, true
        end
    end

    local family = self.Families[familyKey]
    if not family or #family.ranks == 0 then
        return nil, false
    end

    local playerLevel = UnitLevel("player") or 60
    for _, rankInfo in ipairs(family.ranks) do
        if playerLevel >= (rankInfo.reqLevel or 20) then
            return rankInfo, false
        end
    end

    -- Fallback to lowest rank if player is below minimum poison level
    return family.ranks[#family.ranks], false
end

function Data:HasSyncedRecipes()
    if not (PC.charDB and PC.charDB.learnedRecipes) then
        return false
    end
    for _ in pairs(PC.charDB.learnedRecipes) do
        return true
    end
    return false
end

function Data:GetPoisonsSpellName()
    return PC.GetSpellName(self.POISONS_SPELL_ID) or "Poisons"
end
