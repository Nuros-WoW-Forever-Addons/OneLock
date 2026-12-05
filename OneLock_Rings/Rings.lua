-- ============================================================================
-- OneLock_Rings - Radial Utility Rings (Stones & Demons)
-- Client: WoW Forever Beta (v1.60.1 / Interface 16001)
-- ============================================================================

local addonName, ns = ...
local Rings = {}
ns.Rings = Rings

local SOUL_SHARD_ITEM_ID = 6265

-- Item IDs and Spell IDs
-- Ordered by lowest rank first so fallback texture is always an obtainable/known rank
local HEALTHSTONES = { 5512, 19004, 19005, 5511, 19006, 19007, 5509, 19008, 19009, 5510, 19010, 19011, 9421, 19012, 19013, 22103 }
local SOULSTONES   = { 5232, 16892, 16893, 16895, 16896, 22116 }
local SPELLSTONES  = { 5522, 13602, 13603, 22105 }
local FIRESTONES   = { 1254, 16952, 16953, 16954, 22111 }

-- Create Stone Spell Ranks (ordered highest to lowest)
local STONE_CREATE_RANKS = {
    fire = {
        { id = 27250, label = "Master Firestone" },
        { id = 17953, label = "Major Firestone" },
        { id = 17952, label = "Greater Firestone" },
        { id = 17951, label = "Firestone" },
        { id = 6366,  label = "Lesser Firestone" },
    },
    health = {
        { id = 27230, label = "Master Healthstone" },
        { id = 11730, label = "Major Healthstone" },
        { id = 11729, label = "Greater Healthstone" },
        { id = 5699,  label = "Healthstone" },
        { id = 6202,  label = "Lesser Healthstone" },
        { id = 6201,  label = "Minor Healthstone" },
    },
    soul = {
        { id = 27238, label = "Master Soulstone" },
        { id = 20757, label = "Major Soulstone" },
        { id = 20756, label = "Greater Soulstone" },
        { id = 20755, label = "Soulstone" },
        { id = 20752, label = "Lesser Soulstone" },
        { id = 693,   label = "Minor Soulstone" },
    },
    spell = {
        { id = 27251, label = "Master Spellstone" },
        { id = 17728, label = "Major Spellstone" },
        { id = 17727, label = "Greater Spellstone" },
        { id = 2362,  label = "Spellstone" },
    },
}

local SPELL_EYE_OF_KILROGG   = 126    -- Eye of Kilrogg
local SPELL_SUMMON_RITUAL    = 698    -- Ritual of Summoning
local SPELL_SUMMON_IMP       = 688    -- Summon Imp
local SPELL_SUMMON_VOIDWALKER= 697    -- Summon Voidwalker
local SPELL_SUMMON_SUCCUBUS  = 712    -- Summon Succubus
local SPELL_SUMMON_INCUBUS   = 713    -- Summon Incubus
local SPELL_SUMMON_FELHUNTER = 691    -- Summon Felhunter

local backdropTemplate = BackdropTemplateMixin and "BackdropTemplate" or nil

-------------------------------------------------------------------------------
-- Secret Value Protection (WoW Forever Interface 16001 / Camelot Engine)
-------------------------------------------------------------------------------
local function IsSecret(val)
    return issecretvalue and issecretvalue(val)
end

local function SafeHasAtlas(atlasName)
    if not atlasName then return false end
    if C_Texture and C_Texture.GetAtlasInfo then
        local ok, info = pcall(C_Texture.GetAtlasInfo, atlasName)
        return ok and info ~= nil
    end
    return false
end

-------------------------------------------------------------------------------
-- Helper: Safe Item and Spell Texture Queries
-------------------------------------------------------------------------------
local function GetItemTextureSafe(itemId)
    if C_Item and C_Item.GetItemIconByID then
        local icon = C_Item.GetItemIconByID(itemId)
        if icon then return icon end
    end
    if _G.GetItemIcon then
        local icon = _G.GetItemIcon(itemId)
        if icon then return icon end
    end
    return 134400
end

local function GetSpellTextureSafe(spellId)
    if C_Spell and C_Spell.GetSpellTexture then
        local tex = C_Spell.GetSpellTexture(spellId)
        if tex then return tex end
    end
    if _G.GetSpellTexture then
        local tex = _G.GetSpellTexture(spellId)
        if tex then return tex end
    end
    return 134400
end

local function GetItemCooldownSafe(itemId)
    if C_Container and C_Container.GetItemCooldown then
        local start, dur, enable = C_Container.GetItemCooldown(itemId)
        if start and dur then return start, dur, enable end
    elseif _G.GetItemCooldown then
        local start, dur, enable = _G.GetItemCooldown(itemId)
        if start and dur then return start, dur, enable end
    end
    return 0, 0, 0
end

local function GetSpellCooldownSafe(spellId)
    if C_Spell and C_Spell.GetSpellCooldown then
        local cd = C_Spell.GetSpellCooldown(spellId)
        if cd and type(cd) == "table" and cd.startTime then
            return cd.startTime, cd.duration, cd.isEnabled and 1 or 0
        end
    elseif _G.GetSpellCooldown then
        local start, dur, enable = _G.GetSpellCooldown(spellId)
        if start and dur then return start, dur, enable end
    end
    return 0, 0, 0
end

-------------------------------------------------------------------------------
-- Spell Known & SpellBook Validation Helpers (Interface 16001 / Camelot Engine)
-------------------------------------------------------------------------------
local function IsFlyoutSpellKnown(flyoutID, targetId, targetName)
    if not flyoutID or not _G.GetFlyoutInfo or not _G.GetFlyoutSlotInfo then
        return nil
    end
    local okInfo, _, _, numSlots, isFlyoutKnown = pcall(_G.GetFlyoutInfo, flyoutID)
    if not okInfo or not isFlyoutKnown or not numSlots or numSlots <= 0 then
        return nil
    end
    for j = 1, numSlots do
        local okSlot, flySpellID, overrideSpellID, flyIsKnown, flySpellName = pcall(_G.GetFlyoutSlotInfo, flyoutID, j)
        if okSlot then
            local matchesId = targetId and (flySpellID == targetId or overrideSpellID == targetId)
            local matchesName = targetName and flySpellName and (flySpellName == targetName)
            if matchesId or matchesName then
                return flyIsKnown == true
            end
        end
    end
    return nil
end

