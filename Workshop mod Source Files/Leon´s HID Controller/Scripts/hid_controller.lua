dofile("$CONTENT_DATA/Scripts/Localization.lua")

HIDController = class(nil)
HIDController.maxParentCount = 16
HIDController.maxChildCount = 255
HIDController.connectionInput = sm.interactable.connectionType.logic + sm.interactable.connectionType.seated
HIDController.connectionOutput = sm.interactable.connectionType.logic + sm.interactable.connectionType.power + sm.interactable.connectionType.bearing + sm.interactable.connectionType.piston
HIDController.colorNormal = sm.color.new(0x00d2ffff)
HIDController.colorHighlight = sm.color.new(0x66e8ffff)

local CTRL_SLOT_COUNT = 6
local CHAN_SLOT_COUNT = 10

local SMOOTH_MODES = { "off", "exponential", "linear", "fade_inout", "bounce_inout" }
local DRIVE_MODES = { "servo", "speed", "piston", "logic", "engine" }

-- Gas-Engines (dürfen den echten Freilauf / Coasting nutzen)
local GAS_ENGINE_UUIDS = {
    ["d5e36413-b3c1-4636-8447-3410c352ec7b"] = true, -- gas (creative)
    ["1bfccc0a-828f-475c-882c-87d5a96054c9"] = true, -- gas 1
    ["33d01ddd-f32b-4a9a-87d6-efb6710b389c"] = true, -- gas 2
    ["470b9a92-ed94-4ef2-b1ea-b45f47ef0982"] = true, -- gas 3
    ["bfcaac1a-5a7f-4fba-9980-1159617a7212"] = true, -- gas 4
    ["3091926a-9340-46d9-83d6-4fd7c68ad950"] = true, -- gas 5
    ["70cbacf2-ec5a-471f-9896-0ee944c581d1"] = true  -- the modpack 3 wide gas
}

-- Electric-Engines (kein Coasting -> direkte Drehzahlregelung)
local ELECTRIC_ENGINE_UUIDS = {
    ["6546c293-a5aa-4442-80d5-a2819f077746"] = true, -- electric (creative)
    ["5e5d231e-405e-4f45-9bd0-b3557dbb42eb"] = true, -- ele 1
    ["0c9cc5bb-af2f-4023-b8d8-cd7d52a60efe"] = true, -- ele 2
    ["56cea967-a685-494d-85ef-3aa121a0c193"] = true, -- ele 3
    ["5e57e0f7-e87c-4269-b274-146fe40e1b44"] = true, -- ele 4
    ["22f3e797-82f5-4819-a085-c3cc28ec9025"] = true  -- ele 5
}

-- Pistons mit 0..255 Bereich (Modpack 256 / Challenge Piston / weitere UUIDs hier ergänzen)
local PISTON255_UUIDS = {
    ["a6d186ad-c9ba-4b6d-922c-6c13dfcea230"] = true, -- mod piston (256)
    ["fe8978ec-5798-4b24-bdb2-8375387f171b"] = true, -- smart engine ctrl / weiterer 255er-Part
    ["dff53b11-2d8d-4044-ad51-59321f117f8e"] = true
}

local function isMathOrNumberBlock(inter)
    if not inter then return false end
    local shape = inter:getShape()
    if not shape then return false end

    local name = tostring(shape:getShapeUuid()):lower()
    local mathBlockUuids = {
        ["6f2dd83e-bc0d-43f3-8ba5-d5209eb03d07"] = true,
        ["efbd14a8-f896-4268-a273-b2b382db520c"] = true,
        ["289e08ef-e3d8-4f1b-bc10-a0bcf36fa0ce"] = true,
        ["b39faec9-1ed0-4475-8bc0-78d125df1b58"] = true,
        ["e627986c-b7dd-4365-8fd8-a0f8707af63d"] = true,
        ["d88ba569-f7a5-42e3-bb11-d7979b60ddad"] = true,
        ["d8296109-2ffb-4efb-819a-54bd8cadf549"] = true
    }

    return mathBlockUuids[name] == true
end

local function getPistonStats(interactable)
    local vanillaPistons = sm.interactable.getPistons(interactable) or {}
    local piston255Parts = {}
    local hasPiston255 = false

    for _, p in ipairs(vanillaPistons) do
        local ok, uuidStr = pcall(function() return tostring(p:getShapeUuid()):lower() end)
		if ok and uuidStr and PISTON255_UUIDS[uuidStr] == true then
            hasPiston255 = true
            table.insert(piston255Parts, p)
        end
    end

    local totalCount = #vanillaPistons
    return totalCount, hasPiston255, vanillaPistons, piston255Parts
end

local GUI_OPTIONS = {
    isHud = false,
    isInteractive = true,
    needsCursor = true,
    hidesHotbar = false,
    isOverlapped = false,
    backgroundAlpha = 0.5
}

-- =========================================================================
-- RAM-INJECTION PUFFER & HYBRID-JSON-ADAPTER (LOKAL JE CLIENT)
-- =========================================================================

local INPUT_BUFFER = {
    1337420.6912345, -- [1] Magic Start A
    9876543.2109876, -- [2] Magic Start B
    0.0,             -- [3] layout_version (wird von Python bei Geräteänderung hochgezählt)
    0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,
    0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,
    0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,
    0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,
    0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,
    0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,
    0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,
    0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,
    5551234.8765432  -- [260] Magic End
}
HIDController._ramBuffer = INPUT_BUFFER

local g_lastReadTick = -10
local g_cachedRoot = nil
local g_ramMeta = nil
local g_lastLayoutVersion = -1

local function getDefaultConfig()
    return {
        ownerId = nil,
        ownerName = nil,

        controllerId = nil,
        controllerName = nil,
        inputMode = "single",
        channelType = nil,
        channelKey = nil,
        channelKeyPos = nil,
        inverted = false,

        bearingMode = "servo",
        logicToggleMode = "button",
        engineCoasting = true,
        speedMultiplier = 1.0,
        offset = 0.0,         -- Für Engine (normalisiert) bzw. Fallback
        bearingOffsetDeg = 0, -- Für Bearings in Grad (-360..360)
        limitEnabled = false,
        minAngle = -90,
        maxAngle = 90,
        pistonMin = 0,
        pistonMax = 15,
        pistonDefault = 0,

        smoothMode = "exponential",
        holdPosition = false,
        smoothMultiplier = 1.0,

        language = "auto"
    }
end

local function readJsonFile()
    local path = "$CONTENT_DATA/controller_data.json"
    if not sm.json.fileExists(path) then
        return nil
    end
    local ok, data = pcall(sm.json.open, path)
    if ok and type(data) == "table" then
        return data
    end
    return nil
end

local function buildHybridRoot(meta)
    local root = {
        controller_count = meta.controller_count or 0,
        controllers = {}
    }
    if type(meta.controllers) ~= "table" then
        return root
    end

    for _, c in ipairs(meta.controllers) do
        local cid = tostring(c.id)
        local axes = {}
        local buttons = {}
        local controlTypes = {}
        if type(c.controls) == "table" then
            for _, item in ipairs(c.controls) do
                local key = tostring(item.id or item.name)
                local cType = tostring(item.type or "")
                if cType == "axis" or cType == "onewayaxis" then
                    axes[key] = 0.0
                    controlTypes[key] = cType
                elseif cType == "button" then
                    buttons[key] = 0
                    controlTypes[key] = "button"
                end
            end
        end
        root.controllers[cid] = {
            id = cid,
            name = c.name or cid,
            axes = axes,
            buttons = buttons,
            control_types = controlTypes
        }
    end
    return root
end

local function syncHybridValues()
    if not g_ramMeta or not g_cachedRoot or not g_cachedRoot.controllers then
        return
    end
    if type(g_ramMeta.controllers) ~= "table" then
        return
    end

    for _, c in ipairs(g_ramMeta.controllers) do
        local ctrl = g_cachedRoot.controllers[tostring(c.id)]
        if ctrl and type(c.controls) == "table" then
            for _, item in ipairs(c.controls) do
                local slot = item.slot
                local key = tostring(item.id or item.name)
                local cType = tostring(item.type or "")
                local rawVal = (slot and slot >= 4 and slot <= 259) and (INPUT_BUFFER[slot] or 0.0) or 0.0
                if cType == "axis" or cType == "onewayaxis" then
                    ctrl.axes[key] = rawVal
                elseif cType == "button" then
                    ctrl.buttons[key] = (rawVal > 0.5) and 1 or 0
                end
            end
        end
    end
end

local function applyLoadedJson(data)
    if not data then
        return
    end
    if data.mode == "ram_hybrid" then
        g_ramMeta = data
        g_cachedRoot = buildHybridRoot(data)
        syncHybridValues()
    else
        g_ramMeta = nil
        if type(data.controllers) == "table" then
            for _, ctrl in pairs(data.controllers) do
                local controlTypes = {}
                if type(ctrl.axes) == "table" then
                    local axisTypes = type(ctrl.axis_types) == "table" and ctrl.axis_types or {}
                    for k in pairs(ctrl.axes) do
                        controlTypes[k] = (axisTypes[k] == "onewayaxis") and "onewayaxis" or "axis"
                    end
                end
                if type(ctrl.buttons) == "table" then
                    for k in pairs(ctrl.buttons) do
                        controlTypes[k] = "button"
                    end
                end
                ctrl.control_types = controlTypes
            end
        end
        g_cachedRoot = data
    end
end

local function getControllerSnapshot(forceRefresh)
    local ramVer = INPUT_BUFFER[3] or 0.0

    if ramVer > 0.0 and (g_ramMeta ~= nil or ramVer ~= g_lastLayoutVersion or g_cachedRoot == nil) then
        if forceRefresh or ramVer ~= g_lastLayoutVersion or g_ramMeta == nil then
            g_lastLayoutVersion = ramVer
            local data = readJsonFile()
            if data then
                applyLoadedJson(data)
            end
        end
        if g_ramMeta ~= nil then
            syncHybridValues()
            return g_cachedRoot
        end
    end

    local tick = sm.game.getCurrentTick()
    if forceRefresh or (tick - g_lastReadTick) >= 2 then
        g_lastReadTick = tick
        local data = readJsonFile()
        if data then
            applyLoadedJson(data)
        end
    end
    return g_cachedRoot
end

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

local function roundInt(v)
    return math.floor(v + 0.5)
end

local function parseNumberInput(text)
    if type(text) ~= "string" then return nil end
    local cleaned = text:gsub(",", "."):gsub("^%s+", ""):gsub("%s+$", "")
    if cleaned == "" or cleaned == "-" or cleaned == "+" or cleaned == "." then
        return nil
    end
    return tonumber(cleaned)
end

local function easeBounceOut(t)
    local n1 = 7.5625
    local d1 = 2.75
    if t < 1.0 / d1 then
        return n1 * t * t
    elseif t < 2.0 / d1 then
        t = t - 1.5 / d1
        return n1 * t * t + 0.75
    elseif t < 2.5 / d1 then
        t = t - 2.25 / d1
        return n1 * t * t + 0.9375
    else
        t = t - 2.625 / d1
        return n1 * t * t + 0.984375
    end
end

local function easeBounceInOut(t)
    if t < 0.5 then
        return (1.0 - easeBounceOut(1.0 - 2.0 * t)) * 0.5
    else
        return (1.0 + easeBounceOut(2.0 * t - 1.0)) * 0.5
    end
end

local function easeFadeInOut(t)
    return t * t * (3.0 - 2.0 * t)
end

local function isEngineInteractable(inter)
    if not inter then return false end

    if isMathOrNumberBlock(inter) then
        return false
    end

    local cType = tostring(inter:getType())
    if cType == "engine" or cType == "gasEngine" or cType == "electricEngine" then
        return true
    end

    if cType == "scripted" then
        local shape = inter:getShape()
        if shape then
            local uuidStr = tostring(shape:getShapeUuid()):lower()
            if GAS_ENGINE_UUIDS[uuidStr] or ELECTRIC_ENGINE_UUIDS[uuidStr] then
                return true
            end
        end
    end

    return false
