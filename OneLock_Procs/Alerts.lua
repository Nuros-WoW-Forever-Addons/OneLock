-- ============================================================================
-- OneLock_Procs - Alerts Engine
-- Reactive alerts for Shadow Trance, Backlash, and target CC immunity
-- Client: WoW Forever Beta (v1.60.1 / Interface 16001)
-- ============================================================================

local addonName, ns = ...
local Alerts = {}
ns.Alerts = Alerts

local SHADOW_TRANCE_ID = 17941
local SHADOW_TRANCE_IDS = { 17941, 264571, 108558 }
local SHADOW_TRANCE_NAMES = { "Shadow Trance", "Nightfall" }
local SHADOW_BOLT_IDS = { 686, 695, 705, 1088, 1106, 7641, 11659, 11660, 11661, 25307, 27209 }
local SHADOW_BOLT_SET = {}
for _, id in ipairs(SHADOW_BOLT_IDS) do SHADOW_BOLT_SET[id] = true end
local BACKLASH_ID = 34936
local BACKLASH_IDS = { 34936, 47283 }
local BACKLASH_NAMES = { "Backlash" }

local IMMUNITY_SPELLS = {
    [710]  = "Banish",
    [5782] = "Fear",
}

-------------------------------------------------------------------------------
-- Modern Spell Details Helper
-------------------------------------------------------------------------------
local function GetSpellDetails(spellID)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
        if ok and info and type(info) == "table" then
            return info.name, info.iconID or info.originalIconID
        end
    end
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, spellID)
        local icon = (C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spellID)) or nil
        if ok and name then
            return name, icon
        end
    end
    if _G.GetSpellInfo then
        local ok, name, _, icon = pcall(_G.GetSpellInfo, spellID)
        if ok and name then
            return name, icon
        end
    end
    return nil, nil
end

-------------------------------------------------------------------------------
-- Sound Effect Profiles
-------------------------------------------------------------------------------
local SOUND_OPTIONS = {
    { name = "Alarm Clock (Default)", id = 8959 },
    { name = "Raid Warning", id = 8960 },
    { name = "Gong / Quest Completed", id = 618 },
    { name = "Level Up", id = 888 },
    { name = "PvP Flag Captured", id = 8174 },
    { name = "None (Mute)", id = 0 },
}
Alerts.SOUND_OPTIONS = SOUND_OPTIONS

function Alerts:GetSoundList()
    return SOUND_OPTIONS
end

function Alerts:GetCurrentSoundIndex()
    local idx = ns.db and ns.db.soundIndex or 1
    if idx < 1 or idx > #SOUND_OPTIONS then
        idx = 1
    end
    return idx
end

function Alerts:SetSoundByIndex(idx)
    if not ns.db then return end
    if idx < 1 then idx = #SOUND_OPTIONS end
    if idx > #SOUND_OPTIONS then idx = 1 end
    ns.db.soundIndex = idx
    ns.db.soundId = SOUND_OPTIONS[idx].id
end

function Alerts:PlayCurrentSound()
    local soundId = (ns.db and ns.db.soundId ~= nil) and ns.db.soundId or 8959
    if soundId and soundId > 0 then
        pcall(PlaySound, soundId, "Master")
    end
end