local function IsSlotLearnedSpell(slotIndex, spellBank, targetId, targetName)
    if not slotIndex or slotIndex <= 0 then return false end
    local bank = spellBank or (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0

    -- 1. Try modern C_SpellBook.GetSpellBookItemInfo
    if C_SpellBook and C_SpellBook.GetSpellBookItemInfo then
        local ok, info = pcall(C_SpellBook.GetSpellBookItemInfo, slotIndex, bank)
        if ok and info then
            if info.isOffSpec then return false end
            local it = info.itemType
            if it == 1 or it == "SPELL" or (Enum and Enum.SpellBookItemType and it == Enum.SpellBookItemType.Spell) then
                return true
            elseif it == 4 or it == "FLYOUT" or (Enum and Enum.SpellBookItemType and it == Enum.SpellBookItemType.Flyout) then
                if info.actionID then
                    local flyKnown = IsFlyoutSpellKnown(info.actionID, targetId, targetName)
                    if flyKnown ~= nil then return flyKnown end
                end
                return false
            else
                -- FutureSpell (2), None (0), etc.
                return false
            end
        end
    end

    -- 2. Try C_SpellBook.GetSpellBookItemType
    if C_SpellBook and C_SpellBook.GetSpellBookItemType then
        local ok, itemType, actionID = pcall(C_SpellBook.GetSpellBookItemType, slotIndex, bank)
        if ok and itemType then
            if C_SpellBook.IsSpellBookItemOffSpec then
                local okOff, isOff = pcall(C_SpellBook.IsSpellBookItemOffSpec, slotIndex, bank)
                if okOff and isOff then return false end
            end
            if itemType == 1 or itemType == "SPELL" or (Enum and Enum.SpellBookItemType and itemType == Enum.SpellBookItemType.Spell) then
                return true
            elseif itemType == 4 or itemType == "FLYOUT" or (Enum and Enum.SpellBookItemType and itemType == Enum.SpellBookItemType.Flyout) then
                if actionID then
                    local flyKnown = IsFlyoutSpellKnown(actionID, targetId, targetName)
                    if flyKnown ~= nil then return flyKnown end
                end
                return false
            else
                return false
            end
        end
    end

    return false
end

local function IsSpellKnownSafe(spellIdOrName)
    if not spellIdOrName then return false end

    -- 1. Target Name & Spell ID resolution
    local targetName = nil
    local targetId = type(spellIdOrName) == "number" and spellIdOrName or nil

    if type(spellIdOrName) == "string" then
        targetName = spellIdOrName
    elseif type(spellIdOrName) == "number" then
        if C_Spell and C_Spell.GetSpellName then
            local ok, name = pcall(C_Spell.GetSpellName, spellIdOrName)
            if ok and name then targetName = name end
        end
    end

    -- 2. Native C_SpellBook.FindSpellBookSlotForSpell
    if C_SpellBook and C_SpellBook.FindSpellBookSlotForSpell then
        local ok, slotIndex, spellBank = pcall(C_SpellBook.FindSpellBookSlotForSpell, spellIdOrName)
        if ok and slotIndex and slotIndex > 0 then
            -- Verify slot is an active learned spell (or known inside a flyout), not a FutureSpell (2)
            return IsSlotLearnedSpell(slotIndex, spellBank, targetId, targetName)
        end
    end

    -- 3. Exhaustive Player Spellbook Scan (slots 1..200, including Flyout menus like Summon Demon)
    local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
    if C_SpellBook then
        for i = 1, 200 do
            local matched = false
            local itemType = nil
            local actionID = nil
            local isOffSpec = false

            if C_SpellBook.GetSpellBookItemInfo then
                local ok, info = pcall(C_SpellBook.GetSpellBookItemInfo, i, bank)
                if ok and info then
                    itemType = info.itemType
                    actionID = info.actionID
                    isOffSpec = info.isOffSpec
                    if (targetId and info.spellID == targetId) or (targetName and info.name == targetName) then
                        matched = true
                    end
                end
            end

            if not matched and targetName and C_SpellBook.GetSpellBookItemName then
                local okN, n = pcall(C_SpellBook.GetSpellBookItemName, i, bank)
                if okN and n == targetName then
                    matched = true
                end
            end

            if matched then
                return IsSlotLearnedSpell(i, bank, targetId, targetName)
            end

            -- If this slot is a Flyout (e.g. Summon Demon), inspect its sub-slots
            local isFlyout = (itemType == 4 or itemType == "FLYOUT" or (Enum and Enum.SpellBookItemType and itemType == Enum.SpellBookItemType.Flyout))
            if not isFlyout and C_SpellBook.GetSpellBookItemType then
                local okT, t, aid = pcall(C_SpellBook.GetSpellBookItemType, i, bank)
                if okT and (t == 4 or t == "FLYOUT" or (Enum and Enum.SpellBookItemType and t == Enum.SpellBookItemType.Flyout)) then
                    isFlyout = true
                    actionID = aid
                end
            end
            if isFlyout and not isOffSpec and actionID then
                local flyKnown = IsFlyoutSpellKnown(actionID, targetId, targetName)
                if flyKnown ~= nil then
                    return flyKnown
                end
            end
        end
    end

    -- 4. Fallback for spells not present in spellbook slots (e.g. direct known check)
    if targetId then
        if _G.IsPlayerSpell then
            local ok, known = pcall(_G.IsPlayerSpell, targetId)
            if ok and type(known) == "boolean" then return known end
        end
        if C_Spell and C_Spell.IsSpellKnown then
            local ok, known = pcall(C_Spell.IsSpellKnown, targetId)
            if ok and type(known) == "boolean" then return known end
        end
        if C_SpellBook and C_SpellBook.IsSpellKnown then
            local ok, known = pcall(C_SpellBook.IsSpellKnown, targetId)
            if ok and type(known) == "boolean" then return known end
        end
    end

    return false
end

local function GetMaxPlayerBag()
    return (NUM_TOTAL_EQUIPPED_BAG_SLOTS and NUM_TOTAL_EQUIPPED_BAG_SLOTS > 0 and NUM_TOTAL_EQUIPPED_BAG_SLOTS)
        or (NUM_BAG_SLOTS and NUM_BAG_SLOTS > 0 and NUM_BAG_SLOTS)
        or 5
end

local function CountItemsInBags(itemIdList)
    local total = 0
    local highestFoundId = nil
    local highestFoundIdx = 0
    local maxBag = GetMaxPlayerBag()
    for bag = 0, maxBag do
        local numSlots = (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag)) or (_G.GetContainerNumSlots and _G.GetContainerNumSlots(bag)) or 0
        for slot = 1, numSlots do
            local id = (C_Container and C_Container.GetContainerItemID and C_Container.GetContainerItemID(bag, slot)) or (_G.GetContainerItemID and _G.GetContainerItemID(bag, slot))
            if id then
                for idx, targetId in ipairs(itemIdList) do
                    if id == targetId then
                        total = total + 1
                        -- Since itemIdList is ordered lowest to highest, keep the highest index found
                        if idx > highestFoundIdx then
                            highestFoundId = id
                            highestFoundIdx = idx
                        end
                        break
                    end
                end
            end
        end
    end
    return total, highestFoundId
end

local function GetSoulShardCount()
    if _G.OneLock_Shards and _G.OneLock_Shards.ShardManager and _G.OneLock_Shards.ShardManager.ScanBags then
        return _G.OneLock_Shards.ShardManager:ScanBags()
    end
    local count = 0
    local maxBag = GetMaxPlayerBag()
    for bag = 0, maxBag do
        local numSlots = (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag)) or (_G.GetContainerNumSlots and _G.GetContainerNumSlots(bag)) or 0
        for slot = 1, numSlots do
            local id = (C_Container and C_Container.GetContainerItemID and C_Container.GetContainerItemID(bag, slot)) or (_G.GetContainerItemID and _G.GetContainerItemID(bag, slot))
            if id == SOUL_SHARD_ITEM_ID then
                count = count + 1
            end
        end
    end
    return count
end

local MASK_TEXTURE = [[Interface\AddOns\OneLock_Rings\Textures\CircleMask.tga]]
local RING_TEXTURE = [[Interface\AddOns\OneLock_Rings\Textures\CircleRing.tga]]
local GLOBE_FILL_TEXTURE = [[Interface\AddOns\OneLock_Rings\Textures\GlobeFill.tga]]
local GLOBE_GLASS_TEXTURE = [[Interface\AddOns\OneLock_Rings\Textures\GlobeGlass.tga]]

