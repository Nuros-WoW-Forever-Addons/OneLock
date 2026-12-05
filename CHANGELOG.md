# Changelog

All notable changes to the **OneLock** addon suite will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed
- **In-Combat Nightfall Proc Detection (`OneLock_Procs/Alerts.lua`)**:
  - Added `SPELL_ACTIVATION_OVERLAY_GLOW_SHOW`, `SPELL_UPDATE_USABLE`, `C_SpellActivationOverlay.IsSpellOverlayed()`, and `C_Spell.GetSpellInfo(686).castTime == 0` detection across all Shadow Bolt ranks so Nightfall triggers immediately during combat rather than waiting for combat to end.

### Fixed
- **Nightfall / Shadow Trance Combat Proc Detection (`OneLock_Procs/Alerts.lua`)**:
  - Fixed `HasAnyBuff()` rejecting `C_UnitAuras.GetPlayerAuraBySpellID()` when the returned `AuraData` is flagged secret in combat, added `C_UnitAuras.GetAuraDataBySpellName()`, and added `COMBAT_TEXT_UPDATE` (`AURA_START`) and `CHAT_MSG_SPELL_PERIODIC_SELF_BUFFS` listeners.

### Fixed
- **Nightfall / Shadow Trance Proc Alerts (`OneLock_Procs/Alerts.lua`)**:
  - Expanded buff detection across multiple Shadow Trance / Nightfall IDs (`17941`, `264571`, `108558`), added `C_UnitAuras.GetAuraDataByIndex(..., "HELPFUL")`, added `SPELL_ACTIVATION_OVERLAY_SHOW` fallback trigger, and guarded `UI_ERROR_MESSAGE` against secret strings.
- **Demon Summoning Ring Login Visibility (`OneLock_Rings/Rings.lua`)**:
  - Added an automatic `1.0s` spellbook-ready retry loop (up to 15s) after `PLAYER_LOGIN` / `PLAYER_ENTERING_WORLD` until learned demon buttons populate, plus talent/actionbar change listeners.

### Fixed
- **Foreign Warlock DoT Isolation (`OneLock_Timers/Tracker.lua`)**:
  - Updated `ForEachUnitDebuff()` to query `C_UnitAuras.GetAuraDataByIndex(unit, i, "HARMFUL|PLAYER")` first and guarded `UnitIsUnit()` checks against secret booleans, preventing DoTs from nearby ungrouped Warlocks from appearing in your timers.

### Fixed
- **Demon Summoning Ring Login Visibility (`OneLock_Rings/Rings.lua`)**:
  - Renamed `OneLock_Rings_UpdateFrame` to eliminate the global frame name collision with `OneLock_Rings/Core.lua`.
  - Added `C_Spell.RequestLoadSpellData()` preloading for all Demon Summoning spells along with `SPELL_DATA_LOAD_RESULT` and `PLAYER_ALIVE` event handling so the Demons Ring always appears on login without toggling Options.

### Fixed
- **Multi-Target Dungeon Tracking & Dead Target Cleanup (`OneLock_Timers/Tracker.lua`)**:
  - Mapped `"target"` / `"mouseover"` / `"focus"` to their matching `"nameplate1..40"` token when `UnitGUID()` is secret in dungeon combat, allowing simultaneous multi-target DoT tracking.
  - Added `UNIT_HEALTH` and `IsUnitDeadOrGone()` cleanup across `PLAYER_TARGET_CHANGED`, `NAME_PLATE_UNIT_REMOVED`, `PLAYER_REGEN_ENABLED`, and garbage collection so timers clear immediately when targets die.

