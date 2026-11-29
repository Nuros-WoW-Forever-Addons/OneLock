-- ============================================================================
-- OneLock_Timers - Core Engine & Configuration
-- WoW: Forever Beta (v1.60.1 / Interface 16001)
-- ============================================================================

local addonName, ns = ...
_G.OneLock_Timers = ns

ns.addonName = addonName
ns.version = "0.1.13"

-- Database Defaults
local defaultDB = {
    version = 2,
    locked = false, -- Movable by default (controlled entirely by OneLock suite)
    displayMode = "BARS", -- "BARS" (Full StatusBars) or "ICONS" (Compact Icon Row)
    iconSize = 24,        -- Compact spell icon size in pixels (16 - 48)
    barWidth = 160,
    barHeight = 16,
    barScale = 1.0,
    maxVisibleTargets = 5,
    pandemicThreshold = 3.0,
    showSpellIcon = true,
    showTargetHeader = true,
    showGrid = false,
    snapToGrid = false,
    gridSize = 20,
    colorNormal = { r = 0.60, g = 0.20, b = 0.85, a = 0.90 },
    colorPandemic = { r = 1.00, g = 0.82, b = 0.00, a = 1.00 },
    colorTargetHeader = { r = 1.00, g = 0.82, b = 0.00, a = 1.00 },
    colorNonTargetHeader = { r = 0.70, g = 0.70, b = 0.70, a = 0.85 },
    position = {
        point = "CENTER",
        relativePoint = "CENTER",
        x = 160,
        y = 0,
    },
}