-------------------------------------------------------------------------------
-- Circular Button Creation Helper
-------------------------------------------------------------------------------
local function CreateCircularSecureButton(parent, name, size, isCenter, isGlobe)
    local btn = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
    btn:SetSize(size, size)
    btn:RegisterForClicks("AnyUp", "AnyDown")

    -- Inset icon and contents slightly inside the outer circular metallic ring
    -- Center: 48px button with 5px inset -> 38px icon
    -- Satellite: 34px button with 3.5px inset -> 27px icon
    local inset = isCenter and 5 or 3.5

    -- Circular mask object for all button textures
    local mask = btn.CreateMaskTexture and btn:CreateMaskTexture()
    if type(mask) == "table" then
        mask:SetTexture(MASK_TEXTURE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        btn.mask = mask
    end

    -- Circular background backing
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", btn, "TOPLEFT", inset, -inset)
    bg:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -inset, inset)
    bg:SetTexture(MASK_TEXTURE)
    if isGlobe then
        bg:SetVertexColor(0.03, 0.02, 0.06, 0.96)
    else
        bg:SetVertexColor(0.08, 0.05, 0.12, 0.95)
    end
    if mask then
        mask:SetAllPoints(bg)
        if bg.AddMaskTexture then
            bg:AddMaskTexture(mask)
        end
    end
    btn.bg = bg

    if isGlobe then
        local innerSize = size - (inset * 2)
        btn.globeInnerSize = innerSize

        -- Dynamic liquid fill anchored to the bottom of the inner orb
        local globeFill = btn:CreateTexture(nil, "ARTWORK", nil, 1)
        globeFill:SetPoint("BOTTOMLEFT", bg, "BOTTOMLEFT", 0, 0)
        globeFill:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", 0, 0)
        globeFill:SetHeight(innerSize)
        globeFill:SetTexture(GLOBE_FILL_TEXTURE)
        if mask and globeFill.AddMaskTexture then
            globeFill:AddMaskTexture(mask)
        end
        btn.globeFill = globeFill

        -- 3D glass sphere shading & specular highlight overlay
        local globeGlass = btn:CreateTexture(nil, "ARTWORK", nil, 3)
        globeGlass:SetAllPoints(bg)
        globeGlass:SetTexture(GLOBE_GLASS_TEXTURE)
        if mask and globeGlass.AddMaskTexture then
            globeGlass:AddMaskTexture(mask)
        end
        btn.globeGlass = globeGlass
    end

    -- Main Icon (recessed inside the outer border ring)
    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", btn, "TOPLEFT", inset, -inset)
    icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -inset, inset)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if mask then
        if icon.AddMaskTexture then
            icon:AddMaskTexture(mask)
        elseif icon.SetMask then
            icon:SetMask(MASK_TEXTURE)
        end
    end
    if isGlobe then
        icon:Hide()
    end
    btn.icon = icon

    -- Cooldown spiral (recessed to match icon)
    local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
    cd:SetPoint("TOPLEFT", btn, "TOPLEFT", inset, -inset)
    cd:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -inset, inset)
    cd:SetFrameLevel(btn:GetFrameLevel() + 2)
    cd:SetDrawEdge(true)
    cd:SetSwipeColor(0, 0, 0, 0.75)
    btn.cd = cd

    -- Highlight texture on mouseover
    local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetPoint("TOPLEFT", btn, "TOPLEFT", inset, -inset)
    highlight:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -inset, inset)
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Round")
    highlight:SetBlendMode("ADD")
    btn.highlight = highlight

    -- Outer border rim: clean, concentric, thin circular metallic ring (OVERLAY sub-layer 1)
    local border = btn:CreateTexture(nil, "OVERLAY", nil, 1)
    border:SetAllPoints(btn)
    border:SetTexture(RING_TEXTURE)
    border:SetVertexColor(0.85, 0.65, 1.0, 0.9)
    btn.border = border

    -- Count FontString (Centered on each button with high contrast shadow)
    -- Created directly on btn at draw layer OVERLAY sub-layer 7 (guaranteed on top of border at sub-layer 1)
    local count = btn:CreateFontString(nil, "OVERLAY", isCenter and "GameFontNormalHuge" or "GameFontNormalLarge")
    count:SetDrawLayer("OVERLAY", 7)
    count:SetPoint("CENTER", btn, "CENTER", 0, 0)
    count:SetShadowOffset(1, -1)
    count:SetShadowColor(0, 0, 0, 1)
    btn.countText = count

    return btn
end

local function ResolveHighestStoneCreateSpell(btn)
    if not btn or not C_SpellBook then return nil, nil end

    local rankById = {}
    if btn.createRanks then
        for idx, entry in ipairs(btn.createRanks) do
            rankById[entry.id] = { idx = idx, label = entry.label }
        end
    end

    local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
    local bestIdx, bestId, bestLabel = nil, nil, nil
    local fallbackId, fallbackLabel = nil, nil

    for i = 1, 200 do
        if C_SpellBook.GetSpellBookItemInfo then
            local ok, info = pcall(C_SpellBook.GetSpellBookItemInfo, i, bank)
            if ok and info and not info.isOffSpec then
                local it = info.itemType
                local isActive = (it == 1 or it == "SPELL" or (Enum and Enum.SpellBookItemType and it == Enum.SpellBookItemType.Spell))
                if isActive then
                    local rankInfo = info.spellID and rankById[info.spellID]
                    if rankInfo then
                        if not bestIdx or rankInfo.idx < bestIdx then
                            bestIdx = rankInfo.idx
                            bestId = info.spellID
                            bestLabel = rankInfo.label
                        end
                    elseif btn.spellName and info.name and info.name:find(btn.spellName, 1, true) then
                        fallbackId = info.spellID
                        local sub = C_Spell and C_Spell.GetSpellSubtext and info.spellID and C_Spell.GetSpellSubtext(info.spellID)
                        if sub and sub ~= "" then
                            fallbackLabel = string.format("%s (%s)", info.name, sub)
                        else
                            fallbackLabel = info.name
                        end
                    end
                end
            end
        end
    end

    if bestId then
        return bestId, bestLabel
    end
    return fallbackId, fallbackLabel
end

local function GetItemNameSafe(itemId)
    if not itemId then return nil end
    if C_Item and C_Item.GetItemNameByID then
        local ok, name = pcall(C_Item.GetItemNameByID, itemId)
        if ok and name and name ~= "" then return name end
    end
    if C_Item and C_Item.GetItemInfo then
        local ok, name = pcall(C_Item.GetItemInfo, itemId)
        if ok and name and name ~= "" then return name end
    end
    return nil
end

local HEALTHSTONE_USE_MACRO = "/use Master Healthstone\n/use Major Healthstone\n/use Greater Healthstone\n/use Healthstone\n/use Lesser Healthstone\n/use Minor Healthstone"

local CLICK_BINDING_MAP = {
    ["LEFT"]        = { prefix = "",       btn = "1", label = "Left-Click",         mouse = "LeftButton",   mod = "NONE" },
    ["RIGHT"]       = { prefix = "",       btn = "2", label = "Right-Click",        mouse = "RightButton",  mod = "NONE" },
    ["MIDDLE"]      = { prefix = "",       btn = "3", label = "Middle-Click",       mouse = "MiddleButton", mod = "NONE" },
    ["SHIFT-LEFT"]  = { prefix = "shift-", btn = "1", label = "Shift + Left-Click", mouse = "LeftButton",   mod = "SHIFT" },
    ["SHIFT-RIGHT"] = { prefix = "shift-", btn = "2", label = "Shift + Right-Click",mouse = "RightButton",  mod = "SHIFT" },
    ["CTRL-LEFT"]   = { prefix = "ctrl-",  btn = "1", label = "Ctrl + Left-Click",  mouse = "LeftButton",   mod = "CTRL" },
    ["CTRL-RIGHT"]  = { prefix = "ctrl-",  btn = "2", label = "Ctrl + Right-Click", mouse = "RightButton",  mod = "CTRL" },
    ["ALT-LEFT"]    = { prefix = "alt-",   btn = "1", label = "Alt + Left-Click",   mouse = "LeftButton",   mod = "ALT" },
    ["ALT-RIGHT"]   = { prefix = "alt-",   btn = "2", label = "Alt + Right-Click",  mouse = "RightButton",  mod = "ALT" },
}

local pendingHealthstoneTrade = nil

local function MatchesClickBinding(bindKey, mouseButton)
    local info = bindKey and CLICK_BINDING_MAP[bindKey]
    if not info or info.mouse ~= mouseButton then return false end
    local shift = IsShiftKeyDown and IsShiftKeyDown() or false
    local ctrl  = IsControlKeyDown and IsControlKeyDown() or false
    local alt   = IsAltKeyDown and IsAltKeyDown() or false
    if info.mod == "NONE" then
        return not shift and not ctrl and not alt
    elseif info.mod == "SHIFT" then
        return shift and not ctrl and not alt
    elseif info.mod == "CTRL" then
        return ctrl and not shift and not alt
    elseif info.mod == "ALT" then
        return alt and not shift and not ctrl
    end
    return false
end

local function FindHighestHealthstoneBagSlot()
    local maxBag = GetMaxPlayerBag()
    for idx = #HEALTHSTONES, 1, -1 do
        local targetId = HEALTHSTONES[idx]
        for bag = 0, maxBag do
            local numSlots = (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag)) or (_G.GetContainerNumSlots and _G.GetContainerNumSlots(bag)) or 0
            for slot = 1, numSlots do
                local id = (C_Container and C_Container.GetContainerItemID and C_Container.GetContainerItemID(bag, slot)) or (_G.GetContainerItemID and _G.GetContainerItemID(bag, slot))
                if id == targetId then
                    return bag, slot, targetId
                end
            end
        end
    end
    return nil, nil, nil
end

local function StartHealthstoneTrade()
    if InCombatLockdown and InCombatLockdown() then
        ns:Print("Cannot trade Healthstone while in combat.")
        return
    end
    if not UnitExists("target") or not UnitIsPlayer("target") or not UnitIsFriend("player", "target") or UnitIsUnit("target", "player") then
        ns:Print("Target a friendly player to trade a Healthstone.")
        return
    end
    local bag, slot = FindHighestHealthstoneBagSlot()
    if not bag then
        ns:Print("No Healthstone in your bags to trade.")
        return
    end
    pendingHealthstoneTrade = {
        expires = GetTime() + 5,
    }
    if InitiateTrade then
        InitiateTrade("target")
    end
end

