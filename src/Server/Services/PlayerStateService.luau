--!strict
--[[
	PlayerStateService.luau
	Server-authoritative player vitals, movement, sanity, anti-zerg Crowd-Noise Heat,
	flashlight battery, hiding state, inventory, 45s bleed-out, and 3.5s co-op revive
	for 1-20 concurrent players in "MALAM DI GEDUNG FIKOM".
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BalanceConfig = require(Shared:WaitForChild("BalanceConfig"))
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

export type PlayerRuntimeState = {
	player: Player,
	userId: number,
	name: string,
	status: Types.PlayerStatus,
	movement: Types.MovementState,
	floor: Types.FloorId,
	room: Types.RoomId?,
	position: Vector3,
	health: number,
	stamina: number,
	sanity: number,
	battery: number,
	crowdNoise: number,
	noiseBand: Types.NoiseBand,
	flashlightOn: boolean,
	bleedoutRemaining: number,
	carryingFuse: boolean,
	fusesCarried: number,
	fusesInstalled: number,
	tapesCollected: number,
	collectedTapeIds: { [string]: boolean },
	hidingSpotId: string?,
	hidingTag: Types.FikomTag?,
	hidingEnteredAt: number,
	seenEnteringHide: boolean,
	reviveTargetUserId: number?,
	reviveHoldActive: boolean,
	incomingReviveProgress: number,
	revivesPerformed: number,
	cctvPingsSent: number,
	peakCrowdNoise: number,
	chaseSurvivalSec: number,
	flashlightAimPitch: number,
	flashlightAimYaw: number,
	flashlightAimDirty: boolean,
	lookDirection: Vector3?,
	lastHeadLook: Vector3?,
	voiceNoise: number,
	voiceActive: boolean,
	lastNoiseAlertTime: number,
}

export type NoiseHotspot = {
	userId: number,
	position: Vector3,
	floor: Types.FloorId,
	room: Types.RoomId?,
	heat: number,
	clusterSize: number,
	sprintingCount: number,
	band: Types.NoiseBand,
}

export type StepContext = {
	mapLayout: any?,
	entityPositions: { Vector3 }?,
	powerRestored: boolean?,
	blackoutActive: boolean?,
	nowSec: number?,
}

export type ServiceDeps = {
	mapLayout: any?,
	mapControllers: any?,
	onCue: ((payload: Types.DirectorCuePayload, targetPlayer: Player?) -> ())?,
	onPlayerStateChanged: ((userId: number, status: Types.PlayerStatus) -> ())?,
	onZergSpike: ((hotspot: NoiseHotspot) -> ())?,
}

local PlayerStateService = {}

local STATES: { [number]: PlayerRuntimeState } = {}
local DEPS: ServiceDeps = {}
local LAST_HOTSPOT: NoiseHotspot? = nil
local LAST_CLOCK_SEC = 0.0
local SANITY_DRAIN_MULTIPLIER = 1.0
local VOICE_CHAT_INITIALIZED = false
local ZERG_ALERT_COOLDOWN_SEC = 5.0
local ENTITY_NEAR_RANGE_STUDS = 36.0
local MAX_FUSES_CARRIED = 1

local function isFiniteNumber(value: any): boolean
	return typeof(value) == "number" and value == value and math.abs(value) < math.huge
end

local function getCharacterRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	return nil
end

local function getCharacterHumanoid(player: Player): Humanoid?
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChildOfClass("Humanoid")
end

local function setRootAnchored(player: Player, anchored: boolean)
	local root = getCharacterRoot(player)
	if root then
		root.Anchored = anchored
	end
end

local function mirrorPlayerAttributes(state: PlayerRuntimeState)
	local player = state.player
	if not player then
		return
	end
	local revivePct = math.clamp(
		math.floor((state.incomingReviveProgress / BalanceConfig.REVIVE_DURATION_SEC) * 100 + 0.5),
		0,
		100
	)
	player:SetAttribute(Constants.PlayerAttributes.Status, state.status)
	player:SetAttribute(Constants.PlayerAttributes.HidingSpotId, state.hidingSpotId or "")
	player:SetAttribute(Constants.PlayerAttributes.HidingTag, state.hidingTag or "")
	player:SetAttribute(Constants.PlayerAttributes.ReviveProgress, revivePct)
	player:SetAttribute(
		Constants.PlayerAttributes.ReviveTargetUserId,
		state.reviveTargetUserId or 0
	)
	player:SetAttribute(Constants.PlayerAttributes.VoiceNoise, math.floor(state.voiceNoise + 0.5))
end

local function applyWalkSpeed(state: PlayerRuntimeState)
	local hum = getCharacterHumanoid(state.player)
	if not hum then
		return
	end
	if state.status == Constants.PlayerStatuses.Downed then
		hum.WalkSpeed = Constants.SPEED_DOWNED_CRAWL
	elseif
		state.status == Constants.PlayerStatuses.Hidden
		or state.status == Constants.PlayerStatuses.Dead
		or state.status == Constants.PlayerStatuses.Spectating
		or state.status == Constants.PlayerStatuses.Escaped
	then
		hum.WalkSpeed = 0
	elseif state.movement == Constants.MovementStates.Sprint then
		hum.WalkSpeed = BalanceConfig.PLAYER_SPRINT_SPEED
	elseif state.movement == Constants.MovementStates.Crouch then
		hum.WalkSpeed = BalanceConfig.PLAYER_CROUCH_SPEED
	else
		hum.WalkSpeed = BalanceConfig.PLAYER_WALK_SPEED
	end
end

local function emitCue(payload: Types.DirectorCuePayload, targetPlayer: Player?)
	if DEPS.onCue then
		DEPS.onCue(payload, targetPlayer)
	end
end

local function emitStatusChanged(state: PlayerRuntimeState)
	mirrorPlayerAttributes(state)
	if DEPS.onPlayerStateChanged then
		DEPS.onPlayerStateChanged(state.userId, state.status)
	end
end

local function clearMedicReviveLink(medic: PlayerRuntimeState)
	medic.reviveTargetUserId = nil
	medic.reviveHoldActive = false
	mirrorPlayerAttributes(medic)
end

local function cancelIncomingRevives(targetUserId: number)
	for _, state in pairs(STATES) do
		if state.reviveTargetUserId == targetUserId then
			clearMedicReviveLink(state)
		end
	end
end

function PlayerStateService.init(deps: ServiceDeps?)
	if deps then
		DEPS = deps
	end
	PlayerStateService.initVoiceChatHook()
end

function PlayerStateService.setSanityDrainMultiplier(mult: number)
	if isFiniteNumber(mult) and mult > 0 then
		SANITY_DRAIN_MULTIPLIER = mult
	else
		SANITY_DRAIN_MULTIPLIER = 1.0
	end
end

function PlayerStateService.getSanityDrainMultiplier(): number
	return SANITY_DRAIN_MULTIPLIER
end

function PlayerStateService.initVoiceChatHook(): boolean
	if VOICE_CHAT_INITIALIZED then
		return true
	end
	VOICE_CHAT_INITIALIZED = true
	if not Constants.VoiceNoise.ENABLED_BY_DEFAULT then
		return false
	end
	local ok, vcs = pcall(function()
		return game:GetService("VoiceChatService")
	end)
	return ok and vcs ~= nil
end

function PlayerStateService.reportVoiceActivity(userId: number, level: number)
	local state = STATES[userId]
	if not state or not isFiniteNumber(level) then
		return
	end
	local clamped = math.clamp(level, 0, 100)
	state.voiceNoise = clamped
	state.voiceActive = clamped > 5
	state.player:SetAttribute(Constants.PlayerAttributes.VoiceNoise, math.floor(clamped + 0.5))
end

function PlayerStateService.getState(userId: number): PlayerRuntimeState?
	return STATES[userId]
end

function PlayerStateService.getAllStates(): { [number]: PlayerRuntimeState }
	return STATES
end

function PlayerStateService.registerPlayer(player: Player): PlayerRuntimeState
	local userId = player.UserId
	local existing = STATES[userId]
	if existing then
		existing.player = player
		return existing
	end

	local root = getCharacterRoot(player)
	local startPos = if root then root.Position else Vector3.new(0, 4, 0)
	local startFloor: Types.FloorId = Constants.Floors.F1
	local startRoom: Types.RoomId? = Constants.Rooms.F1_WS_WorkingSpace
	if DEPS.mapLayout and typeof(DEPS.mapLayout.getRoomAtPosition) == "function" then
		local f, r = DEPS.mapLayout.getRoomAtPosition(startPos)
		if f then
			startFloor = f
		end
		startRoom = r
	end

	local state: PlayerRuntimeState = {
		player = player,
		userId = userId,
		name = player.Name,
		status = Constants.PlayerStatuses.Alive,
		movement = Constants.MovementStates.Walk,
		floor = startFloor,
		room = startRoom,
		position = startPos,
		health = 100,
		stamina = BalanceConfig.MAX_STAMINA,
		sanity = BalanceConfig.MAX_SANITY,
		battery = BalanceConfig.MAX_FLASHLIGHT_BATTERY,
		crowdNoise = 0,
		noiseBand = Constants.NoiseBands.Quiet,
		flashlightOn = false,
		bleedoutRemaining = 0,
		carryingFuse = false,
		fusesCarried = 0,
		fusesInstalled = 0,
		tapesCollected = 0,
		collectedTapeIds = {},
		hidingSpotId = nil,
		hidingTag = nil,
		hidingEnteredAt = 0,
		seenEnteringHide = false,
		reviveTargetUserId = nil,
		reviveHoldActive = false,
		incomingReviveProgress = 0,
		revivesPerformed = 0,
		cctvPingsSent = 0,
		peakCrowdNoise = 0,
		chaseSurvivalSec = 0,
		flashlightAimPitch = 0,
		flashlightAimYaw = 0,
		flashlightAimDirty = false,
		lookDirection = nil,
		lastHeadLook = nil,
		voiceNoise = 0,
		voiceActive = false,
		lastNoiseAlertTime = -100,
	}

	STATES[userId] = state
	applyWalkSpeed(state)
	mirrorPlayerAttributes(state)
	return state
end

function PlayerStateService.onCharacterAdded(
	player: Player,
	_character: Model,
	spawnPositions: { Vector3 }?
)
	local state = STATES[player.UserId]
	if not state then
		state = PlayerStateService.registerPlayer(player)
	end
	if state.status == Constants.PlayerStatuses.Hidden then
		setRootAnchored(player, true)
	else
		setRootAnchored(player, false)
		if spawnPositions and #spawnPositions > 0 then
			local idx = (math.abs(player.UserId) % #spawnPositions) + 1
			local pos = spawnPositions[idx]
			local root = getCharacterRoot(player)
			if root then
				root.CFrame = CFrame.new(pos)
			end
			state.position = pos
		end
	end
	applyWalkSpeed(state)
	mirrorPlayerAttributes(state)
end

function PlayerStateService.unregisterPlayer(playerOrUserId: Player | number)
	local userId = if typeof(playerOrUserId) == "number"
		then playerOrUserId
		else playerOrUserId.UserId
	local state = STATES[userId]
	if not state then
		return
	end

	if state.hidingSpotId then
		setRootAnchored(state.player, false)
		if DEPS.mapControllers then
			if typeof(DEPS.mapControllers.forceEvictPlayer) == "function" then
				DEPS.mapControllers.forceEvictPlayer(userId)
			elseif typeof(DEPS.mapControllers.exitHidingSpot) == "function" then
				DEPS.mapControllers.exitHidingSpot(state.hidingSpotId, userId)
			end
		end
	end

	clearMedicReviveLink(state)
	cancelIncomingRevives(userId)
	STATES[userId] = nil
end

function PlayerStateService.resetAllForNewRound(spawnPositions: { Vector3 }?)
	local index = 0
	for _, state in pairs(STATES) do
		index += 1
		setRootAnchored(state.player, false)
		if state.hidingSpotId and DEPS.mapControllers then
			if typeof(DEPS.mapControllers.forceEvictPlayer) == "function" then
				DEPS.mapControllers.forceEvictPlayer(state.userId)
			end
		end

		state.status = Constants.PlayerStatuses.Alive
		state.movement = Constants.MovementStates.Walk
		state.health = 100
		state.stamina = BalanceConfig.MAX_STAMINA
		state.sanity = BalanceConfig.MAX_SANITY
		state.battery = BalanceConfig.MAX_FLASHLIGHT_BATTERY
		state.crowdNoise = 0
		state.noiseBand = Constants.NoiseBands.Quiet
		state.flashlightOn = false
		state.bleedoutRemaining = 0
		state.carryingFuse = false
		state.fusesCarried = 0
		state.fusesInstalled = 0
		state.tapesCollected = 0
		table.clear(state.collectedTapeIds)
		state.hidingSpotId = nil
		state.hidingTag = nil
		state.hidingEnteredAt = 0
		state.seenEnteringHide = false
		clearMedicReviveLink(state)
		state.incomingReviveProgress = 0
		state.revivesPerformed = 0
		state.cctvPingsSent = 0
		state.peakCrowdNoise = 0
		state.chaseSurvivalSec = 0
		state.voiceNoise = 0
		state.voiceActive = false
		state.lastNoiseAlertTime = -100

		if spawnPositions and #spawnPositions > 0 then
			local spawnPos = spawnPositions[((index - 1) % #spawnPositions) + 1]
			state.position = spawnPos
			state.floor = Constants.Floors.F1
			state.room = Constants.Rooms.F1_WS_WorkingSpace
			local root = getCharacterRoot(state.player)
			if root then
				root.CFrame = CFrame.new(spawnPos)
			end
		end

		local hum = getCharacterHumanoid(state.player)
		if hum then
			hum.Health = hum.MaxHealth > 0 and hum.MaxHealth or 100
		end
		applyWalkSpeed(state)
		mirrorPlayerAttributes(state)
	end
	LAST_HOTSPOT = nil
end

function PlayerStateService.getPlayerPosition(userId: number): Vector3?
	local state = STATES[userId]
	if not state then
		return nil
	end
	local root = getCharacterRoot(state.player)
	if root then
		state.position = root.Position
	end
	return state.position
end

function PlayerStateService.getPlayerLookVector(userId: number): Vector3
	local state = STATES[userId]
	if not state then
		return Vector3.new(0, 0, -1)
	end
	local character = state.player.Character
	local headLook: Vector3? = nil
	if character then
		local head = character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			headLook = head.CFrame.LookVector
		else
			local hrp = character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				headLook = hrp.CFrame.LookVector
			end
		end
	end
	if headLook then
		if state.lastHeadLook and (headLook - state.lastHeadLook).Magnitude > 1e-3 then
			-- Character/Head rotated since last aim packet: prefer live transform look vector
			state.lookDirection = nil
		end
		state.lastHeadLook = headLook
	end
	if state.lookDirection and state.lookDirection.Magnitude > 1e-4 then
		return state.lookDirection.Unit
	end
	if headLook then
		return headLook
	end
	-- Fallback from flashlight aim pitch/yaw
	local pitch = math.rad(state.flashlightAimPitch)
	local yaw = math.rad(state.flashlightAimYaw)
	local cosPitch = math.cos(pitch)
	return Vector3.new(-math.sin(yaw) * cosPitch, math.sin(pitch), -math.cos(yaw) * cosPitch).Unit
end

function PlayerStateService.setMovementState(player: Player, desired: Types.MovementState): boolean
	local state = STATES[player.UserId]
	if not state then
		return false
	end
	if state.status ~= Constants.PlayerStatuses.Alive then
		return false
	end
	if
		desired ~= Constants.MovementStates.Walk
		and desired ~= Constants.MovementStates.Sprint
		and desired ~= Constants.MovementStates.Crouch
	then
		return false
	end
	if desired == Constants.MovementStates.Sprint then
		if state.stamina < BalanceConfig.STAMINA_MIN_TO_SPRINT then
			state.movement = Constants.MovementStates.Walk
			applyWalkSpeed(state)
			return false
		end
	end

	state.movement = desired
	-- Moving cancels any outgoing revive hold
	if desired == Constants.MovementStates.Sprint and state.reviveHoldActive then
		clearMedicReviveLink(state)
	end
	applyWalkSpeed(state)
	return true
end

function PlayerStateService.toggleFlashlight(player: Player, enabled: boolean?): boolean
	local state = STATES[player.UserId]
	if not state then
		return false
	end
	if
		state.status == Constants.PlayerStatuses.Dead
		or state.status == Constants.PlayerStatuses.Spectating
		or state.status == Constants.PlayerStatuses.Escaped
	then
		state.flashlightOn = false
		return false
	end

	local targetState = if enabled == nil then not state.flashlightOn else enabled
	if targetState and state.battery <= 0 then
		state.flashlightOn = false
		return false
	end
	state.flashlightOn = targetState
	return true
end

function PlayerStateService.setFlashlightAim(
	player: Player,
	pitchDeg: number,
	yawDeg: number
): boolean
	local state = STATES[player.UserId]
	if not state then
		return false
	end
	if not isFiniteNumber(pitchDeg) or not isFiniteNumber(yawDeg) then
		return false
	end
	local clampedPitch = math.clamp(pitchDeg, -85, 85)
	local clampedYaw = ((yawDeg + 180) % 360) - 180
	state.flashlightAimPitch = clampedPitch
	state.flashlightAimYaw = clampedYaw
	state.flashlightAimDirty = true

	local pitchRad = math.rad(clampedPitch)
	local yawRad = math.rad(clampedYaw)
	local cosPitch = math.cos(pitchRad)
	state.lookDirection = Vector3.new(
		-math.sin(yawRad) * cosPitch,
		math.sin(pitchRad),
		-math.cos(yawRad) * cosPitch
	).Unit
	return true
end

function PlayerStateService.enterHiding(
	player: Player,
	spotId: string,
	hidePosition: Vector3?,
	seenByEntity: boolean?,
	hidingTag: Types.FikomTag?
): boolean
	local state = STATES[player.UserId]
	if not state or state.status ~= Constants.PlayerStatuses.Alive then
		return false
	end
	if state.hidingSpotId ~= nil then
		return false
	end

	clearMedicReviveLink(state)
	state.status = Constants.PlayerStatuses.Hidden
	state.movement = Constants.MovementStates.Hidden
	state.hidingSpotId = spotId
	state.hidingTag = hidingTag or Constants.Tags.FikomLocker
	state.hidingEnteredAt = LAST_CLOCK_SEC
	state.seenEnteringHide = seenByEntity == true
	state.flashlightOn = false
	if hidePosition then
		state.position = hidePosition
		local root = getCharacterRoot(player)
		if root then
			root.CFrame = CFrame.new(hidePosition)
		end
	end
	setRootAnchored(player, true)
	applyWalkSpeed(state)
	emitCue({
		cueType = Constants.DirectorCueTypes.SoundStinger,
		soundKey = "LockerSlam",
		room = state.room,
		floor = state.floor,
		worldPosition = state.position,
	}, nil)
	emitStatusChanged(state)
	return true
end

function PlayerStateService.exitHiding(player: Player, exitPosition: Vector3?): (boolean, string?)
	local state = STATES[player.UserId]
	if not state or state.status ~= Constants.PlayerStatuses.Hidden then
		return false, nil
	end
	local spotId = state.hidingSpotId
	state.hidingSpotId = nil
	state.hidingTag = nil
	state.seenEnteringHide = false
	state.status = Constants.PlayerStatuses.Alive
	state.movement = Constants.MovementStates.Walk
	setRootAnchored(player, false)
	if exitPosition then
		state.position = exitPosition
		local root = getCharacterRoot(player)
		if root then
			root.CFrame = CFrame.new(exitPosition)
		end
	end
	applyWalkSpeed(state)
	emitStatusChanged(state)
	return true, spotId
end

function PlayerStateService.markSeenEnteringHide(userId: number)
	local state = STATES[userId]
	if state and state.status == Constants.PlayerStatuses.Hidden then
		state.seenEnteringHide = true
	end
end

function PlayerStateService.downPlayer(
	playerOrUserId: Player | number,
	source: Types.EntityType
): boolean
	local userId = if typeof(playerOrUserId) == "number"
		then playerOrUserId
		else playerOrUserId.UserId
	local state = STATES[userId]
	if not state then
		return false
	end
	if
		state.status ~= Constants.PlayerStatuses.Alive
		and state.status ~= Constants.PlayerStatuses.Hidden
	then
		return false
	end

	-- Evict from hiding spot if pulled out of locker
	if state.hidingSpotId and DEPS.mapControllers then
		if typeof(DEPS.mapControllers.exitHidingSpot) == "function" then
			DEPS.mapControllers.exitHidingSpot(state.hidingSpotId, userId)
		elseif typeof(DEPS.mapControllers.forceEvictPlayer) == "function" then
			DEPS.mapControllers.forceEvictPlayer(userId)
		end
	end
	setRootAnchored(state.player, false)
	state.hidingSpotId = nil
	state.hidingTag = nil
	state.seenEnteringHide = false

	clearMedicReviveLink(state)
	state.status = Constants.PlayerStatuses.Downed
	state.movement = Constants.MovementStates.Crouch
	state.health = 10
	state.bleedoutRemaining = BalanceConfig.DOWNED_BLEEDOUT_SEC
	state.incomingReviveProgress = 0
	applyWalkSpeed(state)

	emitCue({
		cueType = Constants.DirectorCueTypes.SoundStinger,
		soundKey = "JumpscareStinger",
		room = state.room,
		floor = state.floor,
		worldPosition = state.position,
		message = source,
	}, state.player)

	emitCue({
		cueType = Constants.DirectorCueTypes.SoundStinger,
		soundKey = "PlayerDownedGasp",
		room = state.room,
		floor = state.floor,
		worldPosition = state.position,
	}, nil)

	emitStatusChanged(state)
	return true
end

function PlayerStateService.handleReviveRequest(
	medic: Player,
	targetUserId: number,
	active: boolean
): boolean
	local medicState = STATES[medic.UserId]
	if not medicState then
		return false
	end
	if not active then
		clearMedicReviveLink(medicState)
		return true
	end

	if not isFiniteNumber(targetUserId) then
		return false
	end
	local targetState = STATES[targetUserId]
	if not targetState or targetUserId == medic.UserId then
		return false
	end
	if medicState.status ~= Constants.PlayerStatuses.Alive then
		return false
	end
	if targetState.status ~= Constants.PlayerStatuses.Downed then
		return false
	end

	local medicPos = PlayerStateService.getPlayerPosition(medic.UserId)
	local targetPos = PlayerStateService.getPlayerPosition(targetUserId)
	if not medicPos or not targetPos then
		return false
	end
	if (medicPos - targetPos).Magnitude > Constants.MAX_REVIVE_DISTANCE then
		return false
	end

	medicState.reviveTargetUserId = targetUserId
	medicState.reviveHoldActive = true
	mirrorPlayerAttributes(medicState)
	return true
end

function PlayerStateService.markEscaped(player: Player): boolean
	local state = STATES[player.UserId]
	if not state then
		return false
	end
	if
		state.status ~= Constants.PlayerStatuses.Alive
		and state.status ~= Constants.PlayerStatuses.Hidden
	then
		return false
	end

	setRootAnchored(state.player, false)
	clearMedicReviveLink(state)
	cancelIncomingRevives(state.userId)
	state.hidingSpotId = nil
	state.hidingTag = nil
	state.status = Constants.PlayerStatuses.Escaped
	state.movement = Constants.MovementStates.Walk
	state.crowdNoise = 0
	state.noiseBand = Constants.NoiseBands.Quiet
	applyWalkSpeed(state)
	emitStatusChanged(state)
	return true
end

function PlayerStateService.markDeadOrSpectating(playerOrUserId: Player | number)
	local userId = if typeof(playerOrUserId) == "number"
		then playerOrUserId
		else playerOrUserId.UserId
	local state = STATES[userId]
	if not state then
		return
	end
	if
		state.status == Constants.PlayerStatuses.Escaped
		or state.status == Constants.PlayerStatuses.Spectating
	then
		return
	end

	setRootAnchored(state.player, false)
	if state.hidingSpotId and DEPS.mapControllers then
		if typeof(DEPS.mapControllers.forceEvictPlayer) == "function" then
			DEPS.mapControllers.forceEvictPlayer(userId)
		end
	end
	state.hidingSpotId = nil
	state.hidingTag = nil
	clearMedicReviveLink(state)
	cancelIncomingRevives(userId)
	state.status = Constants.PlayerStatuses.Spectating
	state.movement = Constants.MovementStates.Walk
	state.health = 0
	state.bleedoutRemaining = 0
	state.flashlightOn = false
	state.crowdNoise = 0
	state.noiseBand = Constants.NoiseBands.Quiet
	applyWalkSpeed(state)
	emitStatusChanged(state)
end

function PlayerStateService.addFuse(userId: number): boolean
	local state = STATES[userId]
	if not state or state.fusesCarried >= MAX_FUSES_CARRIED then
		return false
	end
	state.fusesCarried += 1
	state.carryingFuse = state.fusesCarried > 0
	return true
end

function PlayerStateService.consumeFuse(userId: number): boolean
	local state = STATES[userId]
	if not state or state.fusesCarried <= 0 then
		return false
	end
	state.fusesCarried -= 1
	state.fusesInstalled += 1
	state.carryingFuse = state.fusesCarried > 0
	return true
end

function PlayerStateService.recordTapeCollected(userId: number, tapeId: string): boolean
	local state = STATES[userId]
	if not state then
		return false
	end
	if state.collectedTapeIds[tapeId] then
		return false
	end
	state.collectedTapeIds[tapeId] = true
	state.tapesCollected += 1
	return true
end

function PlayerStateService.incrementCCTVPings(userId: number)
	local state = STATES[userId]
	if state then
		state.cctvPingsSent += 1
	end
end

function PlayerStateService.addChaseSurvivalTime(userId: number, dt: number)
	local state = STATES[userId]
	if state and state.status == Constants.PlayerStatuses.Alive then
		state.chaseSurvivalSec += dt
	end
end

function PlayerStateService.applySanityShock(userId: number, penalty: number): number
	local state = STATES[userId]
	if not state then
		return 0
	end
	local amt = math.max(0, penalty)
	state.sanity = math.clamp(state.sanity - amt, 0, BalanceConfig.MAX_SANITY)
	state.crowdNoise = math.clamp(state.crowdNoise + math.min(45, amt * 3.5), 0, 100)
	if state.crowdNoise > state.peakCrowdNoise then
		state.peakCrowdNoise = state.crowdNoise
	end
	return state.sanity
end

function PlayerStateService.getLastHotspot(): NoiseHotspot?
	return LAST_HOTSPOT
end

function PlayerStateService.step(dt: number, ctx: StepContext?): NoiseHotspot?
	if dt <= 0 then
		return LAST_HOTSPOT
	end
	local nowSec = if ctx and ctx.nowSec then ctx.nowSec else (LAST_CLOCK_SEC + dt)
	LAST_CLOCK_SEC = nowSec
	local mapLayout = if ctx and ctx.mapLayout then ctx.mapLayout else DEPS.mapLayout
	local entityPositions = if ctx and ctx.entityPositions then ctx.entityPositions else {}
	local blackoutActive = if ctx and ctx.blackoutActive then ctx.blackoutActive else false
	local powerRestored = if ctx and ctx.powerRestored then ctx.powerRestored else false

	-- 1. Refresh positions, floors, rooms
	local activeList: { PlayerRuntimeState } = {}
	for _, state in pairs(STATES) do
		local root = getCharacterRoot(state.player)
		if root then
			state.position = root.Position
		end
		if mapLayout and typeof(mapLayout.getRoomAtPosition) == "function" then
			local f, r = mapLayout.getRoomAtPosition(state.position)
			if f then
				state.floor = f
			end
			state.room = r
		end
		if
			state.status == Constants.PlayerStatuses.Alive
			or state.status == Constants.PlayerStatuses.Hidden
			or state.status == Constants.PlayerStatuses.Downed
		then
			table.insert(activeList, state)
		else
			state.crowdNoise = 0
			state.noiseBand = Constants.NoiseBands.Quiet
		end
	end

	-- 2. Stamina, flashlight battery, Crowd-Noise Heat, Sanity, Bleed-out
	local radius = BalanceConfig.NOISE_RADIUS_STUDS
	local highestHotspot: NoiseHotspot? = nil
	local activeReviversByTarget: { [number]: { PlayerRuntimeState } } = {}

	for _, state in ipairs(activeList) do
		-- Stamina drain / regen
		if
			state.status == Constants.PlayerStatuses.Alive
			and state.movement == Constants.MovementStates.Sprint
		then
			state.stamina = math.max(0, state.stamina - BalanceConfig.STAMINA_DRAIN_PER_SEC * dt)
			if state.stamina <= 0 then
				state.movement = Constants.MovementStates.Walk
				applyWalkSpeed(state)
			end
		elseif
			state.status == Constants.PlayerStatuses.Alive
			or state.status == Constants.PlayerStatuses.Hidden
		then
			state.stamina = math.min(
				BalanceConfig.MAX_STAMINA,
				state.stamina + BalanceConfig.STAMINA_REGEN_PER_SEC * dt
			)
		end

		-- Flashlight battery drain (180s full charge)
		if state.flashlightOn then
			state.battery = math.max(0, state.battery - BalanceConfig.FLASHLIGHT_DRAIN_PER_SEC * dt)
			if state.battery <= 0 then
				state.flashlightOn = false
			end
		end

		-- 24-stud cluster calculation (anti-zerg Crowd-Noise Heat & Squad Sanity Aura)
		local nearbyPlayers = 0
		local nearbyAliveOtherMates = 0
		local sprintingCount = 0
		for _, other in ipairs(activeList) do
			if other.floor == state.floor then
				local dist = (other.position - state.position).Magnitude
				if dist <= radius then
					nearbyPlayers += 1
					if
						other.status == Constants.PlayerStatuses.Alive
						and other.movement == Constants.MovementStates.Sprint
					then
						sprintingCount += 1
					end
					if
						other.userId ~= state.userId
						and other.status == Constants.PlayerStatuses.Alive
					then
						nearbyAliveOtherMates += 1
					end
				end
			end
		end

		-- VoiceChatService mic-noise decay
		if state.voiceNoise > 0 then
			state.voiceNoise =
				math.max(0, state.voiceNoise - Constants.VoiceNoise.DECAY_PER_SEC * dt)
			state.voiceActive = state.voiceNoise > 5
			state.player:SetAttribute(
				Constants.PlayerAttributes.VoiceNoise,
				math.floor(state.voiceNoise + 0.5)
			)
		end

		local baseHeat = if state.status == Constants.PlayerStatuses.Hidden
				and sprintingCount == 0
			then math.min(10, BalanceConfig.calculateCrowdNoise(nearbyPlayers, 0) * 0.25)
			else BalanceConfig.calculateCrowdNoise(nearbyPlayers, sprintingCount)
		local voiceBonus = (state.voiceNoise / 100) * Constants.VoiceNoise.MAX_BONUS_HEAT
		local heat = math.clamp(baseHeat + voiceBonus, 0, 100)
		state.crowdNoise = math.floor(heat * 10 + 0.5) / 10
		state.noiseBand = BalanceConfig.getNoiseBand(state.crowdNoise)
		if state.crowdNoise > state.peakCrowdNoise then
			state.peakCrowdNoise = state.crowdNoise
		end

		if not highestHotspot or state.crowdNoise > highestHotspot.heat then
			highestHotspot = {
				userId = state.userId,
				position = state.position,
				floor = state.floor,
				room = state.room,
				heat = state.crowdNoise,
				clusterSize = nearbyPlayers,
				sprintingCount = sprintingCount,
				band = state.noiseBand,
			}
		end

		if
			state.noiseBand == Constants.NoiseBands.ZergBeacon
			and (nowSec - state.lastNoiseAlertTime) >= ZERG_ALERT_COOLDOWN_SEC
		then
			state.lastNoiseAlertTime = nowSec
			if DEPS.onZergSpike and highestHotspot then
				DEPS.onZergSpike({
					userId = state.userId,
					position = state.position,
					floor = state.floor,
					room = state.room,
					heat = state.crowdNoise,
					clusterSize = nearbyPlayers,
					sprintingCount = sprintingCount,
					band = state.noiseBand,
				})
			end
		end

		-- Entity proximity check
		local isEntityNear = false
		for _, entPos in ipairs(entityPositions) do
			if (entPos - state.position).Magnitude <= ENTITY_NEAR_RANGE_STUDS then
				isEntityNear = true
				break
			end
		end

		-- Darkness determination (light recovers in lit Working Space / powered areas or with flashlight)
		local inSafeLitRoom = (
			state.room == Constants.Rooms.F1_WS_WorkingSpace
			or state.room == Constants.Rooms.F1_PR_Musholla
		) and not blackoutActive
		local hasEffectiveLight = state.flashlightOn or (powerRestored and not blackoutActive)
		local inDarkness = blackoutActive or (not inSafeLitRoom and not hasEffectiveLight)
		if
			state.room == Constants.Rooms.F1_ER2_Archive
			or state.room == Constants.Rooms.F1_AR_ArchiveEast
			or state.room == Constants.Rooms.F1_AR_ArchiveMid
		then
			inDarkness = true
		end

		local sanityDelta = BalanceConfig.calculateSanityDelta(
			inDarkness,
			nearbyAliveOtherMates,
			state.status == Constants.PlayerStatuses.Downed,
			isEntityNear
		)
		if sanityDelta < 0 then
			sanityDelta *= SANITY_DRAIN_MULTIPLIER
		end
		state.sanity = math.clamp(state.sanity + sanityDelta * dt, 0, BalanceConfig.MAX_SANITY)

		-- Downed 45s bleed-out countdown
		if state.status == Constants.PlayerStatuses.Downed then
			state.bleedoutRemaining = math.max(0, state.bleedoutRemaining - dt)
			if state.bleedoutRemaining <= 0 then
				PlayerStateService.markDeadOrSpectating(state.userId)
			end
		end

		-- Track active revives
		if
			state.reviveHoldActive
			and state.reviveTargetUserId
			and state.status == Constants.PlayerStatuses.Alive
		then
			local target = STATES[state.reviveTargetUserId]
			if
				target
				and target.status == Constants.PlayerStatuses.Downed
				and (target.position - state.position).Magnitude
					<= Constants.MAX_REVIVE_DISTANCE
			then
				local bucket = activeReviversByTarget[target.userId]
				if not bucket then
					bucket = {}
					activeReviversByTarget[target.userId] = bucket
				end
				table.insert(bucket, state)
			else
				clearMedicReviveLink(state)
			end
		end
	end

	-- 3. Advance co-op revives (3.5s)
	for targetUserId, revivers in pairs(activeReviversByTarget) do
		local target = STATES[targetUserId]
		if target and target.status == Constants.PlayerStatuses.Downed and #revivers > 0 then
			target.incomingReviveProgress += dt
			if target.incomingReviveProgress >= BalanceConfig.REVIVE_DURATION_SEC then
				target.status = Constants.PlayerStatuses.Alive
				target.movement = Constants.MovementStates.Walk
				target.health = BalanceConfig.REVIVE_RESTORE_HEALTH
				target.bleedoutRemaining = 0
				target.incomingReviveProgress = 0
				applyWalkSpeed(target)
				for _, medic in ipairs(revivers) do
					medic.revivesPerformed += 1
					clearMedicReviveLink(medic)
				end
				emitCue({
					cueType = Constants.DirectorCueTypes.SoundStinger,
					soundKey = "ReviveCompleteChime",
					room = target.room,
					floor = target.floor,
					worldPosition = target.position,
				}, nil)
				emitStatusChanged(target)
			else
				mirrorPlayerAttributes(target)
			end
		end
	end

	-- Decay revive progress gently if no medic is currently holding
	for _, state in ipairs(activeList) do
		if
			state.status == Constants.PlayerStatuses.Downed
			and activeReviversByTarget[state.userId] == nil
			and state.incomingReviveProgress > 0
		then
			state.incomingReviveProgress = math.max(0, state.incomingReviveProgress - dt * 0.5)
			mirrorPlayerAttributes(state)
		end
	end

	LAST_HOTSPOT = highestHotspot
	return highestHotspot
end

function PlayerStateService.getPlayerRecord(userId: number): Types.PlayerVitalRecord?
	local state = STATES[userId]
	if not state then
		return nil
	end
	return {
		userId = state.userId,
		name = state.name,
		status = state.status,
		movement = state.movement,
		floor = state.floor,
		room = state.room,
		health = math.floor(state.health + 0.5),
		stamina = math.floor(state.stamina + 0.5),
		sanity = math.floor(state.sanity + 0.5),
		battery = math.floor(state.battery + 0.5),
		crowdNoise = math.floor(state.crowdNoise + 0.5),
		flashlightOn = state.flashlightOn,
		bleedoutRemaining = math.floor(state.bleedoutRemaining * 10 + 0.5) / 10,
		carryingFuse = state.carryingFuse,
		tapesCollected = state.tapesCollected,
		reviveProgress = math.clamp(
			state.incomingReviveProgress / BalanceConfig.REVIVE_DURATION_SEC,
			0,
			1
		),
		voiceActive = state.voiceActive,
		voiceNoise = math.floor(state.voiceNoise + 0.5),
	}
end

function PlayerStateService.buildVitalsBatch(serverTime: number): Types.PlayerVitalsBatchPayload
	local records: { Types.PlayerVitalRecord } = {}
	for userId in pairs(STATES) do
		local rec = PlayerStateService.getPlayerRecord(userId)
		if rec then
			table.insert(records, rec)
		end
	end
	table.sort(records, function(a, b)
		return a.userId < b.userId
	end)
	return {
		serverTime = serverTime,
		players = records,
	}
end

function PlayerStateService.buildAimBatch(): Types.ServerFlashlightAimBatchPayload?
	local entries: { Types.ReplicatedFlashlightAimEntry } = {}
	for _, state in pairs(STATES) do
		if state.flashlightAimDirty then
			state.flashlightAimDirty = false
			if state.status == Constants.PlayerStatuses.Alive then
				table.insert(entries, {
					userId = state.userId,
					pitchDeg = math.floor(state.flashlightAimPitch * 10 + 0.5) / 10,
					yawDeg = math.floor(state.flashlightAimYaw * 10 + 0.5) / 10,
				})
			end
		end
	end
	if #entries == 0 then
		return nil
	end
	return { entries = entries }
end

function PlayerStateService.getMatchStats(): { Types.PlayerMatchStat }
	local stats: { Types.PlayerMatchStat } = {}
	for _, state in pairs(STATES) do
		table.insert(stats, {
			userId = state.userId,
			name = state.name,
			finalStatus = state.status,
			tapesCollected = state.tapesCollected,
			fusesInstalled = state.fusesInstalled,
			revivesPerformed = state.revivesPerformed,
			cctvPingsSent = state.cctvPingsSent,
			peakCrowdNoise = math.floor(state.peakCrowdNoise + 0.5),
		})
	end
	table.sort(stats, function(a, b)
		return a.userId < b.userId
	end)
	return stats
end

function PlayerStateService.getCounts(): (number, number, number, number)
	local total = 0
	local aliveCount = 0
	local downedCount = 0
	local escapedCount = 0
	for _, state in pairs(STATES) do
		total += 1
		if
			state.status == Constants.PlayerStatuses.Alive
			or state.status == Constants.PlayerStatuses.Hidden
		then
			aliveCount += 1
		elseif state.status == Constants.PlayerStatuses.Downed then
			downedCount += 1
		elseif state.status == Constants.PlayerStatuses.Escaped then
			escapedCount += 1
		end
	end
	return total, aliveCount, downedCount, escapedCount
end

function PlayerStateService.getActivePlayerCount(): number
	local count = 0
	for _ in pairs(STATES) do
		count += 1
	end
	if count == 0 then
		return #Players:GetPlayers()
	end
	return count
end

function PlayerStateService.getAverageSanity(): number
	local total = 0
	local n = 0
	for _, state in pairs(STATES) do
		if
			state.status == Constants.PlayerStatuses.Alive
			or state.status == Constants.PlayerStatuses.Hidden
			or state.status == Constants.PlayerStatuses.Downed
		then
			total += state.sanity
			n += 1
		end
	end
	if n == 0 then
		return BalanceConfig.MAX_SANITY
	end
	return total / n
end

function PlayerStateService.getFloorOccupancy(): { [Types.FloorId]: number }
	local occ: { [Types.FloorId]: number } = {
		F1 = 0,
		F2 = 0,
		F3 = 0,
		F4 = 0,
	}
	for _, state in pairs(STATES) do
		if
			state.status == Constants.PlayerStatuses.Alive
			or state.status == Constants.PlayerStatuses.Hidden
			or state.status == Constants.PlayerStatuses.Downed
		then
			occ[state.floor] = (occ[state.floor] or 0) + 1
		end
	end
	return occ
end

return PlayerStateService