### Fixed
- **Soulstone Left-Click Use (`OneLock_Rings/Rings.lua`)**:
  - Replaced the oversized 346-character Soulstone `macrotext1` (which exceeded WoW's 255-character limit and cut off lower ranks like *Minor Soulstone*) with a compact `item:<id>` macro bound dynamically to your highest Soulstone in bags.
- **Dungeon & Party DoT Tracking Accuracy (`OneLock_Timers/Tracker.lua`)**:
  - Fixed `ForEachUnitDebuff()` to check `aura.isFromPlayerOrPlayerPet` (modern `AuraData` field) instead of only `aura.isPlayerAura`.
  - Preserved player-cast DoT timers when aura source metadata is secret in dungeon combat, stopped friendly party targeting from wiping `"target"` fallback timers, and filtered `UNIT_AURA` to trackable unit tokens.

### Added
- **Smart Corner & Center Grid Snapping, Red Snap-Line Highlights & `TOPLEFT` Persistence (`OneLock_Timers/Core.lua`, `Display.lua`, `Alerts.lua`, `SoulstoneTracker.lua`, `Rings.lua`)**:
  - Updated `SnapAnchorToGrid(anchor)` to evaluate all 4 corners and the Center of the dragged frame/shadow box against the center-anchored grid, snapping whichever edge/center is nearest.
  - Always converts and stores anchor positions as `TOPLEFT` coordinates (`point = "TOPLEFT"`, `relativePoint = "TOPLEFT"`) with 2-decimal precision.
  - Added `StartSnapDragTracking(anchor)` / `StopSnapDragTracking()` (`OneLockSnapHighlightFrame`) to highlight the target vertical and horizontal grid lines in bright red while dragging.

### Added
- **Soul Bag Auto-Detection & Cap Sync (`OneLock_Shards/ShardManager.lua`)**:
  - Automatically detects equipped Soul Bags across slots `1–5` and sets **Max Soul Shards Cap** to the sum of their slots.
  - Displays a chat notification and adjusts the cap whenever a Soul Bag is equipped or unequipped.
- **Soul Bag Purge Protection (`OneLock_Shards/ShardManager.lua`)**:
  - `PurgeOneExcessShard()` now skips all equipped Soul Bags so shards inside Soul Bags are never deleted.

### Added
- **Healthstone Auto-Trade & Custom Click Keybinds (`OneLock_Rings/Core.lua`, `Rings.lua`, `OneLock_Timers/OptionsUI.lua`)**:
  - Added customizable click-modifier keybinds in `/ol` under **OneLock: Rings** for **Trade Healthstone** (default `Left-Click`), **Create Healthstone** (default `Right-Click`), and **Use Healthstone** (default `Shift + Left-Click`), with automatic swap on collision.
  - Trading initiates trade with your friendly target and automatically places your highest-rank Healthstone into Trade Slot 1 when the trade window opens (`TRADE_SHOW`).

### Added
- **Highest-Rank Stone Creation & Tooltip Rank Display (`OneLock_Rings/Rings.lua`)**:
  - Added `ResolveHighestStoneCreateSpell()` scanning active learned spellbook slots by exact `spellID` so Right-Click binds to your true highest learned rank of Firestone, Healthstone, Soulstone, and Spellstone.
  - Updated stone button tooltips to display both the highest rank currently in bags (**Left-Click**) and the exact stone level/rank that will be created (**Right-Click**).

### Added
- **Eye of Kilrogg & 5-Button Demon Ring Arc (`OneLock_Rings/Rings.lua`)**:
  - Added *Eye of Kilrogg* at 9 o'clock and rearranged the Demon Summoning Radial Ring across a 5-point arc: *Eye of Kilrogg* (9), *Imp* (10–11), *Voidwalker* (12), *Succubus/Incubus* (1–2), and *Felhunter* (3).
- **Shared Succubus / Incubus Button & Default Option (`OneLock_Rings/Core.lua`, `Rings.lua`, `OneLock_Timers/OptionsUI.lua`)**:
  - Added a **Default Succubus / Incubus** toggle in `/ol` under **OneLock: Rings**.
  - Displays the selected default demon's icon and summons it on Left-Click, while Right-Click summons the alternate demon (when both are learned), with a dynamic mouseover tooltip.

### Added
- **General Alignment Grid & Snap-to-Grid (`OneLock_Timers/Core.lua`, `OptionsUI.lua`)**:
  - Added a **OneLock: General (Alignment Grid)** section at the top of `/ol` with **Show Grid**, **Grid Size** (`10–100 px`), and **Snap to Grid** controls.
  - Renders a centered screen alignment grid with cyan center crosshairs while Options is open, and magnetically snaps Timers, Proc Alerts, Soulstone Tracker, and Radial Rings on drag-stop when **Snap to Grid** is enabled.

### Added
- **Customizable Soulstone Announcement Texts (`OneLock_Shards/Core.lua`, `SoulstoneTracker.lua`, `OneLock_Timers/OptionsUI.lua`)**:
  - Added editable announcement templates in `/ol` for **On Cast**, **On Target Death**, **On Resurrect**, and **On Expire** using `%t` (Target), `%s` (Caster), and `%r` (Remaining Time) placeholders, plus a **Reset Announcement Texts** button.

### Fixed
- **Auto-Clear Soulstone Tracker on Group Departure (`OneLock_Shards/SoulstoneTracker.lua`)**:
  - Added `GROUP_ROSTER_UPDATE` handling so if a Soulstoned party/raid member leaves the group—or the Warlock leaves the party/raid—the active Soulstone timer bar automatically clears and resets.

### Removed
- **Purge Macro UI & Auto-Create Option (`OneLock_Timers/OptionsUI.lua`, `OneLock_Shards/Core.lua`)**:
  - Removed the `Auto-create Purge Macro` checkbox and `Create / Update Purge Macro Now` button from Options (excess shards are now purged directly by clicking the Stones Ring center Soul Shard globe).

### Added
- **Diablo-Style Fillable Soul Shard Globe (`OneLock_Rings/Rings.lua`, `Textures/GlobeFill.tga`, `Textures/GlobeGlass.tga`)**:
  - Replaced the Soul Shard item icon on the center Stones Ring button with a fillable 3D glass orb that fills proportionally (`shardCount / maxShards`) over a dark obsidian backing for high text legibility.
- **Customizable Ring & Globe Color Pickers (`OneLock_Rings/Core.lua`, `OneLock_Timers/OptionsUI.lua`)**:
  - Added color pickers in `/ol` for Globe Fill (Normal / Over Cap), Shard Count Text (<= Cap / Over Cap), Ring Borders (Normal / Over Cap), and Stone Counts (> 0 / 0), plus a `Reset Ring Colors` button.

### Changed
- **Unified Options Section Header (`OneLock_Timers/OptionsUI.lua`)**:
  - Restyled `OneLock: Rings (Radial Utility HUD)` using `AddSectionHeader()` to match the other `OneLock:` sections.

### Fixed
- **Demon Summon Flyout Detection (`OneLock_Rings/Rings.lua`)**:
  - Added `IsFlyoutSpellKnown()` using `GetFlyoutInfo` and `GetFlyoutSlotInfo` to detect learned demon summons (*Imp*, *Voidwalker*, *Succubus*) inside the Warlock *Summon Demon* spellbook flyout while keeping unlearned summons (*Felhunter*) hidden.
- **High-Contrast Shard & Stone Count Colors (`OneLock_Rings/Rings.lua`)**:
  - **Soul Shard Core**: Yellow when exceeding the shard cap; Green when at or below the cap.
  - **Satellite Stones**: White when 1 or more stones are in bags; Red when count is `0`.

### Fixed
- **Direct Button Count FontString (`OneLock_Rings/Rings.lua`)**:
  - Replaced decoupled `overlayFrame` and fragile `GetFont()`/`SetFont()` runtime manipulation with direct native `btn:CreateFontString(nil, "OVERLAY", ...)` on draw layer `OVERLAY` sub-layer 7.
  - Sits cleanly above the metallic border ring (`OVERLAY` sub-layer 1) and cooldown spiral with native drop shadows.
  - Restored prominent centered count numbers on the center Soul Shard core (inventory count) and satellite stones (`"1"` when available, `"0"` when depleted).
- **Slot-Validated Learned Spell Filtering (`OneLock_Rings/Rings.lua`)**:
  - Implemented `IsSlotLearnedSpell(slotIndex, bank)`: inspects `C_SpellBook.GetSpellBookItemInfo` and `C_SpellBook.GetSpellBookItemType` to strictly check for active learned spell (`Enum.SpellBookItemType.Spell == 1`).
  - `IsSpellKnownSafe` now routes `FindSpellBookSlotForSpell` results through `IsSlotLearnedSpell`, rejecting any slot mapped to `FutureSpell (2)`, `Flyout (4)`, or `isOffSpec`.
  - Unlearned abilities (Summon Felhunter, Ritual of Summoning, Create Firestone, Create Spellstone) now evaluate to `false` and remain hidden on low-level warlocks.
- **Immediate State Refresh on Settings Change (`OneLock_Rings/Rings.lua`)**:
  - Added `self:UpdateStones()` and `self:UpdateDemons()` invocations to `ApplySettings()`, ensuring counts and visibility refresh immediately when toggling options or moving frames.

### Fixed
- **Recessed Inset Icon Layout (`OneLock_Rings/Rings.lua`)**:
  - Inset icon and mask elements inside the button frame (5px padding on center 48px core, 3.5px on satellite 34px buttons) while keeping `border:SetAllPoints(btn)`.
  - Recessed circular mask, background texture, cooldown spiral, and highlight texture to match the inset icon, ensuring the metallic border frames the artwork cleanly with zero edge bleed.
- **Robust Unlearned & Future Spell Filtering (`OneLock_Rings/Rings.lua`)**:
  - Implemented multi-tier spell validation via `IsPlayerSpell(spellId)`, `C_Spell.IsSpellKnown`, `C_SpellBook.IsSpellKnown`, and `C_SpellBook.FindSpellBookSlotForSpell(spellId, false, false, false, false)`.
  - Filtered spellbook item types strictly: explicitly requires active learned spell (`itemType == 1` or `Enum.SpellBookItemType.Spell`) and rejects `Enum.SpellBookItemType.FutureSpell` (value 2), preventing higher-level abilities (Summon Felhunter, Create Firestone, Create Spellstone) from appearing on low-level warlocks.
  - Assigned numeric spell IDs to satellite stone buttons (`btnFire.spellId = 6366`, `btnHealth.spellId = 620`, `btnSoul.spellId = 693`, `btnSpell.spellId = 2362`) for direct engine validation.
- **High-Strata Centered Numeric Count Overlays (`OneLock_Rings/Rings.lua`)**:
  - Elevated `overlayFrame` to `HIGH` frame strata and frame level `btn:GetFrameLevel() + 30`, preventing the cooldown frame from occluding count text.
  - Configured font strings using `NumberFontNormalHuge` (center) and `NumberFontNormalLarge` (satellites) with an explicit 1px high-contrast `"OUTLINE"` and drop shadow, centered at `(0, 0)` over each button.
- **Nemotron Architecture & Safety Review**:
  - Verified logic with local NVIDIA Nemotron 3 Super 120B on GX10 confirming strict Lua 5.1 compliance and safe filtering for unlearned abilities.

### Fixed
- **Notch Removal & Pure Concentric Ring (`OneLock_Rings/Textures/CircleRing.tga`)**:
  - Eliminated the small tracking-blip circle artifact in the bottom-right quadrant of `CircleRing.tga` by rebuilding the texture with 360-degree rotational symmetry from the clean quadrant.
- **Centered Shard & Stone Counts with Elevated Overlays (`OneLock_Rings/Rings.lua`)**:
  - Centered all count numbers (`count:SetPoint("CENTER", overlayFrame, "CENTER", 0, 0)`) directly over each icon:
    - Center Shard count renders prominently in the middle of the Soul Shard core, displaying current inventory count and shifting to alert crimson when exceeding the cap.
    - Satellite stone counts render centered directly over each stone button with high-contrast text and drop shadows.
- **Reliable Spellbook Detection for Unlearned Spells (`OneLock_Rings/Rings.lua`)**:
  - Implemented primary spell detection using `C_SpellBook.FindSpellBookSlotForSpell(spellIdentifier, false, false, false, false)`, which returns `nil` for unlearned abilities (explicitly excluding future spells and offspec entries).
  - Unlearned spells (e.g. Firestone, Spellstone, Felhunter) now reliably evaluate as unlearned and stay hidden until trained.

### Fixed
- **Clean Circular Icon Masking & Rim Alignment (`OneLock_Rings/Rings.lua`)**:
  - Replaced native square `UI-ActionButton-Border` and broken legacy mask with custom dedicated circular mask and ring textures (`CircleMask.tga` and `CircleRing.tga`).
  - Implemented modern WoW 11.0+ / 1.60.1 `CreateMaskTexture()` and `AddMaskTexture()` pipeline to perfectly clip icon corners to a smooth circle, eliminating the square actionbutton silhouette.
  - Sized the circular metallic rim to wrap the exact outer perimeter of each button with clean, concentric borders.
- **Shard & Stone Text Visibility Over Cooldowns (`OneLock_Rings/Rings.lua`)**:
  - Created a dedicated `overlayFrame` elevated to `btn:GetFrameLevel() + 10` for `countText`, preventing the `CooldownFrameTemplate` from obscuring shard counts and item quantities.
- **Accurate Spellbook Filtering for Unlearned Abilities (`OneLock_Rings/Rings.lua`)**:
  - Upgraded `IsSpellKnownSafe()` to inspect `C_SpellBook.GetSpellBookItemType` and `C_SpellBook.IsSpellBookItemOffSpec` to filter out `FUTURESPELL` (unlearned spells from higher levels) and unlearned ranks.
  - Correctly hides Firestone, Spellstone, and Felhunter until learned.

### Added
- **Reagent Bag (Slot 5) Support (`OneLock_Shards`, `OneLock_Rings`, `OptionsUI`)**:
  - Added dynamic player bag detection via `NUM_TOTAL_EQUIPPED_BAG_SLOTS` supporting bag slot 5 (the modern Reagent Bag where Soul Shard bags like the Succubus quest reward are equipped).
  - Updated `ShardManager:ScanBags()` and `GetSoulShardCount()` in `Rings.lua` to scan bags 0 through 5.
  - Updated `ShardManager:SortShards()` and Options UI stepper to support targeting Bag 5 (`"Reagent Bag (5)"`), allowing automated sorting of Soul Shards directly into equipped soul bags located in the reagent bag slot.
- **Dynamic Spell Learning & Known Ability Visibility (`OneLock_Rings`)**:
  - Implemented `IsSpellKnownSafe()` with support for `C_Spell.IsSpellKnownOrOverridesKnown`, `C_Spell.IsSpellKnown`, and modern `C_SpellBook.GetSpellBookItemName`.
  - Automatically hides unlearned stone creation and demon summoning buttons (such as Firestone, Spellstone, and Felhunter) when not yet unlocked or known by the character.
  - Listens on `SPELLS_CHANGED` and `LEARNED_SPELL_IN_TAB` to automatically reveal buttons as new spells and ranks are learned.

### Fixed
- **Circular Border Thickness & Icon Visibility (`OneLock_Rings/Rings.lua`)**:
  - Replaced bulky honor reward atlas with clean, thin circular action border rim (`UI-ActionButton-Border`) with additive blending and soft violet tint.
  - Sized at `size + 6` (3px edge padding) leaving 100% of the internal icon artwork visible and unobstructed.

### Fixed
- **Combat Secret Number Protection on Cooldowns (`OneLock_Rings/Rings.lua`)**:
  - Resolved fatal Lua error (`Interface/AddOns/OneLock_Rings/Rings.lua:537: attempt to compare local 'dur' (a secret number value, while execution tainted by 'OneLock_Rings')`).
  - Added `IsSecret` (`issecretvalue`) validation to `UpdateDemons()` and `UpdateStones()` before performing numeric comparisons (`dur > 0`, `enable == 1`).
  - When secret value flags are active during combat, passes `start` and `dur` directly to `Cooldown:SetCooldown()` via `pcall` without comparison or arithmetic branching.
- **Concentric Circular Border Rings & Alignment (`OneLock_Rings/Rings.lua`)**:
  - Replaced asymmetric legacy `MiniMap-TrackingBorder` with native concentric `UI-Character-Info-Honor-RewardRing` atlas (with safe fallback to `UI-Achievement-Guild-Ring`).
  - Adjusted border scale and centered points to perfectly encapsulate circular masked action buttons with zero offset or undersizing.
- **Item Artwork Fallback for Low-Level Characters (`OneLock_Rings/Rings.lua`)**:
  - Reversed fallback search array ordering (lowest level rank first) so characters who have not yet learned high-rank stones (e.g. Master/Major) display valid iconic artwork instead of red question marks (`134400`) when count is 0.

### Added
- **Radial Utility HUD Wheels (`OneLock_Rings`)**:
  - Implemented circular radial HUD modules with clock point positioning:
    - **Stones Radial Ring**:
      - Center: Live Soul Shard inventory counter with colored threshold warnings (white = within limit, amber/red = cap exceeded). Clicking the center button purges 1 excess shard out of combat via `ShardManager:PurgeOneExcessShard()`.
      - 9 o'clock: Firestone (Left-click Use/Apply, Right-click Create).
      - 11 o'clock: Healthstone (Left-click Use highest rank in bag, Right-click Create highest rank known).
      - 1 o'clock: Soulstone (Left-click Use/Store, Right-click Create).
      - 3 o'clock: Spellstone (Left-click Use/Apply, Right-click Create).
      - Satellite buttons show subdued desaturated icons with count `0` when empty, and illuminated icons with accurate bag counts when available.
      - Integrated item and spell cooldown spinners.
    - **Demons Radial Ring**:
      - Center: Ritual of Summoning spell button.
      - 9 o'clock: Summon Imp.
      - 11 o'clock: Summon Voidwalker.
      - 1 o'clock: Summon Succubus.
      - 3 o'clock: Summon Felhunter.
      - Circular masks (`TempPortraitAlphaMask`) and active spell cooldown frames.
  - Interactive Edit Mode: Movable anchor frames with purple backdrop boxes (`/olrings move` / `/olrings lock`).
  - Options UI Section 4: Integrated toggles, scale steppers (0.6x - 2.0x), and radius stepper (35 - 80 px) into `OneLock_Timers/OptionsUI.lua`.
  - Slash commands: `/olrings` (`move`, `reset`, `stones`, `demons`).


## [0.1.13] - 2026-11-24

### Fixed
- **Foreign Warlock DoT Isolation (`OneLock_Timers/Tracker.lua`)**:
  - Fixed issue where DoT timers were picking up spells cast by other Warlocks in dungeons, raids, and open-world groups.
  - Eliminated fallback logic in `ScanUnit()` that previously assumed debuffs with a `nil` `sourceUnit` belonged to the player.
  - Passed `isPlayerAura` boolean from `C_UnitAuras` directly into debuff scanning and strictly required verified player/pet source matching before tracking.
- **Suite-Wide Warlock Class Guarding (`All Modules`)**:
  - Gated all module initializations, event bindings, and OnUpdate loops behind `UnitClass("player") == "WARLOCK"`.
  - On non-Warlock characters, `OneLock_Timers`, `OneLock_Shards`, and `OneLock_Procs` remain 100% dormant with zero event registration, zero timer frames, and zero overhead.

## [0.1.12] - 2026-11-20

### Added
- **Character-Specific Purge Macro Auto-Creation (`OneLock_Shards`)**:
  - Implemented `ShardManager:CheckAndCreatePurgeMacro(verbose)`:
    - Safely checks player class (`UnitClass("player") == "WARLOCK"`).
    - Checks out-of-combat safety (`not InCombatLockdown()`), queueing on combat exit if triggered during encounters.
    - Creates or updates character-specific macro `PurgeShard` under the character macros tab using numeric icon FileID `134400` and boolean `isLocal = true` (resolving modern engine parameter type requirements).
    - Accurately scans character macro range (`MAX_ACCOUNT_MACROS + 1` to `MAX_ACCOUNT_MACROS + numCharacter`) to detect existing character macros targeting `/click OneLockPurgeShards` (such as `ShardTrash`).
    - Automatically calls `MacroFrame_Update()` if the Blizzard macro window is open so newly created macro buttons appear immediately.
    - Routes user notifications to both `DEFAULT_CHAT_FRAME` and `OneAddon` chat tabs.
    - Added UI checkbox `"Auto-create Purge Macro under Character Macros (Warlock)"` and button `[Create / Update Purge Macro Now]`.
    - Added `/olshards macro` slash command to toggle auto-creation and trigger immediate execution.
- **Soul Shard Auto-Sort to Designated Bag (`OneLock_Shards`)**:
  - Implemented `ShardManager:SortShards(explicitTargetBag)` to automatically identify Soul Shards located outside the target bag and move them into available empty slots in the designated bag.
  - Defaults to Bag 4 (the leftmost bag container, commonly reserved for Soul Bags / Felcloth Bags).
  - Out-of-combat safety guards: strictly halts when `InCombatLockdown()` is true (queuing for `PLAYER_REGEN_ENABLED`), when the player is holding an item on the cursor (`CursorHasItem()`), or during active sorting loops (`isSorting` lock).
  - Listens on `BAG_UPDATE_DELAYED` for non-intrusive automatic sorting as bag contents settle.
  - Added Options UI controls:
    - `"Auto-sort Soul Shards to designated bag"` checkbox.
    - `"Target Bag Slot:"` stepper with custom labels (`Backpack (0)`, `Bag 1`, `Bag 2`, `Bag 3`, `Bag 4 (Leftmost)`).
    - `[Sort Shards to Bag Now]` manual sort button.
  - Added slash commands:
    - `/olshards autosort` — Toggle auto-sorting on bag updates.
    - `/olshards bag <0-4>` — Set target bag slot (0 = Backpack, 4 = Leftmost Bag).
    - `/olshards sort` / `/olshards sortnow` — Trigger immediate manual sort.
- **1-Click Hardware Purge Button & Macro Target (`OneLock_Shards`)**:
  - Implemented secure hardware button `OneLockPurgeShards` and macro target (`/click OneLockPurgeShards`) to safely purge 1 excess Soul Shard per physical keypress or mouse click outside of combat.
  - Added "Purge 1 Excess Shard Now" button to Options UI and `/olshards purge` slash command.

### Fixed
- **Protected Action Immunity for Soul Shard Cleanup (`OneLock_Shards/ShardManager.lua`)**:
  - Eliminated `Protected function call blocked: AddOn 'OneLock_Shards' attempted to call 'DeleteCursorItem()'` error triggered on bag updates when shard inventory exceeded the configured cap.
  - Replaced blocked automated cursor deletions with a clean, throttled chat alert notifying the player when their shard cap is exceeded.
- **Secret Key Table Indexing Immunity (`OneLock_Timers/Tracker.lua`, `Display.lua`)**:
  - Fixed fatal Lua error `attempted to index a table that cannot be indexed with secret keys` occurring in combat when indexing `ns.activeTimers` with secret enemy GUIDs.
  - Implemented `GetSafeUnitKey(unit, fallbackGUID)` guaranteeing table lookups and insertions strictly use non-secret string keys or unit tokens (`"target"`, `"nameplate1"`, etc.).
  - Added support for `target.key == "target"` in `Display.lua` for current target sorting and header tagging.
- **ShardManager Stack Overflow Recursion (`OneLock_Shards/ShardManager.lua`)**:
  - Fixed fatal `stack overflow` error caused by `ScanBags()` recursively calling `QueueCleanup()` while `CleanupExcessShards()` was processing shard deletions.
  - Added `isCleaningUp` re-entrancy lock to isolate cleanup scans from triggering additional purge cycles.
- **Combat & Dungeon Timer Generation Restoration (`Tracker.lua`)**:
  - Restored active DoT timer generation in dungeons and combat by removing over-aggressive secret value guards that previously aborted tracking:
    - In `OnPlayerSpellcastSucceeded`, ensured `targetGUID` falls back to `UnitGUID("target")` and never returns prematurely on `IsSecret(targetGUID)`.
    - In `ScanUnit`, fixed `UnitIsDead` logic to only prune when `isDead == true` (preventing secret booleans from falsely treating live mobs as dead).
    - In `ForEachUnitDebuff`, only aborted when `UnitExists` is explicitly `false` rather than whenever `UnitExists` is secret.
    - Added secret aura name recovery via `GetSpellDetails(spellId)` so debuffs with valid spell IDs are properly tracked.
    - In `OnSpellcastSent`, defaulted target GUID safely to `UnitGUID("target")` when not casting on mouseover or focus.
- **Dungeon / Instance Combat Secret String Immunity (`Tracker.lua`, `Display.lua`)**:
  - Fixed fatal Lua error `attempt to compare local 'target' (a secret string value, while execution tainted by 'OneLock_Timers')` in `UNIT_SPELLCAST_SENT` when casting DoTs in dungeons and instances.
  - Implemented `SafeNameMatch` with `IsSecret` and `pcall` guards for target, focus, and mouseover tokens.
  - Protected `sourceUnit == "player"` debuff comparisons and wrapped aura callback dispatches in `pcall`.
  - Added `IsSameGUID` helper to eliminate secret string comparisons during target sorting and rendering in `Display:UpdateBars()`.

## [0.1.11] - 2026-11-17

### Added
- **Addon Menu Icons (`All Modules`)**:
  - Added `## IconTexture` to all three manifests (`OneLock_Timers.toc`, `OneLock_Shards.toc`, `OneLock_Procs.toc`), replacing default red question marks with high-resolution warlock ability icons in the Game Menu AddOns list.
- **Dedicated Chat Frame Routing (`OneAddon`)**:
  - Routed all local addon notifications and slash command status outputs across `OneLock_Timers`, `OneLock_Shards`, and `OneLock_Procs` to the dedicated `OneAddon` / `OneAddons` chat frame tab, matching the workspace standard (`OneFish`).
  - Preserved Party, Raid, and Raid Alert channels for combat-critical Soulstone announcements.
- **Dynamic Rank Duration Tracking & Corruption Fix (`OneLock_Timers`)**:
  - Resolved Corruption showing 18s instead of 12s on Rank 1.
  - Implemented exact rank duration catalog for spells with duration varying by rank: Corruption (Rank 1: 12s, Rank 2: 15s, Rank 3+: 18s), Fear (Rank 1: 10s, Rank 2: 15s, Rank 3: 20s), Banish (Rank 1: 20s, Rank 2: 30s), Howl of Terror, Death Coil, and Seduction.
  - Tracker indexes both by exact `spellId` and `spellName`, prioritizing exact rank cast duration and auto-syncing player-known rank on `SPELLS_CHANGED`.

### Changed
- **Options UI Layout & Stepper Alignment (`OneLock_Timers`)**:
  - Fixed `Icon Size` stepper layout being pushed off the right edge of the options dialog; implemented inline `anchorAfterLabel` layout where `[-] [value] [+]` controls sit immediately after the `:` of `"Icon Size:"`.
  - Updated color swatch labels to reflect that they control both Bar Color and Icon Text Color (`"Normal Bar / Icon Text Color:"` and `"Pandemic Bar / Icon Text Color (< 3.0s):"`).
- **Compact Icon Mode Visual Polish (`OneLock_Timers`)**:
  - Anchored countdown timer text below each icon at bottom center (`TOP, icon, BOTTOM, 0, -2`), preserving full artwork visibility so spells are instantly recognizable at a glance.
  - Enclosed countdown text in a translucent black shadow box (`0, 0, 0, 0.75` backdrop + `0.20, 0.20, 0.20, 0.80` border) for crisp readability against varied terrain and background elements.
  - Dynamically scaled font size proportionally with icon size (`math.max(9, math.min(13, math.floor(size * 0.45)))`).
  - Added vertical row clearance (`-22px` gap) when in icon mode to ensure following target headers do not overlap countdown shadow boxes.
  - Defaulted normal countdown text color to the user-configured normal bar color (Purple / `db.colorNormal`), with dynamic shift to golden amber (`db.colorPandemic`) and glowing action border during the Pandemic refresh window.

---

## [0.1.10] - 2026-11-16

### Fixed
- **Soulstone Resurrection Consumption Resolution (`OneLock_Shards`)**:
  - Resolved issue where the Soulstone HUD bar continued counting down after a player with an active Soulstone died and resurrected.
  - Implemented target death-to-resurrection state machine tracking (`wasDead` flag).
  - When a dead soulstone target returns to life (`status == "ALIVE"`), triggers high-visibility `SOULSTONE RESURRECTION` proc alert banner (`<targetName> resurrected! Soulstone consumed.`), plays Gong sound (`618`, Master channel), clears the tracking record, and hides the HUD bar.
- **Enhanced Target Status Resolution (`CheckTargetStatus`)**:
  - Added GUID-based matching (`targetGUID`) and realm-stripped short name fallback for cross-realm groups and focus/target units.
  - Added secret value guards (`IsSecret`) on `UnitIsDeadOrGhost` and unit GUIDs to prevent secret boolean/string errors in Camelot / Midnight environments.
  - Protected against false resurrection triggers when dead players disconnect (`UnitIsConnected` check).

### Added
- **Party / Raid / Raid Alert Group Messaging (`OneLock_Shards`)**:
  - Implemented `SendGroupAnnouncement` routing engine for Soulstone events.
  - Automatically checks Raid status first (`IsInRaid()`), then checks for Raid Alert permissions (`UnitIsGroupLeader` / `UnitIsGroupAssistant`).
  - If in Raid with alert permissions: broadcasts via Raid Alert (`RAID_WARNING`).
  - If in Raid without alert permissions: broadcasts via Raid chat (`RAID`).
  - If in a 5-man party: broadcasts via Party chat (`PARTY`).
  - If solo: prints locally to chat frame with warlock purple prefix.
  - Broadcasts when Soulstone is cast: `"<PlayerName> Soulstoned <TargetName> 30 Minute Timer Started!"`.
  - Broadcasts when Soulstone target dies: `"<PlayerName> had DIED! Soulstone has <X> remaining!"`.
  - Broadcasts when Soulstone expires: `"<PlayerName> Soulstone EXPIRED!"`.
  - Broadcasts when Soulstone is consumed upon resurrection: `"Soulstone consumed by <TargetName> (Resurrected)."`.
  - Added toggle checkbox in Options Panel (Section 2) and `announceSoulstone` SavedVariable.
- **Manual Clear Support**:
  - Added `SoulstoneTracker:ClearSoulstone()` method.
  - Added `/olshards clear` and `/ol clear` slash commands.
  - Added `[Clear Bar]` button in OptionsUI under the Soulstone section.

---

## [0.1.9] - 2026-11-15

### Added
- **Soulstone Movable Anchor & Edit Mode (`OneLock_Shards`)**:
  - Implemented `OneLockSoulstoneAnchor` and translucent purple edit-mode shadow box (`OneLockSoulstoneShadowBox`) labeled `Soulstone (Drag to Move)`.
  - Added direct dragging support on the Soulstone HUD frame when unlocked.
  - Added options controls: `[Move Soulstone HUD (Edit)]`, `[Reset Position]`, and steppers for Bar Width (120 - 300 px) and Scale (0.8x - 2.0x).
- **Simulated Soulstone Test Mode (`/olshards test`)**:
  - Added test mode to preview and position the Soulstone HUD bar without needing the spell trained.
- **Soulstone Proc Alert Banners**:
  - **Target Dead Alert**: High-visibility red alert banner `SOULSTONE TARGET DEAD!`, turns the bar crimson, and plays Raid Warning sound when the soulstoned player dies.
  - **Pandemic Expiring Alert (< 1 min)**: Golden amber alert banner and color shift with glowing spark when remaining time drops below 60s.
  - **Expiration Alert**: Notifies when the 30-minute stone expires.
  - Routed through `OneLock_Procs`'s custom alert banner engine.
- **Audio Output & Sound Selection Hardening (`OneLock_Procs`)**:
  - Pruned inaudible soft sounds (Ready Check, Auction Bell / Chime, Sonar Map Ping, and Whisper Shimmer) leaving high-clarity warning sound profiles (Alarm Clock, Raid Warning, Gong / Quest Complete, Level Up, PvP Flag Captured, and None).
  - Explicitly routed all alert sound playback through `"Master"` audio channel (`PlaySound(soundId, "Master")`) to ensure audio alerts cut clearly through background music and game sound effects.

---

## [0.1.8] - 2026-11-15

### Added
- **Combat Spellcast Engine (`UNIT_SPELLCAST_SUCCEEDED`)**:
  - Implemented direct cast-based timer generation in `Tracker.lua`. When a player casts any Warlock DoT or CC (Corruption, Immolate, Agony, Unstable Affliction, Siphon Life, Fear, Banish, etc.), the timer is immediately created using the spell duration and target GUID.
  - Immune to Midnight / Camelot secret aura taint in combat, ensuring timer bars reliably display even when `C_UnitAuras.GetDebuffDataByIndex` is blocked by engine restrictions.
- **Aura Pruning Isolation**:
  - Gated debuff removal behind `anyAurasRead`. Active cast timers will no longer be pruned if the aura scan returns 0 auras due to secret access blocks.

---

## [0.1.7] - 2026-11-15

### Changed
- **Movable by Default (Controlled Entirely by OneLock)**:
  - Updated default configuration to `locked = false` so anchors display their purple edit-mode boxes immediately on fresh load/reset.
  - Added direct dragging support to active target headers (`RegisterForDrag("LeftButton")`), allowing players to reposition the timer stack by grabbing either the header or the purple shadow box.
  - When locked, mouse interaction on headers is disabled (`EnableMouse(false)`), making them transparent to mouse clicks during combat.
- **Purged OneLock from MovableFrames**:
  - Automatically unmanaged and deleted all residual `OneLock*` custom frames from `MovableFramesDB.customFrames` and `MovableFramesDB.positions`.
  - Added exclusion filter in `MovableFrames` preventing it from hooking or managing OneLock suite elements.

---

## [0.1.6] - 2026-11-15

### Fixed
- **Secret Aura Taint Handling (`C_UnitAuras.GetDebuffDataByIndex`)**:
  - Fixed fatal Lua error `GetDebuffDataByIndex(): Auras cannot be accessed when secret while tainted by 'OneLock_Timers'` triggered during quests with charmed or secret aura units (e.g., Deeprun Rat Roundup).
  - Wrapped all debuff and buff enumerations in `pcall` across `Tracker.lua` and `Alerts.lua` so engine secret access blocks fail gracefully rather than throwing uncaught errors.
- **Offensive Unit Hostility Filter (`UnitCanAttack`)**:
  - Added filter in `ScanUnit` to ignore unattackable, friendly, or charmed units. Since Warlock offensive DoTs and CCs can only be applied to hostile targets, friendly NPCs, charmed critters, and party members are completely bypassed.
- **Secret Value Comparison Protection**:
  - Added `IsSecret` (`issecretvalue`) guards across `Tracker.lua`, `Display.lua`, `Alerts.lua`, and `SoulstoneTracker.lua` to ensure unit names, GUIDs, durations, and spell IDs with secret value flags do not trigger comparison or arithmetic errors.

---

## [0.1.5] - 2026-11-15

### Added
- **Movable & Sizable Proc Alert Banner (`OneLock_Procs`)**:
  - Confirmed the proc banner is a custom frame built specifically for OneLock (`OneLockProcAlertBanner`), allowing full layout and styling control.
  - Implemented `OneLockProcAnchor` with a translucent purple shadow box edit-mode preview (`OneLockProcShadowBox`), toggled from the Options Panel via `[Move Alert Banner (Edit)]`.
  - Added steppers in the Options Panel to customize Alert Banner Width (160 - 360 px) and Scale (0.8 - 2.0x).
  - Added `[Reset Alert Position]` button to quickly return the banner to default screen coordinates.
- **Configurable Proc Sound Effects & Live Preview**:
  - Implemented a 10-preset sound library (`SOUND_OPTIONS`) including Alarm Clock (Default), Raid Warning, Ready Check, Auction Bell / Chime, Sonar / Map Ping, Whisper / Shimmer, Gong / Quest Complete, Level Up, PvP Flag Captured, and None (Mute).
  - Added an interactive sound selector control in the Options Panel with previous/next cycling and a dedicated `[Test Sound]` button to preview sounds instantly.
  - Linked sound choices directly to proc triggers in `Alerts.lua` with full mute support.

---

## [0.1.4] - 2026-11-15

### Changed
- **Removed Static Anchor Header Bar**: Removed the static `OneLock Timers (Drag to Move)` banner from normal display. The first target header/bar now anchors directly to the anchor coordinates with zero extra padding or permanent boxes.
- **Translucent Purple Shadow Box (Edit Mode)**: Added a sleek, translucent purple shadow box with glowing violet borders that only appears when "Edit Mode" is toggled from the Options Panel (`[Move Anchor (Edit)]`). Dragging the purple shadow box repositions the anchor freely.
- **Zero Footprint When Inactive**: When locked and not in test mode, the anchor is completely invisible until a target is selected and an active tracked spell is cast.
- **Continuous Test Bar Looping**: Updated test mode so simulated bars continuously count down, spark, and loop their Pandemic highlight instead of freezing at `0.0s`.

---

## [0.1.3] - 2026-11-15

### Fixed
- **Toggle Test Bars Error**: Fixed fatal `attempt to call a nil value ('GetSpellTexture')` at `Display.lua:238` by introducing `GetSpellTextureSafe` using modern `C_Spell.GetSpellTexture` and `C_Spell.GetSpellInfo`.
- **Options Stepper Initial Value Display**: Fixed an issue where the Soul Shards cap stepper displayed blank instead of `24` until a button was clicked. All steppers, checkboxes, and swatches now update immediately upon instantiation.

---

## [0.1.2] - 2026-11-15

### Added
- **Game Menu Options Panel (Settings -> AddOns -> OneLock)**:
  - Registered canvas category with Blizzard's modern `Settings.RegisterCanvasLayoutCategory` and `Settings.RegisterAddOnCategory`.
  - Added button `[Open Standalone Window]` to transition from the fullscreen Blizzard menu into a floating HUD editor.
- **Standalone Options Panel (`OneLockOptionsFrame`)**:
  - Independent, movable floating options frame styled in obsidian with warlock violet accents, title bar drag handles, close button, and ESC closure (`UISpecialFrames`).
  - Implemented interactive steppers, checkboxes, color swatches, and action buttons for:
    - **OneLock_Timers**: Unlock/Lock anchor, Reset position, Toggle test bars, Width, Height, Scale, Max Visible Targets, Pandemic threshold, Header/Icon toggles, and Normal/Pandemic Color Pickers.
    - **OneLock_Shards**: Max Soul Shards cap, out-of-combat auto-deletion toggle, and manual "Clean Up Now" button.
    - **OneLock_Procs**: Nightfall, Backlash, and CC Immunity toggles, audio warning toggle, and "Trigger Test Proc Alert" button.
- **Slash Command Integration**:
  - Running `/ol`, `/onelock`, `/olshards`, or `/olprocs` with no arguments or `config`/`options` now toggles the standalone options window.

---

## [0.1.1] - 2026-11-15

### Fixed
- **Engine API Alignment (WoW Forever Interface 16001)**:
  - Fixed fatal `GetSpellInfo` nil call in `OneLock_Timers/Tracker.lua` by implementing modern `C_Spell.GetSpellInfo` (table payload) and `C_Spell.GetSpellName`.
  - Fixed fatal `GetContainerNumSlots` nil call in `OneLock_Shards/ShardManager.lua` by implementing modern `C_Container.GetContainerNumSlots` and `C_Container.GetContainerItemID`.
  - Fixed fatal `UnitBuff` nil call in `OneLock_Procs/Alerts.lua` by implementing modern `C_UnitAuras.GetPlayerAuraBySpellID`.
  - Fixed fatal engine error `Forbidden function call: AddOn attempted to call 'RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")'`:
    - Removed `COMBAT_LOG_EVENT_UNFILTERED` across all modules to adhere to WoW Forever's combat log disarmament.
    - Transitioned multi-target aura tracking to modern `C_UnitAuras` and nameplate event routing (`UNIT_AURA`, `NAME_PLATE_UNIT_ADDED`/`REMOVED`, `PLAYER_TARGET_CHANGED`, `UNIT_SPELLCAST_SUCCEEDED`).
    - Transitioned CC immunity alerts to `UI_ERROR_MESSAGE` ("Target is immune").
    - Transitioned Soulstone cast detection to `UNIT_SPELLCAST_SUCCEEDED`.

### Changed
- **Decoupled OnePanel & MovableFrames**:
  - Removed all dependencies and optional dependencies on `OnePanel`, `OnePanelUtils`, and `MovableFrames`.
  - Maintained fully self-contained movable anchor system in `OneLock_Timers` (`/ol unlock` / `/ol lock`).
- **Integrated OneSwatter**:
  - Added optional dependency on `OneSwatter` in all `.toc` files.
  - Implemented `ns:Log(level, category, message, extraData)` routing directly to `OneSwatter:Log` for live diagnostics and debug capturing.

---

## [0.1.0] - 2026-11-15

### Added
- Initial modular scaffolding (`OneLock_Timers`, `OneLock_Shards`, `OneLock_Procs`).
- Initial multi-target timer engine and Pandemic color shift logic.
