local ADDON_NAME = "NanaNDK"

local DEFAULTS = {
    rotX = -44,
    rotY = -159,
    rotIconSize = 33,
    gargoyleX = 0,
    gargoyleY = 140,
    stabilizeMs = 500,
    rangedDnd = true,
    strictDiseases = true,
    ownDiseasesOnly = true,
    unlockIcon = false,
    specMode = "UNHOLY",
    bloodAlertsMaster = true,
    bossMoveWarningEnabled = true,
    bossMoveRaidOnly = true,
    bossMoveSoundEnabled = true,
    unlockBossMove = false,
    bossMoveX = 0,
    bossMoveY = 186,
}

local BLOOD_ICON_SPELLS = {
    "Rune Tap",
    "Vampiric Blood",
    "Bone Shield",
    "Icebound Fortitude",
    "Anti-Magic Shell",
}

-- Spell-uri de boși din raidurile WotLK 3.3.5 (fără dungeon-uri) unde melee DPS trebuie să se îndepărteze / ferească
local DANGER_BOSS_SPELLS = {
    -- Vault of Archavon (VoA)
    ["Frozen Orb"] = true,
    ["Freezing Ground"] = true,

    -- Icecrown Citadel (ICC)
    ["Bone Storm"] = true,
    ["Death and Decay"] = true,
    ["Vile Gas"] = true,
    ["Ooze Flood"] = true,
    ["Blistering Cold"] = true,
    ["Frost Breath"] = true,
    ["Defile"] = true,
    ["Remorseless Winter"] = true,
    ["Ice Burst"] = true,
    ["Soul Shriek"] = true,

    -- Trial of the Crusader (ToC / ToGC)
    ["Fire Bomb"] = true,
    ["Massive Crash"] = true,
    ["Whirl"] = true,

    -- Ulduar
    ["Overload"] = true,
    ["Lightning Whirl"] = true,
    ["Lightning Tendrils"] = true,
    ["Focused Eyebeam"] = true,
    ["Stone Nova"] = true,
    ["Whirlwind"] = true,
    ["Flame Breath"] = true,
    ["Devouring Flame"] = true,
    ["Shock Blast"] = true,
    ["Proximity Mines"] = true,
    ["Rocket Strike"] = true,

    -- Naxxramas
    ["Void Zone"] = true,
    ["Frostbolt Volley"] = true,
    ["Detonate Mana"] = true,
    ["Polar Shift"] = true,

    -- Ruby Sanctum (RS)
    ["Meteor Strike"] = true,
    ["Consumption"] = true,
    ["Fiery Combustion"] = true,
    ["Soul Consumption"] = true,
    ["Cleave"] = true,
}

local BOSS_WARNING_DURATION = 3.5
local BOSS_SOUND_COOLDOWN = 2.5
local BOSS_ALERT_SOUND = "Sound\\Doodad\\BellTollAlliance.wav"
local activeBossSpell = nil
local bossWarningExpiresAt = 0
local lastBossSoundAt = 0

local db, optionsPanel, combatPanel

-- 1. Blood defensive alert frame
local bloodAlertFrame = CreateFrame("Frame", "NananUdkBloodAlertFrame", UIParent)
bloodAlertFrame:SetSize(560, 44)
bloodAlertFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 140)
bloodAlertFrame:SetMovable(true)
bloodAlertFrame:RegisterForDrag("LeftButton")
bloodAlertFrame:Hide()

local bloodAlertBg = bloodAlertFrame:CreateTexture(nil, "BACKGROUND")
bloodAlertBg:SetAllPoints(bloodAlertFrame)
bloodAlertBg:SetTexture(0, 0, 0, 0.45)

-- 1b. Raid move-away warning frame
local bossMoveFrame = CreateFrame("Frame", "NananUdkBossMoveFrame", UIParent)
bossMoveFrame:SetSize(560, 38)
bossMoveFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 186)
bossMoveFrame:SetMovable(true)
bossMoveFrame:RegisterForDrag("LeftButton")
bossMoveFrame:SetFrameStrata(bloodAlertFrame:GetFrameStrata())
bossMoveFrame:SetFrameLevel(bloodAlertFrame:GetFrameLevel() + 5)
bossMoveFrame:Hide()

local bossMoveBg = bossMoveFrame:CreateTexture(nil, "BACKGROUND")
bossMoveBg:SetAllPoints(bossMoveFrame)
bossMoveBg:SetTexture(0.35, 0, 0, 0.65)

local bossMoveText = bossMoveFrame:CreateFontString(nil, "OVERLAY")
bossMoveText:SetFont("Fonts\\FRIZQT__.TTF", 18, "OUTLINE")
bossMoveText:SetPoint("CENTER")
bossMoveText:SetText("|cffff2222MOVE AWAY:|r |cffffff00Frozen Orb|r")

local bloodAlertBar = CreateFrame("Frame", "NananUdkBloodAlertBar", bloodAlertFrame)
bloodAlertBar:SetPoint("CENTER", bloodAlertFrame, "CENTER", 0, 0)
bloodAlertBar:SetSize(540, 36)
bloodAlertBar:Hide()

local dsAlertGroup = CreateFrame("Frame", "NananUdkBloodDsGroup", bloodAlertBar)
dsAlertGroup:SetHeight(34)
dsAlertGroup:Hide()

local dsPreText = dsAlertGroup:CreateFontString(nil, "OVERLAY")
dsPreText:SetFont("Fonts\\FRIZQT__.TTF", 16, "OUTLINE")
dsPreText:SetText("|cffff4444USE|r")

local dsIconFrame = CreateFrame("Frame", "NananUdkBloodDsIconFrame", dsAlertGroup)
dsIconFrame:SetSize(30, 30)
local dsIconTex = dsIconFrame:CreateTexture(nil, "ARTWORK")
dsIconTex:SetAllPoints(dsIconFrame)
dsIconTex:SetTexCoord(0.07, 0.93, 0.07, 0.93)

local dsPostText = dsAlertGroup:CreateFontString(nil, "OVERLAY")
dsPostText:SetFont("Fonts\\FRIZQT__.TTF", 16, "OUTLINE")
dsPostText:SetText("|cffffff00NOW|r")

local bloodIconSlots = {}
local function GetOrCreateBloodIconSlot(index)
    if bloodIconSlots[index] then
        return bloodIconSlots[index]
    end
    local f = CreateFrame("Frame", "NananUdkBloodIconSlot" .. index, bloodAlertBar)
    f:SetSize(30, 30)
    local tex = f:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints(f)
    tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.tex = tex
    f:Hide()
    bloodIconSlots[index] = f
    return f
end

-- 2. Rotation frame: 33x33 icon (default X = -44, Y = -159)
local rotationFrame = CreateFrame("Frame", "NananUdkRotationFrame", UIParent)
rotationFrame:SetSize(41, 41)
rotationFrame:SetPoint("CENTER", UIParent, "CENTER", -44, -159)
rotationFrame:SetMovable(true)
rotationFrame:RegisterForDrag("LeftButton")
rotationFrame:Hide()

local rotationBg = rotationFrame:CreateTexture(nil, "BACKGROUND")
rotationBg:SetAllPoints(rotationFrame)
rotationBg:SetTexture(0, 0, 0, 0.45)

local spellIcon = rotationFrame:CreateTexture(nil, "ARTWORK")
spellIcon:SetSize(33, 33)
spellIcon:SetPoint("CENTER", rotationFrame, "CENTER", 0, 0)
spellIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

-- Display the active rotation mode without changing detection or priorities.
local rotationModeLabel = rotationFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
rotationModeLabel:SetPoint("BOTTOM", rotationFrame, "TOP", 0, 3)
rotationModeLabel:SetText("|cff65d897ST|r")

local rotationResizeGrip = CreateFrame("Button", "NananUdkRotationResizeGrip", rotationFrame)
rotationResizeGrip:SetSize(14, 14)
rotationResizeGrip:SetPoint("BOTTOMRIGHT", rotationFrame, "BOTTOMRIGHT", 3, -3)
rotationResizeGrip:SetFrameLevel(rotationFrame:GetFrameLevel() + 2)
rotationResizeGrip:EnableMouse(true)
rotationResizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
rotationResizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
rotationResizeGrip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
rotationResizeGrip:Hide()

local function DetectAutoDkSpec()
    local group, bestTab, bestPoints = GetActiveTalentGroup and GetActiveTalentGroup() or 1, "UNHOLY", -1
    for _, t in ipairs({ { id = 1, name = "BLOOD" }, { id = 2, name = "FROST" }, { id = 3, name = "UNHOLY" } }) do
        local _, _, pointsSpent = GetTalentTabInfo(t.id, false, false, group)
        if (pointsSpent or 0) > bestPoints then
            bestPoints, bestTab = pointsSpent or 0, t.name
        end
    end
    return bestTab
end

local function GetActiveDkSpec()
    local mode = (db and db.specMode) or "UNHOLY"
    return mode == "AUTO" and DetectAutoDkSpec() or mode
end

local function IsUnholyActive()
    return GetActiveDkSpec() == "UNHOLY"
end

local function IsBloodActive()
    return GetActiveDkSpec() == "BLOOD"
end

local function IsRotationUnlocked()
    return db and db.unlockIcon and true or false
end

local function IsBossMoveUnlocked()
    return db and not IsBloodActive() and db.unlockBossMove and true or false
end

local function RotationIconSize()
    local size = tonumber(db and db.rotIconSize) or DEFAULTS.rotIconSize
    return math.max(24, math.min(100, math.floor(size + 0.5)))
end

local function ApplyRotationIconSize()
    local size = RotationIconSize()
    rotationFrame:SetSize(size + 8, size + 8)
    spellIcon:SetSize(size, size)
end

local function ApplyFramePositions(allowRotationMove, allowBloodMove, allowBossMove)
    if not db then
        return
    end
    if allowBloodMove then
        local gx = db.gargoyleX or 0
        local gy = db.gargoyleY or 140
        bloodAlertFrame:ClearAllPoints()
        bloodAlertFrame:SetPoint("CENTER", UIParent, "CENTER", gx, gy)
    end
    bloodAlertFrame:EnableMouse(false)

    if allowBossMove ~= false then
        local bx = db.bossMoveX or 0
        local by = db.bossMoveY or 186
        bossMoveFrame:ClearAllPoints()
        bossMoveFrame:SetPoint("CENTER", UIParent, "CENTER", bx, by)
    end
    bossMoveFrame:EnableMouse(IsBossMoveUnlocked())

    if allowRotationMove then
        ApplyRotationIconSize()
        rotationFrame:ClearAllPoints()
        rotationFrame:SetPoint("CENTER", UIParent, "CENTER", db.rotX, db.rotY)
    end
    local unlocked = IsRotationUnlocked()
    rotationFrame:EnableMouse(unlocked)
    if unlocked then rotationResizeGrip:Show() else rotationResizeGrip:Hide() end
end