end

local function canUseEngineCoasting(engines)
    if not engines or #engines == 0 then
        return false
    end

    for _, eng in ipairs(engines) do
        local eType = tostring(eng:getType())
        if eType == "electricEngine" then
            return false
        end

        local shape = eng:getShape()
        if shape then
            local uuidStr = tostring(shape:getShapeUuid()):lower()
            if ELECTRIC_ENGINE_UUIDS[uuidStr] then
                return false
            end
            if not GAS_ENGINE_UUIDS[uuidStr] and eType ~= "gasEngine" and eType ~= "engine" then
                return false
            end
        end
    end

    return true
end

local function getConnectedEngines(interactable)
    local engines = {}
    local seen = {}

    local children = interactable:getChildren()
    if children then
        for _, child in ipairs(children) do
            if not seen[child.id] and isEngineInteractable(child) then
                seen[child.id] = true
                table.insert(engines, child)
            end
        end
    end

    return engines
end

local function getDirectBearingCount(interactable)
    if interactable.getBearings then
        local bearings = interactable:getBearings()
        if bearings then
            return #bearings
        end
    end
    return 0
end

local function getEngineWheelSpeedRad(engines)
    local sumAbsRad = 0.0
    local count = 0

    for _, eng in ipairs(engines) do
        if eng.getBearings then
            local bearings = eng:getBearings()
            if bearings then
                for _, b in ipairs(bearings) do
                    sumAbsRad = sumAbsRad + math.abs(b.angularVelocity or 0.0)
                    count = count + 1
                end
            end
        end
    end

    if count == 0 then
        return 0.0, false
    end
    return sumAbsRad / count, true
end

local function hasPureVanillaLogicChildren(interactable)
    local logicChildren = interactable:getChildren(sm.interactable.connectionType.logic)
    if not logicChildren or #logicChildren == 0 then
        return false
    end

    local powerChildren = interactable:getChildren(sm.interactable.connectionType.power)
    if powerChildren and #powerChildren > 0 then
        return false
    end

    for _, child in ipairs(logicChildren) do
        local cType = tostring(child:getType())
        if cType == "scripted" or isEngineInteractable(child) then
            return false
        end
    end
    return true
end

local function isSeatOccupied(seatInteractable)
    if seatInteractable.hasSeat and seatInteractable:hasSeat() then
        return seatInteractable:getSeatCharacter() ~= nil
    end
    return seatInteractable:isActive()
end

local function isGateUnlocked(interactable)
    local logicParents = interactable:getParents(sm.interactable.connectionType.logic) or {}
    local seatParents = interactable:getParents(sm.interactable.connectionType.seated) or {}

    local hasLogic = #logicParents > 0
    local hasSeat = #seatParents > 0

    if not hasLogic and not hasSeat then
        return true, false
    end

    local allLogicActive = true
    for _, p in ipairs(logicParents) do
        if not p:isActive() then
            allLogicActive = false
            break
        end
    end

    local anySeatActive = false
    for _, s in ipairs(seatParents) do
        if isSeatOccupied(s) then
            anySeatActive = true
            break
        end
    end

    if hasLogic and not hasSeat then
        return allLogicActive, true
    end

    if hasSeat and not hasLogic then
        return anySeatActive, true
    end

    return (allLogicActive and anySeatActive), true, "both"
end

local function computeShiftedBearingAngleDeg(cfg, normInput)
    local offsetDeg = cfg.bearingOffsetDeg or 0
    local effMinDeg = (cfg.minAngle or -90) + offsetDeg
    local effMaxDeg = (cfg.maxAngle or 90) + offsetDeg
    if effMinDeg > effMaxDeg then
        effMinDeg, effMaxDeg = effMaxDeg, effMinDeg
    end

    local neutralDeg = clamp(offsetDeg, effMinDeg, effMaxDeg)
    local p = clamp(normInput or 0.0, -1.0, 1.0)

    if p < 0.0 then
        return neutralDeg + (-p) * (effMinDeg - neutralDeg)
    elseif p > 0.0 then
        return neutralDeg + p * (effMaxDeg - neutralDeg)
    else
        return neutralDeg
    end
end

local function computePistonTargetLength(cfg, hasPiston255, processedVal)
    local maxCap = hasPiston255 and 255 or 15
    local pMin = clamp(roundInt(cfg.pistonMin or 0), 0, maxCap)
    local pMax = clamp(roundInt(cfg.pistonMax or maxCap), 0, maxCap)
    if pMin > pMax then
        pMin, pMax = pMax, pMin
    end
    local pDef = clamp(roundInt(cfg.pistonDefault or 0), pMin, pMax)
    local p = clamp(processedVal or 0.0, -1.0, 1.0)

    local targetDist = pDef
    if p > 0.0 then
        targetDist = pDef + p * (pMax - pDef)
    elseif p < 0.0 then
        targetDist = pDef + p * (pDef - pMin)
    end
    return clamp(targetDist, pMin, pMax), pMin, pMax, pDef
end

local function computeOutputUvFrame(cfg, uvSourceVal, activeBool, processedVal, inputDisplayType, hasPiston255)
    if not cfg or not cfg.controllerId or not cfg.channelKey then
        return 0
    end

    local mode = cfg.bearingMode or "servo"

    if mode == "logic" then
        return activeBool and 2 or 1
    end

    if mode == "piston" then
        local maxCap = hasPiston255 and 255 or 15
        local pMax = clamp(roundInt(cfg.pistonMax or maxCap), 0, maxCap)
        local targetDist = clamp(uvSourceVal or 0.0, 0.0, pMax)
        local norm = (pMax > 0) and clamp(targetDist / pMax, 0.0, 1.0) or 0.0
        return 3 + roundInt(norm * 29.0)
    end

    if mode == "engine" then
        if inputDisplayType == "onewayaxis" and not cfg.holdPosition then
            local norm = clamp(math.abs(uvSourceVal or 0.0), 0.0, 1.0)
            return 3 + roundInt(norm * 29.0)
        else
            local norm = clamp(uvSourceVal or 0.0, -1.0, 1.0)
            return 48 + roundInt(norm * 15.0)
        end
    end

    if inputDisplayType == "button" and not cfg.holdPosition then
        return activeBool and 2 or 1
    elseif inputDisplayType == "onewayaxis" and not cfg.holdPosition then
        local norm = clamp(math.abs(processedVal or 0.0), 0.0, 1.0)
        return 3 + roundInt(norm * 29.0)
    else
        local norm = clamp(processedVal or 0.0, -1.0, 1.0)
        return 48 + roundInt(norm * 15.0)
    end
end

-- =========================================================================
-- SERVER LOGIK & MULTIPLAYER-SIGNALPROZESSOR
-- =========================================================================

function HIDController.server_onCreate(self)
    local saved = self.storage:load()
    local def = getDefaultConfig()
    if type(saved) == "table" then
        for k, v in pairs(saved) do
            def[k] = v
        end
    end
    if def.engineCoasting == nil then
        def.engineCoasting = true
    end
    if def.bearingOffsetDeg == nil then
        def.bearingOffsetDeg = 0
    end

    if def.ownerId == nil and self.shape and self.shape.getBuilder then
        local ok, builder = pcall(function() return self.shape:getBuilder() end)
        if ok and builder and sm.exists(builder) then
            def.ownerId = builder.id
            def.ownerName = builder:getName()
            self.storage:save(def)
        end
    end

    self.config = def
    self.smoothedVal = 0.0
    self.holdValue = 0.0
    self.easeStart = 0.0
    self.easeTarget = 0.0
    self.easeT = 1.0
    self.peakWheelRadPerSec = 15.0
    self.driveSign = 0

    self.logicSwitchState = false
    self.prevRawHigh = false

    self.frozenPower = 0.0
    self.frozenActive = false
    self.frozenProcessed = 0.0

    self.sv_remoteRawTarget = 0.0
    self.sv_remoteDisplayType = "idle"
    self.sv_lastInputTick = -100

    self.sv_lastBroadcastUv = -1
    self.sv_lastBroadcastLit = nil

    local initPistonCount, initHasPiston255 = getPistonStats(self.interactable)
    self.lastPistonCount = initPistonCount
    self.lastHasPiston255 = initHasPiston255
    local initEngines = getConnectedEngines(self.interactable)
    self.lastEngineCount = #initEngines
    self.lastBearingCount = getDirectBearingCount(self.interactable)
    self.lastPureLogic = hasPureVanillaLogicChildren(self.interactable)

    if self.lastEngineCount > 0 and self.config.bearingMode ~= "engine" then
        self.config.bearingMode = "engine"
        self.storage:save(self.config)
    elseif self.lastPistonCount > 0 and self.lastEngineCount == 0 and self.lastBearingCount == 0 then
        self.config.bearingMode = "piston"
        if initHasPiston255 and (self.config.pistonMax or 15) <= 15 then
            self.config.pistonMax = 255
        end
        self.storage:save(self.config)
    elseif self.lastBearingCount > 0 and self.lastEngineCount == 0 and self.lastPistonCount == 0 then
        if self.config.bearingMode ~= "servo" and self.config.bearingMode ~= "speed" then
            self.config.bearingMode = "servo"
            self.storage:save(self.config)
        end
    elseif self.lastPureLogic and self.lastPistonCount == 0 and self.lastEngineCount == 0 and self.lastBearingCount == 0 and self.config.bearingMode ~= "logic" then
        self.config.bearingMode = "logic"
        self.storage:save(self.config)
    end

    self.interactable:setPower(0.0)
    self.interactable:setActive(false)
    self:sv_broadcastVisualState(0, false, true)
end

function HIDController.sv_broadcastVisualState(self, uvFrame, isLit, force)
    if force or uvFrame ~= self.sv_lastBroadcastUv or isLit ~= self.sv_lastBroadcastLit then
        self.sv_lastBroadcastUv = uvFrame
        self.sv_lastBroadcastLit = isLit
        self.network:sendToClients("cl_syncVisualState", { uvFrame = uvFrame, isLit = isLit })
    end
end

function HIDController.sv_claimOwner(self, _, player)
    if not player or not sm.exists(player) then return end
    self.config.ownerId = player.id
    self.config.ownerName = player:getName()
    self.sv_remoteRawTarget = 0.0
    self.sv_remoteDisplayType = "idle"
    self.storage:save(self.config)
    self.network:sendToClients("cl_syncConfig", self.config)
end

function HIDController.sv_receiveClientInput(self, payload, player)
    if type(payload) ~= "table" then return end

    if self.config.ownerId == nil and player and sm.exists(player) then
        self.config.ownerId = player.id
        self.config.ownerName = player:getName()
        self.storage:save(self.config)
        self.network:sendToClients("cl_syncConfig", self.config)
    end

    if player and sm.exists(player) and self.config.ownerId ~= nil and player.id ~= self.config.ownerId then
        return
    end

    self.sv_remoteRawTarget = clamp(tonumber(payload.raw) or 0.0, -1.0, 1.0)
    self.sv_remoteDisplayType = tostring(payload.dtype or "idle")
    self.sv_lastInputTick = sm.game.getCurrentTick()
end