local function ApplyHealthstoneBindings(btn, createId)
    if not btn or (InCombatLockdown and InCombatLockdown()) then return end

    -- Clear all configurable click-modifier slots
    for _, info in pairs(CLICK_BINDING_MAP) do
        btn:SetAttribute(info.prefix .. "type" .. info.btn, nil)
        btn:SetAttribute(info.prefix .. "macrotext" .. info.btn, nil)
        btn:SetAttribute(info.prefix .. "spell" .. info.btn, nil)
    end

    local db = ns.db or {}
    local useBind = db.hsBindUse or "SHIFT-LEFT"
    local createBind = db.hsBindCreate or "RIGHT"

    local useInfo = CLICK_BINDING_MAP[useBind]
    if useInfo then
        btn:SetAttribute(useInfo.prefix .. "type" .. useInfo.btn, "macro")
        btn:SetAttribute(useInfo.prefix .. "macrotext" .. useInfo.btn, HEALTHSTONE_USE_MACRO)
    end

    local createInfo = CLICK_BINDING_MAP[createBind]
    if createInfo then
        if createId then
            btn:SetAttribute(createInfo.prefix .. "type" .. createInfo.btn, "spell")
            btn:SetAttribute(createInfo.prefix .. "spell" .. createInfo.btn, createId)
        else
            btn:SetAttribute(createInfo.prefix .. "type" .. createInfo.btn, "macro")
            btn:SetAttribute(createInfo.prefix .. "macrotext" .. createInfo.btn, "/cast Create Healthstone")
        end
    end
end

-------------------------------------------------------------------------------
-- Ring 1: Warlock Stones & Soul Shard Core
-------------------------------------------------------------------------------
local stonesAnchor = nil
local stonesButtons = {}

local function CreateStonesRing()
    local db = ns.db
    local anchor = CreateFrame("Frame", "OneLock_StonesRingAnchor", UIParent)
    anchor:SetSize(52, 52)
    anchor:SetScale(db.stonesScale or 1.0)
    anchor:SetClampedToScreen(true)
    anchor:SetMovable(true)

    local pos = db.stonesPosition or { point = "CENTER", relativePoint = "CENTER", x = -130, y = -100 }
    anchor:ClearAllPoints()
    anchor:SetPoint(pos.point or "CENTER", UIParent, pos.relativePoint or "CENTER", pos.x or -130, pos.y or -100)

    -- Edit Mode Shadow Box
    local shadowBox = CreateFrame("Frame", "OneLock_StonesRingShadowBox", anchor, backdropTemplate)
    shadowBox:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    shadowBox:SetSize(160, 130)
    shadowBox:SetFrameStrata("HIGH")
    shadowBox:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    })
    shadowBox:SetBackdropColor(0.20, 0.08, 0.35, 0.65)
    shadowBox:SetBackdropBorderColor(0.75, 0.35, 1.00, 0.95)

    local label = shadowBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("CENTER", shadowBox, "CENTER", 0, 40)
    label:SetText("|cffdd99ffStones Ring|r\n|cffa8a8a8(Drag to Move)|r")

    shadowBox:EnableMouse(true)
    shadowBox:RegisterForDrag("LeftButton")
    shadowBox:SetScript("OnDragStart", function(self)
        anchor:StartMoving()
        if _G.OneLock_Timers and _G.OneLock_Timers.StartSnapDragTracking then
            _G.OneLock_Timers:StartSnapDragTracking(anchor)
        end
    end)
    shadowBox:SetScript("OnDragStop", function(self)
        anchor:StopMovingOrSizing()
        if _G.OneLock_Timers and _G.OneLock_Timers.StopSnapDragTracking then
            _G.OneLock_Timers:StopSnapDragTracking()
        end
        local point, relPoint, x, y
        if _G.OneLock_Timers and _G.OneLock_Timers.SnapAnchorToGrid then
            point, relPoint, x, y = _G.OneLock_Timers:SnapAnchorToGrid(anchor)
        else
            local p, _, rp, px, py = anchor:GetPoint()
            point, relPoint, x, y = p, rp, px, py
        end
        db.stonesPosition = { point = point, relativePoint = relPoint, x = x, y = y }
    end)
    anchor.shadowBox = shadowBox

    -- Center Core: Diablo-Style Soul Shard Globe & Purge Button
    local center = CreateCircularSecureButton(anchor, "OneLock_RingStoneCenter", 48, true, true)
    center:SetPoint("CENTER", anchor, "CENTER", 0, 0)

    -- Hardware click purge handler
    center:SetScript("OnClick", function(self, button)
        if _G.OneLock_Shards and _G.OneLock_Shards.ShardManager and _G.OneLock_Shards.ShardManager.PurgeOneExcessShard then
            _G.OneLock_Shards.ShardManager:PurgeOneExcessShard()
        end
    end)

    center:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local count = GetSoulShardCount()
        local maxShards = (_G.OneLockShardsDB and _G.OneLockShardsDB.maxShards) or 24
        GameTooltip:AddLine("|cff9966ffSoul Shard Core|r", 1, 1, 1)
        GameTooltip:AddLine(string.format("Current Inventory: |cffffd100%d / %d|r", count, maxShards), 0.9, 0.9, 0.9)
        if count > maxShards then
            GameTooltip:AddLine(string.format("|cffff4444Over Cap by %d shard(s)!|r", count - maxShards), 1, 0.3, 0.3)
            GameTooltip:AddLine("|cffffd100Click|r to destroy 1 excess Soul Shard.", 0.4, 1, 0.4)
        else
            GameTooltip:AddLine("Hold to monitor Soul Shard inventory.", 0.7, 0.7, 0.7)
        end
        GameTooltip:Show()
    end)
    center:SetScript("OnLeave", function() GameTooltip:Hide() end)
    stonesButtons.center = center

    -- Clock positioning: Radius R
    local R = db.radius or 50

    -- 9 o'clock: Firestone (x = -R, y = 0)
    local btnFire = CreateCircularSecureButton(anchor, "OneLock_RingFirestone", 34, false)
    btnFire:SetPoint("CENTER", anchor, "CENTER", -R, 0)
    btnFire.icon:SetTexture(GetItemTextureSafe(FIRESTONES[1]))
    btnFire:SetAttribute("type1", "macro")
    btnFire:SetAttribute("macrotext1", "/use Master Firestone\n/use Major Firestone\n/use Greater Firestone\n/use Firestone")
    btnFire:SetAttribute("type2", "macro")
    btnFire:SetAttribute("macrotext2", "/cast Create Firestone")
    btnFire.itemIds = FIRESTONES
    btnFire.createRanks = STONE_CREATE_RANKS.fire
    btnFire.spellId = 6366
    btnFire.spellName = "Create Firestone"
    btnFire:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cff9966ffFirestone|r", 1, 1, 1)
        local bagName = GetItemNameSafe(self.activeBagId)
        if bagName then
            GameTooltip:AddLine("|cffffd100Left-Click:|r Apply / Use " .. bagName, 0.9, 0.9, 0.9)
        else
            GameTooltip:AddLine("|cffffd100Left-Click:|r Apply / Use Firestone |cff888888(None in bags)|r", 0.9, 0.9, 0.9)
        end
        if self.activeCreateLabel then
            GameTooltip:AddLine("|cffffd100Right-Click:|r Create |cff44ff44" .. self.activeCreateLabel .. "|r", 0.9, 0.9, 0.9)
        else
            GameTooltip:AddLine("|cffffd100Right-Click:|r Cast Create Firestone", 0.9, 0.9, 0.9)
        end
        GameTooltip:Show()
    end)
    btnFire:SetScript("OnLeave", function() GameTooltip:Hide() end)
    stonesButtons.fire = btnFire

    -- 11 o'clock: Healthstone (x = -R * 0.5, y = R * 0.866)
    local btnHealth = CreateCircularSecureButton(anchor, "OneLock_RingHealthstone", 34, false)
    btnHealth:SetPoint("CENTER", anchor, "CENTER", -R * 0.5, R * 0.866)
    btnHealth.icon:SetTexture(GetItemTextureSafe(HEALTHSTONES[1]))
    btnHealth.itemIds = HEALTHSTONES
    btnHealth.createRanks = STONE_CREATE_RANKS.health
    btnHealth.spellId = 6201
    btnHealth.spellName = "Create Healthstone"
    btnHealth:HookScript("PostClick", function(self, button, down)
        if down then return end
        local tradeBind = (ns.db and ns.db.hsBindTrade) or "LEFT"
        if MatchesClickBinding(tradeBind, button) then
            StartHealthstoneTrade()
        end
    end)
    btnHealth:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cff9966ffHealthstone|r", 1, 1, 1)
        local db = ns.db or {}
        local bagName = GetItemNameSafe(self.activeBagId)
        local tradeInfo = CLICK_BINDING_MAP[db.hsBindTrade or "LEFT"]
        local createInfo = CLICK_BINDING_MAP[db.hsBindCreate or "RIGHT"]
        local useInfo = CLICK_BINDING_MAP[db.hsBindUse or "SHIFT-LEFT"]

        if tradeInfo then
            if bagName then
                GameTooltip:AddLine("|cffffd100" .. tradeInfo.label .. ":|r Trade " .. bagName .. " to Target", 0.9, 0.9, 0.9)
            else
                GameTooltip:AddLine("|cffffd100" .. tradeInfo.label .. ":|r Trade Healthstone |cff888888(None in bags)|r", 0.9, 0.9, 0.9)
            end
        end
        if useInfo then
            if bagName then
                GameTooltip:AddLine("|cffffd100" .. useInfo.label .. ":|r Use " .. bagName, 0.9, 0.9, 0.9)
            else
                GameTooltip:AddLine("|cffffd100" .. useInfo.label .. ":|r Use Healthstone |cff888888(None in bags)|r", 0.9, 0.9, 0.9)
            end
        end
        if createInfo then
            if self.activeCreateLabel then
                GameTooltip:AddLine("|cffffd100" .. createInfo.label .. ":|r Create |cff44ff44" .. self.activeCreateLabel .. "|r", 0.9, 0.9, 0.9)
            else
                GameTooltip:AddLine("|cffffd100" .. createInfo.label .. ":|r Cast Create Healthstone", 0.9, 0.9, 0.9)
            end
        end
        GameTooltip:Show()
    end)
    btnHealth:SetScript("OnLeave", function() GameTooltip:Hide() end)
    stonesButtons.health = btnHealth

    -- 1 o'clock: Soulstone (x = R * 0.5, y = R * 0.866)
    local btnSoul = CreateCircularSecureButton(anchor, "OneLock_RingSoulstone", 34, false)
    btnSoul:SetPoint("CENTER", anchor, "CENTER", R * 0.5, R * 0.866)
    btnSoul.icon:SetTexture(GetItemTextureSafe(SOULSTONES[1]))
    btnSoul:SetAttribute("type1", "macro")
    btnSoul:SetAttribute("macrotext1", "/use [@mouseover,help,nodead][help,nodead][@player] item:5232")
    btnSoul:SetAttribute("type2", "macro")
    btnSoul:SetAttribute("macrotext2", "/cast Create Soulstone")
    btnSoul.itemIds = SOULSTONES
    btnSoul.createRanks = STONE_CREATE_RANKS.soul
    btnSoul.spellId = 693
    btnSoul.spellName = "Create Soulstone"
    btnSoul:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cff9966ffSoulstone|r", 1, 1, 1)
        local bagName = GetItemNameSafe(self.activeBagId)
        if bagName then
            GameTooltip:AddLine("|cffffd100Left-Click:|r Use " .. bagName .. " on Target/Self", 0.9, 0.9, 0.9)
        else
            GameTooltip:AddLine("|cffffd100Left-Click:|r Store Soul on Target/Self |cff888888(None in bags)|r", 0.9, 0.9, 0.9)
        end
        if self.activeCreateLabel then
            GameTooltip:AddLine("|cffffd100Right-Click:|r Create |cff44ff44" .. self.activeCreateLabel .. "|r", 0.9, 0.9, 0.9)
        else
            GameTooltip:AddLine("|cffffd100Right-Click:|r Cast Create Soulstone", 0.9, 0.9, 0.9)
        end
        GameTooltip:Show()
    end)
    btnSoul:SetScript("OnLeave", function() GameTooltip:Hide() end)
    stonesButtons.soul = btnSoul

    -- 3 o'clock: Spellstone (x = R, y = 0)
    local btnSpell = CreateCircularSecureButton(anchor, "OneLock_RingSpellstone", 34, false)
    btnSpell:SetPoint("CENTER", anchor, "CENTER", R, 0)
    btnSpell.icon:SetTexture(GetItemTextureSafe(SPELLSTONES[1]))
    btnSpell:SetAttribute("type1", "macro")
    btnSpell:SetAttribute("macrotext1", "/use Master Spellstone\n/use Major Spellstone\n/use Greater Spellstone\n/use Spellstone")
    btnSpell:SetAttribute("type2", "macro")
    btnSpell:SetAttribute("macrotext2", "/cast Create Spellstone")
    btnSpell.itemIds = SPELLSTONES
    btnSpell.createRanks = STONE_CREATE_RANKS.spell
    btnSpell.spellId = 2362
    btnSpell.spellName = "Create Spellstone"
    btnSpell:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cff9966ffSpellstone|r", 1, 1, 1)
        local bagName = GetItemNameSafe(self.activeBagId)
        if bagName then
            GameTooltip:AddLine("|cffffd100Left-Click:|r Apply / Use " .. bagName, 0.9, 0.9, 0.9)
        else
            GameTooltip:AddLine("|cffffd100Left-Click:|r Apply / Use Spellstone |cff888888(None in bags)|r", 0.9, 0.9, 0.9)
        end
        if self.activeCreateLabel then
            GameTooltip:AddLine("|cffffd100Right-Click:|r Create |cff44ff44" .. self.activeCreateLabel .. "|r", 0.9, 0.9, 0.9)
        else
            GameTooltip:AddLine("|cffffd100Right-Click:|r Cast Create Spellstone", 0.9, 0.9, 0.9)
        end
        GameTooltip:Show()
    end)
    btnSpell:SetScript("OnLeave", function() GameTooltip:Hide() end)
    stonesButtons.spell = btnSpell

    stonesAnchor = anchor
    return anchor