-- Keep the upper-left corner fixed while dragging the lower-right corner.
-- Manual square sizing avoids WoW's independent width/height resizing.
do
    local drag
    local function UpdateSize()
        if not drag or not IsRotationUnlocked() then return end
        local x, y = GetCursorPosition()
        local dx = (x - drag.x) / drag.scale
        local dy = (drag.y - y) / drag.scale
        local delta = math.abs(dx) >= math.abs(dy) and dx or dy
        local size = math.max(24, math.min(100, math.floor(drag.size + delta + 0.5)))
        if size == db.rotIconSize then return end
        local shift = (size - drag.size) / 2
        db.rotIconSize = size
        db.rotX = math.floor(drag.rotX + shift + 0.5)
        db.rotY = math.floor(drag.rotY - shift + 0.5)
        ApplyRotationIconSize()
        rotationFrame:ClearAllPoints()
        rotationFrame:SetPoint("CENTER", UIParent, "CENTER", db.rotX, db.rotY)
    end
    local function FinishResize(self, sync)
        drag = nil
        self:SetScript("OnUpdate", nil)
        if sync and optionsPanel and optionsPanel.SyncControls then optionsPanel.SyncControls() end
    end
    rotationResizeGrip:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" or not IsRotationUnlocked() then return end
        local x, y = GetCursorPosition()
        drag = {x=x, y=y, size=RotationIconSize(), scale=UIParent:GetEffectiveScale(),
            rotX=db.rotX, rotY=db.rotY}
        self:SetScript("OnUpdate", function(self)
            UpdateSize()
            if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then FinishResize(self, true) end
        end)
    end)
    rotationResizeGrip:SetScript("OnMouseUp", function(self, button)
        if button == "LeftButton" and drag then
            UpdateSize()
            FinishResize(self, true)
        end
    end)
    rotationResizeGrip:SetScript("OnHide", function(self) FinishResize(self, false) end)
end

local function IsInCombatNow()
    return UnitAffectingCombat("player") and true or false
end

local function IsBossUnit(unit)
    if not unit or not UnitExists(unit) or not UnitCanAttack("player", unit) then
        return false
    end
    if unit:match("^boss%d+$") then
        return true
    end
    local cls = UnitClassification(unit)
    return cls == "worldboss" or cls == "rareelite"
end

local function IsBossNameInKnownUnits(unitName)
    if not unitName or unitName == "" then
        return false
    end
    for i = 1, 4 do
        local bossUnit = "boss" .. i
        if IsBossUnit(bossUnit) and UnitName(bossUnit) == unitName then
            return true
        end
    end
    for _, u in ipairs({ "target", "focus", "targettarget", "focustarget" }) do
        if IsBossUnit(u) and UnitName(u) == unitName then
            return true
        end
    end
    return false
end

local function ShouldShowBossMoveWarning()
    if not db or IsBloodActive() or db.bossMoveWarningEnabled == false then
        return false
    end
    if IsBossMoveUnlocked() then
        return true
    end
    if not IsInCombatNow() then
        return false
    end
    if db.bossMoveRaidOnly ~= false and GetNumRaidMembers() == 0 then
        return false
    end
    if not activeBossSpell or GetTime() > bossWarningExpiresAt then
        activeBossSpell = nil
        return false
    end
    return true
end

local function PlayBossMoveSound(bypassCooldown)
    if not db or IsBloodActive() or db.bossMoveSoundEnabled == false or db.bossMoveWarningEnabled == false then
        return
    end
    local now = GetTime()
    if bypassCooldown or (now - lastBossSoundAt) >= BOSS_SOUND_COOLDOWN then
        lastBossSoundAt = now
        PlaySoundFile(BOSS_ALERT_SOUND)
    end
end

local function TriggerBossMoveWarning(spellName)
    if IsBloodActive() or not spellName or not DANGER_BOSS_SPELLS[spellName] then
        return
    end
    if db and db.bossMoveRaidOnly ~= false and GetNumRaidMembers() == 0 then
        return
    end
    local wasAlreadyActive = (activeBossSpell == spellName) and (GetTime() <= bossWarningExpiresAt)
    activeBossSpell = spellName
    bossWarningExpiresAt = GetTime() + BOSS_WARNING_DURATION
    bossMoveText:SetText("|cffff2222MOVE AWAY:|r |cffffff00" .. spellName .. "|r")
    if not wasAlreadyActive then
        PlayBossMoveSound(false)
    end
end

local function UpdateBossMoveFrame()
    if IsBossMoveUnlocked() then
        if not activeBossSpell then
            bossMoveText:SetText("|cffff2222MOVE AWAY:|r |cffffff00Frozen Orb|r")
        end
        bossMoveFrame:Show()
    elseif ShouldShowBossMoveWarning() then
        bossMoveFrame:Show()
    else
        bossMoveFrame:Hide()
    end
end

-- Adaptive rotation engine (Wrath 3.3.5a, interface 30300).
-- Recommendations only: no spell casts, targeting or protected actions.
local spellIDs = {
    ["Icy Touch"]=45477, ["Plague Strike"]=45462, ["Blood Strike"]=45902,
    ["Scourge Strike"]=55090, ["Death Coil"]=47541, ["Obliterate"]=49020,
    ["Pestilence"]=50842, ["Blood Boil"]=48721, ["Death and Decay"]=43265,
    ["Frost Strike"]=49143, ["Howling Blast"]=49184, ["Heart Strike"]=55050,
    ["Death Strike"]=49998, ["Rune Strike"]=56815,
    ["Horn of Winter"]=57330, ["Blood Tap"]=45529, ["Rune Tap"]=48982, ["Vampiric Blood"]=55233, ["Bone Shield"]=49222,
    ["Icebound Fortitude"]=48792, ["Anti-Magic Shell"]=48707,
    ["Blood Plague"]=55078, ["Frost Fever"]=55095, ["Desolation"]=66803,
    ["Killing Machine"]=51124, ["Freezing Fog"]=59052, ["Unholy Presence"]=48265,
}
local localized = {}
local function SpellName(key)
    if not localized[key] then
        localized[key] = (spellIDs[key] and GetSpellInfo(spellIDs[key])) or key
    end
    return localized[key]
end
local learned, talents, glyphs = nil, {}, {}
local function ResetKnowledge()
    learned = nil
    talents, glyphs = {}, {}
end
local function UpdateKnowledge()
    if learned then return end
    learned = {}
    for tab = 1, GetNumSpellTabs() do
        local _, _, offset, count = GetSpellTabInfo(tab)
        for i = offset + 1, offset + count do
            local name = GetSpellName(i, BOOKTYPE_SPELL)
            if name then learned[name] = true end
        end
    end
    local group = GetActiveTalentGroup and GetActiveTalentGroup() or 1
    for tab = 1, 3 do
        for i = 1, GetNumTalents(tab) do
            local name, _, _, _, rank = GetTalentInfo(tab, i, false, false, group)
            if name then talents[name] = rank or 0 end
        end
    end
    if GetGlyphSocketInfo then
        for i = 1, 6 do
            local _, _, id = GetGlyphSocketInfo(i, group)
            if type(id) == "number" then glyphs[id] = true end
        end
    end
end
local function Knows(key)
    UpdateKnowledge()
    return learned[SpellName(key)] == true
end
local function Talent(id)
    UpdateKnowledge()
    local name = GetSpellInfo(id)
    return (name and talents[name]) or 0
end
local function Glyph(id)
    UpdateKnowledge()
    return glyphs[id] == true
end
local function CooldownLeft(key)
    if not Knows(key) then return math.huge end
    local start, duration, enabled = GetSpellCooldown(SpellName(key))
    if start == nil or duration == nil or enabled == 0 then return math.huge end
    if start == 0 then return 0 end
    return math.max(0, start + duration - GetTime())
end
local function GCDLeft()
    local start, duration = GetSpellCooldown(61304)
    if not start or start == 0 then
        -- Death Coil has no independent cooldown in 3.3.5a.
        start, duration = GetSpellCooldown(SpellName("Death Coil"))
    end
    if start and duration and start > 0 then
        return math.max(0, start + duration - GetTime())
    end
    return 0
end
local function IsSpellReady(key)
    -- A recommendation may preview the next GCD, never a separate cooldown.
    return CooldownLeft(key) <= GCDLeft() + 0.05
end
local function HasValidAttackableTarget()
    return UnitExists("target") and not UnitIsDeadOrGhost("target")
        and UnitCanAttack("player", "target") and UnitGUID("target") ~= nil
end
local function AuraRemaining(expires)
    if not expires or expires == 0 then return math.huge end
    return math.max(0, expires - GetTime())
end
local function GetDebuffInfo(key)
    if not HasValidAttackableTarget() then return false, "no_target", 0, 0 end
    local ownOnly = not db or db.ownDiseasesOnly ~= false
    local other, best, own = nil, 0, 0
    for i = 1, 40 do
        local name, _, _, _, _, _, expires, caster = UnitDebuff("target", i)
        if not name then break end
        if name == SpellName(key) then
            local remain = AuraRemaining(expires)
            if caster == "player" then own = math.max(own, remain)
            else other = caster or "unknown"; best = math.max(best, remain) end
        end
    end
    if own > 0 then return true, "player", own, own end
    if not ownOnly and best > 0 then return true, other, best, 0 end
    return false, other and ("other_caster:" .. other) or "missing", 0, 0
end
local function BuffRemaining(key)
    for i = 1, 40 do
        local name, _, _, _, _, _, expires = UnitBuff("player", i)
        if not name then break end
        if name == SpellName(key) then return AuraRemaining(expires) end
    end
    return 0
end

-- Only explicit known harmful shields / immunities, not arbitrary boss buffs.
local blockAura = { [642]=true, [45438]=true, [41590]=true, [46604]=true,
    [23920]=true, [31533]=true, [31554]=true, [10074]=true,
    [41475]=true, [66515]=true }
local blockedNames = {}
local function TargetBlocked()
    if not HasValidAttackableTarget() then return true end
    -- Some 3.3.5 clients expose aura spell IDs, others only aura names.
    if not next(blockedNames) then
        for id in pairs(blockAura) do
            local name = GetSpellInfo(id)
            if name then blockedNames[name] = true end
        end
    end
    for i = 1, 40 do
        local name, _, _, _, _, _, _, _, _, _, id = UnitBuff("target", i)
        if not name then break end
        if blockAura[id] or ((not id or id == 0) and blockedNames[name]) then return true end
    end
    return false
end

local aoeMode, amsMode, holdMode = false, false, false
-- Automatic AoE evidence from own disease spread; not a proximity census.
local AutoAOE = {count=1, mode=false, diseased={}, group={}, pending=nil}
function AutoAOE:Reset()
    self.count, self.mode, self.diseased, self.group = 1, false, {}, {}
    self.pending, self.lossSince = nil, nil
end
function AutoAOE:Event(now, ev, src, dst, id, player, target)
    if not dst or dst=="" or dst=="0x0000000000000000" then return end
    if ev=="UNIT_DIED" or ev=="UNIT_DESTROYED" or ev=="PARTY_KILL" then
        self.diseased[dst], self.group[dst] = nil, nil
        if self.pending then self.pending.members[dst]=nil end
        return
    end
    if src~=player then return end
    if ev=="SPELL_CAST_SUCCESS" and id==50842 then
        self.pending={root=dst, untilTime=now+0.75, members={[dst]=true}}
        return
    end
    if id~=55078 and id~=55095 then return end
    local entry=self.diseased[dst]
    if ev=="SPELL_AURA_APPLIED" or ev=="SPELL_AURA_REFRESH" then
        entry=entry or {}; self.diseased[dst]=entry
        entry[id]=now+35 -- fallback only; actual removal events take precedence
        if self.pending and now<=self.pending.untilTime and dst~=self.pending.root then
            self.pending.members[dst]=true
        end
    elseif ev=="SPELL_AURA_REMOVED" and entry then
        entry[id]=nil
        if not next(entry) then self.diseased[dst]=nil end
    end