-------------------------------------------------------------------------------
-- Alert Banner UI & Movable Purple Shadow Box Anchor
-------------------------------------------------------------------------------
local function CreateAlertBanner()
    local db = ns.db or {}
    local anchor = CreateFrame("Frame", "OneLockProcAnchor", UIParent)
    anchor:SetSize(db.alertWidth or 240, 48)
    anchor:SetScale(db.alertScale or 1.2)
    anchor:SetClampedToScreen(true)
    anchor:SetMovable(true)

    local pos = db.position or { point = "CENTER", relativePoint = "CENTER", x = 0, y = 180 }
    anchor:ClearAllPoints()
    anchor:SetPoint(pos.point or "CENTER", UIParent, pos.relativePoint or "CENTER", pos.x or 0, pos.y or 180)

    -- Edit Mode Purple Shadow Box
    local shadowBox = CreateFrame("Frame", "OneLockProcShadowBox", anchor, "BackdropTemplate")
    shadowBox:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    shadowBox:SetSize(db.alertWidth or 240, 48)
    shadowBox:SetFrameStrata("HIGH")

    shadowBox:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    })
    shadowBox:SetBackdropColor(0.20, 0.08, 0.35, 0.65) -- Translucent deep purple shadow
    shadowBox:SetBackdropBorderColor(0.75, 0.35, 1.00, 0.95) -- Glowing violet border

    local shadowIcon = shadowBox:CreateTexture(nil, "ARTWORK")
    shadowIcon:SetSize(36, 36)
    shadowIcon:SetPoint("LEFT", shadowBox, "LEFT", 6, 0)
    shadowIcon:SetTexture("Interface\\Icons\\Spell_Shadow_Twilight")
    shadowIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local shadowTitle = shadowBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    shadowTitle:SetPoint("TOPLEFT", shadowIcon, "TOPRIGHT", 8, -4)
    shadowTitle:SetText("|cffdd99ffOneLock Proc Alert|r")

    local shadowHint = shadowBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    shadowHint:SetPoint("BOTTOMLEFT", shadowIcon, "BOTTOMRIGHT", 8, 4)
    shadowHint:SetText("|cffa8a8a8(Drag to Move)|r")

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
        if ns.db and ns.db.position then
            ns.db.position.point = point
            ns.db.position.relativePoint = relPoint
            ns.db.position.x = x
            ns.db.position.y = y
        end
    end)

    anchor.shadowBox = shadowBox

    -- Active Proc Alert Banner (shown only on procs / alerts)
    local banner = CreateFrame("Frame", "OneLockProcAlertBanner", anchor, "BackdropTemplate")
    banner:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    banner:SetSize(db.alertWidth or 240, 48)

    banner:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    })
    banner:SetBackdropColor(0.05, 0.05, 0.08, 0.90)
    banner:SetBackdropBorderColor(1.0, 0.8, 0.0, 1.0)

    local icon = banner:CreateTexture(nil, "ARTWORK")
    icon:SetSize(36, 36)
    icon:SetPoint("LEFT", banner, "LEFT", 6, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    banner.icon = icon

    local title = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -4)
    title:SetPoint("RIGHT", banner, "RIGHT", -6, 0)
    title:SetJustifyH("LEFT")
    banner.title = title

    local subtext = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subtext:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 8, 4)
    subtext:SetPoint("RIGHT", banner, "RIGHT", -6, 0)
    subtext:SetJustifyH("LEFT")
    banner.subtext = subtext

    banner:Hide()
    Alerts.anchor = anchor
    Alerts.banner = banner
    Alerts:UpdateAnchorState()
end

function Alerts:ApplyAlertSettings()
    local anchor = self.anchor
    if not anchor then return end
    local db = ns.db or {}
    local width = db.alertWidth or 240
    local scale = db.alertScale or 1.2

    anchor:SetSize(width, 48)
    anchor:SetScale(scale)

    if anchor.shadowBox then
        anchor.shadowBox:SetSize(width, 48)
    end
    if self.banner then
        self.banner:SetSize(width, 48)
    end
end

function Alerts:UpdateAnchorState()
    local anchor = self.anchor
    if not anchor or not anchor.shadowBox then return end

    if ns.db and ns.db.locked then
        anchor.shadowBox:Hide()
    else
        self:ApplyAlertSettings()
        anchor.shadowBox:Show()
    end
end

function Alerts:ToggleLock()
    if not ns.db then return true end
    ns.db.locked = not ns.db.locked
    self:UpdateAnchorState()
    return ns.db.locked
end

function Alerts:IsLocked()
    return (ns.db and ns.db.locked) ~= false
end

function Alerts:ResetAnchorPosition()
    if not self.anchor then return end
    self.anchor:ClearAllPoints()
    self.anchor:SetPoint("CENTER", UIParent, "CENTER", 0, 180)
    if ns.db and ns.db.position then
        ns.db.position.point = "CENTER"
        ns.db.position.relativePoint = "CENTER"
        ns.db.position.x = 0
        ns.db.position.y = 180
    end
end