end

-------------------------------------------------------------------------------
-- Ring 2: Demon Summoning Ring & Ritual of Summoning Core
-------------------------------------------------------------------------------
local demonsAnchor = nil
local demonsButtons = {}

local function CreateDemonsRing()
    local db = ns.db
    local anchor = CreateFrame("Frame", "OneLock_DemonsRingAnchor", UIParent)
    anchor:SetSize(52, 52)
    anchor:SetScale(db.demonsScale or 1.0)
    anchor:SetClampedToScreen(true)
    anchor:SetMovable(true)

    local pos = db.demonsPosition or { point = "CENTER", relativePoint = "CENTER", x = 130, y = -100 }
    anchor:ClearAllPoints()
    anchor:SetPoint(pos.point or "CENTER", UIParent, pos.relativePoint or "CENTER", pos.x or 130, pos.y or -100)

    -- Edit Mode Shadow Box
    local shadowBox = CreateFrame("Frame", "OneLock_DemonsRingShadowBox", anchor, backdropTemplate)
    shadowBox:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    shadowBox:SetSize(160, 130)
    shadowBox:SetFrameStrata("HIGH")
    shadowBox:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    })
    shadowBox:SetBackdropColor(0.20, 0.08, 0.35, 0.65)
    shadowBox:SetBackdropBorderColor(0.75, 0.35, 1.00, 0.95)

    local label = shadowBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("CENTER", shadowBox, "CENTER", 0, 40)
    label:SetText("|cffdd99ffDemons Ring|r\n|cffa8a8a8(Drag to Move)|r")

    shadowBox:EnableMouse(true)
    shadowBox:RegisterForDrag("LeftButton")
    shadowBox:SetScript("OnDragStart", function(self)
        anchor:StartMoving()
        if _G.OneLock_Timers and _G.OneLock_Timers.StartSnapDragTracking then
            _G.OneLock_Timers:StartSnapDragTracking(anchor)
        end
    end)
    shadowBox:SetScript("OnDragStop", function(self)
        anchor:StopMovingOrSizing()
        if _G.OneLock_Timers and _G.OneLock_Timers.StopSnapDragTracking then
            _G.OneLock_Timers:StopSnapDragTracking()
        end
        local point, relPoint, x, y
        if _G.OneLock_Timers and _G.OneLock_Timers.SnapAnchorToGrid then
            point, relPoint, x, y = _G.OneLock_Timers:SnapAnchorToGrid(anchor)
        else
            local p, _, rp, px, py = anchor:GetPoint()
            point, relPoint, x, y = p, rp, px, py
        end
        db.demonsPosition = { point = point, relativePoint = relPoint, x = x, y = y }
    end)
    anchor.shadowBox = shadowBox

    -- Center Core: Ritual of Summoning
    local center = CreateCircularSecureButton(anchor, "OneLock_RingDemonsCenter", 48, true)
    center:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    center.icon:SetTexture(GetSpellTextureSafe(SPELL_SUMMON_RITUAL))
    center:SetAttribute("type", "spell")
    center:SetAttribute("spell", "Ritual of Summoning")
    center.spellId = SPELL_SUMMON_RITUAL
    center:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("|cff9966ffRitual of Summoning|r", 1, 1, 1)
        GameTooltip:AddLine("Click to begin summoning a party or raid member.", 0.9, 0.9, 0.9)
        GameTooltip:Show()
    end)
    center:SetScript("OnLeave", function() GameTooltip:Hide() end)
    demonsButtons.center = center

    -- Clock positioning: Radius R
    local R = db.radius or 50
    local SQRT2_OVER_2 = 0.7071067811865475

    -- 9 o'clock: Eye of Kilrogg (x = -R, y = 0)
    local btnEye = CreateCircularSecureButton(anchor, "OneLock_RingEyeOfKilrogg", 34, false)
    btnEye:SetPoint("CENTER", anchor, "CENTER", -R, 0)
    btnEye.icon:SetTexture(GetSpellTextureSafe(SPELL_EYE_OF_KILROGG))
    btnEye:SetAttribute("type", "spell")
    btnEye:SetAttribute("spell", "Eye of Kilrogg")
    btnEye.spellId = SPELL_EYE_OF_KILROGG
    btnEye:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cff9966ffEye of Kilrogg|r", 1, 1, 1)
        GameTooltip:AddLine("Click to summon an Eye of Kilrogg scout.", 0.9, 0.9, 0.9)
        GameTooltip:Show()
    end)
    btnEye:SetScript("OnLeave", function() GameTooltip:Hide() end)
    demonsButtons.eye = btnEye

    -- 10:30 o'clock (between 10-11): Summon Imp (x = -R * 0.7071, y = R * 0.7071)
    local btnImp = CreateCircularSecureButton(anchor, "OneLock_RingImp", 34, false)
    btnImp:SetPoint("CENTER", anchor, "CENTER", -R * SQRT2_OVER_2, R * SQRT2_OVER_2)
    btnImp.icon:SetTexture(GetSpellTextureSafe(SPELL_SUMMON_IMP))
    btnImp:SetAttribute("type", "spell")
    btnImp:SetAttribute("spell", "Summon Imp")
    btnImp.spellId = SPELL_SUMMON_IMP
    btnImp:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cff9966ffSummon Imp|r", 1, 1, 1)
        GameTooltip:AddLine("Click to summon your Imp demon companion.", 0.9, 0.9, 0.9)
        GameTooltip:Show()
    end)
    btnImp:SetScript("OnLeave", function() GameTooltip:Hide() end)
    demonsButtons.imp = btnImp

    -- 12 o'clock: Summon Voidwalker (x = 0, y = R)
    local btnVW = CreateCircularSecureButton(anchor, "OneLock_RingVoidwalker", 34, false)
    btnVW:SetPoint("CENTER", anchor, "CENTER", 0, R)
    btnVW.icon:SetTexture(GetSpellTextureSafe(SPELL_SUMMON_VOIDWALKER))
    btnVW:SetAttribute("type", "spell")
    btnVW:SetAttribute("spell", "Summon Voidwalker")
    btnVW.spellId = SPELL_SUMMON_VOIDWALKER
    btnVW:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cff9966ffSummon Voidwalker|r", 1, 1, 1)
        GameTooltip:AddLine("Click to summon your Voidwalker demon companion.", 0.9, 0.9, 0.9)
        GameTooltip:Show()
    end)
    btnVW:SetScript("OnLeave", function() GameTooltip:Hide() end)
    demonsButtons.vw = btnVW

    -- 1:30 o'clock (between 1-2): Shared Succubus / Incubus (x = R * 0.7071, y = R * 0.7071)
    local btnSayaad = CreateCircularSecureButton(anchor, "OneLock_RingSuccubus", 34, false)
    btnSayaad:SetPoint("CENTER", anchor, "CENTER", R * SQRT2_OVER_2, R * SQRT2_OVER_2)
    btnSayaad.icon:SetTexture(GetSpellTextureSafe(SPELL_SUMMON_SUCCUBUS))
    btnSayaad:SetAttribute("type1", "spell")
    btnSayaad:SetAttribute("spell1", "Summon Succubus")
    btnSayaad:SetAttribute("type2", "spell")
    btnSayaad:SetAttribute("spell2", "Summon Incubus")
    btnSayaad.spellId = SPELL_SUMMON_SUCCUBUS
    btnSayaad.sayaadMode = "ONLY_SUCC"
    btnSayaad:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if self.sayaadMode == "BOTH_SUCC" then
            GameTooltip:AddLine("|cff9966ffSummon Succubus / Incubus|r", 1, 1, 1)
            GameTooltip:AddLine("|cffffd100Left-Click:|r Summon Succubus (Default)", 0.9, 0.9, 0.9)
            GameTooltip:AddLine("|cffffd100Right-Click:|r Summon Incubus", 0.9, 0.9, 0.9)
        elseif self.sayaadMode == "BOTH_INC" then
            GameTooltip:AddLine("|cff9966ffSummon Incubus / Succubus|r", 1, 1, 1)
            GameTooltip:AddLine("|cffffd100Left-Click:|r Summon Incubus (Default)", 0.9, 0.9, 0.9)
            GameTooltip:AddLine("|cffffd100Right-Click:|r Summon Succubus", 0.9, 0.9, 0.9)
        elseif self.sayaadMode == "ONLY_INC" then
            GameTooltip:AddLine("|cff9966ffSummon Incubus|r", 1, 1, 1)
            GameTooltip:AddLine("Click to summon your Incubus demon companion.", 0.9, 0.9, 0.9)
        else
            GameTooltip:AddLine("|cff9966ffSummon Succubus|r", 1, 1, 1)
            GameTooltip:AddLine("Click to summon your Succubus demon companion.", 0.9, 0.9, 0.9)
        end
        GameTooltip:Show()
    end)
    btnSayaad:SetScript("OnLeave", function() GameTooltip:Hide() end)
    demonsButtons.sayaad = btnSayaad

    -- 3 o'clock: Summon Felhunter (x = R, y = 0)
    local btnFel = CreateCircularSecureButton(anchor, "OneLock_RingFelhunter", 34, false)
    btnFel:SetPoint("CENTER", anchor, "CENTER", R, 0)
    btnFel.icon:SetTexture(GetSpellTextureSafe(SPELL_SUMMON_FELHUNTER))
    btnFel:SetAttribute("type", "spell")
    btnFel:SetAttribute("spell", "Summon Felhunter")
    btnFel.spellId = SPELL_SUMMON_FELHUNTER
    btnFel:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("|cff9966ffSummon Felhunter|r", 1, 1, 1)
        GameTooltip:AddLine("Click to summon your Felhunter demon companion.", 0.9, 0.9, 0.9)
        GameTooltip:Show()
    end)
    btnFel:SetScript("OnLeave", function() GameTooltip:Hide() end)
    demonsButtons.fel = btnFel

    demonsAnchor = anchor
    return anchor