end
function AutoAOE:Active(guid, now)
    local d=self.diseased[guid]
    return d and ((d[55078] or 0)>now or (d[55095] or 0)>now)
end
function AutoAOE:Evaluate(now, target, combat)
    if not combat then self:Reset(); return false,1 end
    local pending=self.pending
    if pending and now>=pending.untilTime then
        local group={[pending.root]=true}
        local n=1
        for guid in pairs(pending.members) do
            if guid~=pending.root and self:Active(guid,now) then group[guid]=true; n=n+1 end
        end
        -- A no-spread cast does not erase older, still-active evidence.
        if n>=2 then self.group=group end
        self.pending=nil
    end
    -- Drop expired tracked auras; periodic ticks never extend evidence.
    for guid in pairs(self.diseased) do
        if not self:Active(guid,now) then self.diseased[guid]=nil end
    end
    local count=1
    if target and self.group[target] then
        for guid in pairs(self.group) do
            if guid~=target and self:Active(guid,now) then count=count+1 end
        end
    end
    self.count=count
    if count>=2 then self.mode=true; self.lossSince=nil
    elseif self.mode then
        self.lossSince=self.lossSince or now
        if now-self.lossSince>=5 then self.mode=false; self.lossSince=nil end
    end
    return self.mode, count
end
local healthHistory = {}
local magicTicks = {}
local function EstimateTTD(guid)
    local now, hp, maxhp=GetTime(),UnitHealth("target") or 0,UnitHealthMax("target") or 0
    if maxhp<=0 or hp<=0 or not guid then healthHistory={}; return nil end
    if healthHistory.guid~=guid or healthHistory.maxhp~=maxhp then
        healthHistory={guid=guid,maxhp=maxhp,samples={}}
    end
    local samples=healthHistory.samples
    local last=samples[#samples]
    if last and hp>last.hp then
        -- A heal, dummy reset or phase transition invalidates the slope.
        healthHistory.samples={}; samples=healthHistory.samples; last=nil
    end
    if not last or now-last.t>=0.5 then
        samples[#samples+1]={t=now,hp=hp}
    end
    while #samples>1 and now-samples[1].t>6 do table.remove(samples,1) end
    local first=samples[1]
    if hp/maxhp>0.15 or #samples<5 or now-first.t<4 then return nil end
    last=samples[#samples]
    if now-last.t>0.6 then return nil end
    local mid=samples[math.floor((#samples+1)/2)]
    local rate1=(first.hp-mid.hp)/math.max(0.01,mid.t-first.t)
    local rate2=(mid.hp-last.hp)/math.max(0.01,last.t-mid.t)
    if rate1<=0 or rate2<=0 or math.max(rate1,rate2)>4*math.min(rate1,rate2) then return nil end
    return hp/math.min(rate1,rate2)
end
local function MagicOpportunity(s)
    if not amsMode or s.rp<20 or s.rp>s.maxRP-30 or s.hp<0.25 or not s.melee then return false end
    -- Only repeated known unavoidable raid auras; never instruct standing in an AOE.
    for _, tick in pairs(magicTicks) do
        if tick.interval and s.now-tick.last<=1.2 then return true end
    end
    return false
end
local immuneUntil, reflectedUntil, lastSpread = {}, {}, {}
local rotationReason, lastState = "idle", nil
local cost = {
    ["Icy Touch"]={0,0,1}, ["Plague Strike"]={0,1,0},
    ["Blood Strike"]={1,0,0}, ["Heart Strike"]={1,0,0},
    ["Pestilence"]={1,0,0}, ["Blood Boil"]={1,0,0},
    ["Scourge Strike"]={0,1,1}, ["Obliterate"]={0,1,1},
    ["Death Strike"]={0,1,1}, ["Howling Blast"]={0,1,1},
    ["Death and Decay"]={1,1,1}, ["Rune Tap"]={1,0,0},
    ["Bone Shield"]={0,1,0},
}
local melee = { ["Plague Strike"]=true, ["Blood Strike"]=true,
    ["Heart Strike"]=true, ["Scourge Strike"]=true, ["Obliterate"]=true,
    ["Death Strike"]=true, ["Frost Strike"]=true, ["Rune Strike"]=true }
local closeArea = { ["Blood Boil"]=true, ["Pestilence"]=true }
local ranged = { ["Icy Touch"]=true, ["Death Coil"]=true,
    ["Howling Blast"]=true }
-- The Wrath rune type order is Blood, Unholy, Frost, Death.
local function RuneState()
    local available, nextBlood, pending = {0,0,0,0}, math.huge, {}
    local now = GetTime()
    for i = 1, 6 do
        local t = GetRuneType(i)
        local start, duration, ready = GetRuneCooldown(i)
        if t and available[t] ~= nil then
            if ready == true or ready == 1 then
                available[t] = available[t] + 1
            elseif start and duration and duration > 0 then
                local left = math.max(0, start + duration - now)
                pending[#pending+1] = {kind=t, left=left, slot=i}
                if t == 1 or t == 4 or i <= 2 then
                    nextBlood = math.min(nextBlood, left)
                end
            end
        end
    end
    return available, nextBlood, pending
end
local function HasRunes(r, c)
    if not c then return true end
    local missing = 0
    for i = 1, 3 do missing = missing + math.max(0, c[i] - r[i]) end
    return missing <= r[4]
end
local function SpellRange(key)
    return IsSpellInRange(SpellName(key), "target")
end
local rangeContext, stableSelection, castRefreshUntil = {}, nil, 0
local function ClearRecommendation()
    stableSelection = nil
end
local function PlayerCastFinished()
    ClearRecommendation()
    -- Cooldown, rune and RP updates may arrive after cast success itself.
    -- Do not latch a stale recommendation during this short settling window.
    castRefreshUntil=GetTime()+0.18
end
local function StabilizeMs()
    local n = tonumber(db and db.stabilizeMs) or DEFAULTS.stabilizeMs
    return math.max(0, math.min(1000, math.floor(n/100+0.5)*100))
end
local function RangedDndEnabled()
    return not db or db.rangedDnd ~= false
end
local function BuildState()
    local r, nextBlood, pending = RuneState()
    local _, _, bp, ownBP = GetDebuffInfo("Blood Plague")
    local _, _, ff, ownFF = GetDebuffInfo("Frost Fever")
    local gcd = GCDLeft()
    local ttd=EstimateTTD(UnitGUID("target"))
    local now, guid = GetTime(), UnitGUID("target")
    local meleeRange, icyRange, coilRange = SpellRange("Plague Strike"), SpellRange("Icy Touch"), SpellRange("Death Coil")
    if rangeContext.guid ~= guid or rangeContext.meleeRange ~= meleeRange then
        rangeContext = {guid=guid, meleeRange=meleeRange, since=now}
    end
    return {pending=pending, meleeRange=meleeRange, icyRange=icyRange, coilRange=coilRange,
        rangeAge=now-rangeContext.since, actionGCD=BuffRemaining("Unholy Presence")>0 and 1 or 1.5,
        ttd=ttd, dying=ttd and ttd<=3, r=r, nextBlood=nextBlood, bp=bp, ff=ff, ownBP=ownBP, ownFF=ownFF,
        rp=UnitPower("player", 6) or 0, maxRP=UnitPowerMax("player", 6) or 100,
        hp=(UnitHealth("player") or 0)/math.max(1, UnitHealthMax("player") or 1),
        melee=meleeRange == 1, gcd=gcd,
        refresh=math.max(1.7, gcd + 0.3),
        km=BuffRemaining("Killing Machine") > 0, rime=BuffRemaining("Freezing Fog") > 0,
        desolation=BuffRemaining("Desolation"), desolationTalent=Talent(66817)>0,
        annihilation=Talent(51468), diseaseGlyph=Glyph(63334), hbGlyph=Glyph(63335),
        fsCost=Glyph(58647) and 32 or 40, guid=guid,
        now=now, ready={} }
end
local function GroundRange(s)
    -- Ground-targeted DnD has no reliable unit IsSpellInRange result.
    -- A positive unit-range proxy is necessary; placement stays manual.
    return s.melee or s.icyRange == 1 or s.coilRange == 1
end
local function SpellAllowed(key, s)
    if not Knows(key) then return false end
    if melee[key] and SpellRange(key) ~= 1 then return false end
    if closeArea[key] and not s.melee then return false end
    if key == "Death and Decay" and not GroundRange(s) then return false end
    if ranged[key] then
        local inRange = SpellRange(key)
        if inRange ~= 1 then return false end
    end
    local misses = immuneUntil[s.guid]
    return not (misses and (misses[key] or 0) > s.now)
end
local function CanUseSpellNow(key, s)
    if not Knows(key) or not IsSpellReady(key) then return false end
    local usable, noPower = IsUsableSpell(SpellName(key))
    if not usable or usable == 0 or (noPower and noPower ~= 0) then return false end
    if not s then return true end -- existing defensive alerts
    if s.ready[key] ~= nil then return s.ready[key] end
    local ok = SpellAllowed(key, s)
    local c = cost[key]
    if key == "Howling Blast" and s.rime then c = nil end
    if not HasRunes(s.r, c) then ok = false end
    local rpCost = key == "Death Coil" and 40 or key == "Frost Strike" and s.fsCost
        or (key == "Rune Strike" or key == "Anti-Magic Shell") and 20 or 0
    if s.rp < rpCost then ok = false end
    if key == "Rune Strike" and IsCurrentSpell then
        local queued=IsCurrentSpell(SpellName(key)); if queued and queued~=0 then ok=false end
    end
    s.ready[key] = ok
    return ok
end
-- Forecast only for scheduling / reservation. Never display a spell whose
-- real rune costs or actual usability checks fail.
local function Forecast(s, horizon, spend)
    local r={s.r[1],s.r[2],s.r[3],s.r[4]}
    if spend then
        if not HasRunes(r,spend) then return nil end
        for i=1,3 do
            local native=math.min(r[i],spend[i])
            r[i]=r[i]-native
            r[4]=r[4]-(spend[i]-native)
        end
    end
    for _, rune in ipairs(s.pending) do
        if rune.left <= horizon+0.001 then r[rune.kind]=r[rune.kind]+1 end
    end
    return r
end
local function Pick(key, s, why)
    if CanUseSpellNow(key, s) then rotationReason = why; return key end
end
local function DiseasePriority(s, spec)
    if s.dying then return nil end
    local bothOwn = s.ownBP > 0 and s.ownFF > 0
    if s.diseaseGlyph and bothOwn and math.min(s.ownBP, s.ownFF) <= s.refresh then
        local p = Pick("Pestilence", s, "refresh both diseases")
        if p then return p end
    end
    -- Missing a disease is more urgent than refreshing the other early.
    if s.ff == 0 then
        if spec == "FROST" and s.hbGlyph and (s.rime or aoeMode) then
            local p = Pick("Howling Blast", s, "apply Frost Fever with glyph")
            if p then return p end
        end
        local p = Pick("Icy Touch", s, "apply Frost Fever")
        if p then return p end
        if spec=="FROST" and s.hbGlyph then
            p=Pick("Howling Blast",s,"apply Frost Fever with glyph")
            if p then return p end
        end
    end
    if s.bp == 0 then
        local p = Pick("Plague Strike", s, "apply Blood Plague")
        if p then return p end
    end
    -- Refresh shortly before expiry, not whenever a rune is free.
    if s.ff > 0 and s.ff <= s.refresh then
        if spec == "FROST" and s.hbGlyph and s.rime then
            local p = Pick("Howling Blast", s, "refresh Frost Fever with glyph")
            if p then return p end
        end
        local p = Pick("Icy Touch", s, "refresh Frost Fever")
        if p then return p end
    end
    if s.bp > 0 and s.bp <= s.refresh then
        return Pick("Plague Strike", s, "refresh Blood Plague")
    end
end
local function SaveBloodForDiseases(s)
    -- A glyph refresh uses one blood/death rune; don't spend the last when
    -- both diseases would expire before another likely blood rune restores.
    return not s.dying and s.diseaseGlyph and s.ownBP > 0 and s.ownFF > 0
        and s.r[1]+s.r[4] <= 1
        and math.min(s.ownBP,s.ownFF) <= math.min(10, s.nextBlood)+s.refresh
end
local function TwoRuneAllowed(s)
    return not SaveBloodForDiseases(s) or s.r[2]>0 and s.r[3]>0
end
local function DndPolicy(s, spec)
    if not GroundRange(s) or s.dying or (s.ttd and s.ttd<6) then return false end
    if aoeMode then return true end
    -- Single-target DnD is situational: only recommend while clearly
    -- outside melee and with a surplus of runes. Never infer boss movement.
    return spec=="UNHOLY" and RangedDndEnabled() and s.meleeRange==0
        and s.rangeAge>=0.6 and s.r[1]+s.r[2]+s.r[3]+s.r[4]>=5
end
local function DndCanPlan(s, horizon)
    if not aoeMode or not DndPolicy(s,"UNHOLY") or not SpellAllowed("Death and Decay",s)
        or SaveBloodForDiseases(s) then return false end
    local cd=CooldownLeft("Death and Decay")
    if cd<=s.gcd+0.05 and HasRunes(s.r,cost["Death and Decay"])
        and not CanUseSpellNow("Death and Decay",s) then return false end
    return cd<=horizon+0.05 and HasRunes(Forecast(s,horizon),cost["Death and Decay"])
end
local function ReserveDnd(s, key)
    -- If the full B/U/F combination will be ready shortly, avoid
    -- consuming a rune that would push DnD back an entire rune cooldown.
    -- Initial diseases and Pestilence are deliberately exempt.
    local c=cost[key]
    if not c or (key=="Howling Blast" and s.rime) then return false end
    local horizon=s.gcd+3
    if not DndCanPlan(s,horizon) then return false end
    local after=Forecast(s,horizon,c)
    return after ~= nil and not HasRunes(after,cost["Death and Decay"])
end
local function SoonRuneAction(s, spec, horizon, pairedOnly)
    if s.dying then return false end
    local r=Forecast(s,horizon)
    local function soon(key)
        local c=cost[key]
        local cd=CooldownLeft(key)
        return SpellAllowed(key,s) and cd<=horizon+0.05
            and HasRunes(r,c) and (not HasRunes(s.r,c) or cd>s.gcd+0.05)
            and not CanUseSpellNow(key,s)
    end
    if not pairedOnly then
        if not s.dying and s.diseaseGlyph and s.ownBP>0 and s.ownFF>0
            and math.min(s.ownBP,s.ownFF)<=s.refresh+horizon and soon("Pestilence") then return true end
        if s.ff<=s.refresh+horizon and soon("Icy Touch") then return true end
        if s.bp<=s.refresh+horizon and soon("Plague Strike") then return true end
        if aoeMode and s.ownBP>s.refresh and s.ownFF>s.refresh
            and s.now-(lastSpread[s.guid] or -100)>=12 and soon("Pestilence") then return true end
    end
    if spec~="FROST" and DndPolicy(s,spec) and not SaveBloodForDiseases(s) and soon("Death and Decay") then return true end
    if spec=="UNHOLY" then
        if soon(Knows("Scourge Strike") and "Scourge Strike" or "Death Strike") and TwoRuneAllowed(s) then return true end
    elseif spec=="FROST" then
        if (aoeMode or not s.melee) and soon("Howling Blast") then return true end
        if TwoRuneAllowed(s) and soon(s.annihilation>=3 and "Obliterate" or "Death Strike") then return true end
    elseif soon("Death Strike") then return true end
    if not pairedOnly and not SaveBloodForDiseases(s) then
        if soon(spec=="BLOOD" and Knows("Heart Strike") and "Heart Strike" or "Blood Strike") then return true end
    end
    return false
end
local function AoESpread(s)
    if not s.dying and aoeMode and s.ownBP > s.refresh and s.ownFF > s.refresh
        and s.now - (lastSpread[s.guid] or -100) >= 12 then
        return Pick("Pestilence", s, "spread diseases (AOE)")
    end
end
local function GetRotationSpell(s)
    -- At range we cannot spread diseases; start useful ground AOE
    -- instead of consuming the last Frost rune on Icy Touch first.
    if aoeMode and not s.melee and DndPolicy(s,"UNHOLY") and not SaveBloodForDiseases(s)
        and s.rp<s.maxRP-20 then
        local p=Pick("Death and Decay",s,"ranged AOE ground damage")
        if p then return p end
        if DndCanPlan(s,s.gcd+0.35) then
            rotationReason="wait: DnD nearly ready"; return nil
        end
    end
    local d = DiseasePriority(s, "UNHOLY")
    if d then return d end
    local canDump = true
    local complete = s.bp > 0 and s.ff > 0
    -- Spread first when close and both own diseases are active; DnD can
    -- still be placed from range or while Plague Strike is unavailable.
    local p=AoESpread(s)
    if p then return p end
    if canDump and s.rp >= s.maxRP-20 then
        p=Pick("Death Coil",s,"prevent RP overflow")
        if p then return p end
    end
    if DndPolicy(s,"UNHOLY") and not SaveBloodForDiseases(s) then
        p=Pick("Death and Decay",s,aoeMode and "AOE ground damage" or "ranged ground damage / surplus runes")
        if p then return p end
        if aoeMode and DndCanPlan(s,s.gcd+0.35) then
            rotationReason="wait: DnD nearly ready"; return nil
        end
    end
    if not complete and not s.dying and db and db.strictDiseases then
        if canDump then return Pick("Death Coil", s, "ranged filler while diseases unavailable") end
        return nil
    end
    if not s.dying and s.desolationTalent and s.desolation <= s.refresh and not SaveBloodForDiseases(s)
        and (s.r[1]>0 or s.r[4]>0) and not ReserveDnd(s,"Blood Strike") then
        p = Pick("Blood Strike", s, "maintain Desolation")
        if p then return p end
    end
    if not s.melee and canDump then
        p=Pick("Death Coil",s,"outside melee range"); if p then return p end
    end
    -- Large packs: spend a spare blood/death rune on Blood Boil before
    -- single-target paired strikes, retaining disease and DnD reservations.
    if aoeMode and AutoAOE.count>=5
        and (not s.desolationTalent or s.desolation>s.refresh)
        and not SaveBloodForDiseases(s) and not ReserveDnd(s,"Blood Boil") then
        p=Pick("Blood Boil",s,"large AOE priority (5+)"); if p then return p end
    end
    p = TwoRuneAllowed(s) and not ReserveDnd(s,"Scourge Strike")
        and Pick("Scourge Strike", s, "Frost + Unholy / Death runes")
    if p then return p end
    if not Knows("Scourge Strike") and not ReserveDnd(s,"Death Strike") then
        p = Pick("Death Strike", s, "levelling two-rune attack"); if p then return p end
    end
    if (s.r[1]>0 or (aoeMode and AutoAOE.count>=3 and s.r[4]>0)) and not SaveBloodForDiseases(s) then
        if not aoeMode and SoonRuneAction(s,"UNHOLY",s.gcd+0.35,true) then
            rotationReason="wait: paired strike nearly ready"; return nil
        end
        if not ReserveDnd(s,"Blood Strike") then
            if aoeMode and AutoAOE.count>=3 and (not s.desolationTalent or s.desolation>s.refresh) then
                p = Pick("Blood Boil", s, "AOE blood rune"); if p then return p end
            end
            p = Pick("Blood Strike", s, "blood rune / Reaping"); if p then return p end
        end
    end
    if canDump then
        if s.melee and SoonRuneAction(s,"UNHOLY",s.gcd+0.35,true) then
            rotationReason="wait: paired strike nearly ready"; return nil
        end
        return Pick("Death Coil", s, "runic power filler")
    end
end
-- Experimental Unholy AoE economy. ST and the other spec engines remain unchanged.
local function UnholyAOEActive()
    return aoeMode and AutoAOE.count>=2
end
local function AoERuneContext(s)
    if AutoAOE.count<3 or not s.ttd then return s end
    local q={}
    for k,v in pairs(s) do q[k]=v end
    -- TTD measures the current target only, not the remaining pack.
    q.ttd=nil; q.dying=false
    return q
end
local function AoETapContext(s)
    if s.r[1]+s.r[4]>0 or s.hp<0.35 or s.rp>s.maxRP-10
        or CooldownLeft("Blood Tap")>0.05 then return nil end
    -- Only activate when both original Blood slots are cooling down well
    -- beyond the planning window. Never predict a specific converted slot.
    local unavailable=0
    for _,rune in ipairs(s.pending) do
        if rune.slot and rune.slot<=2 and rune.left>s.gcd+3 then
            unavailable=unavailable+1
        end
    end
    if unavailable~=2 or not CanUseSpellNow("Blood Tap",s) then return nil end
    local q={}
    for k,v in pairs(s) do q[k]=v end
    q.r={s.r[1],s.r[2],s.r[3],s.r[4]+1}
    q.ready={}
    return q
end
local function GetUnholyAOESpell(s)
    local n=AutoAOE.count
    local q=AoERuneContext(s)
    local short=n==2 and s.dying -- only a conservative current-target hint
    local p
    if not s.melee and DndPolicy(q,"UNHOLY") and not SaveBloodForDiseases(q)
        and s.rp<s.maxRP-20 then
        p=Pick("Death and Decay",q,"AOE ranged ground damage")
        if p then return p end
    end
    p=DiseasePriority(s,"UNHOLY"); if p then return p end
    p=AoESpread(s); if p then return p end
    if s.rp>=s.maxRP-20 then
        p=Pick("Death Coil",s,"AOE prevent RP overflow"); if p then return p end
    end
    local tap=AoETapContext(q)
    if DndPolicy(q,"UNHOLY") and not SaveBloodForDiseases(q) then
        p=Pick("Death and Decay",q,"AOE ground damage"); if p then return p end
        if tap and SpellAllowed("Death and Decay",q)
            and CooldownLeft("Death and Decay")<=s.gcd+0.05
            and HasRunes(tap.r,cost["Death and Decay"]) then
            p=Pick("Blood Tap",s,"AOE unlock Death and Decay"); if p then return p end
        end
        if DndCanPlan(q,s.gcd+0.35) then
            rotationReason="wait: DnD nearly ready"; return nil
        end
    end
    if (s.bp==0 or s.ff==0) and not s.dying and db and db.strictDiseases then
        return Pick("Death Coil",s,"AOE filler while diseases unavailable")
    end
    local saveDisease=SaveBloodForDiseases(q)
    if not short and s.desolationTalent and s.desolation<=s.refresh
        and not saveDisease and not ReserveDnd(q,"Blood Strike") then
        p=Pick("Blood Strike",s,"AOE maintain Desolation"); if p then return p end
        -- If the sole missing resource is Blood, Tap can maintain the buff.
        if tap and s.melee and not ReserveDnd(tap,"Blood Strike")
            and SpellAllowed("Blood Strike",s) then
            p=Pick("Blood Tap",s,"AOE unlock Desolation"); if p then return p end
        end
    end
    if not s.melee then
        return Pick("Death Coil",s,"AOE outside melee range")
    end
    local canSpend=not saveDisease and not ReserveDnd(q,"Blood Boil")
    -- Cleave: spend a native Blood rune. At 3+ (or if the current
    -- cleave target is dying) favor immediate area damage over filler.
    if canSpend and (s.r[1]>0 or ((n>=3 or short) and s.r[4]>0)) then
        p=Pick("Blood Boil",s,n>=3 and "AOE Blood Boil priority (3+)" or "cleave Blood Boil")
        if p then return p end
    end
    if n>=3 and tap and not saveDisease and not ReserveDnd(tap,"Blood Boil")
        and SpellAllowed("Blood Boil",s) then
        p=Pick("Blood Tap",s,"AOE extra Blood Boil"); if p then return p end
    end
    if TwoRuneAllowed(q) and not ReserveDnd(q,"Scourge Strike") then
        p=Pick("Scourge Strike",s,"AOE spare Frost + Unholy / Death runes")
        if p then return p end
    end
    if not Knows("Scourge Strike") and not ReserveDnd(q,"Death Strike") then
        p=Pick("Death Strike",s,"AOE levelling filler"); if p then return p end
    end
    -- At two targets a spare Death rune can be used after the paired
    -- strike if no higher-priority action needs it.
    if canSpend then
        p=Pick("Blood Boil",s,"AOE spare Blood / Death rune"); if p then return p end
    end
    if tap and not saveDisease and not ReserveDnd(tap,"Blood Boil")
        and SpellAllowed("Blood Boil",s) then
        p=Pick("Blood Tap",s,"cleave extra Blood Boil"); if p then return p end
    end
    -- Do not stall an available RP dump just to wait for a filler pair.
    return Pick("Death Coil",s,"AOE runic power filler")
end
local function GetFrostSpell(s)
    local d = DiseasePriority(s, "FROST"); if d then return d end
    if (s.bp == 0 or s.ff == 0) and not s.dying and db and db.strictDiseases then
        local p
        if s.rime then p=Pick("Howling Blast", s, "free ranged filler"); if p then return p end end
        p=Pick("Frost Strike", s, "RP filler while diseases unavailable"); if p then return p end
        return Pick("Death Coil",s,"ranged filler while diseases unavailable")
    end
    local p = AoESpread(s); if p then return p end
    if aoeMode and (s.km or s.rime) then
        p=Pick("Howling Blast",s,"AOE proc"); if p then return p end
    end
    -- Killing Machine affects Frost Strike, Howling Blast and Icy Touch, not Obliterate.
    if s.km or s.rp >= s.maxRP-20 then
        p=Pick("Frost Strike",s,"Killing Machine / RP overflow"); if p then return p end
    end
    if s.rime then
        p=Pick("Howling Blast",s,"Rime free cast"); if p then return p end
    end
    if aoeMode then
        p=Pick("Howling Blast",s,"AOE damage"); if p then return p end
    end
    if TwoRuneAllowed(s) and (s.annihilation >= 3 or s.bp == 0 and s.ff == 0) then
        p=Pick("Obliterate",s,"two-rune attack"); if p then return p end
    elseif TwoRuneAllowed(s) then
        p=Pick("Death Strike",s,"preserve diseases without Annihilation"); if p then return p end
    end
    if s.r[1]>0 and not SaveBloodForDiseases(s) then
        p=Pick("Blood Strike",s,"blood rune conversion"); if p then return p end
    end
    p=Pick("Frost Strike",s,"runic power filler"); if p then return p end
    if s.km and not s.melee then
        p=Pick("Howling Blast",s,"ranged Killing Machine"); if p then return p end
    end
    return Pick("Death Coil",s,"ranged runic power filler")
end
local function GetBloodSpell(s)
    -- Retains the original Blood tank / survival bias, not a dedicated Blood DPS sim.
    local p
    if s.hp < 0.70 and s.bp>0 and s.ff>0 then
        p=Pick("Death Strike",s,"low health / self-heal"); if p then return p end
    end
    local d=DiseasePriority(s,"BLOOD"); if d then return d end
    if s.hp < 0.70 then
        p=Pick("Death Strike",s,"low health / self-heal"); if p then return p end
    end
    if (s.bp == 0 or s.ff == 0) and not s.dying and db and db.strictDiseases then
        return Pick("Death Coil",s,"ranged filler while diseases unavailable")
    end
    p=AoESpread(s); if p then return p end
    if s.rp >= s.maxRP-20 then
        p=Pick("Rune Strike",s,"RP overflow / threat"); if p then return p end
        p=Pick("Death Coil",s,"RP overflow"); if p then return p end
    end
    if aoeMode and DndPolicy(s,"BLOOD") and not SaveBloodForDiseases(s) then
        p=Pick("Death and Decay",s,"AOE threat"); if p then return p end
    end
    p=Pick("Death Strike",s,"heal / two-rune attack"); if p then return p end
    if not SaveBloodForDiseases(s) then
        p=Pick("Heart Strike",s,"blood / death rune attack"); if p then return p end
        p=Pick("Blood Strike",s,"blood rune filler"); if p then return p end
    end
    p=Pick("Rune Strike",s,"reactive threat"); if p then return p end
    return Pick("Death Coil",s,"runic power filler")
end
local function ChooseRotation(s,spec)
    if MagicOpportunity(s) and spec~="BLOOD" then
        local p=Pick("Anti-Magic Shell",s,"known repeated raid magic / optional AMS")
        if p then return p end
    end
    local chosen
    if spec=="FROST" then chosen=GetFrostSpell(s)
    elseif spec=="BLOOD" then chosen=GetBloodSpell(s)
    elseif UnholyAOEActive() then chosen=GetUnholyAOESpell(s)
    else chosen=GetRotationSpell(s) end
    if chosen then return chosen end
    if rotationReason:match("^wait:") then return nil end
    if not s.melee then
        if spec=="FROST" and s.r[2]>=2 and s.r[3]>=2 and not SaveBloodForDiseases(s) then
            local p=Pick("Howling Blast",s,"ranged filler / capped rune pairs")
            if p then return p end
        end
        if s.r[3]>=2 and not (spec=="UNHOLY" and ReserveDnd(s,"Icy Touch")) then
            local p=Pick("Icy Touch",s,"ranged filler / capped Frost runes")
            if p then return p end
        end
    end
    if s.rp<=s.maxRP-10 then
        if SoonRuneAction(s,spec,s.gcd+s.actionGCD+0.10,false) then
            rotationReason="wait: rune ability soon (avoid wasting GCD)"
            return nil
        end
        return Pick("Horn of Winter",s,"idle GCD / generate 10 RP")
    end
end
local function GetCurrentSpecSpell()
    lastState = nil
    if not HasValidAttackableTarget() then
        ClearRecommendation(); rangeContext={}; healthHistory={}; rotationReason="no target"; return nil
    end
    if holdMode then ClearRecommendation(); rotationReason="manual hold"; return nil end
    if TargetBlocked() or (reflectedUntil[UnitGUID("target")] or 0)>GetTime() then
        ClearRecommendation(); rangeContext={}; healthHistory={}; rotationReason="known immunity / reflection"; return nil
    end
    local s=BuildState(); lastState=s; rotationReason="wait for usable resources"
    local spec=GetActiveDkSpec()
    local chosen=ChooseRotation(s,spec)
    local old=stableSelection
    if old and old.key~=chosen and StabilizeMs()>0 and s.now-old.since < StabilizeMs()/1000
        and old.guid==s.guid and old.spec==spec and old.aoe==aoeMode and old.ams==amsMode
        and old.meleeRange==s.meleeRange and old.icyRange==s.icyRange and old.coilRange==s.coilRange
        and CanUseSpellNow(old.key,s)
        and (old.key~="Death and Decay" or DndPolicy(spec=="UNHOLY" and UnholyAOEActive() and AoERuneContext(s) or s,spec))
        and (old.key~="Anti-Magic Shell" or MagicOpportunity(s))
        and (old.key~="Horn of Winter" or s.rp<=s.maxRP-10)
        and (old.key~="Blood Boil" or (spec=="UNHOLY" and UnholyAOEActive())
            or (spec~="UNHOLY" and aoeMode and AutoAOE.count>=3))
        and (old.key~="Blood Tap" or (spec=="UNHOLY" and UnholyAOEActive()
            and AoETapContext(AoERuneContext(s))~=nil))
        and (spec~="UNHOLY" or not ReserveDnd(UnholyAOEActive() and AoERuneContext(s) or s,old.key)
            or old.key=="Pestilence" or old.key=="Icy Touch" or old.key=="Plague Strike")
        then
        rotationReason=old.reason.." (stable)"
        return old.key
    end
    if not chosen then ClearRecommendation(); return nil end
    if s.now<castRefreshUntil then ClearRecommendation(); return chosen end
    if not old or old.key~=chosen or old.guid~=s.guid or old.spec~=spec or old.aoe~=aoeMode
        or old.ams~=amsMode or old.meleeRange~=s.meleeRange or old.icyRange~=s.icyRange
        or old.coilRange~=s.coilRange then
        stableSelection={key=chosen,since=s.now,reason=rotationReason,guid=s.guid,spec=spec,
            aoe=aoeMode,ams=amsMode,meleeRange=s.meleeRange,icyRange=s.icyRange,coilRange=s.coilRange}
    else
        stableSelection.reason=rotationReason
    end
    return chosen
end
-- End adaptive rotation engine.

-- Temporary, bounded, local-only diagnostic. No selection policy changes.
local TRACE_ENABLED = false
local function TraceAppend(row)
    if type(NanaNDKTraceDB)~="table" or NanaNDKTraceDB.schema~=3 then
        NanaNDKTraceDB={schema=3, head=0, entries={}}
    end
    local log=NanaNDKTraceDB
    log.head=log.head%3000+1
    row.t=GetTime()
    log.entries[log.head]=row
end
local TraceDecision
do
    local lastTime,lastKey=-100,""
    TraceDecision=function(chosen)
        local now=GetTime()
        local key=tostring(chosen)..":"..rotationReason..":"..tostring(AutoAOE.count)..":"..tostring(aoeMode)
        if key==lastKey and now-lastTime<0.25 then return end
        lastTime,lastKey=now,key
        local row={kind="decision",mode=aoeMode and "AoE" or "ST",count=AutoAOE.count,
            spec=GetActiveDkSpec(),chosen=chosen or "none",reason=rotationReason}
        local s=lastState
        if s then
            -- Isolate the per-state spell cache from diagnostic eligibility checks.
            local q={}; for k,v in pairs(s) do q[k]=v end; q.ready={}
            row.blood=s.r[1]; row.unholy=s.r[2]; row.frost=s.r[3]; row.death=s.r[4]
            row.rp=s.rp; row.maxRP=s.maxRP; row.gcd=s.gcd
            row.bp=s.ownBP; row.ff=s.ownFF; row.refresh=s.refresh
            row.desolation=s.desolation; row.desolationTalent=s.desolationTalent
            row.ttd=s.ttd; row.melee=s.melee; row.dying=s.dying and true or false
            row.dndCD=CooldownLeft("Death and Decay")
            local plan=GetActiveDkSpec()=="UNHOLY" and UnholyAOEActive() and AoERuneContext(q) or q
            row.reserveDnD=ReserveDnd(plan,"Blood Boil")
            row.bloodTapReady=IsSpellReady("Blood Tap")
            row.reserveDisease=SaveBloodForDiseases(q)
            row.bbKnown=Knows("Blood Boil"); row.bbReady=IsSpellReady("Blood Boil")
            row.bbUsable=CanUseSpellNow("Blood Boil",q)
        end
        TraceAppend(row)
    end
end

local function HideBloodAlerts()
    dsAlertGroup:Hide()
    for _, f in ipairs(bloodIconSlots) do
        f:Hide()
    end
    bloodAlertBar:Hide()
end

local function UpdateBloodInlineAlerts()
    HideBloodAlerts()
    if not db or not IsBloodActive() or not db.bloodAlertsMaster or not IsInCombatNow() then
        return false
    end
    local hpRatio = (UnitHealth("player") or 0) / (UnitHealthMax("player") or 1)
    local showDs = (hpRatio < 0.70) and HasValidAttackableTarget() and not TargetBlocked()
        and CanUseSpellNow("Death Strike", BuildState())
    local iconSpells = {}
    for _, spellName in ipairs(BLOOD_ICON_SPELLS) do
        if CanUseSpellNow(spellName) then
            iconSpells[#iconSpells + 1] = spellName
        end
    end
    if not showDs and #iconSpells == 0 then
        return false
    end
    local gap, totalWidth, dsWidth = 8, 0, 0
    if showDs then
        dsIconTex:SetTexture(GetSpellTexture(SpellName("Death Strike")))
        dsPreText:ClearAllPoints()
        dsPreText:SetPoint("LEFT", dsAlertGroup, "LEFT", 0, 0)
        dsIconFrame:ClearAllPoints()
        dsIconFrame:SetPoint("LEFT", dsPreText, "RIGHT", 6, 0)
        dsPostText:ClearAllPoints()
        dsPostText:SetPoint("LEFT", dsIconFrame, "RIGHT", 6, 0)
        dsWidth = dsPreText:GetStringWidth() + 6 + 30 + 6 + dsPostText:GetStringWidth()
        dsAlertGroup:SetWidth(dsWidth)
        dsAlertGroup:Show()
        totalWidth = totalWidth + dsWidth
    end
    if #iconSpells > 0 then
        totalWidth = totalWidth + (totalWidth > 0 and gap or 0) + (#iconSpells * 30) + ((#iconSpells - 1) * gap)
    end
    bloodAlertBar:SetWidth(math.max(totalWidth, 10))
    bloodAlertBar:Show()
    local cursorX = 0
    if showDs then
        dsAlertGroup:ClearAllPoints()
        dsAlertGroup:SetPoint("LEFT", bloodAlertBar, "LEFT", cursorX, 0)
        cursorX = cursorX + dsWidth + gap
    end
    for i, spellName in ipairs(iconSpells) do
        local slot = GetOrCreateBloodIconSlot(i)
        slot.tex:SetTexture(GetSpellTexture(SpellName(spellName)))
        slot:ClearAllPoints()
        slot:SetPoint("LEFT", bloodAlertBar, "LEFT", cursorX, 0)
        slot:Show()
        cursorX = cursorX + 30 + gap
    end
    return true
end

local function RefreshAlerts(allowRotationMove, allowBloodMove, allowBossMove)
    if not db then
        return
    end

    local oldCount = AutoAOE.count
    local mode, count = AutoAOE:Evaluate(GetTime(), UnitGUID("target"), IsInCombatNow())
    local spec=GetActiveDkSpec()
    if mode~=aoeMode or (spec~="UNHOLY" and (oldCount>=3)~=(count>=3))
        or (spec=="UNHOLY" and (oldCount>=2)~=(count>=2)) then ClearRecommendation() end
    aoeMode=mode
    local modeText = aoeMode and ("|cffff5733AoE ("..count..")|r") or "|cff65d897ST|r"
    if rotationModeLabel:GetText() ~= modeText then rotationModeLabel:SetText(modeText) end
    if combatPanel and combatPanel.SyncAoE then combatPanel.SyncAoE() end
    ApplyFramePositions(allowRotationMove, allowBloodMove, allowBossMove)
    UpdateBossMoveFrame()

    local rotUnlocked = IsRotationUnlocked()

    if rotUnlocked then
        if not spellIcon:GetTexture() then
            spellIcon:SetTexture(GetSpellTexture(SpellName("Scourge Strike")))
        end
        spellIcon:Show()
        rotationFrame:Show()
    end

    if not IsInCombatNow() then ClearRecommendation(); rangeContext={} end
    if not rotUnlocked and not IsInCombatNow() then
        HideBloodAlerts()
        bloodAlertFrame:Hide()
        rotationFrame:Hide()
        return
    end

    local nextSpell = IsInCombatNow() and GetCurrentSpecSpell() or nil
    if TRACE_ENABLED and IsInCombatNow() then pcall(TraceDecision,nextSpell) end

    if IsBloodActive() and UpdateBloodInlineAlerts() then
        bloodAlertFrame:Show()
    else
        HideBloodAlerts(); bloodAlertFrame:Hide()
    end

    if not rotUnlocked then
        local iconTexture = nextSpell and GetSpellTexture(SpellName(nextSpell))
        if iconTexture then
            if spellIcon:GetTexture() ~= iconTexture then spellIcon:SetTexture(iconTexture) end
            spellIcon:Show()
            rotationFrame:Show()
        else
            rotationFrame:Hide()
        end
    end
end

-- Both the graphical controls and legacy slash commands use these setters.
local function SyncCombatControls()
    if combatPanel and combatPanel.SyncControls then combatPanel.SyncControls() end
end

local function SetCombatModes(aoe, ams, hold)
    if aoe == false then AutoAOE:Reset(); aoeMode=false; lastSpread={} end
    if ams ~= nil and ams ~= amsMode then
        amsMode = ams
        magicTicks = {}
    end
    if hold ~= nil then holdMode = hold end
    ClearRecommendation()
    SyncCombatControls()
    RefreshAlerts()
end

local function OpenOptionsCategory(panel)
    -- Original Wrath Interface Options can require a second call.
    if panel then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)
    end
end

local function CreateCombatUI()
    local panel = CreateFrame("Frame", "NananUdkCombatPanel", UIParent)
    panel.name = "Combat"
    panel.parent = "NanaNDK"
    combatPanel = panel

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 14, -10)
    title:SetText("NanaNDK - Combat")
    local back = CreateFrame("Button", "NananUdkCombatBack", panel, "UIPanelButtonTemplate")
    back:SetPoint("TOPRIGHT", -14, -10)
    back:SetSize(90, 22)
    back:SetText("Settings")
    back:SetScript("OnClick", function() OpenOptionsCategory(optionsPanel) end)

    local function Checkbox(name, label, y, get, set)
        local cb = CreateFrame("CheckButton", name, panel, "InterfaceOptionsCheckButtonTemplate")
        cb:SetPoint("TOPLEFT", 14, y)
        _G[name .. "Text"]:SetText(label)
        cb:SetHitRectInsets(0, -((_G[name .. "Text"]:GetStringWidth() or 120) + 8), 0, 0)
        cb:SetScript("OnClick", function(self)
            local checked = self:GetChecked()
            set(checked == true or checked == 1)
        end)
        cb.Sync = function(self) self:SetChecked(get() and true or false) end
        return cb
    end

    local aoeStatus=panel:CreateFontString(nil,"ARTWORK","GameFontNormal")
    aoeStatus:SetPoint("TOPLEFT",18,-44)
    panel.SyncAoE=function()
        local status=aoeMode and "|cff70e6a1AOE|r" or "|cffb3d4ffSingle Target|r"
        aoeStatus:SetText("Automatic rotation: "..status.." ("..AutoAOE.count.." detected)")
    end
    local cbAms = Checkbox("NananUdkCbAms", "Suggest Anti-Magic Shell (DPS)", -68,
        function() return amsMode end, function(v) SetCombatModes(nil,v,nil) end)
    local cbHold = Checkbox("NananUdkCbHold", "Pause rotation recommendations", -96,
        function() return holdMode end, function(v) SetCombatModes(nil,nil,v) end)

    local cbRangedDnd = Checkbox("NananUdkCbRangedDnd", "Ranged Death and Decay (Unholy single target)", -124,
        RangedDndEnabled, function(v)
            db.rangedDnd=v; ClearRecommendation(); RefreshAlerts()
        end)
    local stability=CreateFrame("Slider","NananUdkStability",panel,"OptionsSliderTemplate")
    stability:SetPoint("TOPLEFT", 18, -165)
    stability:SetWidth(215)
    stability:SetMinMaxValues(0,1000)
    stability:SetValueStep(100)
    _G["NananUdkStabilityLow"]:SetText("Off")
    _G["NananUdkStabilityHigh"]:SetText("1000 ms")
    local syncing=false
    local function StabilityText()
        _G["NananUdkStabilityText"]:SetText("Recommendation stability: "..StabilizeMs().." ms")
    end
    stability:SetScript("OnValueChanged",function(_,value)
        if not syncing then
            db.stabilizeMs=math.max(0,math.min(1000,math.floor(value/100+0.5)*100))
            ClearRecommendation()
            StabilityText()
            RefreshAlerts()
        end
    end)
    local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", 18, -195)
    hint:SetWidth(350)
    hint:SetJustifyH("LEFT")
    hint:SetText("AOE switches automatically after disease spread. AMS / Pause: session only. Ground placement is manual.")

    local reset = CreateFrame("Button", "NananUdkCombatReset", panel, "UIPanelButtonTemplate")
    reset:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -8)
    reset:SetSize(135, 22)
    reset:SetText("Reset combat modes")
    local function ResetCombat()
        db.rangedDnd=DEFAULTS.rangedDnd
        db.stabilizeMs=DEFAULTS.stabilizeMs
        SetCombatModes(false,false,false)
    end
    reset:SetScript("OnClick", ResetCombat)


    panel.SyncControls = function()
        panel.SyncAoE()
        cbAms:Sync()
        cbHold:Sync()
        cbRangedDnd:Sync()
        if IsUnholyActive() then cbRangedDnd:Enable(); cbRangedDnd:SetAlpha(1)
        else cbRangedDnd:Disable(); cbRangedDnd:SetAlpha(0.5) end
        syncing=true
        stability:SetValue(StabilizeMs())
        StabilityText()
        syncing=false
        if IsBloodActive() then
            cbAms:Disable()
            cbAms:SetAlpha(0.5)
            _G["NananUdkCbAmsText"]:SetText("Suggest AMS (Unholy / Frost only)")
        else
            cbAms:Enable()
            cbAms:SetAlpha(1)
            _G["NananUdkCbAmsText"]:SetText("Suggest Anti-Magic Shell (DPS)")
        end
    end
    panel:SetScript("OnShow", function()
        local width = panel:GetWidth()
        if width and width > 100 then
            hint:SetWidth(width - 32)
        end
        panel.SyncControls()
    end)
    panel.default = ResetCombat
    -- Existing SavedVariables DB; combat toggles remain session-local.
    InterfaceOptions_AddCategory(panel)
    panel.SyncControls()
end

-- Allow dragging frames when unlocked in settings
bossMoveFrame:SetScript("OnDragStart", function(self)
    if IsBossMoveUnlocked() then
        self:StartMoving()
    end
end)

bossMoveFrame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if not db or not IsBossMoveUnlocked() then
        return
    end
    local uiScale = UIParent:GetEffectiveScale()
    local frameScale = self:GetEffectiveScale()
    local cx, cy = self:GetCenter()
    local px, py = UIParent:GetCenter()
    if cx and cy and px and py then
        db.bossMoveX = math.floor(((cx * frameScale) - (px * uiScale)) / uiScale + 0.5)
        db.bossMoveY = math.floor(((cy * frameScale) - (py * uiScale)) / uiScale + 0.5)
        ApplyFramePositions(false, false, true)
    end
end)

rotationFrame:SetScript("OnDragStart", function(self)
    if IsRotationUnlocked() then
        self:StartMoving()
    end
end)

rotationFrame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if not db or not IsRotationUnlocked() then
        return
    end
    local uiScale = UIParent:GetEffectiveScale()
    local frameScale = self:GetEffectiveScale()
    local cx, cy = self:GetCenter()
    local px, py = UIParent:GetCenter()
    if cx and cy and px and py then
        db.rotX = math.floor(((cx * frameScale) - (px * uiScale)) / uiScale + 0.5)
        db.rotY = math.floor(((cy * frameScale) - (py * uiScale)) / uiScale + 0.5)
        ApplyFramePositions(true, false, false)
        if optionsPanel and optionsPanel.SyncControls then
            optionsPanel.SyncControls()
        end
    end
end)

-- Settings panel in Interface -> AddOns
local function CreateOptionsUI()
    local panel = CreateFrame("Frame", "NananUdkOptionsPanel", UIParent)
    panel.name = "NanaNDK"
    optionsPanel = panel

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 14, -10)
    title:SetText("NanaNDK")

    local combatButton = CreateFrame("Button", "NananUdkCombatButton", panel, "UIPanelButtonTemplate")
    combatButton:SetPoint("TOPRIGHT", -14, -10)
    combatButton:SetSize(112, 22)
    combatButton:SetText("Combat options")
    combatButton:SetScript("OnClick", function() OpenOptionsCategory(combatPanel) end)

    local function MakeCheckbox(name, labelText, anchorTo, yOffset, getFn, setFn)
        local cb = CreateFrame("CheckButton", name, panel, "InterfaceOptionsCheckButtonTemplate")
        cb:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, yOffset)
        _G[name .. "Text"]:SetText(labelText)
        cb:SetHitRectInsets(0, -((_G[name .. "Text"]:GetStringWidth() or 100) + 8), 0, 0)
        cb:SetScript("OnClick", function(self)
            local checked=self:GetChecked()
            setFn(checked==true or checked==1)
            ClearRecommendation()
            if panel.SyncControls then
                panel.SyncControls()
            end
            RefreshAlerts()
        end)
        cb.Sync = function(self)
            self:SetChecked(getFn() and true or false)
        end
        return cb
    end

    local function MakeSlider(name, labelText, minVal, maxVal, stepVal, anchorTo, yOffset, getFn, setFn, isEnabledFn, onMoveFn)
        local s = CreateFrame("Slider", name, panel, "OptionsSliderTemplate")
        s:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, yOffset)
        s:SetWidth(155)
        s:SetMinMaxValues(minVal, maxVal)
        s:SetValueStep(stepVal)
        _G[name .. "Low"]:SetText(tostring(minVal))
        _G[name .. "High"]:SetText(tostring(maxVal))
        local updating = false
        s:SetScript("OnValueChanged", function(self, value)
            if isEnabledFn and not isEnabledFn() then
                return
            end
            local rounded = math.floor(value / stepVal + 0.5) * stepVal
            _G[name .. "Text"]:SetText(labelText .. ": " .. tostring(rounded))
            if not updating then
                setFn(rounded)
                if onMoveFn then
                    onMoveFn()
                end
            end
        end)
        s.Sync = function(self)
            updating = true
            local v = getFn()
            self:SetValue(v)
            _G[name .. "Text"]:SetText(labelText .. ": " .. tostring(v))
            local enabled = isEnabledFn and (isEnabledFn() and true or false) or true
            if enabled then
                self:Enable()
                self:SetAlpha(1)
            else
                self:Disable()
                self:SetAlpha(0.5)
            end
            updating = false
        end
        return s
    end

    local specLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    specLabel:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
    specLabel:SetText("Spec Rotation:")

    local specModes, prevSpecBtn = {
        { key = "UNHOLY", text = "Unholy" },
        { key = "BLOOD", text = "Blood" },
        { key = "FROST", text = "Frost" },
        { key = "AUTO", text = "Auto" },
    }, nil

    for i, item in ipairs(specModes) do
        local btn = CreateFrame("Button", "NananUdkSpecBtn" .. item.key, panel, "UIPanelButtonTemplate")
        if i == 1 then
            btn:SetPoint("TOPLEFT", specLabel, "BOTTOMLEFT", 0, -3)
        else
            btn:SetPoint("LEFT", prevSpecBtn, "RIGHT", 4, 0)
        end
        btn:SetSize(52, 18)
        btn:SetText(item.text)
        btn:SetScript("OnClick", function()
            db.specMode = item.key
            if panel.SyncControls then
                panel.SyncControls()
            end
            RefreshAlerts()
        end)
        prevSpecBtn = btn
    end

    local cbStrict = MakeCheckbox(
        "NananUdkCbStrictDiseases",
        "Do not skip missing diseases",
        _G["NananUdkSpecBtnUNHOLY"], -5,
        function() return db.strictDiseases end,
        function(v) db.strictDiseases = v end
    )

    local cbOwn = MakeCheckbox(
        "NananUdkCbOwnDiseases",
        "Only track your own diseases",
        cbStrict, -3,
        function() return db.ownDiseasesOnly end,
        function(v) db.ownDiseasesOnly = v end
    )

    local cbBossMove = MakeCheckbox(
        "NananUdkCbBossMove",
        "Raid move-away warning",
        cbOwn, -3,
        function() return db.bossMoveWarningEnabled end,
        function(v) if not IsBloodActive() then db.bossMoveWarningEnabled = v end end
    )

    local cbUnlockBossMove = CreateFrame("CheckButton", "NananUdkCbUnlockBossMove", panel, "InterfaceOptionsCheckButtonTemplate")
    cbUnlockBossMove:SetPoint("LEFT", _G["NananUdkCbBossMoveText"], "RIGHT", 14, 0)
    _G["NananUdkCbUnlockBossMoveText"]:SetText("Unlock frame")
    cbUnlockBossMove:SetHitRectInsets(0, -((_G["NananUdkCbUnlockBossMoveText"]:GetStringWidth() or 80) + 8), 0, 0)
    cbUnlockBossMove:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        if not IsBloodActive() then
            db.unlockBossMove = checked
        end
        if panel.SyncControls then
            panel.SyncControls()
        end
        RefreshAlerts(false, false, true)
    end)
    cbUnlockBossMove.Sync = function(self)
        self:SetChecked(db and not IsBloodActive() and db.unlockBossMove and true or false)
    end

    local cbBossMoveSound = CreateFrame("CheckButton", "NananUdkCbBossMoveSound", panel, "InterfaceOptionsCheckButtonTemplate")
    cbBossMoveSound:SetPoint("LEFT", _G["NananUdkCbUnlockBossMoveText"], "RIGHT", 14, 0)
    _G["NananUdkCbBossMoveSoundText"]:SetText("Sound alert")
    cbBossMoveSound:SetHitRectInsets(0, -((_G["NananUdkCbBossMoveSoundText"]:GetStringWidth() or 80) + 8), 0, 0)
    cbBossMoveSound:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        if not IsBloodActive() then
            db.bossMoveSoundEnabled = checked
            if checked and db.bossMoveWarningEnabled ~= false then
                PlaySoundFile(BOSS_ALERT_SOUND)
            end
        end
        if panel.SyncControls then
            panel.SyncControls()
        end
        RefreshAlerts()
    end)
    cbBossMoveSound.Sync = function(self)
        self:SetChecked(db and db.bossMoveSoundEnabled and true or false)
    end

    local resetBtn = CreateFrame("Button", "NananUdkResetBtn", panel, "UIPanelButtonTemplate")
    resetBtn:SetPoint("TOPLEFT", cbBossMove, "BOTTOMLEFT", 0, -5)
    resetBtn:SetSize(135, 20)
    resetBtn:SetText("Reset Defaults")
    resetBtn:SetScript("OnClick", function()
        for k, v in pairs(DEFAULTS) do
            db[k] = v
        end
        SetCombatModes(false,false,false)
        panel.SyncControls()
        RefreshAlerts(true, true, true)
    end)

    local cbUnlock = MakeCheckbox(
        "NananUdkCbUnlockIcon",
        "Unlock spell rotation",
        resetBtn, -6,
        function() return db.unlockIcon end,
        function(v)
            db.unlockIcon = v
            if panel.SyncControls then
                panel.SyncControls()
            end
        end
    )

    local slRotX = MakeSlider(
        "NananUdkSlRotX",
        "Rotation Icon X",
        -600, 600, 1,
        cbUnlock, -18,
        function() return db.rotX end,
        function(v)
            if IsRotationUnlocked() then
                db.rotX = v
            end
        end,
        IsRotationUnlocked,
        function() RefreshAlerts(true, false, false) end
    )

    local slRotY = MakeSlider(
        "NananUdkSlRotY",
        "Rotation Icon Y",
        -450, 450, 1,
        slRotX, -22,
        function() return db.rotY end,
        function(v)
            if IsRotationUnlocked() then
                db.rotY = v
            end
        end,
        IsRotationUnlocked,
        function() RefreshAlerts(true, false, false) end
    )

    local cbBloodMaster = MakeCheckbox(
        "NananUdkCbBloodMaster",
        "Enable Alerts DS-RT-VP-BS-IF-AMS",
        slRotY, -22,
        function() return db.bloodAlertsMaster end,
        function(v) db.bloodAlertsMaster = v end
    )

    panel.SyncControls = function()
        local currentMode = (db and db.specMode) or "UNHOLY"
        for _, item in ipairs(specModes) do
            local btn = _G["NananUdkSpecBtn" .. item.key]
            if btn then
                btn:SetText(item.key == currentMode and ("[" .. item.text .. "]") or item.text)
            end
        end

        local bloodActive = IsBloodActive()

        cbStrict:Sync()
        cbOwn:Sync()
        SyncCombatControls()

        cbBossMove:Sync()
        cbUnlockBossMove:Sync()
        cbBossMoveSound:Sync()
        if bloodActive then
            cbBossMove:Disable()
            cbBossMove:SetAlpha(0.4)
            cbBossMove:Hide()

            cbUnlockBossMove:Disable()
            cbUnlockBossMove:SetAlpha(0.4)
            cbUnlockBossMove:Hide()

            cbBossMoveSound:Disable()
            cbBossMoveSound:SetAlpha(0.4)
            cbBossMoveSound:Hide()

            resetBtn:ClearAllPoints()
            resetBtn:SetPoint("TOPLEFT", cbOwn, "BOTTOMLEFT", 0, -5)
        else
            cbBossMove:Show()
            cbBossMove:Enable()
            cbBossMove:SetAlpha(1)
            cbBossMove:ClearAllPoints()
            cbBossMove:SetPoint("TOPLEFT", cbOwn, "BOTTOMLEFT", 0, -3)

            cbUnlockBossMove:Show()
            cbUnlockBossMove:Enable()
            cbUnlockBossMove:SetAlpha(1)
            cbUnlockBossMove:ClearAllPoints()
            cbUnlockBossMove:SetPoint("LEFT", _G["NananUdkCbBossMoveText"], "RIGHT", 14, 0)

            cbBossMoveSound:Show()
            cbBossMoveSound:ClearAllPoints()
            cbBossMoveSound:SetPoint("LEFT", _G["NananUdkCbUnlockBossMoveText"], "RIGHT", 14, 0)
            if db and db.bossMoveWarningEnabled == false then
                cbBossMoveSound:Disable()
                cbBossMoveSound:SetAlpha(0.5)
            else
                cbBossMoveSound:Enable()
                cbBossMoveSound:SetAlpha(1)
            end

            resetBtn:ClearAllPoints()
            resetBtn:SetPoint("TOPLEFT", cbBossMove, "BOTTOMLEFT", 0, -5)
        end

        cbUnlock:Sync()
        _G["NananUdkCbUnlockIconText"]:SetText("Unlock spell rotation")
        cbUnlock:ClearAllPoints()
        cbUnlock:SetPoint("TOPLEFT", resetBtn, "BOTTOMLEFT", 0, -6)

        slRotX:ClearAllPoints()
        slRotX:SetPoint("TOPLEFT", cbUnlock, "BOTTOMLEFT", 0, -18)
        slRotX:Sync()

        slRotY:ClearAllPoints()
        slRotY:SetPoint("TOPLEFT", slRotX, "BOTTOMLEFT", 0, -22)
        slRotY:Sync()

        cbBloodMaster:Sync()
        cbBloodMaster:ClearAllPoints()
        cbBloodMaster:SetPoint("TOPLEFT", slRotY, "BOTTOMLEFT", 0, -22)
        if bloodActive then
            cbBloodMaster:Show()
            cbBloodMaster:Enable()
            cbBloodMaster:SetAlpha(1)
        else
            cbBloodMaster:Disable()
            cbBloodMaster:SetAlpha(0.4)
            cbBloodMaster:Hide()
        end
    end

    panel.okay = function()
        RefreshAlerts()
    end

    panel.default = function()
        for k, v in pairs(DEFAULTS) do
            db[k] = v
        end
        SetCombatModes(false,false,false)
        panel.SyncControls()
        RefreshAlerts(true, true, true)
    end

    panel:SetScript("OnShow", function()
        panel.SyncControls()
    end)

    InterfaceOptions_AddCategory(panel)
    CreateCombatUI()