local fadeTimer = 0
function Alerts:ShowAlert(titleText, subText, iconPath, borderColor, fallbackSoundId)
    local banner = Alerts.banner
    if not banner then return end

    banner.title:SetText(titleText)
    banner.subtext:SetText(subText)
    if iconPath and iconPath ~= "" then
        banner.icon:SetTexture(iconPath)
    end

    if borderColor then
        banner:SetBackdropBorderColor(borderColor.r, borderColor.g, borderColor.b, 1.0)
    else
        banner:SetBackdropBorderColor(1.0, 0.8, 0.0, 1.0)
    end

    banner:SetAlpha(1.0)
    banner:Show()
    fadeTimer = 3.0

    if ns.db and ns.db.playAudio then
        local soundToPlay = ns.db.soundId
        if soundToPlay == nil then
            soundToPlay = fallbackSoundId or 8959
        end
        if soundToPlay and soundToPlay > 0 then
            pcall(PlaySound, soundToPlay, "Master")
        end
    end
end

local function ShowAlert(titleText, subText, iconPath, borderColor, fallbackSoundId)
    Alerts:ShowAlert(titleText, subText, iconPath, borderColor, fallbackSoundId)
end

-------------------------------------------------------------------------------
-- OnUpdate Fade-out
-------------------------------------------------------------------------------
local function OnBannerUpdate(self, elapsed)
    if fadeTimer > 0 then
        fadeTimer = fadeTimer - elapsed
        if fadeTimer <= 0.5 and fadeTimer > 0 then
            Alerts.banner:SetAlpha(fadeTimer / 0.5)
        elseif fadeTimer <= 0 then
            Alerts.banner:Hide()
            Alerts.banner:SetAlpha(1.0)
        end
    end
end

-------------------------------------------------------------------------------
-- Modern Player Aura Monitoring (C_UnitAuras)
-------------------------------------------------------------------------------
local hadShadowTrance = false
local hadBacklash = false

local function IsSecret(val)
    return issecretvalue and issecretvalue(val)
end

local function ExtractAuraIcon(aura)
    if aura and not IsSecret(aura) and type(aura) == "table" then
        local icon = aura.icon
        if icon and not IsSecret(icon) then
            return icon
        end
    end
    return nil
end

local function HasAnyBuff(spellIDs, spellNames)
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        for _, sid in ipairs(spellIDs) do
            local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, sid)
            if ok and aura ~= nil then
                return true, ExtractAuraIcon(aura)
            end
        end
    end

    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        for _, sname in ipairs(spellNames) do
            local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", sname, "HELPFUL")
            if ok and aura ~= nil then
                return true, ExtractAuraIcon(aura)
            end
        end
    end

    local idSet = {}
    for _, sid in ipairs(spellIDs) do idSet[sid] = true end
    local nameSet = {}
    for _, sname in ipairs(spellNames) do nameSet[sname] = true end

    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local i = 1
        while true do
            local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok or not aura then break end
            if not IsSecret(aura.spellId) and aura.spellId and idSet[aura.spellId] then
                return true, aura.icon
            end
            if not IsSecret(aura.name) and aura.name and nameSet[aura.name] then
                return true, aura.icon
            end
            i = i + 1
        end
    end

    if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
        local i = 1
        while true do
            local ok, aura = pcall(C_UnitAuras.GetBuffDataByIndex, "player", i)
            if not ok or not aura then break end
            if not IsSecret(aura.spellId) and aura.spellId and idSet[aura.spellId] then
                return true, aura.icon
            end
            if not IsSecret(aura.name) and aura.name and nameSet[aura.name] then
                return true, aura.icon
            end
            i = i + 1
        end
    end

    if _G.UnitBuff then
        local i = 1
        while true do
            local ok, name, icon, _, _, _, _, _, _, id = pcall(_G.UnitBuff, "player", i)
            if not ok or not name then break end
            if not IsSecret(id) and id and idSet[id] then
                return true, icon
            end
            if not IsSecret(name) and name and nameSet[name] then
                return true, icon
            end
            i = i + 1
        end
    end

    return false, nil
end

local lastNightfallAlertTime = 0
local lastBacklashAlertTime = 0

