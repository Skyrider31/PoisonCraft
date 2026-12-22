# PoisonCraft

> **One-click Rogue poison application & smart vendor restocking for World of Warcraft (Forever / Classic Era) — 100% Bilingual EN / FR.**
>
> **Application de poisons Voleur en 1 clic & restock automatique intelligent chez le vendeur pour World of Warcraft (Forever / Classic Era) — 100 % Bilingue FR / EN.**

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

- **Custom Dark Rogue / Electric Lime Design**
  - Built 100% with `BackdropTemplate` (zero default Blizzard chrome) and a custom cel-shaded circular minimap button.
  - **100% Locale-Independent**: All item, vendor, and recipe lookups use WoW `itemIDs` and native APIs.
  - **Instant EN / FR Switch**: Auto-detects client language on first load; toggle anytime via the **`EN`/`FR`** button or `/pc lang` with no `/reload` required.
  - **Rogue-Only Footprint**: Automatically stays idle on non-Rogue characters.

### Controls & Slash Commands

| Action / Command | Description |
| :--- | :--- |
| **Minimap Left-Click** / `/pc` / `/poison` | Open / close the Settings & Restock window |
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

- **Interface personnalisée Dark Rogue / Electric Lime**
  - Construite 100 % avec `BackdropTemplate` (zéro cadre Blizzard) et un bouton minicarte circulaire cel-shading sur mesure.
  - **Indépendant de la langue du client** : Repérage exclusif par `itemIDs` et API natives WoW.
  - **Bascule FR / EN à chaud** : Détection automatique au premier lancement et changement instantané via le bouton **`FR`/`EN`** ou `/pc lang` sans `/reload`.
  - **Exclusif Voleur (`ROGUE`)** : Ne charge aucun cadre sur vos autres classes.

### Commandes & Contrôles

| Action / Commande | Description |
| :--- | :--- |
| **Minicarte Clic Gauche** / `/pc` / `/poison` | Ouvrir / fermer la fenêtre Paramètres & Achats |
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