end

SLASH_NANANUDKCONFIG1 = "/nanan"
SlashCmdList["NANANUDKCONFIG"] = function(msg)
    msg = string.lower(msg or ""):match("^%s*(.-)%s*$")
    if msg == "ams" then
        SetCombatModes(nil,not amsMode,nil)
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[NanaNDK]|r Optional AMS: " .. (amsMode and "ON" or "OFF"))
        return
    elseif msg == "hold" or msg == "resume" then
        SetCombatModes(nil,nil,msg == "hold")
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[NanaNDK]|r " .. (holdMode and "Recommendations paused" or "Recommendations resumed"))
        return
    end
    if msg == "aoe" or msg == "st" then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[NanaNDK]|r Automatic rotation: " .. (aoeMode and "AOE" or "Single Target"))
        return
    end
    OpenOptionsCategory(optionsPanel)
end

local elapsedSinceCheck = 0
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("UNIT_AURA")
eventFrame:RegisterEvent("UNIT_POWER")
eventFrame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
eventFrame:RegisterEvent("UNIT_SPELLCAST_START")
eventFrame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
eventFrame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
eventFrame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
-- Older 3.3.5 builds differ in which optional events are exposed.
-- Periodic refresh remains the fallback.
for _, name in ipairs({"RUNE_POWER_UPDATE", "RUNE_TYPE_UPDATE", "UNIT_RUNIC_POWER",
    "SPELLS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED",
    "CHARACTER_POINTS_CHANGED", "GLYPH_ADDED", "GLYPH_REMOVED", "GLYPH_UPDATED"}) do
    pcall(eventFrame.RegisterEvent, eventFrame, name)