end

-------------------------------------------------------------------------------
-- Dynamic Ring Updates (Bag Counts, Desaturation, Cooldowns)
-------------------------------------------------------------------------------
local function GetColor(dbKey, dr, dg, dbVal, da)
    local c = ns.db and ns.db[dbKey]
    if c then
        return c.r or dr, c.g or dg, c.b or dbVal, c.a or da or 1.0
    end
    return dr, dg, dbVal, da or 1.0
end

function Rings:UpdateStones()
    local center = stonesButtons.center
    if not center then return end

    -- 1. Center: Diablo-Style Soul Shard Globe & Purge Alert
    local shardCount = GetSoulShardCount()
    local maxShards = (_G.OneLockShardsDB and _G.OneLockShardsDB.maxShards) or 24
    center.countText:SetText(tostring(shardCount))
    center.countText:Show()

    local isOverCap = shardCount > maxShards

    -- Update liquid fill level inside the orb
    if center.globeFill and center.globeInnerSize then
        local pct = (maxShards > 0) and math.min(math.max(shardCount / maxShards, 0), 1.0) or (shardCount > 0 and 1.0 or 0)
        if pct <= 0 then
            center.globeFill:Hide()
        else
            center.globeFill:Show()
            center.globeFill:SetHeight(math.max(1, center.globeInnerSize * pct))
            center.globeFill:SetTexCoord(0, 1, 1 - pct, 1)
            if isOverCap then
                center.globeFill:SetVertexColor(GetColor("colorGlobeOver", 0.85, 0.55, 0.10, 1.0))
            else
                center.globeFill:SetVertexColor(GetColor("colorGlobeNormal", 0.55, 0.15, 0.85, 1.0))
            end
        end
    end

    if isOverCap then
        center.countText:SetTextColor(GetColor("colorShardOver", 1.0, 0.90, 0.10, 1.0))
        center.border:SetVertexColor(GetColor("colorBorderOver", 1.0, 0.82, 0.00, 1.0))
    else
        center.countText:SetTextColor(GetColor("colorShardNormal", 0.20, 1.00, 0.20, 1.0))
        center.border:SetVertexColor(GetColor("colorBorderNormal", 0.75, 0.35, 1.00, 0.95))
    end

    -- 2. Satellite Stones: Bags & Cooldowns
    local satellites = {
        stonesButtons.fire,
        stonesButtons.health,
        stonesButtons.soul,
        stonesButtons.spell,
    }

    local br, bg, bb, ba = GetColor("colorBorderNormal", 0.75, 0.35, 1.00, 0.95)
    local inCombat = InCombatLockdown and InCombatLockdown()

    for _, btn in ipairs(satellites) do
        if btn and btn.itemIds then
            local count, highestId = CountItemsInBags(btn.itemIds)
            local createId, createLabel = ResolveHighestStoneCreateSpell(btn)
            btn.activeBagId = highestId
            btn.activeCreateLabel = createLabel

            local isKnown = (count > 0)
                or (createId ~= nil)
                or (btn.spellId and IsSpellKnownSafe(btn.spellId))
                or (btn.spellName and IsSpellKnownSafe(btn.spellName))

            if not inCombat then
                if btn == stonesButtons.health then
                    ApplyHealthstoneBindings(btn, createId)
                else
                    if btn == stonesButtons.soul and highestId then
                        btn:SetAttribute("type1", "macro")
                        btn:SetAttribute("macrotext1", "/use [@mouseover,help,nodead][help,nodead][@player] item:" .. tostring(highestId))
                    end
                    if createId then
                        btn:SetAttribute("type2", "spell")
                        btn:SetAttribute("spell2", createId)
                    end
                end
            end

            if not isKnown then
                if not inCombat then btn:Hide() end
            else
                if not inCombat then btn:Show() end
                local displayId = highestId or btn.itemIds[1]
                btn.icon:SetTexture(GetItemTextureSafe(displayId))

                if count > 0 then
                    btn.icon:SetDesaturated(false)
                    if btn == stonesButtons.health then
                        btn.icon:SetVertexColor(0.50, 0.50, 0.50, 1.0)
                    else
                        btn.icon:SetVertexColor(1.0, 1.0, 1.0, 1.0)
                    end
                    btn.countText:SetText(tostring(count))
                    btn.countText:SetTextColor(GetColor("colorStoneHas", 1.0, 1.0, 1.0, 1.0))
                    btn.countText:Show()
                    btn.border:SetVertexColor(br, bg, bb, ba)
                else
                    btn.icon:SetDesaturated(true)
                    btn.icon:SetVertexColor(0.75, 0.75, 0.75, 1.0)
                    btn.countText:SetText("0")
                    btn.countText:SetTextColor(GetColor("colorStoneEmpty", 1.0, 0.20, 0.20, 1.0))
                    btn.countText:Show()
                    btn.border:SetVertexColor(br * 0.45, bg * 0.45, bb * 0.45, 0.8)
                end

                -- Item cooldown (protected against secret values in combat)
                local start, dur, enable = GetItemCooldownSafe(displayId)
                local hasCooldown = false
                if start and dur and enable then
                    if not IsSecret(dur) and not IsSecret(start) and not IsSecret(enable) then
                        if dur > 0 and (enable == 1 or enable == true) then
                            hasCooldown = true
                            if btn.cd and btn.cd.SetCooldown then
                                btn.cd:SetCooldown(start, dur)
                            end
                        end
                    else
                        -- Under secret taint, pass start and dur directly to SetCooldown without comparisons
                        hasCooldown = true
                        if btn.cd and btn.cd.SetCooldown then
                            pcall(btn.cd.SetCooldown, btn.cd, start, dur)
                        end
                    end
                end
                if not hasCooldown and btn.cd and btn.cd.Clear then
                    btn.cd:Clear()
                end
            end
        end
    end