local function FireNightfallAlert(iconOverride)
    local now = GetTime()
    if (now - lastNightfallAlertTime) < 1.5 then return end
    lastNightfallAlertTime = now
    if ns.db and ns.db.enableNightfall then
        local _, icon = GetSpellDetails(SHADOW_TRANCE_ID)
        icon = iconOverride or icon or "Interface\\Icons\\Spell_Shadow_Twilight"
        ShowAlert("|cffffd100SHADOW TRANCE!|r", "Instant Shadow Bolt Ready", icon, { r = 0.8, g = 0.4, b = 1.0 }, (SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 8959)
        ns:Log("INFO", "Alerts", "Proc detected: Shadow Trance (Nightfall)")
    end
end

local function FireBacklashAlert(iconOverride)
    local now = GetTime()
    if (now - lastBacklashAlertTime) < 1.5 then return end
    lastBacklashAlertTime = now
    if ns.db and ns.db.enableBacklash then
        local _, icon = GetSpellDetails(BACKLASH_ID)
        icon = iconOverride or icon or "Interface\\Icons\\Spell_Fire_PlayingWithFire"
        ShowAlert("|cffff8800BACKLASH!|r", "Instant Shadow Bolt / Incinerate Ready", icon, { r = 1.0, g = 0.5, b = 0.0 }, (SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 8959)
        ns:Log("INFO", "Alerts", "Proc detected: Backlash")
    end
end

local function HasShadowBoltInstantProc()
    if C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed then
        for _, sid in ipairs(SHADOW_BOLT_IDS) do
            local ok, overlayed = pcall(C_SpellActivationOverlay.IsSpellOverlayed, sid)
            if ok and not IsSecret(overlayed) and overlayed == true then
                return true
            end
        end
    elseif _G.IsSpellOverlayed then
        for _, sid in ipairs(SHADOW_BOLT_IDS) do
            local ok, overlayed = pcall(_G.IsSpellOverlayed, sid)
            if ok and not IsSecret(overlayed) and overlayed == true then
                return true
            end
        end
    end

    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, 686)
        if ok and info and type(info) == "table" and info.castTime ~= nil and not IsSecret(info.castTime) and info.castTime == 0 then
            return true
        end
    end

    return false
end

local function CheckPlayerBuffs()
    local hasShadowTrance, stIcon = HasAnyBuff(SHADOW_TRANCE_IDS, SHADOW_TRANCE_NAMES)
    local hasBacklash, blIcon = HasAnyBuff(BACKLASH_IDS, BACKLASH_NAMES)

    if not hasShadowTrance and not hasBacklash then
        if HasShadowBoltInstantProc() then
            hasShadowTrance = true
        end
    end

    if hasShadowTrance and not hadShadowTrance then
        FireNightfallAlert(stIcon)
    end
    hadShadowTrance = hasShadowTrance

    if hasBacklash and not hadBacklash then
        FireBacklashAlert(blIcon)
    end
    hadBacklash = hasBacklash
end

-------------------------------------------------------------------------------
-- Target CC Immunity Detection (UI_ERROR_MESSAGE)
-------------------------------------------------------------------------------
local lastCastSpellName = nil
local lastCastTime = 0

local function OnSpellcastSent(unit, target, castGUID, spellID)
    if unit == "player" and spellID and IMMUNITY_SPELLS[spellID] then
        lastCastSpellName = IMMUNITY_SPELLS[spellID]
        lastCastTime = GetTime()
    end
end

local function OnUIErrorMessage(errorType, message)
    if not message or IsSecret(message) or not ns.db or not ns.db.enableImmunityAlert then return end

    local now = GetTime()
    if (now - lastCastTime) <= 1.5 and lastCastSpellName then
        local lower = message:lower()
        if lower:find("immune") then
            local targetName = UnitName("target") or "Target"
            if IsSecret(targetName) then targetName = "Target" end
            local _, icon = GetSpellDetails(5782)
            ShowAlert(string.format("|cffff2222%s IMMUNE!|r", lastCastSpellName:upper()), string.format("%s is immune to %s", targetName, lastCastSpellName), icon or "Interface\\Icons\\Spell_Shadow_Possession", { r = 1.0, g = 0.1, b = 0.1 }, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
            ns:Log("WARN", "Alerts", string.format("CC Immunity: %s on %s", lastCastSpellName, targetName))
        end
    end
end

-------------------------------------------------------------------------------
-- Test Alert Hook
-------------------------------------------------------------------------------
function Alerts:TriggerTestAlert()
    local _, icon = GetSpellDetails(SHADOW_TRANCE_ID)
    ShowAlert("|cffffd100SHADOW TRANCE (Test)|r", "Instant Shadow Bolt Ready", icon or "Interface\\Icons\\Spell_Shadow_Twilight", { r = 0.8, g = 0.4, b = 1.0 }, (SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 8959)
end

-------------------------------------------------------------------------------
-- Initialization
-------------------------------------------------------------------------------
function Alerts:Initialize()
    local _, playerClass = UnitClass("player")
    if playerClass ~= "WARLOCK" then
        return
    end

    CreateAlertBanner()

    local eventFrame = CreateFrame("Frame", "OneLock_Procs_AlertsFrame")
    eventFrame:RegisterEvent("UNIT_AURA")
    eventFrame:RegisterEvent("SPELL_UPDATE_USABLE")
    eventFrame:RegisterEvent("CURRENT_SPELL_CAST_CHANGED")
    eventFrame:RegisterEvent("UI_ERROR_MESSAGE")
    pcall(eventFrame.RegisterEvent, eventFrame, "SPELL_ACTIVATION_OVERLAY_SHOW")
    pcall(eventFrame.RegisterEvent, eventFrame, "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW")
    pcall(eventFrame.RegisterEvent, eventFrame, "COMBAT_TEXT_UPDATE")
    pcall(eventFrame.RegisterEvent, eventFrame, "CHAT_MSG_SPELL_PERIODIC_SELF_BUFFS")

    eventFrame:SetScript("OnEvent", function(self, event, arg1, arg2, arg3, arg4)
        if (event == "UNIT_AURA" and arg1 == "player") or event == "SPELL_UPDATE_USABLE" then
            CheckPlayerBuffs()
        elseif event == "SPELL_ACTIVATION_OVERLAY_SHOW" or event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
            local spellID = arg1
            if spellID and not IsSecret(spellID) then
                if SHADOW_BOLT_SET[spellID] or spellID == 17941 or spellID == 264571 or spellID == 108558 then
                    FireNightfallAlert()
                elseif spellID == 29722 or spellID == 34936 or spellID == 47283 then
                    FireBacklashAlert()
                end
            end
        elseif event == "COMBAT_TEXT_UPDATE" then
            local msgType, auraName = arg1, arg2
            if not msgType and _G.GetCurrentCombatTextEventInfo then
                local ok, t, n = pcall(_G.GetCurrentCombatTextEventInfo)
                if ok then msgType, auraName = t, n end
            end
            if msgType and not IsSecret(msgType) and msgType == "AURA_START" and auraName and not IsSecret(auraName) then
                if auraName == "Shadow Trance" or auraName == "Nightfall" then
                    FireNightfallAlert()
                elseif auraName == "Backlash" then
                    FireBacklashAlert()
                end
            end
        elseif event == "CHAT_MSG_SPELL_PERIODIC_SELF_BUFFS" then
            local msg = arg1
            if msg and not IsSecret(msg) then
                if msg:find("Shadow Trance", 1, true) or msg:find("Nightfall", 1, true) then
                    FireNightfallAlert()
                elseif msg:find("Backlash", 1, true) then
                    FireBacklashAlert()
                end
            end
        elseif event == "CURRENT_SPELL_CAST_CHANGED" then
            -- Check target spellcasting status
        elseif event == "UI_ERROR_MESSAGE" then
            OnUIErrorMessage(arg1, arg2)
        end
    end)

    -- Hook unit spellcast sent if available
    pcall(function()
        eventFrame:RegisterEvent("UNIT_SPELLCAST_SENT")
        local origHandler = eventFrame:GetScript("OnEvent")
        eventFrame:SetScript("OnEvent", function(self, event, a1, a2, a3, a4)
            if event == "UNIT_SPELLCAST_SENT" then
                OnSpellcastSent(a1, a2, a3, a4)
            else
                origHandler(self, event, a1, a2, a3, a4)
            end
        end)
    end)

    Alerts.banner:SetScript("OnUpdate", OnBannerUpdate)
    Alerts.frame = eventFrame
    ns:Log("INFO", "Alerts", "Alerts engine initialized with C_UnitAuras.")
end
