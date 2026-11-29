-- ============================================================================
-- OneLock_Shards - ShardManager
-- Soul Shard inventory tracking and out-of-combat excess deletion (itemID: 6265)
-- Client: WoW Forever Beta (v1.60.1 / Interface 16001)
-- ============================================================================

local addonName, ns = ...
local ShardManager = {}
ns.ShardManager = ShardManager

local SOUL_SHARD_ITEM_ID = 6265
local currentShardCount = 0
local pendingCleanup = false

-------------------------------------------------------------------------------
-- Container API Helpers (C_Container modern engine fallback)
-------------------------------------------------------------------------------
local function GetNumSlots(bagID)
    if C_Container and C_Container.GetContainerNumSlots then
        local ok, count = pcall(C_Container.GetContainerNumSlots, bagID)
        if ok and count then return count end
    end
    if _G.GetContainerNumSlots then
        local ok, count = pcall(_G.GetContainerNumSlots, bagID)
        if ok and count then return count end
    end
    return 0
end

local function GetItemID(bagID, slotID)
    if C_Container and C_Container.GetContainerItemID then
        local ok, id = pcall(C_Container.GetContainerItemID, bagID, slotID)
        if ok and id then return id end
    end
    if _G.GetContainerItemID then
        local ok, id = pcall(_G.GetContainerItemID, bagID, slotID)
        if ok and id then return id end
    end
    return nil
end

local function PickupItem(bagID, slotID)
    if C_Container and C_Container.PickupContainerItem then
        pcall(C_Container.PickupContainerItem, bagID, slotID)
    elseif _G.PickupContainerItem then
        pcall(_G.PickupContainerItem, bagID, slotID)
    end
end

-------------------------------------------------------------------------------
-- Scan Bags for Soul Shards
-------------------------------------------------------------------------------
local isCleaningUp = false
local lastAlertedShardCount = 0

local function GetMaxPlayerBag()
    return (NUM_TOTAL_EQUIPPED_BAG_SLOTS and NUM_TOTAL_EQUIPPED_BAG_SLOTS > 0 and NUM_TOTAL_EQUIPPED_BAG_SLOTS)
        or (NUM_BAG_SLOTS and NUM_BAG_SLOTS > 0 and NUM_BAG_SLOTS)
        or 5
end

local function IsSoulBag(bagID)
    if not bagID or bagID <= 0 then return false end

    if C_Container and C_Container.GetContainerNumFreeSlots then
        local ok, _, bagFamily = pcall(C_Container.GetContainerNumFreeSlots, bagID)
        if ok and bagFamily and bagFamily > 0 then
            if bit and bit.band and bit.band(bagFamily, 4) ~= 0 then
                return true
            elseif bagFamily == 4 then
                return true
            end
        end
    end

    if C_Container and C_Container.ContainerIDToInventoryID and _G.GetInventoryItemID and C_Item and C_Item.GetItemInfoInstant then
        local okInv, invID = pcall(C_Container.ContainerIDToInventoryID, bagID)
        if okInv and invID then
            local itemID = _G.GetInventoryItemID("player", invID)
            if itemID then
                local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(itemID)
                if classID == 1 and subClassID == 1 then
                    return true
                end
            end
        end
    end

    return false
end

local lastSoulBagTotal = nil

function ShardManager:GetEquippedSoulBags()
    local soulBags = {}
    local totalSlots = 0
    local maxBag = GetMaxPlayerBag()
    for bag = 1, maxBag do
        local slots = GetNumSlots(bag)
        if slots and slots > 0 and IsSoulBag(bag) then
            soulBags[bag] = slots
            totalSlots = totalSlots + slots
        end
    end
    return soulBags, totalSlots
end