end

function Rings:UpdateDemons()
    local br, bg, bb, ba = GetColor("colorBorderNormal", 0.75, 0.35, 1.00, 0.95)
    local inCombat = InCombatLockdown and InCombatLockdown()

    -- Shared Succubus / Incubus state update
    local sayaadBtn = demonsButtons.sayaad
    if sayaadBtn then
        local succKnown = IsSpellKnownSafe(SPELL_SUMMON_SUCCUBUS) or IsSpellKnownSafe("Summon Succubus")
        local incKnown = IsSpellKnownSafe(SPELL_SUMMON_INCUBUS) or IsSpellKnownSafe("Summon Incubus")

        if not succKnown and not incKnown then
            if not inCombat then sayaadBtn:Hide() end
        else
            if not inCombat then sayaadBtn:Show() end
            local preferIncubus = (ns.db and ns.db.defaultSayaad == "INCUBUS")

            if succKnown and incKnown then
                if preferIncubus then
                    sayaadBtn.spellId = SPELL_SUMMON_INCUBUS
                    sayaadBtn.sayaadMode = "BOTH_INC"
                    sayaadBtn.icon:SetTexture(GetSpellTextureSafe(SPELL_SUMMON_INCUBUS))
                    if not inCombat then
                        sayaadBtn:SetAttribute("type1", "spell")
                        sayaadBtn:SetAttribute("spell1", "Summon Incubus")
                        sayaadBtn:SetAttribute("type2", "spell")
                        sayaadBtn:SetAttribute("spell2", "Summon Succubus")
                    end
                else
                    sayaadBtn.spellId = SPELL_SUMMON_SUCCUBUS
                    sayaadBtn.sayaadMode = "BOTH_SUCC"
                    sayaadBtn.icon:SetTexture(GetSpellTextureSafe(SPELL_SUMMON_SUCCUBUS))
                    if not inCombat then
                        sayaadBtn:SetAttribute("type1", "spell")
                        sayaadBtn:SetAttribute("spell1", "Summon Succubus")
                        sayaadBtn:SetAttribute("type2", "spell")
                        sayaadBtn:SetAttribute("spell2", "Summon Incubus")
                    end
                end
            elseif incKnown then
                sayaadBtn.spellId = SPELL_SUMMON_INCUBUS
                sayaadBtn.sayaadMode = "ONLY_INC"
                sayaadBtn.icon:SetTexture(GetSpellTextureSafe(SPELL_SUMMON_INCUBUS))
                if not inCombat then
                    sayaadBtn:SetAttribute("type1", "spell")
                    sayaadBtn:SetAttribute("spell1", "Summon Incubus")
                    sayaadBtn:SetAttribute("type2", nil)
                    sayaadBtn:SetAttribute("spell2", nil)
                end
            else
                sayaadBtn.spellId = SPELL_SUMMON_SUCCUBUS
                sayaadBtn.sayaadMode = "ONLY_SUCC"
                sayaadBtn.icon:SetTexture(GetSpellTextureSafe(SPELL_SUMMON_SUCCUBUS))
                if not inCombat then
                    sayaadBtn:SetAttribute("type1", "spell")
                    sayaadBtn:SetAttribute("spell1", "Summon Succubus")
                    sayaadBtn:SetAttribute("type2", nil)
                    sayaadBtn:SetAttribute("spell2", nil)
                end
            end
        end
    end

    local spells = {
        demonsButtons.center,
        demonsButtons.eye,
        demonsButtons.imp,
        demonsButtons.vw,
        demonsButtons.sayaad,
        demonsButtons.fel,
    }

    for _, btn in ipairs(spells) do
        if btn and btn.spellId then
            local isKnown = (btn == sayaadBtn and btn:IsShown()) or IsSpellKnownSafe(btn.spellId)
            if not isKnown then
                if not inCombat then btn:Hide() end
            else
                if not inCombat then btn:Show() end
                if btn.border then
                    btn.border:SetVertexColor(br, bg, bb, ba)
                end
                local start, dur, enable = GetSpellCooldownSafe(btn.spellId)
                local hasCooldown = false
                if start and dur and enable then
                    if not IsSecret(dur) and not IsSecret(start) and not IsSecret(enable) then
                        if dur > 0 and (enable == 1 or enable == true) then
                            hasCooldown = true
                            if btn.cd and btn.cd.SetCooldown then
                                btn.cd:SetCooldown(start, dur)
                            end
                        end
                    else
                        -- Under secret taint, pass start and dur directly to SetCooldown without comparisons
                        hasCooldown = true
                        if btn.cd and btn.cd.SetCooldown then
                            pcall(btn.cd.SetCooldown, btn.cd, start, dur)
                        end
                    end
                end
                if not hasCooldown and btn.cd and btn.cd.Clear then
                    btn.cd:Clear()
                end
            end
        end
    end