function HIDController.sv_updateConfig(self, newConfig, player)
    if type(newConfig) ~= "table" then return end

    if player and sm.exists(player) then
        if self.config.ownerId == nil or newConfig.claimOwner then
            newConfig.ownerId = player.id
            newConfig.ownerName = player:getName()
        else
            newConfig.ownerId = self.config.ownerId
            newConfig.ownerName = self.config.ownerName
        end
    end
    newConfig.claimOwner = nil

    local engines = getConnectedEngines(self.interactable)
    local bearingCount = getDirectBearingCount(self.interactable)
    local pistonCount, hasPiston255 = getPistonStats(self.interactable)
    local pureLogic = hasPureVanillaLogicChildren(self.interactable)

    if #engines > 0 then
        newConfig.bearingMode = "engine"
    elseif pistonCount > 0 and bearingCount == 0 then
        newConfig.bearingMode = "piston"
    elseif bearingCount > 0 and pistonCount == 0 then
        if newConfig.bearingMode ~= "servo" and newConfig.bearingMode ~= "speed" then
            newConfig.bearingMode = "servo"
        end
    elseif pureLogic and pistonCount == 0 and bearingCount == 0 then
        newConfig.bearingMode = "logic"
    end

    local maxCap = hasPiston255 and 255 or 15
    local pMin = clamp(roundInt(newConfig.pistonMin or 0), 0, maxCap)
    local pMax = clamp(roundInt(newConfig.pistonMax or maxCap), 0, maxCap)
    if pMin > pMax then
        pMin, pMax = pMax, pMin
    end
    newConfig.pistonMin = pMin
    newConfig.pistonMax = pMax
    newConfig.pistonDefault = clamp(roundInt(newConfig.pistonDefault or 0), pMin, pMax)
    newConfig.bearingOffsetDeg = clamp(roundInt(newConfig.bearingOffsetDeg or 0), -360, 360)

    self.config = newConfig
    self.storage:save(self.config)
    self.network:sendToClients("cl_syncConfig", self.config)
end

function HIDController.sv_requestConfig(self, _, player)
    if self.config.ownerId == nil and player and sm.exists(player) then
        self.config.ownerId = player.id
        self.config.ownerName = player:getName()
        self.storage:save(self.config)
    end

    if player and sm.exists(player) then
        self.network:sendToClient(player, "cl_syncConfig", self.config)
        self.network:sendToClient(player, "cl_syncVisualState", {
            uvFrame = math.max(0, self.sv_lastBroadcastUv),
            isLit = (self.sv_lastBroadcastLit == true)
        })
    else
        self.network:sendToClients("cl_syncConfig", self.config)
    end
end