function ShardManager:SyncSoulBags(announce)
    local _, totalSlots = self:GetEquippedSoulBags()

    if lastSoulBagTotal == nil then
        lastSoulBagTotal = totalSlots
        if totalSlots > 0 then
            if ns.db then ns.db.maxShards = totalSlots end
            if _G.OneLockShardsDB then _G.OneLockShardsDB.maxShards = totalSlots end
        end
        return totalSlots
    end

    if totalSlots ~= lastSoulBagTotal then
        if totalSlots < lastSoulBagTotal then
            local removedSize = lastSoulBagTotal - totalSlots
            local newMax = totalSlots > 0 and totalSlots or math.max(0, ((ns.db and ns.db.maxShards) or lastSoulBagTotal) - removedSize)
            if ns.db then ns.db.maxShards = newMax end
            if _G.OneLockShardsDB then _G.OneLockShardsDB.maxShards = newMax end
            if announce then
                ns:Print(string.format("Soul Bag (%d slots) removed. Max Soul Shards adjusted to |cffffd100%d|r.", removedSize, newMax))
            end
        else
            if ns.db then ns.db.maxShards = totalSlots end
            if _G.OneLockShardsDB then _G.OneLockShardsDB.maxShards = totalSlots end
            if announce then
                ns:Print(string.format("Soul Bag detected (%d total slots). Max Soul Shards set to |cffffd100%d|r.", totalSlots, totalSlots))
            end
        end
        lastSoulBagTotal = totalSlots

        local optWin = _G["OneLockOptionsFrame"]
        if optWin and optWin:IsShown() and optWin.content and optWin.content.RefreshAll then
            optWin.content:RefreshAll()
        end
    end

    return totalSlots
end

function ShardManager:ScanBags()
    local count = 0
    local shardLocations = {} -- list of { bag = bag, slot = slot }
    local maxBag = GetMaxPlayerBag()

    -- Bags 0 (backpack) through maxBag (4 for standard bags, 5 for reagent bag)
    for bag = 0, maxBag do
        local numSlots = GetNumSlots(bag)
        if numSlots and numSlots > 0 then
            for slot = 1, numSlots do
                local itemId = GetItemID(bag, slot)
                if itemId == SOUL_SHARD_ITEM_ID then
                    count = count + 1
                    table.insert(shardLocations, { bag = bag, slot = slot })
                end
            end
        end
    end

    currentShardCount = count
    ShardManager.shardLocations = shardLocations

    if count <= ((ns.db and ns.db.maxShards) or 24) then
        lastAlertedShardCount = 0
    end

    -- Check if excess alert/cleanup is enabled and cap is exceeded (prevent recursive re-entry)
    local maxShards = (ns.db and ns.db.maxShards) or 24
    if not isCleaningUp and ns.db and ns.db.autoDeleteExcess and count > maxShards then
        self:QueueCleanup()
    end

    return count
end

function ShardManager:GetShardCount()
    return currentShardCount
end

-------------------------------------------------------------------------------
-- Out-of-Combat Excess Deletion Loop
-------------------------------------------------------------------------------
function ShardManager:QueueCleanup()
    if InCombatLockdown() then
        pendingCleanup = true
    else
        self:CleanupExcessShards()
    end
end

function ShardManager:CleanupExcessShards()
    if isCleaningUp then return end
    if InCombatLockdown() then
        pendingCleanup = true
        return
    end

    isCleaningUp = true
    local maxShards = (ns.db and ns.db.maxShards) or 24
    self:ScanBags()

    pendingCleanup = false
    isCleaningUp = false

    if currentShardCount <= maxShards then
        return
    end

    local excessCount = currentShardCount - maxShards

    -- In WoW Forever (Interface 16001 / modern UI baseline), DeleteCursorItem()
    -- is a protected Blizzard API that cannot be called programmatically by addons
    -- without being blocked. We safely alert the player without triggering protected call taint.
    if currentShardCount ~= lastAlertedShardCount then
        lastAlertedShardCount = currentShardCount
        ns:Print(string.format("Soul Shard cap exceeded: |cffffd100%d/%d|r (%d excess). Use |cffffd100/click OneLockPurgeShards|r or Options button to purge.", currentShardCount, maxShards, excessCount))
        ns:Log("WARNING", "ShardManager", string.format("Shard cap exceeded (%d/%d). Automated DeleteCursorItem is protected by Blizzard.", currentShardCount, maxShards))
    end
end