end

-------------------------------------------------------------------------------
-- Edit Mode & Display Settings
-------------------------------------------------------------------------------
function Rings:ApplySettings()
    local db = ns.db
    if stonesAnchor then
        stonesAnchor:SetScale(db.stonesScale or 1.0)
        if db.showStonesRing then stonesAnchor:Show() else stonesAnchor:Hide() end
        if db.locked then
            stonesAnchor.shadowBox:Hide()
        else
            stonesAnchor.shadowBox:Show()
        end
    end

    if demonsAnchor then
        demonsAnchor:SetScale(db.demonsScale or 1.0)
        if db.showDemonsRing then demonsAnchor:Show() else demonsAnchor:Hide() end
        if db.locked then
            demonsAnchor.shadowBox:Hide()
        else
            demonsAnchor.shadowBox:Show()
        end
    end

    local R = db.radius or 50
    local SQRT3_OVER_2 = 0.8660254037844386
    local coords = {
        [9]  = { -R, 0 },
        [11] = { -R * 0.5, R * SQRT3_OVER_2 },
        [1]  = {  R * 0.5, R * SQRT3_OVER_2 },
        [3]  = {  R, 0 }
    }

    local hourToStone = {
        [9]  = stonesButtons.fire,
        [11] = stonesButtons.health,
        [1]  = stonesButtons.soul,
        [3]  = stonesButtons.spell,
    }
    for hour, btn in pairs(hourToStone) do
        local pt = coords[hour]
        if btn and pt and stonesAnchor then
            btn:ClearAllPoints()
            btn:SetPoint("CENTER", stonesAnchor, "CENTER", pt[1], pt[2])
        end
    end

    local SQRT2_OVER_2 = 0.7071067811865475
    local coordsDemons = {
        [9]   = { -R, 0 },
        [105] = { -R * SQRT2_OVER_2, R * SQRT2_OVER_2 },
        [12]  = {  0, R },
        [15]  = {  R * SQRT2_OVER_2, R * SQRT2_OVER_2 },
        [3]   = {  R, 0 }
    }
    local hourToDemon = {
        [9]   = demonsButtons.eye,
        [105] = demonsButtons.imp,
        [12]  = demonsButtons.vw,
        [15]  = demonsButtons.sayaad,
        [3]   = demonsButtons.fel,
    }
    if not (InCombatLockdown and InCombatLockdown()) then
        for hour, btn in pairs(hourToDemon) do
            local pt = coordsDemons[hour]
            if btn and pt and demonsAnchor then
                btn:ClearAllPoints()
                btn:SetPoint("CENTER", demonsAnchor, "CENTER", pt[1], pt[2])
            end
        end
    end

    self:UpdateStones()
    self:UpdateDemons()
end

function Rings:ToggleLock()
    ns.db.locked = not ns.db.locked
    self:ApplySettings()
    return ns.db.locked
end

function Rings:ResetPositions()
    ns.db.stonesPosition = { point = "CENTER", relativePoint = "CENTER", x = -130, y = -100 }
    ns.db.demonsPosition = { point = "CENTER", relativePoint = "CENTER", x = 130, y = -100 }
    if stonesAnchor then
        stonesAnchor:ClearAllPoints()
        stonesAnchor:SetPoint("CENTER", UIParent, "CENTER", -130, -100)
    end
    if demonsAnchor then
        demonsAnchor:ClearAllPoints()
        demonsAnchor:SetPoint("CENTER", UIParent, "CENTER", 130, -100)
    end
end

function Rings:ResetColors()
    if not ns.db or not ns.defaultDB then return end
    local keys = {
        "colorGlobeNormal",
        "colorGlobeOver",
        "colorShardNormal",
        "colorShardOver",
        "colorBorderNormal",
        "colorBorderOver",
        "colorStoneHas",
        "colorStoneEmpty",
    }
    for _, k in ipairs(keys) do
        local src = ns.defaultDB[k]
        if src then
            ns.db[k] = { r = src.r, g = src.g, b = src.b, a = src.a }
        end
    end
    self:ApplySettings()
end

-------------------------------------------------------------------------------
-- Engine Initialization
-------------------------------------------------------------------------------
function Rings:Initialize()
    local _, playerClass = UnitClass("player")
    if playerClass ~= "WARLOCK" then
        return
    end

    CreateStonesRing()
    CreateDemonsRing()

    -- Preload spell data for all Demon & Stone spells so IsSpellKnownSafe resolves reliably on login
    if C_Spell and C_Spell.RequestLoadSpellData then
        local preloadIds = {
            SPELL_EYE_OF_KILROGG, SPELL_SUMMON_RITUAL, SPELL_SUMMON_IMP,
            SPELL_SUMMON_VOIDWALKER, SPELL_SUMMON_SUCCUBUS, SPELL_SUMMON_INCUBUS, SPELL_SUMMON_FELHUNTER,
        }
        for _, id in ipairs(preloadIds) do
            pcall(C_Spell.RequestLoadSpellData, id)
        end
    end

    self:ApplySettings()

    local eventFrame = CreateFrame("Frame", "OneLock_Rings_UpdateFrame")
    eventFrame:RegisterEvent("PLAYER_LOGIN")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("PLAYER_ALIVE")
    eventFrame:RegisterEvent("BAG_UPDATE")
    eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
    eventFrame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    eventFrame:RegisterEvent("SPELL_UPDATE_USABLE")
    eventFrame:RegisterEvent("SPELLS_CHANGED")
    eventFrame:RegisterEvent("LEARNED_SPELL_IN_TAB")
    eventFrame:RegisterEvent("SPELL_DATA_LOAD_RESULT")
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    eventFrame:RegisterEvent("TRADE_SHOW")
    eventFrame:RegisterEvent("TRADE_CLOSED")
    eventFrame:RegisterEvent("TRADE_REQUEST_CANCEL")
    pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_TALENT_UPDATE")
    pcall(eventFrame.RegisterEvent, eventFrame, "TRAIT_CONFIG_UPDATED")
    pcall(eventFrame.RegisterEvent, eventFrame, "ACTIONBAR_SLOT_CHANGED")

    local function ScheduleDemonSyncRetry(attempt)
        if not (C_Timer and C_Timer.After) or attempt > 15 then return end
        C_Timer.After(1.0, function()
            Rings:ApplySettings()
            local anyShown = false
            for _, b in pairs(demonsButtons) do
                if b and b.IsShown and b:IsShown() then
                    anyShown = true
                    break
                end
            end
            if not anyShown and ns.db and ns.db.showDemonsRing then
                ScheduleDemonSyncRetry(attempt + 1)
            end
        end)
    end

    eventFrame:SetScript("OnEvent", function(self, event)
        if event == "TRADE_SHOW" then
            if pendingHealthstoneTrade and GetTime() <= pendingHealthstoneTrade.expires then
                pendingHealthstoneTrade = nil
                if not (InCombatLockdown and InCombatLockdown()) then
                    local bag, slot = FindHighestHealthstoneBagSlot()
                    if bag and slot then
                        if ClearCursor then ClearCursor() end
                        if C_Container and C_Container.PickupContainerItem then
                            C_Container.PickupContainerItem(bag, slot)
                        elseif _G.PickupContainerItem then
                            _G.PickupContainerItem(bag, slot)
                        end
                        if ClickTradeButton then
                            ClickTradeButton(1)
                        end
                    end
                end
            end
            return
        elseif event == "TRADE_CLOSED" or event == "TRADE_REQUEST_CANCEL" then
            pendingHealthstoneTrade = nil
            return
        elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_ALIVE" then
            Rings:ApplySettings()
            ScheduleDemonSyncRetry(1)
            return
        end
        Rings:UpdateStones()
        Rings:UpdateDemons()
    end)

    Rings:UpdateStones()
    Rings:UpdateDemons()
    ns:Log("INFO", "Rings", "OneLock Radial Rings initialized with clock geometry.")
end