end

eventFrame:SetScript("OnEvent", function(_, event, arg1, arg2, ...)
    if event == "ADDON_LOADED" and arg1 ~= ADDON_NAME then return end
    if event ~= "ADDON_LOADED" and not db then return end
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        NananUdkDB = NananUdkDB or {}
        db = NananUdkDB
        for k, v in pairs(DEFAULTS) do
            if db[k] == nil then
                db[k] = v
            end
        end
        CreateOptionsUI()
        ApplyFramePositions(true, true, true)
    elseif event == "PLAYER_TARGET_CHANGED" then
        ClearRecommendation(); rangeContext={}; healthHistory={}; castRefreshUntil=0
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if arg1~="player" then return end
        -- A real player cast ends the hold; rune/cooldown events then
        -- refresh the recommendation if game state arrives separately.
        PlayerCastFinished()
    elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
        if IsBossUnit(arg1) and DANGER_BOSS_SPELLS[arg2] then
            TriggerBossMoveWarning(arg2)
        end
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        -- 3.3.5a: timestamp, event, sourceGUID/name/flags,
        -- destGUID/name/flags, spellID/name/school, then event payload.
        local sourceGUID, sourceName, sourceFlags, destGUID, _, _, spellID, spellName, _, missType = ...
        local subEvent = arg2
        AutoAOE:Event(GetTime(), subEvent, sourceGUID, destGUID, spellID, UnitGUID("player"), UnitGUID("target"))
        if TRACE_ENABLED and subEvent=="SPELL_CAST_SUCCESS" and sourceGUID==UnitGUID("player") then
            pcall(TraceAppend,{kind="cast",spell=spellName,id=spellID,mode=aoeMode and "AoE" or "ST",count=AutoAOE.count})
        elseif TRACE_ENABLED and (subEvent=="SPELL_DAMAGE" or subEvent=="SPELL_PERIODIC_DAMAGE")
            and sourceGUID==UnitGUID("player") and type(missType)=="number"
            and (spellName==SpellName("Blood Boil") or spellName==SpellName("Scourge Strike")
                or spellID==70890 or spellName==SpellName("Death Coil")
                or spellName==SpellName("Death and Decay")) then
            pcall(TraceAppend,{kind="damage",spell=spellName,id=spellID,amount=missType,
                overkill=select(11,...),critical=select(16,...),dest=destGUID,
                mode=aoeMode and "AoE" or "ST",count=AutoAOE.count})
        end
        if (subEvent == "SPELL_CAST_START" or subEvent == "SPELL_CAST_SUCCESS")
            and DANGER_BOSS_SPELLS[spellName] and sourceFlags
            and bit.band(sourceFlags, COMBATLOG_OBJECT_REACTION_HOSTILE) > 0
            and IsBossNameInKnownUnits(sourceName) then
            TriggerBossMoveWarning(spellName)
        elseif amsMode and destGUID == UnitGUID("player")
            and (subEvent == "SPELL_PERIODIC_DAMAGE" or subEvent == "SPELL_DAMAGE")
            and (spellName == GetSpellInfo(70084) or spellName == GetSpellInfo(75476))
            and spellName and sourceFlags and bit.band(sourceFlags, COMBATLOG_OBJECT_REACTION_HOSTILE) > 0 then
            local now = GetTime()
            local key = tostring(sourceGUID) .. ":" .. spellName
            local prev = magicTicks[key]
            local dt = prev and now-prev.last or 0
            magicTicks[key] = {last=now, interval=dt>=1.2 and dt<=3.8}
        elseif sourceGUID == UnitGUID("player") then
            if subEvent == "SPELL_CAST_SUCCESS" then
                if spellName == SpellName("Pestilence") then
                    local guid = UnitGUID("target")
                    if guid then lastSpread[guid] = GetTime() end
                    PlayerCastFinished()
                end
                local rotationCast=false
                if GetActiveDkSpec()=="UNHOLY" and UnholyAOEActive() then
                    for key in pairs(cost) do
                        if spellName==SpellName(key) then rotationCast=true; break end
                    end
                    rotationCast=rotationCast or spellName==SpellName("Death Coil")
                        or spellName==SpellName("Blood Tap") or spellName==SpellName("Horn of Winter")
                        or spellName==SpellName("Anti-Magic Shell")
                end
                if rotationCast or stableSelection and spellName==SpellName(stableSelection.key) then
                    PlayerCastFinished()
                elseif spellName~=SpellName("Pestilence") then
                    return
                end
            elseif subEvent == "SPELL_MISSED" and destGUID == UnitGUID("target") and destGUID then
                if missType == "REFLECT" then
                    reflectedUntil[destGUID] = GetTime() + 2.5
                elseif missType == "IMMUNE" then
                    immuneUntil[destGUID] = immuneUntil[destGUID] or {}
                    for key in pairs(spellIDs) do
                        if SpellName(key) == spellName then
                            immuneUntil[destGUID][key] = GetTime() + 2.5
                            break
                        end
                    end
                else
                    return
                end
            else
                return
            end
        else
            return -- no full rotation scan on unrelated raid combat log traffic
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        AutoAOE:Reset(); aoeMode=false
        activeBossSpell = nil
        bossWarningExpiresAt = 0
        immuneUntil, reflectedUntil, lastSpread = {}, {}, {}
        magicTicks, healthHistory = {}, {}
        holdMode = false
        ClearRecommendation(); rangeContext={}; castRefreshUntil=0
        SyncCombatControls()
    elseif event == "SPELLS_CHANGED" or event == "PLAYER_TALENT_UPDATE"
        or event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "CHARACTER_POINTS_CHANGED"
        or event == "PLAYER_ENTERING_WORLD" or event:match("^GLYPH_") then
        if event=="PLAYER_ENTERING_WORLD" then AutoAOE:Reset(); aoeMode=false end
        ResetKnowledge()
        ClearRecommendation(); rangeContext={}
        if optionsPanel and optionsPanel.SyncControls then optionsPanel.SyncControls() end
    elseif (event == "UNIT_AURA" or event == "UNIT_POWER" or event == "UNIT_RUNIC_POWER")
        and arg1 ~= "player" and arg1 ~= "target" then
        return
    end
    RefreshAlerts()
end)

eventFrame:SetScript("OnUpdate", function(self, elapsed)
    elapsedSinceCheck = elapsedSinceCheck + elapsed
    if elapsedSinceCheck >= 0.15 then
        elapsedSinceCheck = 0
        RefreshAlerts()
    end
end)