-------------------------------------------------------------------------------
-- Print & OneAddon Chat Frame Routing
-------------------------------------------------------------------------------
local function GetOneAddonChatFrame()
    local targetName = "OneAddon"
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local name = GetChatWindowInfo(i)
        if name == targetName or name == "OneAddons" then
            local cf = _G["ChatFrame" .. i]
            if cf then
                local tab = _G["ChatFrame" .. i .. "Tab"]
                if tab then
                    tab:Show()
                    if PanelTemplates_TabResize then
                        pcall(PanelTemplates_TabResize, tab, 0)
                    end
                end
                return cf
            end
        end
    end
    if FCF_OpenNewWindow then
        local frame = FCF_OpenNewWindow(targetName)
        if frame then
            if FCF_DockFrame and GENERAL_CHAT_DOCK then
                local docked = (FCFDock_GetChatFrames and FCFDock_GetChatFrames(GENERAL_CHAT_DOCK)) or (GENERAL_CHAT_DOCK and GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES) or {}
                pcall(FCF_DockFrame, frame, #docked + 1, false)
            end
            if ChatFrame_RemoveAllMessageGroups then pcall(ChatFrame_RemoveAllMessageGroups, frame) end
            if ChatFrame_RemoveAllChannels then pcall(ChatFrame_RemoveAllChannels, frame) end
            if FCF_DockUpdate then pcall(FCF_DockUpdate) end
            local id = frame.GetID and frame:GetID()
            if id then
                local tab = _G["ChatFrame" .. id .. "Tab"]
                if tab then
                    tab:Show()
                    if PanelTemplates_TabResize then pcall(PanelTemplates_TabResize, tab, 0) end
                end
            end
            if FCF_SelectDockFrame and DEFAULT_CHAT_FRAME then pcall(FCF_SelectDockFrame, DEFAULT_CHAT_FRAME) end
            return frame
        end
    end
    return DEFAULT_CHAT_FRAME or ChatFrame1
end

function ns:Print(msg)
    local frame = GetOneAddonChatFrame()
    local prefix = "|cff9966ff[OneLock:Timers]|r "
    local text = prefix .. tostring(msg)
    if frame and frame.AddMessage then
        frame:AddMessage(text)
    elseif DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(text)
    else
        print(text)
    end
end

function ns:Log(level, category, message, extraData)
    if _G.OneSwatter and _G.OneSwatter.Log then
        _G.OneSwatter:Log(addonName, level, category, message, extraData)
    end
end

-------------------------------------------------------------------------------
-- Alignment Grid Overlay & Magnetic Snap-to-Grid (Shared Suite Helpers)
-------------------------------------------------------------------------------
local gridFrame = nil

function ns:IsOptionsUIVisible()
    local win = _G["OneLockOptionsFrame"]
    if win and win:IsShown() and win:IsVisible() then
        return true
    end
    local blizz = _G["OneLockBlizzardOptionsPanel"]
    if blizz and blizz:IsShown() and blizz:IsVisible() then
        return true
    end
    return false
end

function ns:UpdateGridOverlay(forceHide)
    if not ns.db then return end

    if forceHide or not ns.db.showGrid or not self:IsOptionsUIVisible() then
        if gridFrame then
            gridFrame:Hide()
        end
        return
    end

    if not gridFrame then
        gridFrame = CreateFrame("Frame", "OneLockGridFrame", UIParent)
        gridFrame:SetAllPoints(UIParent)
        gridFrame:SetFrameStrata("BACKGROUND")
        gridFrame:SetFrameLevel(0)
        gridFrame.lines = {}
    end

    gridFrame:Show()

    local lines = gridFrame.lines
    for _, l in ipairs(lines) do
        l:Hide()
    end

    local uWidth = UIParent:GetWidth() or (GetScreenWidth and GetScreenWidth()) or 1024
    local uHeight = UIParent:GetHeight() or (GetScreenHeight and GetScreenHeight()) or 768

    local step = ns.db.gridSize or 20
    if step < 10 then step = 20 end

    local lineIdx = 1
    local halfW = uWidth / 2
    local halfH = uHeight / 2

    local function ConfigureLine(line, isCenter)
        if line.SetSnapToPixelGrid then
            line:SetSnapToPixelGrid(false)
        end
        if line.SetTexelSnappingBias then
            line:SetTexelSnappingBias(0)
        end
        if isCenter then
            line:SetColorTexture(0, 0.9, 1, 0.65)
        else
            line:SetColorTexture(1, 1, 1, 0.16)
        end
    end

    -- Vertical Grid Lines (centered on UIParent)
    local maxCols = math.floor(halfW / step)
    for col = -maxCols, maxCols do
        local offset = col * step
        local line = lines[lineIdx]
        if not line then
            line = gridFrame:CreateTexture(nil, "BACKGROUND")
            lines[lineIdx] = line
        end
        lineIdx = lineIdx + 1

        local isCenter = (col == 0)
        line:ClearAllPoints()
        line:SetPoint("TOP", gridFrame, "TOP", offset, 0)
        line:SetPoint("BOTTOM", gridFrame, "BOTTOM", offset, 0)
        line:SetWidth(isCenter and 2 or 1.25)
        ConfigureLine(line, isCenter)
        line:Show()
    end

    -- Horizontal Grid Lines (centered on UIParent)
    local maxRows = math.floor(halfH / step)
    for row = -maxRows, maxRows do
        local offset = row * step
        local line = lines[lineIdx]
        if not line then
            line = gridFrame:CreateTexture(nil, "BACKGROUND")
            lines[lineIdx] = line
        end
        lineIdx = lineIdx + 1

        local isCenter = (row == 0)
        line:ClearAllPoints()
        line:SetPoint("LEFT", gridFrame, "LEFT", 0, offset)
        line:SetPoint("RIGHT", gridFrame, "RIGHT", 0, offset)
        line:SetHeight(isCenter and 2 or 1.25)
        ConfigureLine(line, isCenter)
        line:Show()
    end
end

local snapHighlightFrame = nil

local function ComputeSmartSnapForAnchor(anchor)
    if not anchor then return nil end
    local gSize = (ns.db and ns.db.gridSize) or 20
    if gSize <= 0 then return nil end

    local targetFrame = (anchor.shadowBox and anchor.shadowBox:IsShown()) and anchor.shadowBox or anchor
    local uiScale = UIParent:GetEffectiveScale() or 1
    local targetScale = (targetFrame:GetEffectiveScale() or uiScale) / uiScale
    if targetScale <= 0 then targetScale = 1 end

    local left = targetFrame:GetLeft()
    local top = targetFrame:GetTop()
    if not left or not top then return nil end

    local uWidth = UIParent:GetWidth() or (GetScreenWidth and GetScreenWidth()) or 1024
    local uHeight = UIParent:GetHeight() or (GetScreenHeight and GetScreenHeight()) or 768
    local uCenterX = uWidth / 2
    local uCenterY = uHeight / 2

    local leftUI = left * targetScale
    local topUI = top * targetScale
    local wUI = (targetFrame:GetWidth() or 0) * targetScale
    local hUI = (targetFrame:GetHeight() or 0) * targetScale

    -- Evaluate Left, Center-X, and Right edges against vertical grid lines
    local bestDx = 0
    local bestGridX = uCenterX
    local minDistX = math.huge
    local xOffsets = (wUI > 0) and { 0, wUI / 2, wUI } or { 0 }
    for _, dx in ipairs(xOffsets) do
        local px = leftUI + dx
        local gridX = uCenterX + math.floor(((px - uCenterX) / gSize) + 0.5) * gSize
        local dist = math.abs(px - gridX)
        if dist < minDistX then
            minDistX = dist
            bestDx = dx
            bestGridX = gridX
        end
    end

    -- Evaluate Top, Center-Y, and Bottom edges against horizontal grid lines
    local bestDy = 0
    local bestGridY = uCenterY
    local minDistY = math.huge
    local yOffsets = (hUI > 0) and { 0, -hUI / 2, -hUI } or { 0 }
    for _, dy in ipairs(yOffsets) do
        local py = topUI + dy
        local gridY = uCenterY + math.floor(((py - uCenterY) / gSize) + 0.5) * gSize
        local dist = math.abs(py - gridY)
        if dist < minDistY then
            minDistY = dist
            bestDy = dy
            bestGridY = gridY
        end
    end

    local shiftX = bestGridX - (leftUI + bestDx)
    local shiftY = bestGridY - (topUI + bestDy)
    local lineOffsetX = bestGridX - uCenterX
    local lineOffsetY = bestGridY - uCenterY

    return shiftX, shiftY, lineOffsetX, lineOffsetY
end

local function UpdateSnapHighlightForAnchor(anchor)
    if not snapHighlightFrame or not anchor then return end
    if not ns.db or not ns.db.snapToGrid then
        snapHighlightFrame:Hide()
        return
    end

    local _, _, lineOffsetX, lineOffsetY = ComputeSmartSnapForAnchor(anchor)
    if lineOffsetX and lineOffsetY then
        snapHighlightFrame.lineV:ClearAllPoints()
        snapHighlightFrame.lineV:SetPoint("TOP", snapHighlightFrame, "TOP", lineOffsetX, 0)
        snapHighlightFrame.lineV:SetPoint("BOTTOM", snapHighlightFrame, "BOTTOM", lineOffsetX, 0)

        snapHighlightFrame.lineH:ClearAllPoints()
        snapHighlightFrame.lineH:SetPoint("LEFT", snapHighlightFrame, "LEFT", 0, lineOffsetY)
        snapHighlightFrame.lineH:SetPoint("RIGHT", snapHighlightFrame, "RIGHT", 0, lineOffsetY)

        snapHighlightFrame:Show()
    else
        snapHighlightFrame:Hide()
    end
end

function ns:StartSnapDragTracking(anchor)
    if not ns.db or not ns.db.snapToGrid then return end
    if not anchor then return end

    if not snapHighlightFrame then
        snapHighlightFrame = CreateFrame("Frame", "OneLockSnapHighlightFrame", UIParent)
        snapHighlightFrame:SetAllPoints(UIParent)
        snapHighlightFrame:SetFrameStrata("BACKGROUND")
        snapHighlightFrame:SetFrameLevel(2)

        local lineV = snapHighlightFrame:CreateTexture(nil, "OVERLAY")
        lineV:SetWidth(2)
        lineV:SetColorTexture(1.0, 0.15, 0.15, 0.9)
        snapHighlightFrame.lineV = lineV

        local lineH = snapHighlightFrame:CreateTexture(nil, "OVERLAY")
        lineH:SetHeight(2)
        lineH:SetColorTexture(1.0, 0.15, 0.15, 0.9)
        snapHighlightFrame.lineH = lineH
    end

    snapHighlightFrame.trackedAnchor = anchor
    snapHighlightFrame:SetScript("OnUpdate", function(self)
        if not self.trackedAnchor then
            ns:StopSnapDragTracking()
            return
        end
        UpdateSnapHighlightForAnchor(self.trackedAnchor)
    end)
    UpdateSnapHighlightForAnchor(anchor)
end

function ns:StopSnapDragTracking()
    if snapHighlightFrame then
        snapHighlightFrame.trackedAnchor = nil
        snapHighlightFrame:SetScript("OnUpdate", nil)
        snapHighlightFrame:Hide()
    end
end

function ns:SnapAnchorToGrid(anchor)
    if not anchor then return "TOPLEFT", "TOPLEFT", 0, 0 end

    local uiScale = UIParent:GetEffectiveScale() or 1
    local anchorScale = (anchor:GetEffectiveScale() or uiScale) / uiScale
    if anchorScale <= 0 then anchorScale = 1 end

    local anchorLeft = anchor:GetLeft()
    local anchorTop = anchor:GetTop()
    local uHeight = UIParent:GetHeight() or (GetScreenHeight and GetScreenHeight()) or 768

    if anchorLeft and anchorTop then
        local shiftX, shiftY = 0, 0
        if ns.db and ns.db.snapToGrid then
            local sx, sy = ComputeSmartSnapForAnchor(anchor)
            if sx and sy then
                shiftX, shiftY = sx, sy
            end
        end

        local finalX = math.floor((anchorLeft + (shiftX / anchorScale)) * 100 + 0.5) / 100
        local finalY = math.floor(((anchorTop - (uHeight / anchorScale)) + (shiftY / anchorScale)) * 100 + 0.5) / 100

        anchor:ClearAllPoints()
        anchor:SetPoint("TOPLEFT", UIParent, "TOPLEFT", finalX, finalY)
        return "TOPLEFT", "TOPLEFT", finalX, finalY
    end

    local point, _, relPoint, x, y = anchor:GetPoint()
    return point or "TOPLEFT", relPoint or "TOPLEFT", x or 0, y or 0
end

-------------------------------------------------------------------------------
-- Database Initialization
-------------------------------------------------------------------------------
local function InitDB()
    if not OneLockTimersDB then
        OneLockTimersDB = {}
    end

    -- Upgrade migration to lock by default
    if not OneLockTimersDB.version or OneLockTimersDB.version < 2 then
        OneLockTimersDB.locked = true
        OneLockTimersDB.version = 2
    end

    for k, v in pairs(defaultDB) do
        if OneLockTimersDB[k] == nil then
            if type(v) == "table" then
                local copy = {}
                for subK, subV in pairs(v) do
                    copy[subK] = subV
                end
                OneLockTimersDB[k] = copy
            else
                OneLockTimersDB[k] = v
            end
        end
    end

    ns.db = OneLockTimersDB
end

-------------------------------------------------------------------------------
-- Slash Command Handler (/onelock, /ol)
-------------------------------------------------------------------------------
local function HandleSlashCommand(msg)
    local _, playerClass = UnitClass("player")
    if playerClass ~= "WARLOCK" then
        ns:Print(string.format("Inactive on this character (%s). OneLock is a Warlock-only suite.", tostring(playerClass)))
        return
    end

    msg = msg and msg:trim() or ""
    local cmd, arg = msg:match("^(%S+)%s*(.-)$")
    cmd = cmd and cmd:lower() or ""

    if cmd == "" or cmd == "options" or cmd == "config" or cmd == "gui" then
        if ns.ToggleOptionsUI then
            ns.ToggleOptionsUI()
        end
    elseif cmd == "unlock" then
        ns.db.locked = false
        if ns.Display and ns.Display.UpdateAnchorState then
            ns.Display:UpdateAnchorState()
        end
        ns:Print("Anchor |cff44ff44UNLOCKED|r. Drag the anchor frame to reposition, then type |cffffd100/ol lock|r.")
        ns:Log("INFO", "Commands", "Anchor unlocked for repositioning.")
    elseif cmd == "lock" then
        ns.db.locked = true
        if ns.Display and ns.Display.UpdateAnchorState then
            ns.Display:UpdateAnchorState()
        end
        ns:Print("Anchor |cffff4444LOCKED|r.")
        ns:Log("INFO", "Commands", "Anchor locked.")
    elseif cmd == "reset" then
        ns.db.position.point = "CENTER"
        ns.db.position.relativePoint = "CENTER"
        ns.db.position.x = 160
        ns.db.position.y = 0
        if ns.Display and ns.Display.ResetAnchorPosition then
            ns.Display:ResetAnchorPosition()
        end
        ns:Print("Anchor position reset to center.")
        ns:Log("INFO", "Commands", "Anchor position reset to default.")
    elseif cmd == "test" then
        if ns.Display and ns.Display.ToggleTestMode then
            local active = ns.Display:ToggleTestMode()
            if active then
                ns:Print("Simulated test bars |cff44ff44ENABLED|r. Type |cffffd100/ol test|r again to disable.")
            else
                ns:Print("Simulated test bars |cffff4444DISABLED|r.")
            end
            ns:Log("DEBUG", "Commands", "Test mode toggled: " .. tostring(active))
        end
    elseif cmd == "clear" then
        if _G.OneLock_Shards and _G.OneLock_Shards.SoulstoneTracker and _G.OneLock_Shards.SoulstoneTracker.ClearSoulstone then
            _G.OneLock_Shards.SoulstoneTracker:ClearSoulstone()
        else
            ns:Print("No active soulstone module found.")
        end
    elseif cmd == "scale" then
        local num = tonumber(arg)
        if num and num >= 0.5 and num <= 2.0 then
            ns.db.barScale = num
            if ns.Display and ns.Display.ApplyDisplaySettings then
                ns.Display:ApplyDisplaySettings()
            end
            ns:Print(string.format("Bar scale set to %.2f.", num))
            ns:Log("INFO", "Settings", "Scale updated to " .. tostring(num))
        else
            ns:Print("Usage: |cffffd100/ol scale <0.5 - 2.0>|r")
        end
    elseif cmd == "width" then
        local num = tonumber(arg)
        if num and num >= 100 and num <= 300 then
            ns.db.barWidth = num
            if ns.Display and ns.Display.ApplyDisplaySettings then
                ns.Display:ApplyDisplaySettings()
            end
            ns:Print(string.format("Bar width set to %d px.", num))
            ns:Log("INFO", "Settings", "Width updated to " .. tostring(num))
        else
            ns:Print("Usage: |cffffd100/ol width <100 - 300>|r")
        end
    elseif cmd == "max" then
        local num = tonumber(arg)
        if num and num >= 1 and num <= 10 then
            ns.db.maxVisibleTargets = num
            if ns.Display and ns.Display.ApplyDisplaySettings then
                ns.Display:ApplyDisplaySettings()
            end
            ns:Print(string.format("Max visible targets set to %d.", num))
            ns:Log("INFO", "Settings", "Max visible targets updated to " .. tostring(num))
        else
            ns:Print("Usage: |cffffd100/ol max <1 - 10>|r")
        end
    elseif cmd == "mode" then
        arg = arg and arg:lower() or ""
        if arg == "bars" or arg == "bar" then
            ns.db.displayMode = "BARS"
        elseif arg == "icons" or arg == "icon" then
            ns.db.displayMode = "ICONS"
        else
            ns.db.displayMode = (ns.db.displayMode == "ICONS") and "BARS" or "ICONS"
        end
        if ns.Display and ns.Display.ApplyDisplaySettings then
            ns.Display:ApplyDisplaySettings()
        end
        ns:Print(string.format("Display mode set to |cffffd100%s|r.", (ns.db.displayMode == "ICONS") and "Compact Icons" or "Timer Bars"))
    else
        ns:Print("OneLock Timers commands:")
        print("  |cffffd100/ol|r        — Open graphical Options Panel")
        print("  |cffffd100/ol mode [bars|icons]|r — Toggle between Timer Bars and Compact Icons")
        print("  |cffffd100/ol unlock|r — Unlock anchor to drag and move bars")
        print("  |cffffd100/ol lock|r   — Lock anchor in current position")
        print("  |cffffd100/ol reset|r  — Reset anchor to default position")
        print("  |cffffd100/ol test|r   — Toggle simulated test bars")
        print("  |cffffd100/ol scale <val>|r — Set scale (0.5 to 2.0)")
        print("  |cffffd100/ol width <val>|r — Set bar width (100 to 300)")
        print("  |cffffd100/ol max <val>|r   — Set max visible targets (1 to 10)")
    end
end

-------------------------------------------------------------------------------
-- MovableFrames Isolation & Purge
-- Guarantees OneLock elements are never managed or captured by MovableFrames
-------------------------------------------------------------------------------
local function PurgeFromMovableFrames()
    if _G.MovableFrames and _G.MovableFrames.UnmanageCustomFrame then
        pcall(_G.MovableFrames.UnmanageCustomFrame, _G.MovableFrames, "OneLockTimersAnchor")
        pcall(_G.MovableFrames.UnmanageCustomFrame, _G.MovableFrames, "OneLockTimersShadowBox")
        pcall(_G.MovableFrames.UnmanageCustomFrame, _G.MovableFrames, "OneLockProcAnchor")
        pcall(_G.MovableFrames.UnmanageCustomFrame, _G.MovableFrames, "OneLockProcShadowBox")
        pcall(_G.MovableFrames.UnmanageCustomFrame, _G.MovableFrames, "OneLockProcAlertBanner")
        pcall(_G.MovableFrames.UnmanageCustomFrame, _G.MovableFrames, "OneLockOptionsFrame")
    end

    if _G.MovableFramesDB and _G.MovableFramesDB.customFrames then
        for k in pairs(_G.MovableFramesDB.customFrames) do
            if type(k) == "string" and k:find("^OneLock") then
                _G.MovableFramesDB.customFrames[k] = nil
                if _G.MovableFramesDB.positions then
                    _G.MovableFramesDB.positions[k] = nil
                end
            end
        end
    end
end

-------------------------------------------------------------------------------
-- Event Dispatcher
-------------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame", "OneLock_Timers_EventFrame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")

eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "PLAYER_REGEN_DISABLED" then
        ns:StopSnapDragTracking()
        return
    end
    if event == "ADDON_LOADED" and arg1 == addonName then
        InitDB()
        PurgeFromMovableFrames()

        local _, playerClass = UnitClass("player")
        if playerClass ~= "WARLOCK" then
            ns:Log("INFO", "Core", "OneLock_Timers inactive for non-Warlock character (" .. tostring(playerClass) .. ").")
            return
        end

        if ns.Display and ns.Display.Initialize then
            ns.Display:Initialize()
        end
        if ns.Tracker and ns.Tracker.Initialize then
            ns.Tracker:Initialize()
        end
        ns:Log("INFO", "Core", "OneLock_Timers v" .. ns.version .. " loaded successfully.")
    elseif event == "PLAYER_LOGIN" then
        PurgeFromMovableFrames()
        local _, playerClass = UnitClass("player")
        if playerClass == "WARLOCK" then
            ns:Print("Loaded v" .. ns.version .. ". Type |cffffd100/ol|r for options.")
            ns:Log("INFO", "Core", "PLAYER_LOGIN initialized.")
        end
    end
end)

-- Register Slash Commands
SLASH_ONELOCK1 = "/onelock"
SLASH_ONELOCK2 = "/ol"
SlashCmdList["ONELOCK"] = HandleSlashCommand
