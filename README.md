# PoisonCraft

> **All-in-one Rogue Toolbox: 1-click poisons & stones, smart vendor restocking, manual Raid Consumables AH prep & 1-key lockpicking for World of Warcraft (Forever / Classic Era) — 100% Bilingual EN / FR.**
>
> **Boîte à outils Voleur tout-en-un : poisons & pierres en 1 clic, restock vendeur intelligent, conso Raid à l'HV et crochetage rapide pour World of Warcraft (Forever / Classic Era) — 100 % Bilingue FR / EN.**

[![WoW Versions](https://img.shields.io/badge/WoW-Forever%201.60.x%20%7C%20Classic%20Era%201.15.x-76FF03?style=flat-square&labelColor=0B0D0F)](https://www.curseforge.com/wow/addons)
[![Class](https://img.shields.io/badge/Class-Rogue%20Only-FFF468?style=flat-square&labelColor=0B0D0F)](#)
[![Languages](https://img.shields.io/badge/Languages-FR%20%7C%20EN-B4FF1E?style=flat-square&labelColor=0B0D0F)](#)

---

## English

### Features

- **Minimalist Floating MH / OH Mini-Bar**
  - Designed to stay permanently under your player portrait (`132 × 60 px`, zero titlebar clutter).
  - **1-Click Application**: Left-click **MH** (Main Hand, slot 16) or **OH** (Off-Hand, slot 17) to apply your assigned poison (automatically picks the highest rank in your bags and confirms the weapon overwrite popup).
  - **Live Weapon Tracking**: Polls `GetWeaponEnchantInfo()` every `0.5s` with single-line countdowns (`22m`, `45s`, `NONE`) and dynamic status borders:
    - Electric Lime `#76FF03` — active & healthy
    - Amber `#F59E0B` — `<= 3 min` or `<= 10` charges left
    - Blood Red `#EF4444` — no poison applied
  - **Mouse-Wheel Poison Switching (In-Combat Safe)**: Scroll over **MH** or **OH** to cycle between all 5 poison families on the fly — even during combat (`SecureHandlerMouseWheelTemplate`) — with instant amber `SWAP` indicator if the selected poison differs from the active one.
  - **Compact Sharpening & Weightstones Row**: Optional slim strip right beneath **MH** / **OH** for 1-click **Sharpening Stones** (*Elemental, Consecrated, Dense, Solid, Heavy, Coarse, Rough*) and **Weightstones** (*Dense, Solid, Heavy, Coarse, Rough*) with automatic sharp vs blunt weapon detection (Swords/Daggers/Axes vs Maces), independent live timer tracking (supports stacked Poisons + Stones on WoW Forever!), and in-combat mouse-wheel switching.
  - **Lockable Position & Adjustable Scale**: Drag via the left logo handle, lock it in place so you never mis-drag in combat, and scale the mini-bar cleanly from `50%` to `200%` (slider, `-`/`+`, mouse wheel, right-click to reset, or `/pc scale`).

- **Smart Vendor Auto-Restocking & 1-Click Crafting**
  - **Per-Character Quotas**: Set target counts for all 5 Classic poison families (*Instant, Deadly, Crippling, Mind-Numbing, Wound*) plus **Flash Powder** (*Vanish*) via mouse wheel or `-`/`+` (step of `5`, hold `Shift` for `1`).
  - **Exact Differential Calculation**: Subtracts both poisons already in your bags **and** reagents already in your bags before computing what to buy.
  - **Automatic Poison Vendor Detection**: Automatically opens the Configuration & Stock panel when speaking to any Rogue poison vendor, and purchases the exact missing reagent quantities (including individual vial counts for 5-stack items).
  - **Dynamic Recipe Sync**: Automatically scans your learned max-rank recipes when opening the **Poisons** profession window (supports both Classic `TradeSkillFrame` and modern `C_TradeSkillUI` on WoW Forever `16001`).
  - **1-Click Crafting**: Click **`Craft (X)`** to open Poisons and craft your missing vials.

- **Raid Consumables Tab (Auction House — 100% Manual & Safe)**
  - **Zero Auto-Buy**: Opening the Auction House only runs a read-only live price scan — every purchase requires explicit user confirmation.
  - **34 Raid Consumables across 12 Categories**: *Agility, Strength, Attack Power, Flasks, Food, Additional Food, Potions, Additional Potions, Explosives, Stamina, Energy Regeneration,* and *Sharpening & Weightstones* (compatible with both modern `C_AuctionHouse` on WoW Forever `16001` and Classic `AuctionFrame`).
  - **Exact Live AH Refill Cost**: Walks multi-tier AH orderbooks to display accurate per-item and total refill prices (gold/silver/copper), flagging partial stock, unavailable listings, or insufficient gold.
  - **Per-Item or Guided Table Refill**: Click **Refill** on any single consumable (Right-Click to search directly in Blizzard's AH window), or click **Refill Table** to step through missing items with a live verified confirmation bar (**Confirm** / **Skip** / **Cancel**) and automatic mailbox tracking.
  - **Non-Stackable Conflict Guard**: Highlights conflicting categories (`CONFLICT (2/1)`) in red and blocks refills if 2+ mutually exclusive buffs are selected in the same non-stackable category.
  - **Automatic Rogue Flask Detection**: Reads live Melee Hit (`8%` cap) and Expertise (`6.5%` cap) stats to badge the best Hyjal / Barrow Deeps flask (`[REC]`) with a 1-click **Pick** button and reminds you to use **Flask of the Titans** outside Hyjal (Onyxia, MC, BWL…).
  - **Floating 1-Click Raid Consumables & Dynamites Bar**: Movable, lockable, resizable (`50%`–`200%` + `Shift + Wheel` on handle), configurable grid (`1`–`12` columns) populated automatically from your selected raid consumables & explosives — combat-safe 1-click usage (`SecureActionButtonTemplate`), live cooldown swipes, and active buff timers/borders.

- **Quick Lockpicking (Bags & Trade Window — EasyLockpick-Style)**
  - **1-Click / 1-Key Sequential Unlock & Loot**: Automatically shows a compact floating Dark Rogue button whenever you have locked boxes in your bags or a lockbox in Trade — press once to cast **Pick Lock**, press again to **open & loot** the unlocked box, then move seamlessly to the next box (bindable via **Key Bindings → PoisonCraft**).
  - **Automatic Skill Filtering**: Detects your current *Lockpicking* skill and automatically skips lockboxes that are too high level so your queue never gets stuck.
  - **Smart Trade Window Button**: Displays a taint-free **Pick Lock** button right next to the *"Will not be traded"* slot (`TradeRecipientItem7`) whenever another player offers a lockbox to unlock.
  - **Direct Bag Modifier-Click**: Hold **`Alt`** (configurable: `Alt` / `Ctrl` / `Shift` / `Off`) and Left-Click any locked box directly in your bags — compatible with Blizzard bags and bag addons (*Bagnon, ElvUI, BetterBags, Baganator*, etc.).

- **Custom Dark Rogue / Electric Lime Design**
  - Built 100% with `BackdropTemplate` (zero default Blizzard chrome) and a custom cel-shaded circular minimap button.
  - **100% Locale-Independent**: All item, vendor, and recipe lookups use WoW `itemIDs` and native APIs.
  - **Instant EN / FR Switch**: Auto-detects client language on first load; toggle anytime via the **`EN`/`FR`** button or `/pc lang` with no `/reload` required.
  - **Rogue-Only Footprint**: Automatically stays idle on non-Rogue characters.

### Controls & Slash Commands

| Action / Command | Description |
| :--- | :--- |
| **Minimap Left-Click** / `/pc` / `/poison` | Open / close the Settings & Restock window |
| `/pc raid` / `/pc hv` / `/pc ah` | Open directly on the Raid Consumables (AH) tab |
| `/pc raidbar [lock\|scale\|cols]` | Toggle, lock, resize, or reshape the floating Raid Consums & Dynamites bar |
| `/pc autoah` | Toggle auto-opening PoisonCraft when opening the Auction House |
| `/pc lockpick` / `/pc lp` | Toggle quick lockpicking (bags, trade button & keybind) |
| **Minimap Right-Click** / `/pc bar` | Show / hide the minimalist MH / OH mini-bar |
| **Mini-bar Left-Click (MH / OH)** | Apply assigned poison to Main Hand / Off-Hand |
| **Mini-bar Mouse Wheel (MH / OH)** | Cycle assigned poison family for that hand |
| `/pc lock` | Lock / unlock the mini-bar position |
| `/pc scale [50-200\|reset]` | Resize the floating mini-bar (`50%` to `200%`, or `reset` to `100%`) |
| `/pc autobuy` | Toggle automatic vendor reagent purchasing |
| `/pc lang [fr\|en]` | Switch language instantly without `/reload` |
| `/pc reset` | Reset positions of the mini-bar, config window, and minimap button |
| `/pc help` | Print available commands in chat |

### Installation

1. **Via CurseForge App** *(recommended)*: Search for **PoisonCraft** and click **Install**.
2. **Manual**: Download the latest release and extract the `PoisonCraft` folder into:
   - **WoW Forever**: `World of Warcraft/_forever_/Interface/AddOns/PoisonCraft/`
   - **WoW Classic Era**: `World of Warcraft/_classic_era_/Interface/AddOns/PoisonCraft/`

---

## Français

### Fonctionnalités

- **Mini-barre flottante MD / MG ultra-minimaliste**
  - Conçue pour rester en permanence sous votre portrait (`132 × 60 px`, sans barre de titre ni surcharge).
  - **Application en 1 clic** : Clic gauche sur **MD** (Main Droite, slot 16) ou **MG** (Main Gauche, slot 17) pour poser directement le poison assigné (sélectionne automatiquement le rang le plus élevé dans vos sacs et valide la confirmation).
  - **Suivi en direct** : Vérifie `GetWeaponEnchantInfo()` toutes les `0.5s` avec affichage du temps restant sur une seule ligne (`22m`, `45s`, `AUCUN`) et bordures dynamiques :
    - Vert lime `#76FF03` — poison actif
    - Ambre `#F59E0B` — moins de `3 min` ou `<= 10` charges restantes
    - Rouge sang `#EF4444` — arme sans poison
  - **Changement rapide à la molette (même en combat)** : Faites défiler la molette sur **MD** ou **MG** pour changer instantanément de poison — y compris en plein combat (`SecureHandlerMouseWheelTemplate`) — avec indicateur ambre `AUTRE` si le poison sélectionné diffère de celui actif.
  - **Rangée compacte Pierres à aiguiser & Cailloux** : Bandeau discret et activable sous **MD** / **MG** pour poser en 1 clic vos **Pierres à aiguiser** (*Élémentaire, Consacrée, Dense, Solide, Lourde, Grossière, Brute*) et **Cailloux** (*Dense, Solide, Lourd, Grossier, Brut*) avec détection automatique arme tranchante / masse, suivi indépendant du temps restant (compatible cumul Poison + Pierre/Caillou sur WoW Forever) et molette en combat.
  - **Position verrouillable & Échelle ajustable** : Déplacez la barre via la poignée gauche (logo), verrouillez-la pour éviter tout déplacement involontaire en combat, et ajustez son échelle de `50%` à `200%` (curseur, `-`/`+`, molette, clic droit pour réinitialiser, ou `/pc scale`).

- **Restock automatique intelligent & Fabrication en 1 clic**
  - **Quotas par personnage** : Définissez vos objectifs pour les 5 familles de poisons (*Instantané, Mortel, Affaiblissant, Distraction, Douloureux*) ainsi que la **Poudre éclipsante** (*Disparition*) à la molette ou via `-`/`+` (crans de `5`, `Maj` pour `1`).
  - **Calcul différentiel exact** : Soustrait les poisons déjà en sac **et** les composants déjà possédés avant d'acheter uniquement le strict nécessaire.
  - **Ouverture & achat automatiques chez le vendeur** : Ouvre automatiquement la fenêtre Paramètres & Achats devant un vendeur de poisons et achète les quantités exactes manquantes (y compris à l'unité pour les fioles vendues par lots de 5).
  - **Synchronisation dynamique des recettes** : Scanne automatiquement vos rangs max appris à l'ouverture du métier **Poisons** (compatible Classic `TradeSkillFrame` et WoW Forever `16001` `C_TradeSkillUI`).
  - **Fabrication en 1 clic** : Cliquez sur **`Fabriquer (X)`** pour ouvrir Poisons et lancer la fabrication des fioles manquantes.

- **Onglet Consommables Raid (Hôtel des Ventes — 100 % Manuel & Sécurisé)**
  - **Zéro achat automatique** : l'ouverture de l'HV lance uniquement un scan de prix en lecture seule ; chaque achat demande une confirmation manuelle explicite.
  - **34 consommables raid répartis en 12 catégories** : *Agilité, Force, Puissance d'attaque, Flacons, Nourriture, Nourriture bonus, Potions, Potions bonus, Explosifs, Endurance, Régénération d'énergie* et *Pierres & Cailloux* (compatible API moderne `C_AuctionHouse` sur WoW Forever `16001` et HV Classique `AuctionFrame`).
  - **Coût total du refill selon l'HV** : calcule le prix exact en parcourant les paliers du carnet d'ordres HV (prix par ligne + total global), avec alerte si le stock HV est partiel, indisponible ou si vos fonds sont insuffisants.
  - **Refill ciblé ou par tableau** : cliquez **Refill** sur un composant précis (Clic Droit pour l'ouvrir dans la fenêtre HV), ou **Refill Tableau** pour enchaîner vos manquants via la barre de confirmation en direct (**Confirmer** / **Passer** / **Annuler**) avec suivi automatique du courrier.
  - **Protection anti-doublons non stackables** : affiche une erreur rouge bloquante (`CONFLIT (2/1)`) si plusieurs consommables d'une même catégorie non stackable sont sélectionnés.
  - **Détection automatique du Flacon Rogue** : lit vos stats en direct (**Toucher `8%`** & **Expertise `6,5%`**), affiche un badge **`[RECO]`** sur le meilleur flacon à Hyjal / Barrow Deeps avec bouton **`Choisir`** en 1 clic, et rappelle le **Flacon des Titans** hors Hyjal (Onyxia, MC, BWL…).
  - **Barre flottante 1-clic Conso Raid & Dynamites** : déplaçable librement, verrouillable, redimensionnable (`50%`–`200%` + `Maj + Molette` sur la poignée) et modulable (`1` à `12` colonnes) — remplie automatiquement avec vos consommables & explosifs cochés, utilisables en combat (`SecureActionButtonTemplate`) avec cooldowns en direct et suivi des buffs actifs.

- **Crochetage rapide (Sacs & Fenêtre d'échange — style EasyLockpick)**
  - **Déverrouillage & Ouverture en 1 clic / 1 touche** : affiche automatiquement un bouton flottant compact dès qu'un coffre verrouillé est détecté (en sac ou en échange) — 1er clic pour lancer **Crochetage**, 2e clic pour **ouvrir & looter** le coffre, puis passage automatique au suivant (raccourci clavier configurable dans **Raccourcis → PoisonCraft**).
  - **Filtrage automatique par niveau** : lit votre compétence *Crochetage* et ignore automatiquement les coffres trop haut niveau pour ne jamais bloquer la file.
  - **Bouton dédié en fenêtre d'échange** : affiche un bouton **Crocheter** sans taint à côté de l'emplacement *"Ne sera pas échangé"* dès qu'un joueur vous propose un coffre à ouvrir.
  - **Clic direct dans les sacs** : maintenez **`Alt`** (réglable : `Alt` / `Ctrl` / `Maj` / `Off`) + Clic Gauche sur n'importe quel coffre verrouillé dans vos sacs (compatible sacs Blizzard et addons : *Bagnon, ElvUI, BetterBags, Baganator*…).

- **Interface personnalisée Dark Rogue / Electric Lime**
  - Construite 100 % avec `BackdropTemplate` (zéro cadre Blizzard) et un bouton minicarte circulaire cel-shading sur mesure.
  - **Indépendant de la langue du client** : Repérage exclusif par `itemIDs` et API natives WoW.
  - **Bascule FR / EN à chaud** : Détection automatique au premier lancement et changement instantané via le bouton **`FR`/`EN`** ou `/pc lang` sans `/reload`.
  - **Exclusif Voleur (`ROGUE`)** : Ne charge aucun cadre sur vos autres classes.

### Commandes & Contrôles

| Action / Commande | Description |
| :--- | :--- |
| **Minicarte Clic Gauche** / `/pc` / `/poison` | Ouvrir / fermer la fenêtre Paramètres & Achats |
| `/pc raid` / `/pc hv` / `/pc ah` | Ouvrir directement l'onglet Consommables Raid (HV) |
| `/pc raidbar [lock\|scale\|cols]` | Afficher, verrouiller, redimensionner ou régler les colonnes de la barre Conso Raid |
| `/pc autoah` | Activer / désactiver l'ouverture automatique de PoisonCraft à l'HV |
| `/pc lockpick` / `/pc lp` | Activer / désactiver le crochetage rapide (coffres & échange) |
| **Minicarte Clic Droit** / `/pc bar` | Afficher / masquer la mini-barre MD / MG |
| **Mini-barre Clic Gauche (MD / MG)** | Appliquer le poison assigné sur Main Droite / Main Gauche |
| **Mini-barre Molette (MD / MG)** | Changer la famille de poison assignée à cette main |
| `/pc lock` | Verrouiller / déverrouiller la mini-barre |
| `/pc scale [50-200\|reset]` | Modifier l'échelle de la mini-barre (`50%` à `200%`, ou `reset` pour `100%`) |
| `/pc autobuy` | Activer / désactiver l'achat automatique chez le vendeur |
| `/pc lang [fr\|en]` | Basculer instantanément entre Français et Anglais |
| `/pc reset` | Réinitialiser la position de toutes les fenêtres et de la minicarte |
| `/pc help` | Afficher la liste des commandes dans le chat |

### Installation

1. **Via CurseForge App** *(recommandé)* : Recherchez **PoisonCraft** et cliquez sur **Installer**.
2. **Manuelle** : Téléchargez la dernière version et placez le dossier `PoisonCraft` dans :
   - **WoW Forever** : `World of Warcraft/_forever_/Interface/AddOns/PoisonCraft/`
   - **WoW Classic Era** : `World of Warcraft/_classic_era_/Interface/AddOns/PoisonCraft/`

---

## Packaging & Release (CurseForge)

This repository includes `.pkgmeta` (`package-as: PoisonCraft`) configured for automatic packaging via the CurseForge / BigWigs packager.
To publish a release on CurseForge, push a Git tag (e.g. `v1.0.0`) — `@project-version@` in `PoisonCraft.toc` will be replaced automatically during packaging.