-------------------------------------------------------------------------------
-- 1-Click Hardware Purge Routine & Macro Button (/click OneLockPurgeShards)
-------------------------------------------------------------------------------
function ShardManager:PurgeOneExcessShard()
    if InCombatLockdown() then
        ns:Print("Cannot purge Soul Shards in combat.")
        return false
    end

    -- If an item is already held on the cursor, delete it
    if CursorHasItem() then
        local ok, err = pcall(DeleteCursorItem)
        ClearCursor()
        self:ScanBags()
        if ok then
            ns:Print("Purged item on cursor.")
            return true
        else
            ns:Print("Blizzard engine prevented deletion: " .. tostring(err))
            return false
        end
    end

    local maxShards = (ns.db and ns.db.maxShards) or 24
    local count = self:ScanBags()
    if count <= maxShards then
        ns:Print(string.format("No excess Soul Shards to purge (|cffffd100%d/%d|r).", count, maxShards))
        return false
    end

    -- Find the last excess Soul Shard in non-Soul Bags (Soul Bags are protected)
    local soulBags = self:GetEquippedSoulBags()
    local loc = nil
    for i = #self.shardLocations, 1, -1 do
        local candidate = self.shardLocations[i]
        if not soulBags[candidate.bag] then
            local itemId = GetItemID(candidate.bag, candidate.slot)
            if itemId == SOUL_SHARD_ITEM_ID then
                loc = candidate
                break
            end
        end
    end

    if not loc then
        ns:Print("All Soul Shards are inside Soul Bags (protected from purge).")
        return false
    end

    ClearCursor()
    PickupItem(loc.bag, loc.slot)
    if CursorHasItem() then
        local ok, err = pcall(DeleteCursorItem)
        ClearCursor()
        local newCount = self:ScanBags()
        if ok then
            ns:Print(string.format("Purged 1 excess Soul Shard. Remaining: |cffffd100%d/%d|r.", newCount, maxShards))
            return true
        else
            ns:Print("Blizzard engine prevented deletion: " .. tostring(err))
            return false
        end
    end

    return false
end

local function CreatePurgeButton()
    if _G.OneLockPurgeShards then return end
    local btn = CreateFrame("Button", "OneLockPurgeShards", UIParent, "SecureActionButtonTemplate")
    btn:RegisterForClicks("AnyUp", "AnyDown")
    btn:SetScript("OnClick", function(self)
        ShardManager:PurgeOneExcessShard()
    end)
    ShardManager.purgeButton = btn
end

-------------------------------------------------------------------------------
-- Auto-Sort Soul Shards into Designated Bag Slot
-------------------------------------------------------------------------------
local isSorting = false
local pendingSort = false

