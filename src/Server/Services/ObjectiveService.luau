--!strict
--[[
	ObjectiveService.luau
	Server-authoritative dynamic 1-20P objective progression for "MALAM DI GEDUNG FIKOM":
	- Phase1_Investigation: 12 FIKOM UMI logs/flashdisks (FikomThesisTape) & Fuses (FikomFuseItem -> FikomFuseSocket)
	- Phase2_PowerAndBroadcast: 3 F1 Master Breakers (FikomBreaker) & F1_ER2_Archive Emergency Terminal (FikomRadioConsole)
	- Phase3_BlackoutEscape: 2 Exit Shutters (FikomExitShutter) & extraction safe zones on F1_OS_Front / F1_OS_West
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BalanceConfig = require(Shared:WaitForChild("BalanceConfig"))
local Constants = require(Shared:WaitForChild("Constants"))
local LoreData = require(Shared:WaitForChild("LoreData"))
local Types = require(Shared:WaitForChild("Types"))

export type ServiceDeps = {
	playerStateService: any,
	mapControllers: any?,
	mapLayout: any?,
	onObjectiveChanged: ((snapshot: Types.ObjectiveSyncPayload) -> ())?,
	onCue: ((payload: Types.DirectorCuePayload, targetPlayer: Player?) -> ())?,
	onNoiseEvent: ((position: Vector3, floor: Types.FloorId, heat: number) -> ())?,
	onPowerRestored: (() -> ())?,
	onBroadcastComplete: (() -> ())?,
	onTapeUnlocked: ((player: Player, tapeId: string) -> ())?,
}

local ObjectiveService = {}

local DEPS: ServiceDeps = {} :: ServiceDeps
local CURRENT_PHASE: Types.RoundPhase = Constants.RoundPhases.LobbyWaiting
local SCALING: Types.MatchScaling = BalanceConfig.getMatchScaling(1)

local TAPES_COLLECTED = 0
local COLLECTED_TAPE_IDS: { string } = {}
local COLLECTED_TAPE_SET: { [string]: boolean } = {}

local PICKED_UP_FUSES: { [string]: boolean } = {}
local FILLED_SOCKETS: { [string]: boolean } = {}
local FUSES_INSERTED = 0

local FLIPPED_BREAKERS: { [string]: boolean } = {}
local BREAKERS_FLIPPED = 0
local POWER_RESTORED = false

local RADIO_ACTIVE = false
local RADIO_PROGRESS_SEC = 0
local RADIO_BROADCAST_COMPLETE = false
local RADIO_HALFWAY_ANNOUNCED = false
local RADIO_OPERATOR_LAST_PING: { [number]: number } = {}

local EXIT_SHUTTER_OPEN = false
local ESCAPED_USER_IDS: { number } = {}
local ESCAPED_SET: { [number]: boolean } = {}

local DIRTY = false
local LAST_CLOCK_SEC = 0.0
local RADIO_DURATION_MULTIPLIER = 1.0
local EFFECTIVE_RADIO_SEC = 45.0

local function isFiniteNumber(value: any): boolean
	return typeof(value) == "number" and value == value and math.abs(value) < math.huge
end

local function getInstancePosition(inst: Instance?): Vector3?
	if not inst then
		return nil
	end
	if inst:IsA("BasePart") then
		return inst.Position
	end
	if inst:IsA("Model") then
		local primary = inst.PrimaryPart
		if primary then
			return primary.Position
		end
		local part = inst:FindFirstChildWhichIsA("BasePart")
		if part then
			return part.Position
		end
	end
	return nil
end

local function getInstanceId(inst: Instance, tag: string): string?
	if tag == Constants.Tags.FikomCCTV then
		local camId = inst:GetAttribute("CameraId")
		if typeof(camId) == "string" then
			return camId
		end
	end
	local idAttr = inst:GetAttribute("Id")
	if typeof(idAttr) == "string" then
		return idAttr
	end
	return inst.Name
end

local function resolveTaggedInstance(
	targetId: string,
	tag: Types.FikomTag,
	clientInstance: Instance?
): Instance?
	if
		clientInstance
		and typeof(clientInstance) == "Instance"
		and CollectionService:HasTag(clientInstance, tag)
	then
		local id = getInstanceId(clientInstance, tag)
		if id == targetId then
			return clientInstance
		end
	end
	for _, inst in ipairs(CollectionService:GetTagged(tag)) do
		if getInstanceId(inst, tag) == targetId then
			return inst
		end
	end
	return nil
end

local function getFloorFromInstance(inst: Instance?): Types.FloorId
	if inst then
		local attr = inst:GetAttribute("Floor")
		if attr == "F1" or attr == "F2" or attr == "F3" or attr == "F4" then
			return attr
		end
	end
	return Constants.Floors.F1
end

local function getRoomFromInstance(inst: Instance?): Types.RoomId?
	if inst then
		local attr = inst:GetAttribute("Room")
		if typeof(attr) == "string" and Constants.Rooms[attr] ~= nil then
			return attr :: Types.RoomId
		end
	end
	return nil
end

local function emitCue(payload: Types.DirectorCuePayload, targetPlayer: Player?)
	if DEPS.onCue then
		DEPS.onCue(payload, targetPlayer)
	end
end

local function markDirty()
	if DEPS.onObjectiveChanged then
		DIRTY = false
		DEPS.onObjectiveChanged(ObjectiveService.getSnapshot())
	else
		DIRTY = true
	end
end

local function checkPowerRestored()
	if POWER_RESTORED then
		return
	end
	if FUSES_INSERTED >= SCALING.fusesRequired and BREAKERS_FLIPPED >= SCALING.breakersRequired then
		POWER_RESTORED = true
		if DEPS.mapControllers and typeof(DEPS.mapControllers.setFloorPower) == "function" then
			for _, floorId in ipairs(Constants.FloorOrder) do
				DEPS.mapControllers.setFloorPower(floorId, true)
			end
		end
		emitCue({
			cueType = Constants.DirectorCueTypes.SystemToast,
			soundKey = "BreakerToggleClunk",
			message = LoreData.BroadcastDialogue.PowerRestored,
			floor = Constants.Floors.F1,
			room = Constants.Rooms.F1_ER1_Logistics,
		}, nil)
		if DEPS.onPowerRestored then
			DEPS.onPowerRestored()
		end
		markDirty()
	end
end

local function completeRadioBroadcast()
	if RADIO_BROADCAST_COMPLETE then
		return
	end
	RADIO_BROADCAST_COMPLETE = true
	RADIO_ACTIVE = false
	RADIO_PROGRESS_SEC = EFFECTIVE_RADIO_SEC
	EXIT_SHUTTER_OPEN = true

	for _, console in ipairs(CollectionService:GetTagged(Constants.Tags.FikomRadioConsole)) do
		console:SetAttribute("Active", false)
		console:SetAttribute("ProgressSec", EFFECTIVE_RADIO_SEC)
	end

	for _, shutter in ipairs(CollectionService:GetTagged(Constants.Tags.FikomExitShutter)) do
		shutter:SetAttribute("IsOpen", true)
	end

	if DEPS.mapControllers then
		if typeof(DEPS.mapControllers.setExitShuttersOpen) == "function" then
			DEPS.mapControllers.setExitShuttersOpen(true)
		elseif typeof(DEPS.mapControllers.setExitShutterOpen) == "function" then
			DEPS.mapControllers.setExitShutterOpen(true)
		end
	end

	emitCue({
		cueType = Constants.DirectorCueTypes.SoundStinger,
		soundKey = "EmergencyBroadcastSiren",
		message = LoreData.BroadcastDialogue.BroadcastComplete,
		floor = Constants.Floors.F1,
		room = Constants.Rooms.F1_ER2_Archive,
	}, nil)

	if DEPS.onBroadcastComplete then
		DEPS.onBroadcastComplete()
	end
	markDirty()
end

local function setPropCollectedVisual(inst: Instance, collected: boolean)
	if DEPS.mapControllers and typeof(DEPS.mapControllers.setPropCollected) == "function" then
		DEPS.mapControllers.setPropCollected(inst, collected)
	end
	if inst:IsA("BasePart") then
		inst.Transparency = if collected then 1 else 0
		if collected then
			inst.CanCollide = false
		end
	elseif inst:IsA("Model") then
		for _, desc in ipairs(inst:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Transparency = if collected then 1 else 0
				if collected then
					desc.CanCollide = false
				end
			end
		end
	end
	for _, desc in ipairs(inst:GetDescendants()) do
		if desc:IsA("ProximityPrompt") then
			desc.Enabled = not collected
		end
	end
	if inst:IsA("ProximityPrompt") then
		inst.Enabled = not collected
	end
end

local function resetWorldAttributes()
	if DEPS.mapControllers and typeof(DEPS.mapControllers.resetInteractiveProps) == "function" then
		DEPS.mapControllers.resetInteractiveProps()
	end
	for _, tape in ipairs(CollectionService:GetTagged(Constants.Tags.FikomThesisTape)) do
		tape:SetAttribute("Collected", false)
		setPropCollectedVisual(tape, false)
	end
	for _, fuse in ipairs(CollectionService:GetTagged(Constants.Tags.FikomFuseItem)) do
		fuse:SetAttribute("PickedUp", false)
		setPropCollectedVisual(fuse, false)
	end
	for _, socket in ipairs(CollectionService:GetTagged(Constants.Tags.FikomFuseSocket)) do
		socket:SetAttribute("HasFuse", false)
	end
	for _, breaker in ipairs(CollectionService:GetTagged(Constants.Tags.FikomBreaker)) do
		breaker:SetAttribute("IsOn", false)
	end
	for _, console in ipairs(CollectionService:GetTagged(Constants.Tags.FikomRadioConsole)) do
		console:SetAttribute("Active", false)
		console:SetAttribute("ProgressSec", 0)
	end
	for _, shutter in ipairs(CollectionService:GetTagged(Constants.Tags.FikomExitShutter)) do
		shutter:SetAttribute("IsOpen", false)
	end
end

function ObjectiveService.setRadioDurationMultiplier(mult: number)
	if isFiniteNumber(mult) and mult > 0 then
		RADIO_DURATION_MULTIPLIER = mult
	else
		RADIO_DURATION_MULTIPLIER = 1.0
	end
	EFFECTIVE_RADIO_SEC =
		math.max(10, math.floor(SCALING.radioBroadcastSeconds * RADIO_DURATION_MULTIPLIER + 0.5))
	markDirty()
end

function ObjectiveService.init(deps: ServiceDeps)
	DEPS = deps
end

function ObjectiveService.setPhase(phase: Types.RoundPhase)
	if CURRENT_PHASE == phase then
		return
	end
	CURRENT_PHASE = phase
	markDirty()
end

function ObjectiveService.configureForLobby(scaling: Types.MatchScaling)
	SCALING = scaling
	EFFECTIVE_RADIO_SEC =
		math.max(10, math.floor(SCALING.radioBroadcastSeconds * RADIO_DURATION_MULTIPLIER + 0.5))
	TAPES_COLLECTED = 0
	table.clear(COLLECTED_TAPE_IDS)
	table.clear(COLLECTED_TAPE_SET)
	table.clear(PICKED_UP_FUSES)
	table.clear(FILLED_SOCKETS)
	FUSES_INSERTED = 0
	table.clear(FLIPPED_BREAKERS)
	BREAKERS_FLIPPED = 0
	POWER_RESTORED = false
	RADIO_ACTIVE = false
	RADIO_PROGRESS_SEC = 0
	RADIO_BROADCAST_COMPLETE = false
	RADIO_HALFWAY_ANNOUNCED = false
	table.clear(RADIO_OPERATOR_LAST_PING)
	EXIT_SHUTTER_OPEN = false
	table.clear(ESCAPED_USER_IDS)
	table.clear(ESCAPED_SET)

	resetWorldAttributes()
	markDirty()
end

function ObjectiveService.resetForNewRound(scaling: Types.MatchScaling)
	ObjectiveService.configureForLobby(scaling)
end

function ObjectiveService.isDirty(): boolean
	return DIRTY
end

function ObjectiveService.clearDirty()
	DIRTY = false
end

function ObjectiveService.isPowerRestored(): boolean
	return POWER_RESTORED
end

function ObjectiveService.isRadioBroadcastComplete(): boolean
	return RADIO_BROADCAST_COMPLETE
end

function ObjectiveService.isExitShutterOpen(): boolean
	return EXIT_SHUTTER_OPEN
end

function ObjectiveService.arePhase1GoalsMet(): boolean
	return TAPES_COLLECTED >= SCALING.thesisTapesRequired
		and FUSES_INSERTED >= SCALING.fusesRequired
end

function ObjectiveService.openExitShutters()
	if EXIT_SHUTTER_OPEN then
		return
	end
	EXIT_SHUTTER_OPEN = true
	for _, shutter in ipairs(CollectionService:GetTagged(Constants.Tags.FikomExitShutter)) do
		shutter:SetAttribute("IsOpen", true)
	end
	if DEPS.mapControllers then
		if typeof(DEPS.mapControllers.setExitShuttersOpen) == "function" then
			DEPS.mapControllers.setExitShuttersOpen(true)
		elseif typeof(DEPS.mapControllers.setExitShutterOpen) == "function" then
			DEPS.mapControllers.setExitShutterOpen(true)
		end
	end
	markDirty()
end

function ObjectiveService.tryExtractPlayer(player: Player): boolean
	if not EXIT_SHUTTER_OPEN then
		return false
	end
	if ESCAPED_SET[player.UserId] then
		return false
	end
	if not DEPS.playerStateService.markEscaped(player) then
		return false
	end
	ESCAPED_SET[player.UserId] = true
	table.insert(ESCAPED_USER_IDS, player.UserId)
	emitCue({
		cueType = Constants.DirectorCueTypes.SystemToast,
		message = string.format("%s berhasil keluar dari Gedung FIKOM UMI!", player.Name),
		floor = Constants.Floors.F1,
		room = Constants.Rooms.F1_OS_Front,
	}, nil)
	markDirty()
	return true
end

function ObjectiveService.handleInteract(
	player: Player,
	payload: Types.InteractRequestPayload,
	nowSec: number?
): (boolean, string?)
	if typeof(payload) ~= "table" then
		return false, "InvalidPayload"
	end
	if typeof(payload.tag) ~= "string" or Constants.Tags[payload.tag] == nil then
		return false, "InvalidTag"
	end
	if typeof(payload.action) ~= "string" or Constants.InteractActions[payload.action] == nil then
		return false, "InvalidAction"
	end

	local pState = DEPS.playerStateService.getState(player.UserId)
	if not pState then
		return false, "UnknownPlayer"
	end

	local action = payload.action
	local tag: Types.FikomTag = payload.tag
	local targetId: string = if typeof(payload.targetId) == "string" then payload.targetId else ""

	-- P0-1: Authoritatively resolve ExitHide spotId & tag (allows empty targetId & Locker/UnderDesk)
	if action == Constants.InteractActions.ExitHide then
		if pState.status ~= Constants.PlayerStatuses.Hidden then
			return false, "NotHidden"
		end
		if #targetId == 0 and pState.hidingSpotId then
			targetId = pState.hidingSpotId
		end
		if pState.hidingTag then
			tag = pState.hidingTag
		end
	elseif action == Constants.InteractActions.AccessCCTV then
		if
			pState.status ~= Constants.PlayerStatuses.Alive
			and pState.status ~= Constants.PlayerStatuses.Spectating
		then
			return false, "InvalidStatus"
		end
	else
		if pState.status ~= Constants.PlayerStatuses.Alive then
			return false, "PlayerNotAlive"
		end
	end

	if #targetId == 0 or #targetId > 96 then
		return false, "InvalidTargetId"
	end

	local inst = resolveTaggedInstance(targetId, tag, payload.targetInstance)
	if not inst and action == Constants.InteractActions.ExitHide then
		local altTag: Types.FikomTag = if tag == Constants.Tags.FikomLocker
			then Constants.Tags.FikomUnderDesk
			else Constants.Tags.FikomLocker
		inst = resolveTaggedInstance(targetId, altTag, nil)
		if inst then
			tag = altTag
		end
	end
	if not inst then
		return false, "TargetNotFound"
	end

	local targetPos = getInstancePosition(inst)
	local playerPos = DEPS.playerStateService.getPlayerPosition(player.UserId)
	if not playerPos then
		return false, "NoPlayerPosition"
	end

	-- Server-authoritative distance validation (skip for dead/spectating CCTV viewers)
	if not (action == Constants.InteractActions.AccessCCTV and pState.status == "Spectating") then
		if targetPos then
			local dist = (targetPos - playerPos).Magnitude
			if not isFiniteNumber(dist) or dist > Constants.MAX_INTERACT_DISTANCE then
				return false, "TooFar"
			end
		end
	end

	local floor = getFloorFromInstance(inst)
	local room = getRoomFromInstance(inst)

	if action == Constants.InteractActions.ToggleDoor and tag == Constants.Tags.FikomDoor then
		if inst:GetAttribute("Locked") == true then
			emitCue({
				cueType = Constants.DirectorCueTypes.SoundStinger,
				soundKey = "DoorLockedRattle",
				floor = floor,
				room = room,
				worldPosition = targetPos,
			}, nil)
			return false, "DoorLocked"
		end
		local newOpen = not (inst:GetAttribute("IsOpen") == true)
		if DEPS.mapControllers and typeof(DEPS.mapControllers.toggleDoor) == "function" then
			newOpen = DEPS.mapControllers.toggleDoor(targetId)
		else
			inst:SetAttribute("IsOpen", newOpen)
		end
		emitCue({
			cueType = Constants.DirectorCueTypes.SoundStinger,
			soundKey = "DoorCreakOpen",
			floor = floor,
			room = room,
			worldPosition = targetPos,
		}, nil)
		return true, if newOpen then "Opened" else "Closed"
	elseif
		action == Constants.InteractActions.EnterHide
		and (tag == Constants.Tags.FikomLocker or tag == Constants.Tags.FikomUnderDesk)
	then
		local ok = false
		local hidePos: Vector3? = targetPos
		if DEPS.mapControllers and typeof(DEPS.mapControllers.tryEnterHidingSpot) == "function" then
			local entered, spotPos = DEPS.mapControllers.tryEnterHidingSpot(targetId, player.UserId)
			ok = entered
			if spotPos then
				hidePos = spotPos
			end
		else
			local occ = inst:GetAttribute("OccupantUserId")
			if occ == nil or occ == 0 then
				inst:SetAttribute("OccupantUserId", player.UserId)
				ok = true
			end
		end
		if not ok then
			return false, "HidingSpotOccupied"
		end
		DEPS.playerStateService.enterHiding(player, targetId, hidePos, false, tag)
		return true, "EnteredHide"
	elseif
		action == Constants.InteractActions.ExitHide
		and (tag == Constants.Tags.FikomLocker or tag == Constants.Tags.FikomUnderDesk)
	then
		local exitPos: Vector3? = if targetPos
			then targetPos + Vector3.new(0, 0, Constants.HIDING_EXIT_OFFSET_STUDS)
			else nil
		if DEPS.mapControllers and typeof(DEPS.mapControllers.exitHidingSpot) == "function" then
			local _, outPos = DEPS.mapControllers.exitHidingSpot(targetId, player.UserId)
			if outPos then
				exitPos = outPos
			end
		else
			if inst:GetAttribute("OccupantUserId") == player.UserId then
				inst:SetAttribute("OccupantUserId", 0)
			end
		end
		DEPS.playerStateService.exitHiding(player, exitPos)
		return true, "ExitedHide"
	elseif
		action == Constants.InteractActions.CollectTape
		and tag == Constants.Tags.FikomThesisTape
	then
		if COLLECTED_TAPE_SET[targetId] or inst:GetAttribute("Collected") == true then
			return false, "AlreadyCollected"
		end
		COLLECTED_TAPE_SET[targetId] = true
		table.insert(COLLECTED_TAPE_IDS, targetId)
		TAPES_COLLECTED += 1
		inst:SetAttribute("Collected", true)
		setPropCollectedVisual(inst, true)
		DEPS.playerStateService.recordTapeCollected(player.UserId, targetId)
		if DEPS.onTapeUnlocked then
			DEPS.onTapeUnlocked(player, targetId)
		end
		emitCue({
			cueType = Constants.DirectorCueTypes.LoreUnlocked,
			soundKey = "ThesisTapePickup",
			loreId = targetId,
			floor = floor,
			room = room,
			worldPosition = targetPos,
		}, nil)
		markDirty()
		return true, "TapeCollected"
	elseif
		action == Constants.InteractActions.PickupFuse and tag == Constants.Tags.FikomFuseItem
	then
		if PICKED_UP_FUSES[targetId] or inst:GetAttribute("PickedUp") == true then
			return false, "AlreadyPickedUp"
		end
		if not DEPS.playerStateService.addFuse(player.UserId) then
			return false, "InventoryFull"
		end
		PICKED_UP_FUSES[targetId] = true
		inst:SetAttribute("PickedUp", true)
		setPropCollectedVisual(inst, true)
		emitCue({
			cueType = Constants.DirectorCueTypes.SystemToast,
			soundKey = "UIClick",
			message = "Sekring diambil — pasang di Panel Listrik F1!",
			floor = floor,
			room = room,
		}, player)
		markDirty()
		return true, "FusePickedUp"
	elseif
		action == Constants.InteractActions.InsertFuse and tag == Constants.Tags.FikomFuseSocket
	then
		if FILLED_SOCKETS[targetId] or inst:GetAttribute("HasFuse") == true then
			return false, "SocketOccupied"
		end
		if not DEPS.playerStateService.consumeFuse(player.UserId) then
			return false, "NoFuseCarried"
		end
		FILLED_SOCKETS[targetId] = true
		FUSES_INSERTED += 1
		inst:SetAttribute("HasFuse", true)
		emitCue({
			cueType = Constants.DirectorCueTypes.SoundStinger,
			soundKey = "FuseInsertSnap",
			floor = floor,
			room = room,
			worldPosition = targetPos,
		}, nil)
		if DEPS.onNoiseEvent and targetPos then
			DEPS.onNoiseEvent(targetPos, floor, 45)
		end
		checkPowerRestored()
		markDirty()
		return true, "FuseInserted"
	elseif
		action == Constants.InteractActions.FlipBreaker and tag == Constants.Tags.FikomBreaker
	then
		if FLIPPED_BREAKERS[targetId] or inst:GetAttribute("IsOn") == true then
			return false, "BreakerAlreadyOn"
		end
		FLIPPED_BREAKERS[targetId] = true
		BREAKERS_FLIPPED += 1
		inst:SetAttribute("IsOn", true)
		emitCue({
			cueType = Constants.DirectorCueTypes.SoundStinger,
			soundKey = "BreakerToggleClunk",
			floor = floor,
			room = room,
			worldPosition = targetPos,
		}, nil)
		if DEPS.onNoiseEvent and targetPos then
			DEPS.onNoiseEvent(targetPos, floor, 68)
		end
		checkPowerRestored()
		markDirty()
		return true, "BreakerFlipped"
	elseif
		action == Constants.InteractActions.OperateRadio
		and tag == Constants.Tags.FikomRadioConsole
	then
		if not POWER_RESTORED then
			return false, "PowerNotRestored"
		end
		if RADIO_BROADCAST_COMPLETE then
			return true, "BroadcastAlreadyComplete"
		end
		-- P0-4: Latch/toggle radio transmission cleanly so players don't spam E
		RADIO_ACTIVE = true
		RADIO_OPERATOR_LAST_PING[player.UserId] = nowSec or LAST_CLOCK_SEC
		inst:SetAttribute("Active", true)
		if DEPS.onNoiseEvent and targetPos then
			DEPS.onNoiseEvent(targetPos, Constants.Floors.F1, 72)
		end
		markDirty()
		return true, "RadioTransmitting"
	elseif action == Constants.InteractActions.AccessCCTV and tag == Constants.Tags.FikomCCTV then
		return true, "CCTVAccessGranted"
	elseif
		action == Constants.InteractActions.TriggerExit
		and tag == Constants.Tags.FikomExitShutter
	then
		if not EXIT_SHUTTER_OPEN then
			return false, "ExitLocked"
		end
		if ObjectiveService.tryExtractPlayer(player) then
			return true, "Extracted"
		end
		return false, "CannotExtract"
	end

	return false, "UnsupportedAction"
end

function ObjectiveService.step(dt: number, nowSec: number?)
	if dt <= 0 then
		return
	end
	local clockNow = nowSec or (LAST_CLOCK_SEC + dt)
	LAST_CLOCK_SEC = clockNow

	-- Advance F1_ER2_Archive emergency broadcast/server terminal when powered and latched
	if POWER_RESTORED and not RADIO_BROADCAST_COMPLETE then
		local consoleList = CollectionService:GetTagged(Constants.Tags.FikomRadioConsole)
		local consolePos = if #consoleList > 0 then getInstancePosition(consoleList[1]) else nil
		local activeOperators = 0

		for userId in pairs(RADIO_OPERATOR_LAST_PING) do
			local pState = DEPS.playerStateService.getState(userId)
			if pState and pState.status == Constants.PlayerStatuses.Alive then
				local near = true
				if consolePos then
					local pPos = DEPS.playerStateService.getPlayerPosition(userId)
					near = pPos ~= nil
						and (pPos - consolePos).Magnitude <= Constants.MAX_INTERACT_DISTANCE + 4
				end
				if near then
					activeOperators += 1
				else
					RADIO_OPERATOR_LAST_PING[userId] = nil
				end
			else
				RADIO_OPERATOR_LAST_PING[userId] = nil
			end
		end

		if activeOperators > 0 then
			RADIO_ACTIVE = true
			RADIO_PROGRESS_SEC = math.min(EFFECTIVE_RADIO_SEC, RADIO_PROGRESS_SEC + dt)
			for _, console in ipairs(consoleList) do
				console:SetAttribute("Active", true)
				console:SetAttribute("ProgressSec", math.floor(RADIO_PROGRESS_SEC * 10 + 0.5) / 10)
			end
			if not RADIO_HALFWAY_ANNOUNCED and RADIO_PROGRESS_SEC >= EFFECTIVE_RADIO_SEC * 0.5 then
				RADIO_HALFWAY_ANNOUNCED = true
				emitCue({
					cueType = Constants.DirectorCueTypes.SystemToast,
					soundKey = "RadioStaticLoop",
					message = LoreData.BroadcastDialogue.BroadcastHalfway,
					floor = Constants.Floors.F1,
					room = Constants.Rooms.F1_ER2_Archive,
				}, nil)
			end
			DIRTY = true
			if RADIO_PROGRESS_SEC >= EFFECTIVE_RADIO_SEC then
				completeRadioBroadcast()
			end
		elseif RADIO_ACTIVE then
			RADIO_ACTIVE = false
			for _, console in ipairs(consoleList) do
				console:SetAttribute("Active", false)
			end
			DIRTY = true
		end
	end

	-- Auto-extract alive players entering open Extraction safe zones during Phase 3
	if EXIT_SHUTTER_OPEN and CURRENT_PHASE == Constants.RoundPhases.Phase3_BlackoutEscape then
		local zones = CollectionService:GetTagged(Constants.Tags.FikomSafeZone)
		local shutters = CollectionService:GetTagged(Constants.Tags.FikomExitShutter)
		for userId, pState in pairs(DEPS.playerStateService.getAllStates()) do
			if pState.status == Constants.PlayerStatuses.Alive then
				local pPos = DEPS.playerStateService.getPlayerPosition(userId)
				if pPos then
					local extracted = false
					for _, zone in ipairs(zones) do
						if
							zone:GetAttribute("ZoneType") == "Extraction" and zone:IsA("BasePart")
						then
							local half = zone.Size * 0.5
							local rel = zone.CFrame:PointToObjectSpace(pPos)
							if
								math.abs(rel.X) <= half.X + 1.5
								and math.abs(rel.Y) <= half.Y + 3.0
								and math.abs(rel.Z) <= half.Z + 1.5
							then
								extracted = ObjectiveService.tryExtractPlayer(pState.player)
								break
							end
						end
					end
					if not extracted then
						for _, shutter in ipairs(shutters) do
							local sPos = getInstancePosition(shutter)
							if sPos and (pPos - sPos).Magnitude <= 8.0 then
								ObjectiveService.tryExtractPlayer(pState.player)
								break
							end
						end
					end
				end
			end
		end
	end
end

function ObjectiveService.handlePromptTriggered(
	prompt: ProximityPrompt,
	player: Player,
	nowSec: number?
): (boolean, string?)
	if not prompt or not player then
		return false, "InvalidPrompt"
	end
	local parent = prompt.Parent
	if not parent then
		return false, "NoParent"
	end
	local tagAttr = prompt:GetAttribute("FikomTag") or prompt:GetAttribute("Tag")
	local idAttr = prompt:GetAttribute("TargetId") or prompt:GetAttribute("PropId")
	local resolvedTag: Types.FikomTag? = nil
	if typeof(tagAttr) == "string" and Constants.Tags[tagAttr] ~= nil then
		resolvedTag = tagAttr :: Types.FikomTag
	else
		for tagName in pairs(Constants.Tags) do
			if CollectionService:HasTag(parent, tagName) then
				resolvedTag = tagName :: Types.FikomTag
				break
			end
		end
	end
	if not resolvedTag then
		return false, "NoTag"
	end
	local targetId = if typeof(idAttr) == "string" and #idAttr > 0
		then idAttr
		else (getInstanceId(parent, resolvedTag) or parent.Name)
	local pState = DEPS.playerStateService.getState(player.UserId)
	local action: Types.InteractAction = Constants.InteractActions.ToggleDoor
	if resolvedTag == Constants.Tags.FikomDoor then
		action = Constants.InteractActions.ToggleDoor
	elseif
		resolvedTag == Constants.Tags.FikomLocker
		or resolvedTag == Constants.Tags.FikomUnderDesk
	then
		action = if pState and pState.status == Constants.PlayerStatuses.Hidden
			then Constants.InteractActions.ExitHide
			else Constants.InteractActions.EnterHide
	elseif resolvedTag == Constants.Tags.FikomThesisTape then
		action = Constants.InteractActions.CollectTape
	elseif resolvedTag == Constants.Tags.FikomFuseItem then
		action = Constants.InteractActions.PickupFuse
	elseif resolvedTag == Constants.Tags.FikomFuseSocket then
		action = Constants.InteractActions.InsertFuse
	elseif resolvedTag == Constants.Tags.FikomBreaker then
		action = Constants.InteractActions.FlipBreaker
	elseif resolvedTag == Constants.Tags.FikomRadioConsole then
		action = Constants.InteractActions.OperateRadio
	elseif resolvedTag == Constants.Tags.FikomCCTV then
		action = Constants.InteractActions.AccessCCTV
	elseif resolvedTag == Constants.Tags.FikomExitShutter then
		action = Constants.InteractActions.TriggerExit
	else
		return false, "UnsupportedTag"
	end
	return ObjectiveService.handleInteract(player, {
		targetId = targetId,
		tag = resolvedTag,
		action = action,
		targetInstance = parent,
	}, nowSec)
end

function ObjectiveService.getSnapshot(): Types.ObjectiveSyncPayload
	local tapeCopy = table.clone(COLLECTED_TAPE_IDS)
	local escapedCopy = table.clone(ESCAPED_USER_IDS)
	return {
		phase = CURRENT_PHASE,
		tapesCollected = TAPES_COLLECTED,
		tapesRequired = SCALING.thesisTapesRequired,
		collectedTapeIds = tapeCopy,
		fusesInserted = FUSES_INSERTED,
		fusesRequired = SCALING.fusesRequired,
		breakersFlipped = BREAKERS_FLIPPED,
		breakersRequired = SCALING.breakersRequired,
		powerRestored = POWER_RESTORED,
		radioProgressSec = math.floor(RADIO_PROGRESS_SEC * 10 + 0.5) / 10,
		radioRequiredSec = EFFECTIVE_RADIO_SEC,
		radioBroadcastComplete = RADIO_BROADCAST_COMPLETE,
		exitShutterOpen = EXIT_SHUTTER_OPEN,
		escapedUserIds = escapedCopy,
	}
end

return ObjectiveService
