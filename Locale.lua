local _, PC = ...
if not PC.isRogue then
    return
end

local LOCALES = {
    fr = {
        -- General / Titlebar
        ADDON_TITLE            = "PoisonCraft",
        LANG_CODE              = "FR",
        BTN_STOCK              = "Config",
        BTN_CLOSE_TIP          = "Fermer la fenêtre de configuration",
        BTN_LANG_TIP           = "Changer la langue (Français / Anglais)",
        BTN_STOCK_TIP          = "Ouvrir / fermer la configuration & stock",

        -- Minimalist Bar
        HANDLE_TIP_CLICK       = "Clic : Ouvrir les paramètres & achats",
        HANDLE_TIP_DRAG        = "Glisser pour placer sous votre portrait",
        HANDLE_TIP_LOCKED      = "Mini-barre verrouillée (/pc lock pour déverrouiller)",
        SLOT_ASSIGNED          = "Poison assigné : %s",
        SLOT_CLICK_APPLY       = "Clic Gauche : Appliquer sur %s",
        SLOT_WHEEL_CYCLE       = "Molette : Changer de poison",
        STONE_TITLE            = "Pierre à aiguiser (%s)",
        WEIGHTSTONE_TITLE      = "Caillou (%s)",
        STONE_ASSIGNED         = "Sélection : %s",
        STONE_STOCK            = "En sac : %d",
        STONE_EMPTY            = "Aucun exemplaire de ce type dans vos sacs.",
        STONE_WHEEL_CYCLE      = "Molette : Changer de pierre / caillou",
        STOCK_STONES_LABEL     = "Afficher pierres & cailloux",
        STOCK_STONES_TIP       = "Affiche les boutons compacts de pierres à aiguiser et cailloux sous MD / MG (détection auto arme tranchante / masse).",
        SECTION_WEAPONS        = "Poisons de la mini-barre (MD / MG)",
        SECTION_QUOTAS         = "Quotas & Achat automatique",
        STOCK_SHOWBAR_LABEL    = "Afficher la mini-barre MD / MG",
        STOCK_SHOWBAR_TIP      = "Affiche ou masque la barre flottante minimaliste Main Droite / Main Gauche.",
        STOCK_LOCK_LABEL       = "Verrouiller la mini-barre",
        STOCK_LOCK_TIP         = "Empêche de déplacer accidentellement la mini-barre MD/MG.",
        STOCK_SCALE_LABEL      = "Échelle mini-barre",
        STOCK_SCALE_TIP        = "Ajuste la taille de la mini-barre MD/MG (50% - 200%).\nCurseur, +/- ou molette (Maj : 1%).\nClic droit pour réinitialiser à 100%.",
        ASSIGN_TIP             = "Clic : Assigner à %s",

        -- Weapon indicators
        MH_SHORT               = "MD",
        OH_SHORT               = "MG",
        MH_FULL                = "Main Droite",
        OH_FULL                = "Main Gauche",
        POISON_NONE            = "AUCUN",
        POISON_OTHER           = "AUTRE",
        ENCHANT_UNKNOWN        = "Enchantement d'arme",
        WEAPON_TIP_ACTIVE      = "Actif : %s",
        WEAPON_TIP_MISMATCH    = "Ce poison n'est pas celui actuellement appliqué.",
        WEAPON_TIP_TIME        = "Temps restant : %s",
        WEAPON_TIP_CHARGES     = "Charges restantes : %d",
        WEAPON_TIP_NONE        = "Aucun poison actif sur cette arme.",
        WEAPON_TIP_NO_WEAPON   = "Aucune arme équipée dans cet emplacement.",

        -- Poison family short names (UI labels)
        FAMILY_instant         = "Instantané",
        FAMILY_deadly          = "Mortel",
        FAMILY_crippling       = "Affaiblissant",
        FAMILY_mindnumbing     = "Distraction",
        FAMILY_wound           = "Douloureux",
        DIRECT_flashpowder     = "Poudre éclipsante",
        DIRECT_TIP_BUY_ONLY    = "Acheté directement chez le vendeur (Disparition)",

        -- Apply button tooltips
        APPLY_TIP_HINT         = "Clic Gauche : Main Droite | Clic Droit : Main Gauche",
        APPLY_TIP_STOCK        = "En sac : %d  |  Cible : %d",
        APPLY_TIP_ACTIVE_RANK  = "Rang utilisé : %s",
        APPLY_TIP_EMPTY        = "Aucun poison de cette famille dans vos sacs.",
        APPLY_TIP_COMBAT       = "Mise à jour en attente (combat en cours).",

        -- Stock & Craft drawer
        STOCK_TITLE            = "Stock & Craft",
        STOCK_WHEEL_HINT       = "Molette ou +/- pour ajuster le quota (crans de 5, Maj : 1)",
        STOCK_RECIPE_SCANNED   = "Recettes Poisons synchronisées",
        STOCK_RECIPE_FALLBACK  = "Ouvrez le métier Poisons pour synchroniser vos recettes exactes",
        STOCK_REAGENTS_HEADER  = "Composants à acheter :",
        STOCK_ALL_MET          = "Tous les quotas de poisons sont atteints.",
        STOCK_REAGENTS_READY   = "Composants prêts en sac pour la fabrication.",
        STOCK_AUTOBUY_LABEL    = "Achat auto vendeur",
        STOCK_AUTOBUY_TIP      = "Achète automatiquement les composants manquants chez les vendeurs de poisons.",
        BTN_BUY                = "Acheter les compos",
        BTN_BUY_TIP            = "Acheter uniquement les composants manquants auprès du vendeur ouvert.",
        BTN_BUY_NEED_VENDOR    = "Parlez à un vendeur de composants de poisons.",
        BTN_CRAFT              = "Fabriquer (%d)",
        BTN_CRAFT_OPEN_TIP     = "Ouvre le métier Poisons pour lancer la fabrication.",
        BTN_CRAFT_RUN_TIP      = "Lance la fabrication des poisons manquants.",
        BTN_CRAFT_NONE_TIP     = "Aucun poison manquant à fabriquer.",
        BTN_CRAFT_NO_REAGENTS  = "Composants insuffisants en sac pour fabriquer.",
        CRAFT_QUEUE_HEADER     = "Poisons à fabriquer :",

        -- Minimap button tooltip
        MINIMAP_TIP_LEFT       = "Clic Gauche : Ouvrir les paramètres & achats",
        MINIMAP_TIP_RIGHT      = "Clic Droit : Afficher / masquer la mini-barre MD/MG",
        MINIMAP_TIP_DRAG       = "Maintenir et glisser pour déplacer le bouton",

        -- Chat messages
        MSG_LOADED             = "Chargé. Tapez |cFFB4FF1E/pc|r pour configurer ou |cFFB4FF1E/pc help|r.",
        MSG_LANG_CHANGED       = "Langue changée en |cFFB4FF1EFrançais|r.",
        MSG_AUTOBUY_ON         = "Achat automatique chez le vendeur : |cFFB4FF1EACTIVÉ|r.",
        MSG_AUTOBUY_OFF        = "Achat automatique chez le vendeur : |cFFF59E0BDÉSACTIVÉ|r.",
        MSG_LOCK_ON            = "Mini-barre MD/MG : |cFFB4FF1EVERROUILLÉE|r.",
        MSG_LOCK_OFF           = "Mini-barre MD/MG : |cFFF59E0BDÉVERROUILLÉE|r (déplaçable).",
        MSG_SCALE_CHANGED      = "Échelle de la mini-barre réglée à |cFFB4FF1E%d%%|r.",
        MSG_SCALE_CURRENT      = "Échelle actuelle de la mini-barre : |cFFB4FF1E%d%%|r (utilisez /pc scale 50-200 ou reset).",
        MSG_POS_RESET          = "Positions et échelle de la mini-barre, config et minicarte réinitialisées.",
        MSG_BOUGHT_SUMMARY     = "Restock acheté : %s",
        MSG_NOTHING_TO_BUY     = "Aucun composant manquant à acheter chez ce vendeur.",
        MSG_NOT_ENOUGH_MONEY   = "|cFFF59E0BFonds insuffisants pour terminer l'achat des composants.|r",
        MSG_RECIPES_SYNCED     = "%d recette(s) de poison synchronisée(s).",
        MSG_CRAFTING           = "Fabrication : %dx %s",
        MSG_CRAFT_NO_SKILL     = "|cFFF59E0BRecette introuvable dans votre fenêtre Poisons.|r",
        MSG_CRAFT_NEED_MATS    = "|cFFF59E0BComposants insuffisants en sac pour fabriquer les poisons manquants.|r",
        MSG_IN_COMBAT          = "|cFFF59E0BImpossible de modifier les boutons sécurisés en combat.|r",
        ERR_INVALID_LANG       = "|cFFEF4444Langue invalide. Utilisez /pc lang fr ou /pc lang en.|r",
        ERR_INVALID_SCALE      = "|cFFEF4444Échelle invalide. Utilisez /pc scale [50-200] (ex : /pc scale 120 ou 1.2) ou /pc scale reset.|r",

        -- Help
        HELP_HEADER            = "Commandes disponibles :",
        HELP_TOGGLE            = "Afficher / masquer la mini-barre MD/MG",
        HELP_STOCK             = "Ouvrir / fermer la fenêtre Paramètres & Achats",
        HELP_LOCK              = "Verrouiller / déverrouiller la mini-barre MD/MG",
        HELP_SCALE             = "Modifier l'échelle de la mini-barre (50% - 200%)",
        HELP_AUTOBUY           = "Activer / désactiver l'achat automatique vendeur",
        HELP_LANG              = "Basculer entre Français et Anglais",
        HELP_RESET             = "Réinitialiser les positions",

        -- Fallback reagent names (used only while GetItemInfo cache loads)
        REAGENT_3371           = "Fiole vide",
        REAGENT_3372           = "Fiole plombée",
        REAGENT_8925           = "Fiole de cristal",
        REAGENT_2928           = "Poussière de décomposition",
        REAGENT_8924           = "Poussière de détérioration",
        REAGENT_2930           = "Essence de douleur",
        REAGENT_8923           = "Essence d'agonie",
        REAGENT_5173           = "Herbe mortelle",
        REAGENT_5140           = "Poudre éclipsante",

        -- Fallback sharpening stone & weightstone names (while item cache loads)
        STONE_18262            = "Pierre à aiguiser élémentaire",
        STONE_23122            = "Pierre à aiguiser consacrée",
        STONE_12404            = "Pierre à aiguiser dense",
        STONE_7964             = "Pierre à aiguiser solide",
        STONE_2871             = "Pierre à aiguiser lourde",
        STONE_2863             = "Pierre à aiguiser grossière",
        STONE_2862             = "Pierre à aiguiser brute",
        STONE_12643            = "Caillou dense",
        STONE_7965             = "Caillou solide",
        STONE_3241             = "Caillou lourd",
        STONE_3240             = "Caillou grossier",
        STONE_3239             = "Caillou brut",
    },

    en = {
        -- General / Titlebar
        ADDON_TITLE            = "PoisonCraft",
        LANG_CODE              = "EN",
        BTN_STOCK              = "Config",
        BTN_CLOSE_TIP          = "Close configuration window",
        BTN_LANG_TIP           = "Switch language (English / French)",
        BTN_STOCK_TIP          = "Toggle configuration & stock panel",

        -- Minimalist Bar
        HANDLE_TIP_CLICK       = "Click: Open settings & restock panel",
        HANDLE_TIP_DRAG        = "Drag to position under your portrait",
        HANDLE_TIP_LOCKED      = "Mini-bar locked (/pc lock to unlock)",
        SLOT_ASSIGNED          = "Assigned poison: %s",
        SLOT_CLICK_APPLY       = "Left-Click: Apply to %s",
        SLOT_WHEEL_CYCLE       = "Mouse wheel: Cycle poison",
        STONE_TITLE            = "Sharpening Stone (%s)",
        WEIGHTSTONE_TITLE      = "Weightstone (%s)",
        STONE_ASSIGNED         = "Selected: %s",
        STONE_STOCK            = "In bags: %d",
        STONE_EMPTY            = "None of this stone in your bags.",
        STONE_WHEEL_CYCLE      = "Mouse wheel: Cycle stone",
        STOCK_STONES_LABEL     = "Show sharpening & weightstones",
        STOCK_STONES_TIP       = "Shows compact sharpening stone & weightstone buttons underneath MH / OH (auto-matches sharp vs blunt weapons).",
        SECTION_WEAPONS        = "Mini-Bar Poisons (MH / OH)",
        SECTION_QUOTAS         = "Quotas & Auto-Restock",
        STOCK_SHOWBAR_LABEL    = "Show MH / OH mini-bar",
        STOCK_SHOWBAR_TIP      = "Shows or hides the minimalist floating Main Hand / Off-Hand poison bar.",
        STOCK_LOCK_LABEL       = "Lock mini-bar position",
        STOCK_LOCK_TIP         = "Prevents accidentally dragging the MH/OH mini-bar.",
        STOCK_SCALE_LABEL      = "Mini-bar scale",
        STOCK_SCALE_TIP        = "Adjusts the MH/OH mini-bar size (50% - 200%).\nDrag slider, use +/- or mouse wheel (Shift: 1%).\nRight-click to reset to 100%.",
        ASSIGN_TIP             = "Click: Assign to %s",

        -- Weapon indicators
        MH_SHORT               = "MH",
        OH_SHORT               = "OH",
        MH_FULL                = "Main Hand",
        OH_FULL                = "Off-Hand",
        POISON_NONE            = "NONE",
        POISON_OTHER           = "SWAP",
        ENCHANT_UNKNOWN        = "Weapon Enchant",
        WEAPON_TIP_ACTIVE      = "Active: %s",
        WEAPON_TIP_MISMATCH    = "Selected poison is not currently applied.",
        WEAPON_TIP_TIME        = "Time remaining: %s",
        WEAPON_TIP_CHARGES     = "Charges remaining: %d",
        WEAPON_TIP_NONE        = "No poison active on this weapon.",
        WEAPON_TIP_NO_WEAPON   = "No weapon equipped in this slot.",

        -- Poison family short names (UI labels)
        FAMILY_instant         = "Instant",
        FAMILY_deadly          = "Deadly",
        FAMILY_crippling       = "Crippling",
        FAMILY_mindnumbing     = "Mind-Numbing",
        FAMILY_wound           = "Wound",
        DIRECT_flashpowder     = "Flash Powder",
        DIRECT_TIP_BUY_ONLY    = "Purchased directly from vendor (Vanish)",

        -- Apply button tooltips
        APPLY_TIP_HINT         = "Left-Click: Main Hand | Right-Click: Off-Hand",
        APPLY_TIP_STOCK        = "In bags: %d  |  Target: %d",
        APPLY_TIP_ACTIVE_RANK  = "Selected rank: %s",
        APPLY_TIP_EMPTY        = "No poison of this family in your bags.",
        APPLY_TIP_COMBAT       = "Update queued (in combat).",

        -- Stock & Craft drawer
        STOCK_TITLE            = "Stock & Craft",
        STOCK_WHEEL_HINT       = "Mouse wheel or +/- to adjust target (step 5, Shift: 1)",
        STOCK_RECIPE_SCANNED   = "Poison recipes synced",
        STOCK_RECIPE_FALLBACK  = "Open your Poisons window to sync your exact learned recipes",
        STOCK_REAGENTS_HEADER  = "Reagents to buy:",
        STOCK_ALL_MET          = "All poison quotas are met.",
        STOCK_REAGENTS_READY   = "Reagents ready in bags for crafting.",
        STOCK_AUTOBUY_LABEL    = "Auto-buy at vendor",
        STOCK_AUTOBUY_TIP      = "Automatically purchase missing reagents when visiting a poison vendor.",
        BTN_BUY                = "Buy Reagents",
        BTN_BUY_TIP            = "Buy only the missing reagents from the open vendor.",
        BTN_BUY_NEED_VENDOR    = "Talk to a poison reagent vendor first.",
        BTN_CRAFT              = "Craft (%d)",
        BTN_CRAFT_OPEN_TIP     = "Opens the Poisons trade skill window to start crafting.",
        BTN_CRAFT_RUN_TIP      = "Crafts the missing poisons.",
        BTN_CRAFT_NONE_TIP     = "No missing poisons to craft.",
        BTN_CRAFT_NO_REAGENTS  = "Not enough reagents in bags to craft.",
        CRAFT_QUEUE_HEADER     = "Poisons to craft:",

        -- Minimap button tooltip
        MINIMAP_TIP_LEFT       = "Left-Click: Open settings & restock panel",
        MINIMAP_TIP_RIGHT      = "Right-Click: Show / hide MH/OH mini-bar",
        MINIMAP_TIP_DRAG       = "Drag to move button around the minimap",

        -- Chat messages
        MSG_LOADED             = "Loaded. Type |cFFB4FF1E/pc|r to configure or |cFFB4FF1E/pc help|r.",
        MSG_LANG_CHANGED       = "Language switched to |cFFB4FF1EEnglish|r.",
        MSG_AUTOBUY_ON         = "Auto-buy at vendor: |cFFB4FF1EENABLED|r.",
        MSG_AUTOBUY_OFF        = "Auto-buy at vendor: |cFFF59E0BDISABLED|r.",
        MSG_LOCK_ON            = "MH/OH mini-bar: |cFFB4FF1ELOCKED|r.",
        MSG_LOCK_OFF           = "MH/OH mini-bar: |cFFF59E0BUNLOCKED|r (draggable).",
        MSG_SCALE_CHANGED      = "Mini-bar scale set to |cFFB4FF1E%d%%|r.",
        MSG_SCALE_CURRENT      = "Current mini-bar scale: |cFFB4FF1E%d%%|r (use /pc scale 50-200 or reset).",
        MSG_POS_RESET          = "Mini-bar scale and all window/minimap positions reset.",
        MSG_BOUGHT_SUMMARY     = "Restock purchased: %s",
        MSG_NOTHING_TO_BUY     = "No missing reagents to buy from this vendor.",
        MSG_NOT_ENOUGH_MONEY   = "|cFFF59E0BNot enough money to finish buying reagents.|r",
        MSG_RECIPES_SYNCED     = "Synced %d poison recipe(s).",
        MSG_CRAFTING           = "Crafting: %dx %s",
        MSG_CRAFT_NO_SKILL     = "|cFFF59E0BRecipe not found in your Poisons window.|r",
        MSG_CRAFT_NEED_MATS    = "|cFFF59E0BNot enough reagents in bags to craft missing poisons.|r",
        MSG_IN_COMBAT          = "|cFFF59E0BCannot update secure buttons during combat.|r",
        ERR_INVALID_LANG       = "|cFFEF4444Invalid language. Use /pc lang fr or /pc lang en.|r",
        ERR_INVALID_SCALE      = "|cFFEF4444Invalid scale. Use /pc scale [50-200] (e.g. /pc scale 120 or 1.2) or /pc scale reset.|r",

        -- Help
        HELP_HEADER            = "Available commands:",
        HELP_TOGGLE            = "Show / hide the MH/OH mini-bar",
        HELP_STOCK             = "Open / close the Settings & Restock window",
        HELP_LOCK              = "Lock / unlock the MH/OH mini-bar",
        HELP_SCALE             = "Change the mini-bar scale (50% - 200%)",
        HELP_AUTOBUY           = "Toggle auto-buy at poison vendors",
        HELP_LANG              = "Switch between French and English",
        HELP_RESET             = "Reset all window positions",

        -- Fallback reagent names (used only while GetItemInfo cache loads)
        REAGENT_3371           = "Empty Vial",
        REAGENT_3372           = "Leaded Vial",
        REAGENT_8925           = "Crystal Vial",
        REAGENT_2928           = "Dust of Decay",
        REAGENT_8924           = "Dust of Deterioration",
        REAGENT_2930           = "Essence of Pain",
        REAGENT_8923           = "Essence of Agony",
        REAGENT_5173           = "Deathweed",
        REAGENT_5140           = "Flash Powder",

        -- Fallback sharpening stone & weightstone names (while item cache loads)
        STONE_18262            = "Elemental Sharpening Stone",
        STONE_23122            = "Consecrated Sharpening Stone",
        STONE_12404            = "Dense Sharpening Stone",
        STONE_7964             = "Solid Sharpening Stone",
        STONE_2871             = "Heavy Sharpening Stone",
        STONE_2863             = "Coarse Sharpening Stone",
        STONE_2862             = "Rough Sharpening Stone",
        STONE_12643            = "Dense Weightstone",
        STONE_7965             = "Solid Weightstone",
        STONE_3241             = "Heavy Weightstone",
        STONE_3240             = "Coarse Weightstone",
        STONE_3239             = "Rough Weightstone",
    },
}

PC.Locales = LOCALES

function PC:GetLang()
    if self.db and (self.db.lang == "fr" or self.db.lang == "en") then
        return self.db.lang
    end
    return (GetLocale() == "frFR") and "fr" or "en"
end

function PC:L(key, ...)
    local lang = self:GetLang()
    local dict = LOCALES[lang] or LOCALES.en
    local text = dict[key] or LOCALES.en[key] or key
    if select("#", ...) > 0 then
        return string.format(text, ...)
    end
    return text
end