function ShardManager:SortShards(explicitTargetBag)
    if InCombatLockdown() then
        pendingSort = true
        return false
    end
    if isSorting then return false end
    if CursorHasItem() then return false end

    local targetBag = explicitTargetBag
    if targetBag == nil then
        targetBag = (ns.db and ns.db.sortTargetBag ~= nil and ns.db.sortTargetBag) or 4
    end
    targetBag = tonumber(targetBag) or 4
    local maxBag = GetMaxPlayerBag()
    if targetBag < 0 or targetBag > maxBag then return false end

    local numSlots = GetNumSlots(targetBag)
    if not numSlots or numSlots == 0 then
        return false
    end

    -- 1. Identify misplaced soul shards not in targetBag
    local misplaced = {}
    for bag = 0, maxBag do
        if bag ~= targetBag then
            local slots = GetNumSlots(bag)
            if slots and slots > 0 then
                for slot = 1, slots do
                    local itemId = GetItemID(bag, slot)
                    if itemId == SOUL_SHARD_ITEM_ID then
                        table.insert(misplaced, { bag = bag, slot = slot })
                    end
                end
            end
        end
    end

    if #misplaced == 0 then return false end

    -- 2. Identify empty slots in targetBag
    local emptySlots = {}
    for slot = 1, numSlots do
        local itemId = GetItemID(targetBag, slot)
        if itemId == nil then
            table.insert(emptySlots, slot)
        end
    end

    if #emptySlots == 0 then
        return false
    end

    -- 3. Move misplaced shards into empty slots
    isSorting = true
    local moved = 0
    local toMove = math.min(#misplaced, #emptySlots)

    for i = 1, toMove do
        local src = misplaced[i]
        local destSlot = emptySlots[i]
        ClearCursor()
        PickupItem(src.bag, src.slot)
        if CursorHasItem() then
            PickupItem(targetBag, destSlot)
            ClearCursor()
            moved = moved + 1
        end
    end

    isSorting = false

    if moved > 0 then
        self:ScanBags()
        local bagName = (targetBag == 0 and "Backpack") or (targetBag == 5 and "Reagent Bag (5)") or ("Bag " .. targetBag)
        ns:Print(string.format("Sorted %d Soul Shard(s) into |cffffd100%s|r.", moved, bagName))
        ns:Log("INFO", "ShardManager", string.format("Sorted %d Soul Shards into bag %d.", moved, targetBag))
        return true
    end

    return false
end

-------------------------------------------------------------------------------
-- Auto-Create Character Purge Macro (#showtooltip Soul Shard /click OneLockPurgeShards)
-------------------------------------------------------------------------------
local PURGE_MACRO_NAME = "PurgeShard"
local PURGE_MACRO_BODY = "#showtooltip Soul Shard\n/click OneLockPurgeShards"
local PURGE_MACRO_ICON_ID = 134400 -- Question mark icon FileID (dynamically resolves via #showtooltip)
local pendingMacro = false

local function PrintFeedback(msg)
    ns:Print(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cff9966ff[OneLock:Shards]|r " .. msg)
    end
end

local function FindCharacterPurgeMacro()
    local numAccount, numCharacter = GetNumMacros()
    local maxAccount = MAX_ACCOUNT_MACROS or 120

    -- 1. Scan character-specific macro range directly
    if numCharacter and numCharacter > 0 then
        for i = maxAccount + 1, maxAccount + numCharacter do
            local name, icon, body, isLocal = GetMacroInfo(i)
            if name and (isLocal == true or i > maxAccount) then
                if name == PURGE_MACRO_NAME or name == "ShardTrash" or (body and body:find("OneLockPurgeShards")) then
                    return i, name, body
                end
            end
        end
    end

    -- 2. Fallback check by name via GetMacroIndexByName
    if GetMacroIndexByName then
        local idx = GetMacroIndexByName(PURGE_MACRO_NAME)
        if idx and idx > 0 then
            local name, icon, body, isLocal = GetMacroInfo(idx)
            if isLocal == true or idx > (MAX_ACCOUNT_MACROS or 120) then
                return idx, name, body
            end
        end
    end

    return nil
end

function ShardManager:CheckAndCreatePurgeMacro(verbose)
    local localizedClass, playerClass = UnitClass("player")
    if playerClass ~= "WARLOCK" then
        if verbose then
            PrintFeedback(string.format("Macro creation skipped: Character is %s, not a Warlock.", tostring(localizedClass or playerClass)))
        end
        return false, "Not a Warlock"
    end

    if InCombatLockdown() then
        pendingMacro = true
        if verbose then
            PrintFeedback("Cannot create or update macros during combat (queued for combat exit).")
        end
        return false, "In combat"
    end

    if not CreateMacro then
        if verbose then
            PrintFeedback("CreateMacro API is not available on this client.")
        end
        return false, "Macro API unavailable"
    end

    -- Check if character macro already exists
    local existingIndex, existingName, existingBody = FindCharacterPurgeMacro()
    if existingIndex and existingIndex > 0 then
        if existingBody == PURGE_MACRO_BODY then
            if verbose then
                PrintFeedback(string.format("Character macro |cffffd100#%s|r already exists in Character Macros tab.", existingName))
            end
            return true
        else
            local ok, err = pcall(EditMacro, existingIndex, existingName, PURGE_MACRO_ICON_ID, PURGE_MACRO_BODY)
            if ok then
                PrintFeedback(string.format("Updated character macro |cffffd100#%s|r in Character Macros tab.", existingName))
                ns:Log("INFO", "ShardManager", "Updated existing character macro: " .. existingName)
                if MacroFrame and MacroFrame:IsShown() and MacroFrame_Update then
                    pcall(MacroFrame_Update)
                end
                return true
            else
                PrintFeedback("Failed to update character macro: " .. tostring(err))
                return false, err
            end
        end
    end

    -- Verify character macro slot capacity
    local numAccount, numCharacter = GetNumMacros()
    local maxCharMacros = (MAX_CHARACTER_MACROS or 18)
    if numCharacter and numCharacter >= maxCharMacros then
        PrintFeedback(string.format("Cannot create macro: Character macro slots are full (%d/%d).", numCharacter, maxCharMacros))
        return false, "Character macro slots full"
    end

    -- Create new character-specific macro (perCharacter = true)
    local ok, res = pcall(CreateMacro, PURGE_MACRO_NAME, PURGE_MACRO_ICON_ID, PURGE_MACRO_BODY, true)
    if not ok or not res then
        -- Fallback with numeric string or 1 if client wrapper differs
        ok, res = pcall(CreateMacro, PURGE_MACRO_NAME, tostring(PURGE_MACRO_ICON_ID), PURGE_MACRO_BODY, true)
    end
    if not ok or not res then
        ok, res = pcall(CreateMacro, PURGE_MACRO_NAME, PURGE_MACRO_ICON_ID, PURGE_MACRO_BODY, 1)
    end

    if ok and res and res > 0 then
        PrintFeedback(string.format("Created character macro |cffffd100#%s|r in Character Macros tab.", PURGE_MACRO_NAME))
        ns:Log("INFO", "ShardManager", "Created character macro: " .. PURGE_MACRO_NAME)
        if MacroFrame and MacroFrame:IsShown() and MacroFrame_Update then
            pcall(MacroFrame_Update)
        end
        return true
    else
        PrintFeedback("Failed to create character macro: " .. tostring(res))
        ns:Log("ERROR", "ShardManager", "Failed to create character macro: " .. tostring(res))
        return false, res
    end
end

-------------------------------------------------------------------------------
-- Event Handling
-------------------------------------------------------------------------------
function ShardManager:Initialize()
    local _, playerClass = UnitClass("player")
    if playerClass ~= "WARLOCK" then
        return
    end

    CreatePurgeButton()

    if ns.db and ns.db.autoCreatePurgeMacro then
        ShardManager:CheckAndCreatePurgeMacro(false)
    end

    local eventFrame = CreateFrame("Frame", "OneLock_Shards_ManagerFrame")
    eventFrame:RegisterEvent("PLAYER_LOGIN")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("BAG_UPDATE")
    eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
    eventFrame:RegisterEvent("BAG_CONTAINER_UPDATE")
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

    eventFrame:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
            ShardManager:SyncSoulBags(false)
            ShardManager:ScanBags()
            if _G.OneLock_Rings and _G.OneLock_Rings.Rings and _G.OneLock_Rings.Rings.UpdateStones then
                _G.OneLock_Rings.Rings:UpdateStones()
            end
        elseif event == "BAG_UPDATE" or event == "BAG_UPDATE_DELAYED" or event == "BAG_CONTAINER_UPDATE" then
            ShardManager:SyncSoulBags(true)
            ShardManager:ScanBags()
            if _G.OneLock_Rings and _G.OneLock_Rings.Rings and _G.OneLock_Rings.Rings.UpdateStones then
                _G.OneLock_Rings.Rings:UpdateStones()
            end
            if event == "BAG_UPDATE_DELAYED" and ns.db and ns.db.autoSortShards and not isSorting and not InCombatLockdown() and not CursorHasItem() then
                ShardManager:SortShards()
            end
        elseif event == "PLAYER_REGEN_ENABLED" then
            if pendingCleanup then
                ShardManager:CleanupExcessShards()
            end
            if pendingSort then
                pendingSort = false
                if ns.db and ns.db.autoSortShards then
                    ShardManager:SortShards()
                end
            end
            if pendingMacro then
                pendingMacro = false
                if ns.db and ns.db.autoCreatePurgeMacro then
                    ShardManager:CheckAndCreatePurgeMacro(false)
                end
            end
        end
    end)

    ShardManager.frame = eventFrame
    ShardManager:ScanBags()
    ns:Log("INFO", "ShardManager", "ShardManager initialized with C_Container methods.")
end