function HIDController.sv_applyOutputs(self, powerVal, activeVal, processedVal, pistonCount, hasPiston255, vanillaPistons, piston255Parts, uv_value, unlocked)
    local cfg = self.config
    self.frozenPower = powerVal
    self.frozenActive = activeVal
    self.frozenProcessed = processedVal

    local appliedPower = powerVal
    local appliedActive = activeVal
    local uvSourceVal = uv_value

    if cfg.bearingMode == "engine" or cfg.bearingMode == "logic" then
        self.interactable:setPower(appliedPower)
        self.interactable:setActive(appliedActive)
        if cfg.bearingMode == "engine" then
            uvSourceVal = uv_value
        end
    else
        if self.interactable.getBearings then
            local bearings = self.interactable:getBearings()
            if bearings and #bearings > 0 then
                local offsetDeg = cfg.bearingOffsetDeg or 0
                local effMinDeg = (cfg.minAngle or -90) + offsetDeg
                local effMaxDeg = (cfg.maxAngle or 90) + offsetDeg
                if effMinDeg > effMaxDeg then
                    effMinDeg, effMaxDeg = effMaxDeg, effMinDeg
                end
                local minRad = math.rad(effMinDeg)
                local maxRad = math.rad(effMaxDeg)

                for _, bearing in ipairs(bearings) do
                    if cfg.bearingMode == "servo" then
                        local targetDeg = computeShiftedBearingAngleDeg(cfg, processedVal)
                        local targetRad = math.rad(clamp(targetDeg, effMinDeg, effMaxDeg))
                        local servoSpeed = 6.0 * (cfg.speedMultiplier or 1.0)
                        bearing:setTargetAngle(targetRad, servoSpeed, 1000.0)
                    else
                        local speed = processedVal * 5.0 * (cfg.speedMultiplier or 1.0)
                        if cfg.limitEnabled then
                            local curAngle = bearing:getAngle()
                            if (speed > 0 and curAngle >= maxRad) or (speed < 0 and curAngle <= minRad) then
                                speed = 0.0
                            end
                        end
                        bearing:setMotorVelocity(speed, 1000.0)
                    end
                end
            end
        end

        local handledPiston255 = false
        if (pistonCount and pistonCount > 0) or cfg.bearingMode == "piston" then
            local targetDist = computePistonTargetLength(cfg, hasPiston255, processedVal)
            local pSpeed = 6 * (cfg.speedMultiplier or 1.0)

            if vanillaPistons then
                for _, piston in ipairs(vanillaPistons) do
                    sm.joint.setTargetLength(piston, targetDist, pSpeed, 6666)
                end
            end

            if hasPiston255 or (piston255Parts and #piston255Parts > 0) or (cfg.bearingMode == "piston" and (not vanillaPistons or #vanillaPistons == 0)) then
                appliedPower = targetDist
                appliedActive = (targetDist > 0.001)
                handledPiston255 = true
            end

            if cfg.bearingMode == "piston" then
                uvSourceVal = targetDist
            end
        end

        if not handledPiston255 and cfg.bearingMode == "piston" then
            local targetDist = computePistonTargetLength(cfg, hasPiston255, processedVal)
            appliedPower = targetDist
            appliedActive = (targetDist > 0.001)
            uvSourceVal = targetDist
        end

        self.interactable:setPower(appliedPower)
        self.interactable:setActive(appliedActive)
    end

    local uvFrame = computeOutputUvFrame(cfg, uvSourceVal, appliedActive, processedVal, self.sv_remoteDisplayType, hasPiston255)
    local isLit = (unlocked == true)
    self:sv_broadcastVisualState(uvFrame, isLit, false)
end

function HIDController.server_onFixedUpdate(self, dt)
    local cfg = self.config
    if not cfg then return end
    local uv_value = 0

    local engines = getConnectedEngines(self.interactable)
    local curEngineCount = #engines
    local curPistonCount, curHasPiston255, vanillaPistons, piston255Parts = getPistonStats(self.interactable)
    local curBearingCount = getDirectBearingCount(self.interactable)
    local curPureLogic = hasPureVanillaLogicChildren(self.interactable)

    if curEngineCount > 0 and cfg.bearingMode ~= "engine" then
        cfg.bearingMode = "engine"
        self:sv_updateConfig(cfg)
    elseif curEngineCount == 0 and self.lastEngineCount > 0 and cfg.bearingMode == "engine" then
        if curPistonCount > 0 then
            cfg.bearingMode = "piston"
        elseif curBearingCount > 0 then
            cfg.bearingMode = "servo"
        elseif curPureLogic then
            cfg.bearingMode = "logic"
        else
            cfg.bearingMode = "servo"
        end
        self:sv_updateConfig(cfg)
    end
    self.lastEngineCount = curEngineCount

    if curEngineCount == 0 then
        if curPistonCount ~= self.lastPistonCount or curHasPiston255 ~= self.lastHasPiston255 then
            if curPistonCount > 0 and curBearingCount == 0 then
                cfg.bearingMode = "piston"
                if curHasPiston255 then
                    cfg.pistonMax = 255
                elseif not curHasPiston255 and self.lastHasPiston255 and (cfg.pistonMax or 15) > 15 then
                    cfg.pistonMax = 15
                end
                self:sv_updateConfig(cfg)
            elseif curPistonCount == 0 and self.lastPistonCount > 0 and cfg.bearingMode == "piston" then
                cfg.bearingMode = (curBearingCount > 0) and "servo" or (curPureLogic and "logic" or "servo")
                self:sv_updateConfig(cfg)
            end
            self.lastPistonCount = curPistonCount
            self.lastHasPiston255 = curHasPiston255
        end

        if curBearingCount ~= self.lastBearingCount then
            if curBearingCount > 0 and curPistonCount == 0 and cfg.bearingMode ~= "servo" and cfg.bearingMode ~= "speed" then
                cfg.bearingMode = "servo"
                self:sv_updateConfig(cfg)
            end
            self.lastBearingCount = curBearingCount
        end

        if curPureLogic ~= self.lastPureLogic then
            if curPureLogic and not self.lastPureLogic and curPistonCount == 0 and curBearingCount == 0 and cfg.bearingMode ~= "logic" then
                cfg.bearingMode = "logic"
                self:sv_updateConfig(cfg)
            elseif not curPureLogic and self.lastPureLogic and cfg.bearingMode == "logic" then
                cfg.bearingMode = (curPistonCount > 0) and "piston" or "servo"
                self:sv_updateConfig(cfg)
            end
            self.lastPureLogic = curPureLogic
        end
    end

    local unlocked, hasGateParent = isGateUnlocked(self.interactable)

    if not unlocked then
        if cfg.bearingMode == "engine" then
            self.interactable:setPower(0.0)
            self.interactable:setActive(false)
            uv_value = 0
            self:sv_broadcastVisualState(computeOutputUvFrame(cfg, 0.0, false, 0.0, self.sv_remoteDisplayType, curHasPiston255), false, false)
        else
            self:sv_applyOutputs(self.frozenPower, self.frozenActive, self.frozenProcessed, curPistonCount, curHasPiston255, vanillaPistons, piston255Parts, uv_value, false)
        end
        return
    end

    if not cfg.controllerId or not cfg.channelKey then
        if cfg.bearingMode == "engine" then
            local idleActive = hasGateParent and true or false
            self:sv_applyOutputs(0.0, idleActive, 0.0, curPistonCount, curHasPiston255, vanillaPistons, piston255Parts, uv_value, unlocked)
        else
            local fallbackOut = (cfg.bearingMode == "logic" and cfg.inverted) and 1.0 or 0.0
            self:sv_applyOutputs(fallbackOut, fallbackOut > 0.5, fallbackOut, curPistonCount, curHasPiston255, vanillaPistons, piston255Parts, uv_value, unlocked)
        end
        return
    end

    local curTick = sm.game.getCurrentTick()
    local rawTarget = 0.0
    if (curTick - self.sv_lastInputTick) <= 40 then
        rawTarget = self.sv_remoteRawTarget
    end

    if cfg.bearingMode == "logic" then
        local isHigh = (math.abs(rawTarget) > 0.5)
        local logicState = false

        if (cfg.logicToggleMode or "button") == "switch" then
            if isHigh and not self.prevRawHigh then
                self.logicSwitchState = not self.logicSwitchState
            end
            self.prevRawHigh = isHigh
            logicState = self.logicSwitchState
        else
            self.prevRawHigh = isHigh
            self.logicSwitchState = isHigh
            logicState = isHigh
        end

        if cfg.inverted then
            logicState = not logicState
        end

        local logicPower = logicState and 1.0 or 0.0
        uv_value = logicPower
        self:sv_applyOutputs(logicPower, logicState, logicPower, curPistonCount, curHasPiston255, vanillaPistons, piston255Parts, uv_value, unlocked)
        return
    end

    local mode = cfg.smoothMode or "off"
    local processed = rawTarget

    if cfg.holdPosition and cfg.bearingMode ~= "engine" then
        local effectiveInput = (math.abs(rawTarget) > 0.05) and rawTarget or 0.0
        if cfg.inverted then
            effectiveInput = -effectiveInput
        end

        if cfg.bearingMode == "piston" then
            local maxCap = curHasPiston255 and 255 or 15
            local pMin = clamp(roundInt(cfg.pistonMin or 0), 0, maxCap)
            local pMax = clamp(roundInt(cfg.pistonMax or maxCap), 0, maxCap)
            if pMin > pMax then pMin, pMax = pMax, pMin end
            local pDef = clamp(roundInt(cfg.pistonDefault or 0), pMin, pMax)
            local totalSpan = math.max(pMax - pMin, 1)

            if self.holdDist == nil then
                self.holdDist = pDef
            end
            self.holdDist = clamp(self.holdDist, pMin, pMax)

            -- Konstante Geschwindigkeit in Blöcken/Sekunde über den gesamten Hub
            local blocksPerSec = 10.0 * (cfg.speedMultiplier or 1.0)
            self.holdDist = clamp(self.holdDist + effectiveInput * blocksPerSec * dt, pMin, pMax)

            -- Normierten Wert [-1..1] relativ zu pDef für UV und Kompatibilität ableiten
            if self.holdDist >= pDef then
                local upSpan = math.max(pMax - pDef, 1)
                processed = (pMax > pDef) and clamp((self.holdDist - pDef) / upSpan, 0.0, 1.0) or 0.0
            else
                local downSpan = math.max(pDef - pMin, 1)
                processed = (pDef > pMin) and -clamp((pDef - self.holdDist) / downSpan, 0.0, 1.0) or 0.0
            end

            self.holdValue = processed
            self.smoothedVal = processed
            uv_value = self.holdDist
        else
            self.holdDist = nil
            local minBound = (cfg.inputMode == "single" and cfg.channelType == "button") and 0.0 or -1.0
            local maxBound = 1.0
            local stepRate = 0.8 * (cfg.speedMultiplier or 1.0)
            local step = effectiveInput * stepRate * dt
            self.holdValue = clamp(self.holdValue + step, minBound, maxBound)
            processed = self.holdValue
            self.smoothedVal = processed
            uv_value = processed
        end
    else
        self.holdValue = 0.0
        self.holdDist = nil
        if mode == "off" then
            self.smoothedVal = rawTarget
            self.easeStart = rawTarget
            self.easeTarget = rawTarget
            self.easeT = 1.0
            processed = rawTarget
        else
            local rate = 2.0 * (cfg.smoothMultiplier or 1.0) * dt
            if mode == "linear" then
                local diff = rawTarget - self.smoothedVal
                if math.abs(diff) <= rate then
                    self.smoothedVal = rawTarget
                else
                    self.smoothedVal = self.smoothedVal + ((diff > 0) and rate or -rate)
                end
                processed = self.smoothedVal
            elseif mode == "exponential" then
                local diff = rawTarget - self.smoothedVal
                local alpha = clamp(rate * 3.5, 0.01, 1.0)
                self.smoothedVal = self.smoothedVal + diff * alpha
                if math.abs(diff) < 0.002 then
                    self.smoothedVal = rawTarget
                end
                processed = self.smoothedVal
            elseif mode == "fade_inout" or mode == "bounce_inout" then
                if math.abs(rawTarget - self.easeTarget) > 0.005 then
                    self.easeStart = self.smoothedVal
                    self.easeTarget = rawTarget
                    self.easeT = 0.0
                end
                if self.easeT < 1.0 then
                    self.easeT = clamp(self.easeT + rate, 0.0, 1.0)
                    local factor = (mode == "fade_inout") and easeFadeInOut(self.easeT) or easeBounceInOut(self.easeT)
                    self.smoothedVal = self.easeStart + (self.easeTarget - self.easeStart) * factor
                else
                    self.smoothedVal = self.easeTarget
                end
                processed = self.smoothedVal
            end
        end

        if cfg.inverted then
            processed = -processed
        end
        uv_value = processed
    end

    if cfg.bearingMode == "engine" then
        local throttle = clamp(processed * (cfg.speedMultiplier or 1.0) + (cfg.offset or 0.0), -1.0, 1.0)
        local coastingActive = (cfg.engineCoasting ~= false) and canUseEngineCoasting(engines)
        if coastingActive then
            if math.abs(throttle) < 0.01 then
                throttle = 0.0
            end
        else
            if math.abs(throttle) < 0.01 then
                throttle = 0.00001
            end
        end
        local absWheelRad, hasWheels = getEngineWheelSpeedRad(engines)
        local finalEnginePower = throttle

        if coastingActive and hasWheels then
            if absWheelRad < 0.4 then
                self.driveSign = 0
                if throttle > 0.0 then
                    self.driveSign = 1
                elseif throttle < 0.0 then
                    self.driveSign = -1
                end
            end

            local absThrottle = math.abs(throttle)
            local prevRatio = clamp(absWheelRad / math.max(self.peakWheelRadPerSec, 1.0), 0.0, 1.0)
            if absThrottle >= 0.85 and absWheelRad > 1.0 and absThrottle >= prevRatio then
                local impliedMax = absWheelRad / absThrottle
                if impliedMax > self.peakWheelRadPerSec then
                    self.peakWheelRadPerSec = impliedMax
                end
            end

            local currentSpeedRatio = clamp(absWheelRad / math.max(self.peakWheelRadPerSec, 1.0), 0.0, 1.0)

            if throttle > 0.0 then
                if self.driveSign == -1 and absWheelRad > 0.8 then
                    finalEnginePower = throttle
                else
                    self.driveSign = 1
                    finalEnginePower = (currentSpeedRatio > (throttle + 0.02)) and 0.0 or throttle
                end
            elseif throttle < 0.0 then
                if self.driveSign == 1 and absWheelRad > 0.8 then
                    finalEnginePower = throttle
                else
                    self.driveSign = -1
                    finalEnginePower = (currentSpeedRatio > (absThrottle + 0.02)) and 0.0 or throttle
                end
            else
                finalEnginePower = 0.0
            end
        end

        uv_value = throttle
        local engineOn = hasGateParent and true or (math.abs(throttle) > 0.0 or (coastingActive and absWheelRad > 0.4))
        self:sv_applyOutputs(finalEnginePower, engineOn, throttle, curPistonCount, curHasPiston255, vanillaPistons, piston255Parts, uv_value, unlocked)
        return
    end

    local finalPower = clamp(processed, -1.0, 1.0)
    self:sv_applyOutputs(finalPower, math.abs(finalPower) > 0.001, processed, curPistonCount, curHasPiston255, vanillaPistons, piston255Parts, uv_value, unlocked)
end

-- =========================================================================
-- CLIENT LOGIK, MULTIPLAYER-INPUT-SENDER & GLOBALE 8x8 UV-DISPLAY-ANZEIGE
-- =========================================================================

function HIDController.cl_isLocalOwner(self)
    local cfg = self.cl_config
    if not cfg or cfg.ownerId == nil then
        return false
    end
    local lp = sm.localPlayer.getPlayer()
    return (lp ~= nil) and (lp.id == cfg.ownerId)
end

function HIDController.cl_readLocalControllerInput(self)
    local cfg = self.cl_config
    if not cfg or not cfg.controllerId or not cfg.channelKey then
        return "idle", 0.0
    end

    local root = getControllerSnapshot(false)
    local ctrl = root and root.controllers and root.controllers[cfg.controllerId]

    if cfg.inputMode == "dual_button" then
        local bNeg = (ctrl and ctrl.buttons and tonumber(ctrl.buttons[cfg.channelKey])) or 0
        local bPos = (ctrl and cfg.channelKeyPos and ctrl.buttons and tonumber(ctrl.buttons[cfg.channelKeyPos])) or 0
        local val = ((bPos == 1) and 1.0 or 0.0) - ((bNeg == 1) and 1.0 or 0.0)
        return "axis", val
    end

    local actualType = (ctrl and ctrl.control_types and ctrl.control_types[cfg.channelKey]) or cfg.channelType

    if actualType == "onewayaxis" then
        local val = (ctrl and ctrl.axes and tonumber(ctrl.axes[cfg.channelKey])) or 0.0
        return "onewayaxis", val
    elseif actualType == "axis" then
        local val = (ctrl and ctrl.axes and tonumber(ctrl.axes[cfg.channelKey])) or 0.0
        return "axis", val
    elseif actualType == "button" then
        local val = (ctrl and ctrl.buttons and tonumber(ctrl.buttons[cfg.channelKey])) or 0.0
        return "button", val
    end

    return "idle", 0.0
end

function HIDController.cl_applyVisualState(self, uvFrame, isLit, force)
    local frame = clamp(roundInt(uvFrame or 0), 0, 63)
    if force or frame ~= self.cl_lastUvFrame then
        self.cl_lastUvFrame = frame
        if self.interactable.setUvFrameIndex then
            self.interactable:setUvFrameIndex(frame)
        end
    end

    local lit = (isLit == true)
    if force or lit ~= self.cl_wasActive then
        self.cl_wasActive = lit
        if self.interactable.setGlowMultiplier then
            self.interactable:setGlowMultiplier(lit and 1.0 or 0.0)
        end
    end
end

function HIDController.cl_syncVisualState(self, state)
    if type(state) ~= "table" then return end
    self.cl_serverUvFrame = state.uvFrame or 0
    self.cl_serverIsLit = (state.isLit == true)
    self:cl_applyVisualState(self.cl_serverUvFrame, self.cl_serverIsLit, false)
end

function HIDController.client_onCreate(self)
    self.cl_config = getDefaultConfig()
    self.inputGui = nil
    self.settingsGui = nil
    self.ctrlList = {}
    self.chanList = {}
    self.chanPage = 1
    self.dualStep = 1
    self.cl_wasActive = nil
    self.cl_lastUvFrame = nil
    self.cl_serverUvFrame = 0
    self.cl_serverIsLit = false
    self.cl_lastSentRaw = nil
    self.cl_lastSentType = nil
    self.cl_lastSentTick = -100
	self.pendingEditTimers = {}
	self.pendingEditTexts = {}

    self:cl_applyVisualState(0, false, true)
    self.network:sendToServer("sv_requestConfig")
end

function HIDController.cl_syncConfig(self, cfg)
    self.cl_config = cfg
    if self.inputGui and self.inputGui:isActive() then
        self:cl_refreshInputGui(false)
    end
    if self.settingsGui and self.settingsGui:isActive() then
        self:cl_refreshSettingsGui()
    end
end

function HIDController.cl_t(self, key, ...)
    local lang = (self.cl_config and self.cl_config.language) or "auto"
    return Localization.get(lang, key, ...)
end

function HIDController.client_canInteract(self, character)
    local cName = (self.cl_config and self.cl_config.controllerName) or self:cl_t("ui1_no_controller")
    if self.cl_config and self.cl_config.ownerName and not self:cl_isLocalOwner() then
        cName = cName .. " [" .. tostring(self.cl_config.ownerName) .. "]"
    end
    local useKey = sm.gui.getKeyBinding("Use", true)
    sm.gui.setInteractionText("", useKey, self:cl_t("tip_input", cName))
    return true
end

function HIDController.client_canTinker(self, character)
    local chInfo = "-"
    if self.cl_config and self.cl_config.channelKey then
        if self.cl_config.inputMode == "dual_button" then
            chInfo = tostring(self.cl_config.channelKey) .. " / " .. tostring(self.cl_config.channelKeyPos or "?")
        else
            chInfo = tostring(self.cl_config.channelKey)
        end
    end
    local pwr = self.interactable:getPower()
    local tinkerKey = sm.gui.getKeyBinding("Tinker", true)
    sm.gui.setInteractionText("", tinkerKey, self:cl_t("tip_settings", chInfo, pwr))
    return true
end

function HIDController.client_onDestroy(self)
    if self.inputGui then
        self.inputGui:close()
        self.inputGui = nil
    end
    if self.settingsGui then
        self.settingsGui:close()
        self.settingsGui = nil
    end
end

function HIDController.client_onFixedUpdate(self, dt)
    if not self:cl_isLocalOwner() then
        return
    end

    local cfg = self.cl_config
    if not cfg or not cfg.controllerId or not cfg.channelKey then
        return
    end

    local dType, rawVal = self:cl_readLocalControllerInput()
    local tick = sm.game.getCurrentTick()
    local changed = (self.cl_lastSentRaw == nil)
        or (math.abs(rawVal - self.cl_lastSentRaw) > 0.002)
        or (dType ~= self.cl_lastSentType)

    if changed or (tick - self.cl_lastSentTick) >= 10 then
        self.cl_lastSentRaw = rawVal
        self.cl_lastSentType = dType
        self.cl_lastSentTick = tick
        self.network:sendToServer("sv_receiveClientInput", {
            raw = rawVal,
            dtype = dType
        })
    end
end

function HIDController.client_onUpdate(self, dt)
    self:cl_applyVisualState(self.cl_serverUvFrame, self.cl_serverIsLit, false)

    if self.inputGui and self.inputGui:isActive() then
        self:cl_refreshChannelSlots()
    end
    if self.settingsGui and self.settingsGui:isActive() and self.pendingEditTimers then
    for editName, remTime in pairs(self.pendingEditTimers) do
        local nextTime = remTime - dt
        if nextTime <= 0 then
            self.pendingEditTimers[editName] = nil
            local txt = self.pendingEditTexts[editName]
            self.pendingEditTexts[editName] = nil
            self:cl_commitEditField(editName, txt)
        else
            self.pendingEditTimers[editName] = nextTime
        end
    end
	if self.settingsGui and self.settingsGui:isActive() then
        local pwr = self.interactable:getPower()
        if (self.cl_config and self.cl_config.bearingMode) == "logic" then
            self.settingsGui:setText("LiveOutputText", self:cl_t(pwr > 0.5 and "ui2_live_on" or "ui2_live_off"))
        else
            self.settingsGui:setText("LiveOutputText", self:cl_t("ui2_live_out", pwr))
        end
    end
end
end

-- =========================================================================
-- UI 1 (INTERACT): CONTROLLER, ACHSEN, BUTTONS & DUAL-BUTTON-ACHSE
-- =========================================================================

function HIDController.client_onInteract(self, character, state)
    if not state then return end

    if not self:cl_isLocalOwner() then
        self.network:sendToServer("sv_claimOwner")
    end

    self.inputGui = sm.gui.createGuiFromLayout("$CONTENT_DATA/Gui/Layouts/SelectInput.layout", false, GUI_OPTIONS)
    for i = 0, CTRL_SLOT_COUNT - 1 do
        self.inputGui:setButtonCallback("CtrlSlot" .. i, "cl_onCtrlSlotClick")
    end
    for i = 0, CHAN_SLOT_COUNT - 1 do
        self.inputGui:setButtonCallback("ChanSlot" .. i, "cl_onChanSlotClick")
    end

    self.inputGui:setButtonCallback("InputModeBtn", "cl_onToggleInputMode")
    self.inputGui:setButtonCallback("DisableBtn", "cl_onCtrlDisableClick")
    self.inputGui:setButtonCallback("RefreshBtn", "cl_onManualRefresh")
    self.inputGui:setButtonCallback("PrevBtn", "cl_onChanPrevPage")
    self.inputGui:setButtonCallback("NextBtn", "cl_onChanNextPage")
    self.inputGui:setButtonCallback("CloseBtn", "cl_onInputCloseClick")
    self.inputGui:setButtonCallback("CtrlPrevBtn", "cl_onCtrlPrevPage")
    self.inputGui:setButtonCallback("CtrlNextBtn", "cl_onCtrlNextPage")

    self.ctrlPage = 1
    self.chanPage = 1
    self.dualStep = 1
    self:cl_refreshInputGui(true)
    self.inputGui:open()
end

function HIDController.cl_onManualRefresh(self)
    self:cl_refreshInputGui(true)
end

function HIDController.cl_refreshInputGui(self, forceRead)
    if not self.inputGui then return end
    local cfg = self.cl_config

    self.inputGui:setText("TitleText", self:cl_t("ui1_title"))
    self.inputGui:setText("LeftHeader", self:cl_t("ui1_left_header"))
    self.inputGui:setText("RightHeader", self:cl_t("ui1_right_header"))
    self.inputGui:setText("RefreshLbl", self:cl_t("ui1_btn_refresh"))
    self.inputGui:setText("CloseLbl", self:cl_t("ui1_btn_close"))

    local isDisabled = (cfg.controllerId == nil)
    self.inputGui:setButtonState("DisableBtn", isDisabled)
    self.inputGui:setText("DisableLbl", (isDisabled and "#1a1a1a" or "#ffffff") .. self:cl_t("ui1_btn_disable"))

    local chDesc = self:cl_t("ui1_no_channel")
    if cfg.channelKey then
        if cfg.inputMode == "dual_button" then
            chDesc = string.format("#ffcf33Dual-Button: [-] %s | [+] %s#ffffff", cfg.channelKey, cfg.channelKeyPos or "?")
        else
            chDesc = string.format("#ffcf33[%s] %s#ffffff", tostring(cfg.channelType), tostring(cfg.channelKey))
        end
    end
    local ctrlDisplay = cfg.controllerName and ("#ffcf33" .. cfg.controllerName .. "#ffffff") or self:cl_t("ui1_no_controller")
    self.inputGui:setText("StatusText", self:cl_t("ui1_status_fmt", ctrlDisplay, chDesc))

    if cfg.inputMode == "dual_button" then
        self.inputGui:setButtonState("InputModeBtn", true)
        self.inputGui:setText("InputModeLbl", "#1a1a1a" .. self:cl_t("ui1_mode_dual"))

        local isDualComplete = (cfg.controllerId ~= nil and cfg.channelKey ~= nil and cfg.channelKeyPos ~= nil and self.dualStep == 1)
        if isDualComplete then
            self.inputGui:setVisible("DualHintText", false)
        else
            self.inputGui:setVisible("DualHintText", true)
            local stepKey = (self.dualStep == 1) and "ui1_hint_dual_1" or "ui1_hint_dual_2"
            self.inputGui:setText("DualHintText", "#ffcf33" .. self:cl_t(stepKey))
        end
    else
        self.inputGui:setButtonState("InputModeBtn", false)
        self.inputGui:setText("InputModeLbl", "#ffffff" .. self:cl_t("ui1_mode_single"))

        local isSingleComplete = (cfg.controllerId ~= nil and cfg.channelKey ~= nil)
        if isSingleComplete then
            self.inputGui:setVisible("DualHintText", false)
        else
            self.inputGui:setVisible("DualHintText", true)
            self.inputGui:setText("DualHintText", "#ffcf33" .. self:cl_t("ui1_hint_single"))
        end
    end

    self.ctrlList = {}
    local root = getControllerSnapshot(forceRead or false)
    if root and root.controllers then
        for cid, ctrl in pairs(root.controllers) do
            table.insert(self.ctrlList, { id = cid, name = ctrl.name or cid })
        end
        table.sort(self.ctrlList, function(a, b) return a.id < b.id end)
    end

    self:cl_refreshControllerSlots()

    self.chanList = {}
    local ctrl = root and root.controllers and cfg.controllerId and root.controllers[cfg.controllerId]
    if ctrl then
        if cfg.inputMode == "single" and ctrl.axes then
            local keys = {}
            for k in pairs(ctrl.axes) do table.insert(keys, k) end
            table.sort(keys)
            for _, k in ipairs(keys) do
                local actualType = (ctrl.control_types and ctrl.control_types[k]) or "axis"
                table.insert(self.chanList, { type = actualType, key = k })
            end
        end
        if ctrl.buttons then
            local keys = {}
            for k in pairs(ctrl.buttons) do table.insert(keys, k) end
            table.sort(keys)
            for _, k in ipairs(keys) do
                table.insert(self.chanList, { type = "button", key = k })
            end
        end
    end

    self:cl_refreshChannelSlots()
end

function HIDController.cl_isChannelSelected(self, item)
    local cfg = self.cl_config
    if not cfg or not item then return false, "" end
    if cfg.inputMode == "dual_button" then
        if item.type == "button" then
            if cfg.channelKey == item.key and cfg.channelKeyPos == item.key then
                return true, " [-/+]"
            elseif cfg.channelKey == item.key then
                return true, " [-]"
            elseif cfg.channelKeyPos == item.key then
                return true, " [+]"
            end
        end
        return false, ""
    else
        local isAxisMatch = (cfg.channelType == "axis" or cfg.channelType == "onewayaxis")
            and (item.type == "axis" or item.type == "onewayaxis")
        local match = (isAxisMatch or cfg.channelType == item.type) and cfg.channelKey == item.key
        return match, ""
    end
end

function HIDController.cl_refreshControllerSlots(self)
    if not self.inputGui then return end
    local cfg = self.cl_config

    local totalCtrlPages = math.max(1, math.ceil(#self.ctrlList / CTRL_SLOT_COUNT))
    if self.ctrlPage > totalCtrlPages then self.ctrlPage = totalCtrlPages end
    if self.ctrlPage < 1 then self.ctrlPage = 1 end

    local canScrollCtrl = (#self.ctrlList > CTRL_SLOT_COUNT)
    self.inputGui:setVisible("CtrlPrevBtn", canScrollCtrl)
    self.inputGui:setVisible("CtrlNextBtn", canScrollCtrl)

    local startIdx = (self.ctrlPage - 1) * CTRL_SLOT_COUNT + 1
    for i = 0, CTRL_SLOT_COUNT - 1 do
        local entry = self.ctrlList[startIdx + i]
        local btnName = "CtrlSlot" .. i
        local lblName = "CtrlLabel" .. i
        if entry then
            local isSelected = (cfg.controllerId == entry.id)
            self.inputGui:setVisible(btnName, true)
            self.inputGui:setButtonState(btnName, isSelected)
            self.inputGui:setText(lblName, (isSelected and "#1a1a1a" or "#ffffff") .. entry.name)
        else
            self.inputGui:setButtonState(btnName, false)
            if i == 0 and #self.ctrlList == 0 then
                self.inputGui:setVisible(btnName, true)
                self.inputGui:setText(lblName, self:cl_t("ui1_no_ctrl_active"))
            else
                self.inputGui:setVisible(btnName, false)
            end
        end
    end
end

function HIDController.cl_refreshChannelSlots(self)
    if not self.inputGui then return end
    local cfg = self.cl_config

    local totalPages = math.max(1, math.ceil(#self.chanList / CHAN_SLOT_COUNT))
    if self.chanPage > totalPages then self.chanPage = totalPages end
    local canScrollChan = (#self.chanList > CHAN_SLOT_COUNT)
    self.inputGui:setVisible("PrevBtn", canScrollChan)
    self.inputGui:setVisible("PageText", canScrollChan)
    self.inputGui:setVisible("NextBtn", canScrollChan)
    self.inputGui:setText("PageText", string.format("%d / %d", self.chanPage, totalPages))

    local root = getControllerSnapshot(false)
    local ctrl = root and root.controllers and cfg.controllerId and root.controllers[cfg.controllerId]

    local axisTag = self:cl_t("ui1_tag_axis")
    local btnTag = self:cl_t("ui1_tag_button")
    local movedTag = self:cl_t("ui1_moved")
    local pressedTag = self:cl_t("ui1_pressed")
    local releasedTag = self:cl_t("ui1_released")

    local startIdx = (self.chanPage - 1) * CHAN_SLOT_COUNT + 1
    for i = 0, CHAN_SLOT_COUNT - 1 do
        local item = self.chanList[startIdx + i]
        local btnName = "ChanSlot" .. i
        local lblName = "ChanLabel" .. i
        if item and ctrl then
            local isSelected, dualRole = self:cl_isChannelSelected(item)
            local textColor = isSelected and "#1a1a1a" or "#ffffff"
            self.inputGui:setVisible(btnName, true)
            self.inputGui:setButtonState(btnName, isSelected)

            if (item.type == "axis" or item.type == "onewayaxis") and ctrl.axes then
                local val = tonumber(ctrl.axes[item.key]) or 0.0
                local marker = (math.abs(val) > 0.15) and movedTag or ""
                if item.type == "onewayaxis" then
                    self.inputGui:setText(lblName, string.format("%s[1-WAY] %s : %.3f%s", textColor, item.key, val, marker))
                else
                    self.inputGui:setText(lblName, string.format("%s%s %s : %+.3f%s", textColor, axisTag, item.key, val, marker))
                end
            elseif item.type == "button" and ctrl.buttons then
                local val = tonumber(ctrl.buttons[item.key]) or 0.0
                local st = (val == 1) and pressedTag or releasedTag
                self.inputGui:setText(lblName, string.format("%s%s %s%s : %s", textColor, btnTag, item.key, dualRole, st))
            end
        else
            self.inputGui:setButtonState(btnName, false)
            if i == 0 and #self.chanList == 0 then
                self.inputGui:setVisible(btnName, true)
                local msg = cfg.controllerId and self:cl_t("ui1_no_channels_avail") or self:cl_t("ui1_select_ctrl_first")
                self.inputGui:setText(lblName, msg)
            else
                self.inputGui:setVisible(btnName, false)
            end
        end
    end
end

function HIDController.cl_onCtrlSlotClick(self, buttonName)
    local idx = tonumber(string.match(buttonName, "CtrlSlot(%d+)"))
    local chosen = idx and self.ctrlList[(self.ctrlPage - 1) * CTRL_SLOT_COUNT + idx + 1]
    if not chosen then return end

    self.cl_config.controllerId = chosen.id
    self.cl_config.controllerName = chosen.name
    self.cl_config.claimOwner = true
    self.chanPage = 1
    self.dualStep = 1
    self.network:sendToServer("sv_updateConfig", self.cl_config)
    self:cl_refreshInputGui(false)
end

function HIDController.cl_onToggleInputMode(self)
    if self.cl_config.inputMode == "single" then
        self.cl_config.inputMode = "dual_button"
        self.dualStep = 1
    else
        self.cl_config.inputMode = "single"
    end
    self.cl_config.claimOwner = true
    self.chanPage = 1
    self.network:sendToServer("sv_updateConfig", self.cl_config)
    self:cl_refreshInputGui(false)
end

function HIDController.cl_onChanSlotClick(self, buttonName)
    local slotIdx = tonumber(string.match(buttonName, "ChanSlot(%d+)"))
    if slotIdx == nil then return end
    local item = self.chanList[(self.chanPage - 1) * CHAN_SLOT_COUNT + slotIdx + 1]
    if not item then return end

    if self.cl_config.inputMode == "dual_button" then
        if self.dualStep == 1 then
            self.cl_config.channelType = "button"
            self.cl_config.channelKey = item.key
            self.dualStep = 2
            sm.gui.displayAlertText(self:cl_t("alert_btn_neg", item.key), 2.5)
        else
            self.cl_config.channelType = "button"
            self.cl_config.channelKeyPos = item.key
            self.dualStep = 1
            sm.gui.displayAlertText(self:cl_t("alert_dual_done", tostring(self.cl_config.channelKey), item.key), 2.5)
        end
    else
        self.cl_config.channelType = item.type
        self.cl_config.channelKey = item.key
        self.cl_config.channelKeyPos = nil
        sm.gui.displayAlertText(self:cl_t("alert_chan_active", item.key), 2.0)
    end

    self.cl_config.claimOwner = true
    self.network:sendToServer("sv_updateConfig", self.cl_config)
    self:cl_refreshInputGui(false)
end

function HIDController.cl_onCtrlDisableClick(self)
    self.cl_config.controllerId = nil
    self.cl_config.controllerName = nil
    self.cl_config.channelKey = nil
    self.cl_config.channelKeyPos = nil
    self.network:sendToServer("sv_updateConfig", self.cl_config)
    self:cl_refreshInputGui(false)
end

function HIDController.cl_onCtrlPrevPage(self)
    if self.ctrlPage > 1 then
        self.ctrlPage = self.ctrlPage - 1
        self:cl_refreshControllerSlots()
    end
end

function HIDController.cl_onCtrlNextPage(self)
    local totalCtrlPages = math.max(1, math.ceil(#self.ctrlList / CTRL_SLOT_COUNT))
    if self.ctrlPage < totalCtrlPages then
        self.ctrlPage = self.ctrlPage + 1
        self:cl_refreshControllerSlots()
    end
end

function HIDController.cl_onChanPrevPage(self)
    if self.chanPage > 1 then
        self.chanPage = self.chanPage - 1
        self:cl_refreshChannelSlots()
    end
end

function HIDController.cl_onChanNextPage(self)
    local totalPages = math.max(1, math.ceil(#self.chanList / CHAN_SLOT_COUNT))
    if self.chanPage < totalPages then
        self.chanPage = self.chanPage + 1
        self:cl_refreshChannelSlots()
    end
end

function HIDController.cl_onInputCloseClick(self)
    if self.inputGui then self.inputGui:close() end
end

-- =========================================================================
-- UI 2 (TINKER / U): LAGER, SERVO, PISTON, LOGIC, ENGINE & SMOOTHING-MULTIPLIER
-- =========================================================================

function HIDController.client_onTinker(self, character, state)
    if not state then return end

    local _, hasPiston255 = getPistonStats(self.interactable)
    if hasPiston255 and (self.cl_config.pistonMax or 15) <= 15 then
        self.cl_config.pistonMax = 255
        self.network:sendToServer("sv_updateConfig", self.cl_config)
    end

    self.settingsGui = sm.gui.createGuiFromLayout("$CONTENT_DATA/Gui/Layouts/Settings.layout", false, GUI_OPTIONS)

    local callbacks = {
        BearingModeBtn = "cl_onCycleDriveMode",
        InvertBtn      = "cl_onToggleInvert",
        MultDownBtn    = "cl_onMultDown",
        MultResetBtn   = "cl_onMultReset",
        MultUpBtn      = "cl_onMultUp",
        OffDec5Btn     = "cl_onStepMinus5",
        OffDec1Btn     = "cl_onStepMinus1",
        OffInc1Btn     = "cl_onStepPlus1",
        OffInc5Btn     = "cl_onStepPlus5",
        OffDownBtn     = "cl_onStepMinus1",
        OffZeroBtn     = "cl_onOffZero",
        OffUpBtn       = "cl_onStepPlus1",
        LimitToggleBtn = "cl_onToggleLimit",
        MinAngDec5Btn  = "cl_onMinAngDec5",
        MinAngDownBtn  = "cl_onMinAngDown",
        MinAngUpBtn    = "cl_onMinAngUp",
        MinAngInc5Btn  = "cl_onMinAngInc5",
        MaxAngDec5Btn  = "cl_onMaxAngDec5",
        MaxAngDownBtn  = "cl_onMaxAngDown",
        MaxAngUpBtn    = "cl_onMaxAngUp",
        MaxAngInc5Btn  = "cl_onMaxAngInc5",
        SmoothModeBtn  = "cl_onCycleSmoothMode",
        SmoothDownBtn  = "cl_onSmoothDown",
        SmoothUpBtn    = "cl_onSmoothUp",
        ReturnModeBtn  = "cl_onToggleReturnMode",
        LangBtn        = "cl_onCycleLanguage",
        ResetAllBtn    = "cl_onResetAllSettings",
        CloseBtn       = "cl_onSettingsClose"
    }
    for widgetName, fnName in pairs(callbacks) do
        pcall(function() self.settingsGui:setButtonCallback(widgetName, fnName) end)
    end

    local editCallbacks = {
        MultEdit        = "cl_onMultEditChanged",
        OffsetEdit      = "cl_onOffsetEditChanged",
        MinAngleEdit    = "cl_onMinEditChanged",
        MaxAngleEdit    = "cl_onMaxEditChanged",
        SmoothSpeedEdit = "cl_onSmoothEditChanged"
    }
    for widgetName, fnName in pairs(editCallbacks) do
        pcall(function() self.settingsGui:setTextChangedCallback(widgetName, fnName) end)
        pcall(function() self.settingsGui:setTextAcceptedCallback(widgetName, fnName) end)
    end

    self:cl_refreshSettingsGui()
    self.settingsGui:open()
end

function HIDController.cl_buildOffsetBar(self, offset)
    local idx = math.floor((offset + 1.0) * 5.0 + 0.5)
    idx = clamp(idx, 0, 10)
    local chars = {}
    for i = 0, 10 do
        if i == idx then
            table.insert(chars, "|")
        elseif i == 5 then
            table.insert(chars, "+")
        else
            table.insert(chars, "-")
        end
    end
    return "[" .. table.concat(chars) .. "]"
end

function HIDController.cl_setRowsVisibility(self, showSpeedOffset, showLimits, showSmoothing, showSmoothMult, showReturnMode)
    local speedOffsetWidgets = {
        "MultLabel", "MultEdit", "MultDownBtn", "MultResetBtn", "MultUpBtn",
        "OffsetLabel", "OffsetEdit", "OffDec5Btn", "OffDec1Btn", "OffInc1Btn", "OffInc5Btn",
        "OffDownBtn", "OffZeroBtn", "OffUpBtn"
    }
    for _, w in ipairs(speedOffsetWidgets) do
        pcall(function() self.settingsGui:setVisible(w, showSpeedOffset) end)
    end

    local limitWidgets = {
        "MinAngleLabel", "MinAngleEdit", "MinAngDec5Btn", "MinAngDownBtn", "MinAngUpBtn", "MinAngInc5Btn",
        "MaxAngleLabel", "MaxAngleEdit", "MaxAngDec5Btn", "MaxAngDownBtn", "MaxAngUpBtn", "MaxAngInc5Btn"
    }
    for _, w in ipairs(limitWidgets) do
        pcall(function() self.settingsGui:setVisible(w, showLimits) end)
    end

    pcall(function() self.settingsGui:setVisible("SmoothModeBtn", showSmoothing) end)

    local smoothMultWidgets = { "SmoothSpeedLabel", "SmoothSpeedEdit", "SmoothDownBtn", "SmoothUpBtn" }
    for _, w in ipairs(smoothMultWidgets) do
        pcall(function() self.settingsGui:setVisible(w, showSmoothMult) end)
    end

    pcall(function() self.settingsGui:setVisible("ReturnModeBtn", showReturnMode) end)
end

function HIDController.cl_refreshSettingsGui(self)
    if not self.settingsGui then return end
    local cfg = self.cl_config
    local mode = cfg.bearingMode or "servo"
    local isPiston = (mode == "piston")
    local isServo = (mode == "servo")
    local isLogic = (mode == "logic")
    local isEngine = (mode == "engine")

    local function isEditing(w)
        return self.pendingEditTimers and self.pendingEditTimers[w] ~= nil
    end

    self.settingsGui:setText("TitleText", self:cl_t("ui2_title"))
    self.settingsGui:setText("ResetAllLbl", self:cl_t("ui2_btn_reset"))
    self.settingsGui:setText("CloseLbl", self:cl_t("ui2_btn_save"))

    if isEngine then
        self.settingsGui:setText("OffDec5Lbl", "-0.25")
        self.settingsGui:setText("OffDec1Lbl", "-0.05")
        self.settingsGui:setText("OffInc1Lbl", "+0.05")
        self.settingsGui:setText("OffInc5Lbl", "+0.25")
    else
        self.settingsGui:setText("OffDec5Lbl", "-5")
        self.settingsGui:setText("OffDec1Lbl", "-1")
        self.settingsGui:setText("OffInc1Lbl", "+1")
        self.settingsGui:setText("OffInc5Lbl", "+5")
    end

    local modeKey = "ui2_bmode_servo"
    if mode == "speed" then
        modeKey = "ui2_bmode_speed"
    elseif isPiston then
        modeKey = "ui2_mode_piston"
    elseif isLogic then
        modeKey = "ui2_mode_logic"
    elseif isEngine then
        modeKey = "ui2_mode_engine"
    end
    self.settingsGui:setButtonState("BearingModeBtn", true)
    self.settingsGui:setText("BearingModeLbl", "#1a1a1a" .. self:cl_t(modeKey))

    local invActive = (cfg.inverted == true)
    self.settingsGui:setButtonState("InvertBtn", invActive)
    self.settingsGui:setText("InvertLbl", (invActive and "#1a1a1a" or "#ffffff") .. self:cl_t(invActive and "ui2_invert_on" or "ui2_invert_off"))

    if isLogic then
        self:cl_setRowsVisibility(false, false, false, false, false)
        self.settingsGui:setVisible("LimitToggleBtn", true)
        local isSwitch = ((cfg.logicToggleMode or "button") == "switch")
        self.settingsGui:setButtonState("LimitToggleBtn", isSwitch)
        self.settingsGui:setText("LimitToggleLbl", (isSwitch and "#1a1a1a" or "#ffffff") .. self:cl_t(isSwitch and "ui2_logic_switch" or "ui2_logic_button"))
    elseif isEngine then
        self:cl_setRowsVisibility(true, false, true, true, false)
        local showCoastBtn = canUseEngineCoasting(getConnectedEngines(self.interactable))
        self.settingsGui:setVisible("LimitToggleBtn", showCoastBtn)
        local coastOn = (cfg.engineCoasting ~= false)
        self.settingsGui:setButtonState("LimitToggleBtn", coastOn)
        self.settingsGui:setText("LimitToggleLbl", (coastOn and "#1a1a1a" or "#ffffff") .. self:cl_t(coastOn and "ui2_engine_coast_on" or "ui2_engine_coast_off"))

        local multVal = cfg.speedMultiplier or 1.0
        self.settingsGui:setText("MultLabel", self:cl_t("ui2_mult_lbl", multVal))
        if not isEditing("MultEdit") then
            pcall(function() self.settingsGui:setText("MultEdit", string.format("%.2f", multVal)) end)
        end

        local off = cfg.offset or 0.0
        self.settingsGui:setText("OffsetLabel", string.format("Offset [%+.2f..%+.2f]", clamp(-1.0 + off, -1.0, 1.0), clamp(1.0 + off, -1.0, 1.0)))
        if not isEditing("OffsetEdit") then
            pcall(function() self.settingsGui:setText("OffsetEdit", string.format("%+.2f", off)) end)
        end

        local smMap = {
            off = "ui2_smooth_off",
            exponential = "ui2_smooth_exp",
            linear = "ui2_smooth_lin",
            fade_inout = "ui2_smooth_fade",
            bounce_inout = "ui2_smooth_bounce"
        }
        local curSmooth = cfg.smoothMode or "exponential"
        local smActive = (curSmooth ~= "off")
        self.settingsGui:setButtonState("SmoothModeBtn", smActive)
        self.settingsGui:setText("SmoothModeLbl", (smActive and "#1a1a1a" or "#ffffff") .. self:cl_t(smMap[curSmooth] or "ui2_smooth_lin"))
        local smMult = cfg.smoothMultiplier or 1.0
        self.settingsGui:setText("SmoothSpeedLabel", self:cl_t("ui2_smooth_mult", smMult))
        if not isEditing("SmoothSpeedEdit") then
            pcall(function() self.settingsGui:setText("SmoothSpeedEdit", string.format("%.2f", smMult)) end)
        end
    else
        self:cl_setRowsVisibility(true, true, true, true, true)
        self.settingsGui:setVisible("LimitToggleBtn", true)

        local multVal = cfg.speedMultiplier or 1.0
        self.settingsGui:setText("MultLabel", self:cl_t("ui2_mult_lbl", multVal))
        if not isEditing("MultEdit") then
            pcall(function() self.settingsGui:setText("MultEdit", string.format("%.2f", multVal)) end)
        end

        local _, hasPiston255 = getPistonStats(self.interactable)
        local maxCap = hasPiston255 and 255 or 15

        if isPiston then
            local pMin = clamp(roundInt(cfg.pistonMin or 0), 0, maxCap)
            local pMax = clamp(roundInt(cfg.pistonMax or maxCap), 0, maxCap)
            if pMin > pMax then pMin, pMax = pMax, pMin end
            local pDef = clamp(roundInt(cfg.pistonDefault or 0), pMin, pMax)
            self.settingsGui:setText("OffsetLabel", string.format("Start [%d..%d]", pMin, pMax))
            if not isEditing("OffsetEdit") then
                pcall(function() self.settingsGui:setText("OffsetEdit", tostring(pDef)) end)
            end
            self.settingsGui:setText("MinAngleLabel", "Min:")
            self.settingsGui:setText("MaxAngleLabel", "Max:")
            if not isEditing("MinAngleEdit") then
                pcall(function() self.settingsGui:setText("MinAngleEdit", tostring(pMin)) end)
            end
            if not isEditing("MaxAngleEdit") then
                pcall(function() self.settingsGui:setText("MaxAngleEdit", tostring(pMax)) end)
            end
        else
            local degOff = roundInt(cfg.bearingOffsetDeg or 0)
            local effMin = (cfg.minAngle or -90) + degOff
            local effMax = (cfg.maxAngle or 90) + degOff
            self.settingsGui:setText("OffsetLabel", string.format("Offset [%d°..%d°]", effMin, effMax))
            if not isEditing("OffsetEdit") then
                pcall(function() self.settingsGui:setText("OffsetEdit", string.format("%+d", degOff)) end)
            end
            self.settingsGui:setText("MinAngleLabel", "Winkel Min:")
            self.settingsGui:setText("MaxAngleLabel", "Winkel Max:")
            if not isEditing("MinAngleEdit") then
                pcall(function() self.settingsGui:setText("MinAngleEdit", tostring(roundInt(cfg.minAngle or -90))) end)
            end
            if not isEditing("MaxAngleEdit") then
                pcall(function() self.settingsGui:setText("MaxAngleEdit", tostring(roundInt(cfg.maxAngle or 90))) end)
            end
        end

        if isPiston or isServo then
            self.settingsGui:setButtonState("LimitToggleBtn", true)
            self.settingsGui:setText("LimitToggleLbl", "#1a1a1a" .. self:cl_t("ui2_limit_na"))
        else
            local limOn = (cfg.limitEnabled == true)
            self.settingsGui:setButtonState("LimitToggleBtn", limOn)
            self.settingsGui:setText("LimitToggleLbl", (limOn and "#1a1a1a" or "#ffffff") .. self:cl_t(limOn and "ui2_limit_on" or "ui2_limit_off"))
        end

        local smMap = {
            off = "ui2_smooth_off",
            exponential = "ui2_smooth_exp",
            linear = "ui2_smooth_lin",
            fade_inout = "ui2_smooth_fade",
            bounce_inout = "ui2_smooth_bounce"
        }
        local curSmooth = cfg.smoothMode or "exponential"
        local smActive = (curSmooth ~= "off")
        self.settingsGui:setButtonState("SmoothModeBtn", smActive)
        self.settingsGui:setText("SmoothModeLbl", (smActive and "#1a1a1a" or "#ffffff") .. self:cl_t(smMap[curSmooth] or "ui2_smooth_lin"))
        local smMult = cfg.smoothMultiplier or 1.0
        self.settingsGui:setText("SmoothSpeedLabel", self:cl_t("ui2_smooth_mult", smMult))
        if not isEditing("SmoothSpeedEdit") then
            pcall(function() self.settingsGui:setText("SmoothSpeedEdit", string.format("%.2f", smMult)) end)
        end

        local holdOn = (cfg.holdPosition == true)
        self.settingsGui:setButtonState("ReturnModeBtn", holdOn)
        self.settingsGui:setText("ReturnModeLbl", (holdOn and "#1a1a1a" or "#ffffff") .. self:cl_t(holdOn and "ui2_ret_hold" or "ui2_ret_center"))
    end

    local langSetting = cfg.language or "auto"
    local langKey = "ui2_lang_auto"
    if langSetting == "de" then
        langKey = "ui2_lang_de"
    elseif langSetting == "en" then
        langKey = "ui2_lang_en"
    end
    self.settingsGui:setButtonState("LangBtn", langSetting ~= "auto")
    self.settingsGui:setText("LangLbl", ((langSetting ~= "auto") and "#1a1a1a" or "#ffffff") .. self:cl_t(langKey))
end

function HIDController.cl_saveAndRefreshSettings(self)
    self.network:sendToServer("sv_updateConfig", self.cl_config)
    self:cl_refreshSettingsGui()
end

function HIDController.cl_onMultEditChanged(self, _, newText)
    local val = parseNumberInput(newText)
    if not val then return end
    self.cl_config.speedMultiplier = clamp(roundInt(val * 10) / 10, 0.2, 10.0)
    self.network:sendToServer("sv_updateConfig", self.cl_config)
end

function HIDController.cl_onOffsetEditChanged(self, _, newText)
    local val = parseNumberInput(newText)
    if not val then return end
    local mode = self.cl_config.bearingMode or "servo"
    if mode == "piston" then
        local _, hasPiston255 = getPistonStats(self.interactable)
        local maxCap = hasPiston255 and 255 or 15
        local pMin = clamp(roundInt(self.cl_config.pistonMin or 0), 0, maxCap)
        local pMax = clamp(roundInt(self.cl_config.pistonMax or maxCap), 0, maxCap)
        if pMin > pMax then pMin, pMax = pMax, pMin end
        self.cl_config.pistonDefault = clamp(roundInt(val), pMin, pMax)
    elseif mode == "engine" then
        self.cl_config.offset = clamp(roundInt(val * 100) / 100, -1.0, 1.0)
    else
        self.cl_config.bearingOffsetDeg = clamp(roundInt(val), -360, 360)
    end
    self.network:sendToServer("sv_updateConfig", self.cl_config)
end

function HIDController.cl_onMinEditChanged(self, _, newText)
    local val = parseNumberInput(newText)
    if not val then return end
    if self.cl_config.bearingMode == "piston" then
        local _, hasPiston255 = getPistonStats(self.interactable)
        local maxCap = hasPiston255 and 255 or 15
        local newMin = clamp(roundInt(val), 0, self.cl_config.pistonMax or maxCap)
        self.cl_config.pistonMin = newMin
        if (self.cl_config.pistonDefault or 0) < newMin then
            self.cl_config.pistonDefault = newMin
        end
    else
        self.cl_config.minAngle = clamp(roundInt(val), -360, 360)
    end
    self.network:sendToServer("sv_updateConfig", self.cl_config)
end

function HIDController.cl_onMaxEditChanged(self, _, newText)
    local val = parseNumberInput(newText)
    if not val then return end
    if self.cl_config.bearingMode == "piston" then
        local _, hasPiston255 = getPistonStats(self.interactable)
        local maxCap = hasPiston255 and 255 or 15
        local newMax = clamp(roundInt(val), self.cl_config.pistonMin or 0, maxCap)
        self.cl_config.pistonMax = newMax
        if (self.cl_config.pistonDefault or 0) > newMax then
            self.cl_config.pistonDefault = newMax
        end
    else
        self.cl_config.maxAngle = clamp(roundInt(val), -360, 360)
    end
    self.network:sendToServer("sv_updateConfig", self.cl_config)
end

function HIDController.cl_onSmoothEditChanged(self, _, newText)
    local val = parseNumberInput(newText)
    if not val then return end
    self.cl_config.smoothMultiplier = clamp(roundInt(val * 10) / 10, 0.2, 5.0)
    self.network:sendToServer("sv_updateConfig", self.cl_config)
end

function HIDController.cl_onCycleDriveMode(self)
    local engines = getConnectedEngines(self.interactable)
    if #engines > 0 then
        self.cl_config.bearingMode = "engine"
        self:cl_saveAndRefreshSettings()
        return
    end

    local pistonCount = getPistonStats(self.interactable)
    local bearingCount = getDirectBearingCount(self.interactable)
    local pureLogic = hasPureVanillaLogicChildren(self.interactable)

    if pistonCount > 0 and bearingCount == 0 then
        self.cl_config.bearingMode = "piston"
        self:cl_saveAndRefreshSettings()
        return
    end

    if pureLogic and pistonCount == 0 and bearingCount == 0 then
        self.cl_config.bearingMode = "logic"
        self:cl_saveAndRefreshSettings()
        return
    end

    local availableModes = (bearingCount > 0) and { "servo", "speed" } or DRIVE_MODES

    local cur = self.cl_config.bearingMode or "servo"
    local nextIdx = 1
    for idx, m in ipairs(availableModes) do
        if m == cur then
            nextIdx = (idx % #availableModes) + 1
            break
        end
    end
    self.cl_config.bearingMode = availableModes[nextIdx]
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onToggleInvert(self)
    self.cl_config.inverted = not self.cl_config.inverted
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onMultDown(self)
    self.cl_config.speedMultiplier = clamp(roundInt(((self.cl_config.speedMultiplier or 1.0) - 0.2) * 10) / 10, 0.2, 10.0)
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onMultReset(self)
    self.cl_config.speedMultiplier = 1.0
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onMultUp(self)
    self.cl_config.speedMultiplier = clamp(roundInt(((self.cl_config.speedMultiplier or 1.0) + 0.2) * 10) / 10, 0.2, 10.0)
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_applyStepDelta(self, deltaSteps)
    local mode = self.cl_config.bearingMode or "servo"
    if mode == "piston" then
        local _, hasPiston255 = getPistonStats(self.interactable)
        local maxCap = hasPiston255 and 255 or 15
        local pMin = clamp(roundInt(self.cl_config.pistonMin or 0), 0, maxCap)
        local pMax = clamp(roundInt(self.cl_config.pistonMax or maxCap), 0, maxCap)
        if pMin > pMax then pMin, pMax = pMax, pMin end
        self.cl_config.pistonDefault = clamp(roundInt(self.cl_config.pistonDefault or 0) + deltaSteps, pMin, pMax)
    elseif mode == "engine" then
        self.cl_config.offset = clamp(roundInt(((self.cl_config.offset or 0.0) + deltaSteps * 0.05) * 100) / 100, -1.0, 1.0)
    else
        self.cl_config.bearingOffsetDeg = clamp(roundInt(self.cl_config.bearingOffsetDeg or 0) + deltaSteps, -360, 360)
    end
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onStepMinus1(self)
    self:cl_applyStepDelta(-1)
end

function HIDController.cl_onStepPlus1(self)
    self:cl_applyStepDelta(1)
end

function HIDController.cl_onStepMinus5(self)
    self:cl_applyStepDelta(-5)
end

function HIDController.cl_onStepPlus5(self)
    self:cl_applyStepDelta(5)
end

function HIDController.cl_onOffZero(self)
    local mode = self.cl_config.bearingMode or "servo"
    if mode == "piston" then
        local _, hasPiston255 = getPistonStats(self.interactable)
        local maxCap = hasPiston255 and 255 or 15
        local pMin = clamp(roundInt(self.cl_config.pistonMin or 0), 0, maxCap)
        local pMax = clamp(roundInt(self.cl_config.pistonMax or maxCap), 0, maxCap)
        if pMin > pMax then pMin, pMax = pMax, pMin end
        self.cl_config.pistonDefault = clamp(0, pMin, pMax)
    elseif mode == "engine" then
        self.cl_config.offset = 0.0
    else
        self.cl_config.bearingOffsetDeg = 0
    end
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onToggleLimit(self)
    if self.cl_config.bearingMode == "logic" then
        self.cl_config.logicToggleMode = ((self.cl_config.logicToggleMode or "button") == "button") and "switch" or "button"
        self:cl_saveAndRefreshSettings()
    elseif self.cl_config.bearingMode == "engine" then
        self.cl_config.engineCoasting = not (self.cl_config.engineCoasting ~= false)
        self:cl_saveAndRefreshSettings()
    elseif self.cl_config.bearingMode == "speed" then
        self.cl_config.limitEnabled = not self.cl_config.limitEnabled
        self:cl_saveAndRefreshSettings()
    end
end

function HIDController.cl_applyMinDelta(self, delta)
    if self.cl_config.bearingMode == "piston" then
        local _, hasPiston255 = getPistonStats(self.interactable)
        local maxCap = hasPiston255 and 255 or 15
        local newMin = clamp(roundInt(self.cl_config.pistonMin or 0) + delta, 0, self.cl_config.pistonMax or maxCap)
        self.cl_config.pistonMin = newMin
        if (self.cl_config.pistonDefault or 0) < newMin then
            self.cl_config.pistonDefault = newMin
        end
    else
        self.cl_config.minAngle = clamp(roundInt(self.cl_config.minAngle or -90) + delta, -360, 360)
    end
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_applyMaxDelta(self, delta)
    if self.cl_config.bearingMode == "piston" then
        local _, hasPiston255 = getPistonStats(self.interactable)
        local maxCap = hasPiston255 and 255 or 15
        local newMax = clamp(roundInt(self.cl_config.pistonMax or maxCap) + delta, self.cl_config.pistonMin or 0, maxCap)
        self.cl_config.pistonMax = newMax
        if (self.cl_config.pistonDefault or 0) > newMax then
            self.cl_config.pistonDefault = newMax
        end
    else
        self.cl_config.maxAngle = clamp(roundInt(self.cl_config.maxAngle or 90) + delta, -360, 360)
    end
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onMinAngDec5(self) self:cl_applyMinDelta(-5) end
function HIDController.cl_onMinAngDown(self) self:cl_applyMinDelta(-1) end
function HIDController.cl_onMinAngUp(self)   self:cl_applyMinDelta(1)  end
function HIDController.cl_onMinAngInc5(self) self:cl_applyMinDelta(5)  end

function HIDController.cl_onMaxAngDec5(self) self:cl_applyMaxDelta(-5) end
function HIDController.cl_onMaxAngDown(self) self:cl_applyMaxDelta(-1) end
function HIDController.cl_onMaxAngUp(self)   self:cl_applyMaxDelta(1)  end
function HIDController.cl_onMaxAngInc5(self) self:cl_applyMaxDelta(5)  end

function HIDController.cl_onCycleSmoothMode(self)
    local cur = self.cl_config.smoothMode or "exponential"
    local nextIdx = 1
    for idx, m in ipairs(SMOOTH_MODES) do
        if m == cur then
            nextIdx = (idx % #SMOOTH_MODES) + 1
            break
        end
    end
    self.cl_config.smoothMode = SMOOTH_MODES[nextIdx]
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onToggleReturnMode(self)
    self.cl_config.holdPosition = not self.cl_config.holdPosition
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onSmoothDown(self)
    self.cl_config.smoothMultiplier = clamp(roundInt(((self.cl_config.smoothMultiplier or 1.0) - 0.2) * 10) / 10, 0.2, 5.0)
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onSmoothUp(self)
    self.cl_config.smoothMultiplier = clamp(roundInt(((self.cl_config.smoothMultiplier or 1.0) + 0.2) * 10) / 10, 0.2, 5.0)
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onCycleLanguage(self)
    local cur = self.cl_config.language or "auto"
    if cur == "auto" then
        self.cl_config.language = "de"
    elseif cur == "de" then
        self.cl_config.language = "en"
    else
        self.cl_config.language = "auto"
    end
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onResetAllSettings(self)
    local engines = getConnectedEngines(self.interactable)
    local keepEngine = (#engines > 0) or (self.cl_config.bearingMode == "engine")
    local pistonCount, hasPiston255 = getPistonStats(self.interactable)
    local bearingCount = getDirectBearingCount(self.interactable)
    local def = getDefaultConfig()
    def.ownerId = self.cl_config.ownerId
    def.ownerName = self.cl_config.ownerName
    def.controllerId = self.cl_config.controllerId
    def.controllerName = self.cl_config.controllerName
    def.inputMode = self.cl_config.inputMode
    def.channelType = self.cl_config.channelType
    def.channelKey = self.cl_config.channelKey
    def.channelKeyPos = self.cl_config.channelKeyPos
    def.language = self.cl_config.language
    if keepEngine then
        def.bearingMode = "engine"
    elseif pistonCount > 0 and bearingCount == 0 then
        def.bearingMode = "piston"
        if hasPiston255 then
            def.pistonMax = 255
        end
    elseif bearingCount > 0 then
        def.bearingMode = "servo"
    end
    self.cl_config = def
    self:cl_saveAndRefreshSettings()
end

function HIDController.cl_onSettingsClose(self)
    if self.pendingEditTimers then
        for editName in pairs(self.pendingEditTimers) do
            local txt = self.pendingEditTexts and self.pendingEditTexts[editName]
            self:cl_commitEditField(editName, txt)
        end
        self.pendingEditTimers = {}
        self.pendingEditTexts = {}
    end
    if self.settingsGui then
        self.settingsGui:close()
    end
end

local EDIT_DELAY_SEC = 1

function HIDController.cl_scheduleEditCommit(self, editName, newText)
    if not self.pendingEditTimers then self.pendingEditTimers = {} end
    if not self.pendingEditTexts then self.pendingEditTexts = {} end
    if type(newText) == "string" then
        self.pendingEditTexts[editName] = newText
    end
    self.pendingEditTimers[editName] = EDIT_DELAY_SEC
end

function HIDController.cl_commitEditField(self, editName, rawText)
    local cfg = self.cl_config
    if not cfg then return end

    local text = rawText
    if text == nil and self.settingsGui then
        pcall(function() text = self.settingsGui:getText(editName) end)
    end

    local val = parseNumberInput(text)
    if val ~= nil then
        local mode = cfg.bearingMode or "servo"
        if editName == "MultEdit" then
            cfg.speedMultiplier = clamp(roundInt(val * 100) / 100, 0.05, 10.0)
        elseif editName == "SmoothSpeedEdit" then
            cfg.smoothMultiplier = clamp(roundInt(val * 100) / 100, 0.05, 5.0)
        elseif editName == "OffsetEdit" then
            if mode == "piston" then
                local _, hasPiston255 = getPistonStats(self.interactable)
                local maxCap = hasPiston255 and 255 or 15
                local pMin = clamp(roundInt(cfg.pistonMin or 0), 0, maxCap)
                local pMax = clamp(roundInt(cfg.pistonMax or maxCap), 0, maxCap)
                if pMin > pMax then pMin, pMax = pMax, pMin end
                cfg.pistonDefault = clamp(roundInt(val * 100) / 100, pMin, pMax)
            elseif mode == "engine" then
                cfg.offset = clamp(roundInt(val * 100) / 100, -1.0, 1.0)
            else
                cfg.bearingOffsetDeg = clamp(roundInt(val * 100) / 100, -360, 360)
            end
        elseif editName == "MinAngleEdit" then
            if mode == "piston" then
                local _, hasPiston255 = getPistonStats(self.interactable)
                local maxCap = hasPiston255 and 255 or 15
                local newMin = clamp(roundInt(val * 100) / 100, 0, cfg.pistonMax or maxCap)
                cfg.pistonMin = newMin
                if (cfg.pistonDefault or 0) < newMin then
                    cfg.pistonDefault = newMin
                end
            else
                cfg.minAngle = clamp(roundInt(val * 100) / 100, -360, 360)
            end
        elseif editName == "MaxAngleEdit" then
            if mode == "piston" then
                local _, hasPiston255 = getPistonStats(self.interactable)
                local maxCap = hasPiston255 and 255 or 15
                local newMax = clamp(roundInt(val * 100) / 100, cfg.pistonMin or 0, maxCap)
                cfg.pistonMax = newMax
                if (cfg.pistonDefault or 0) > newMax then
                    cfg.pistonDefault = newMax
                end
            else
                cfg.maxAngle = clamp(roundInt(val * 100) / 100, -360, 360)
            end
        end
        self.network:sendToServer("sv_updateConfig", cfg)
    end

    self:cl_refreshSettingsGui()
end

function HIDController.cl_onMultEditChanged(self, _, newText)
    self:cl_scheduleEditCommit("MultEdit", newText)
end

function HIDController.cl_onOffsetEditChanged(self, _, newText)
    self:cl_scheduleEditCommit("OffsetEdit", newText)
end

function HIDController.cl_onMinEditChanged(self, _, newText)
    self:cl_scheduleEditCommit("MinAngleEdit", newText)
end

function HIDController.cl_onMaxEditChanged(self, _, newText)
    self:cl_scheduleEditCommit("MaxAngleEdit", newText)
end

function HIDController.cl_onSmoothEditChanged(self, _, newText)
    self:cl_scheduleEditCommit("SmoothSpeedEdit", newText)
end