--!strict
--[[
	init.server.luau
	Authoritative server bootstrap for "MALAM DI GEDUNG FIKOM" (20-Player Cooperative Horror).
	Wires Shared.Net.{Remotes, RateLimiter}, Shared.MapLayout, Server.MapControllers,
	and all 5 Server Services with anti-exploit validation and a 10Hz batched replication loop.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BalanceConfig = require(Shared:WaitForChild("BalanceConfig"))
local Constants = require(Shared:WaitForChild("Constants"))
local MapLayout = require(Shared:WaitForChild("MapLayout"))
local Types = require(Shared:WaitForChild("Types"))

local NetFolder = Shared:WaitForChild("Net")
local RateLimiter = require(NetFolder:WaitForChild("RateLimiter"))
local Remotes = require(NetFolder:WaitForChild("Remotes"))

local MapControllers = require(script:WaitForChild("MapControllers"))
local Services = script:WaitForChild("Services")
local PlayerStateService = require(Services:WaitForChild("PlayerStateService"))
local ObjectiveService = require(Services:WaitForChild("ObjectiveService"))
local DirectorService = require(Services:WaitForChild("DirectorService"))
local EntityAIService = require(Services:WaitForChild("EntityAIService"))
local RoundManager = require(Services:WaitForChild("RoundManager"))

local function isFiniteNumber(value: any): boolean
	if typeof(RateLimiter.isFiniteNumber) == "function" then
		return RateLimiter.isFiniteNumber(value)
	end
	return typeof(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Initialize ReplicatedStorage.Remotes (10 RemoteEvents + 1 UnreliableRemoteEvent)
Remotes.ensureRemotes()

local RoundStateSync: RemoteEvent = Remotes.getEvent(Constants.Remotes.RoundStateSync)
local PlayerVitalsSync: RemoteEvent = Remotes.getEvent(Constants.Remotes.PlayerVitalsSync)
local ObjectiveSync: RemoteEvent = Remotes.getEvent(Constants.Remotes.ObjectiveSync)
local InteractRequest: RemoteEvent = Remotes.getEvent(Constants.Remotes.InteractRequest)
local ToggleFlashlight: RemoteEvent = Remotes.getEvent(Constants.Remotes.ToggleFlashlight)
local MovementStateRequest: RemoteEvent = Remotes.getEvent(Constants.Remotes.MovementStateRequest)
local ReviveRequest: RemoteEvent = Remotes.getEvent(Constants.Remotes.ReviveRequest)
local CCTVPingRequest: RemoteEvent = Remotes.getEvent(Constants.Remotes.CCTVPingRequest)
local DirectorCue: RemoteEvent = Remotes.getEvent(Constants.Remotes.DirectorCue)
local MatchSummarySync: RemoteEvent = Remotes.getEvent(Constants.Remotes.MatchSummarySync)
local FlashlightAimUnreliable: UnreliableRemoteEvent =
	Remotes.getUnreliableEvent(Constants.Remotes.FlashlightAimUnreliable)

-- Initialize 4-floor Gedung FIKOM map controllers
MapControllers.init(Workspace)

-- Per-player anti-exploit token-bucket rate limiter
local limiter = RateLimiter.new({
	InteractRequest = { capacity = 5, refillPerSec = 3, minIntervalSec = 0.12 },
	ToggleFlashlight = { capacity = 4, refillPerSec = 2, minIntervalSec = 0.15 },
	MovementStateRequest = { capacity = 8, refillPerSec = 5, minIntervalSec = 0.08 },
	ReviveRequest = { capacity = 4, refillPerSec = 2, minIntervalSec = 0.15 },
	CCTVPingRequest = { capacity = 2, refillPerSec = 0.25, minIntervalSec = 1.0 },
	FlashlightAimUnreliable = { capacity = 15, refillPerSec = 12, minIntervalSec = 0.05 },
})

local function sendCueAll(payload: Types.DirectorCuePayload)
	DirectorCue:FireAllClients(payload)
end

local function sendCuePlayer(player: Player, payload: Types.DirectorCuePayload)
	DirectorCue:FireClient(player, payload)
end

local function sendCueOptional(payload: Types.DirectorCuePayload, targetPlayer: Player?)
	if targetPlayer then
		sendCuePlayer(targetPlayer, payload)
	else
		sendCueAll(payload)
	end
end

-- Wire all 5 core services cleanly via dependency injection
PlayerStateService.init({
	mapLayout = MapLayout,
	mapControllers = MapControllers,
	onCue = sendCueOptional,
	onZergSpike = function(hotspot)
		EntityAIService.notifyNoiseSpike(hotspot.position, hotspot.floor, hotspot.heat)
	end,
})

ObjectiveService.init({
	playerStateService = PlayerStateService,
	mapControllers = MapControllers,
	mapLayout = MapLayout,
	onCue = sendCueOptional,
	onNoiseEvent = function(position, floor, heat)
		EntityAIService.notifyNoiseSpike(position, floor, heat)
	end,
	onObjectiveChanged = function(snapshot)
		ObjectiveSync:FireAllClients(snapshot)
	end,
})

DirectorService.init({
	mapControllers = MapControllers,
	sendCueAll = sendCueAll,
	sendCuePlayer = sendCuePlayer,
	onNoiseSpike = function(position, floor, heat)
		EntityAIService.notifyNoiseSpike(position, floor, heat)
	end,
	onBlackoutTriggered = function(active)
		EntityAIService.setEnragedBlackout(active)
	end,
})

EntityAIService.init({
	playerStateService = PlayerStateService,
	mapLayout = MapLayout,
	onCue = sendCueOptional,
})

RoundManager.init({
	playerStateService = PlayerStateService,
	objectiveService = ObjectiveService,
	directorService = DirectorService,
	entityAIService = EntityAIService,
	mapControllers = MapControllers,
	mapLayout = MapLayout,
	onRoundStateChanged = function(payload)
		RoundStateSync:FireAllClients(payload)
	end,
	onMatchSummary = function(summary)
		MatchSummarySync:FireAllClients(summary)
	end,
})

-- Initial scaling configuration
ObjectiveService.configureForLobby(BalanceConfig.getMatchScaling(1))

-- RemoteEvent handlers (server-authoritative, type/finite-number/rate validated)
local function bindPlayer(player: Player)
	PlayerStateService.registerPlayer(player)
	task.defer(function()
		if player.Parent == Players then
			RoundStateSync:FireClient(player, RoundManager.getState())
			ObjectiveSync:FireClient(player, ObjectiveService.getSnapshot())
		end
	end)
end

local function unbindPlayer(player: Player)
	local userId = player.UserId
	if typeof(limiter.removePlayer) == "function" then
		limiter:removePlayer(userId)
	elseif typeof(limiter.resetPlayer) == "function" then
		limiter:resetPlayer(userId)
	end
	RoundManager.removePlayer(userId)
	PlayerStateService.unregisterPlayer(player)
end

local serverTimeSec = 0.0

InteractRequest.OnServerEvent:Connect(function(player: Player, payload: any)
	if not limiter:allow(player.UserId, Constants.Remotes.InteractRequest, serverTimeSec) then
		return
	end
	if typeof(payload) ~= "table" then
		return
	end
	local ok, errCode = ObjectiveService.handleInteract(player, payload, serverTimeSec)
	if not ok and errCode then
		if
			errCode == "DoorLocked"
			or errCode == "NoFuseCarried"
			or errCode == "PowerNotRestored"
		then
			sendCuePlayer(player, {
				cueType = Constants.DirectorCueTypes.SystemToast,
				message = errCode,
				durationSec = 2.0,
			})
		end
	end
end)

ToggleFlashlight.OnServerEvent:Connect(function(player: Player, payload: any)
	if not limiter:allow(player.UserId, Constants.Remotes.ToggleFlashlight, serverTimeSec) then
		return
	end
	local enabled: boolean? = nil
	if typeof(payload) == "table" then
		if payload.enabled ~= nil then
			if typeof(payload.enabled) ~= "boolean" then
				return
			end
			enabled = payload.enabled
		end
	elseif typeof(payload) == "boolean" then
		enabled = payload
	elseif payload ~= nil then
		return
	end
	PlayerStateService.toggleFlashlight(player, enabled)
end)

MovementStateRequest.OnServerEvent:Connect(function(player: Player, payload: any)
	if not limiter:allow(player.UserId, Constants.Remotes.MovementStateRequest, serverTimeSec) then
		return
	end
	if typeof(payload) ~= "table" or typeof(payload.state) ~= "string" then
		return
	end
	local state = payload.state
	if
		state ~= Constants.MovementStates.Walk
		and state ~= Constants.MovementStates.Sprint
		and state ~= Constants.MovementStates.Crouch
	then
		return
	end
	PlayerStateService.setMovementState(player, state :: Types.MovementState)
end)

ReviveRequest.OnServerEvent:Connect(function(player: Player, payload: any)
	if not limiter:allow(player.UserId, Constants.Remotes.ReviveRequest, serverTimeSec) then
		return
	end
	if typeof(payload) ~= "table" then
		return
	end
	if not isFiniteNumber(payload.targetUserId) or typeof(payload.active) ~= "boolean" then
		return
	end
	PlayerStateService.handleReviveRequest(player, payload.targetUserId, payload.active)
end)

CCTVPingRequest.OnServerEvent:Connect(function(player: Player, payload: any)
	if not limiter:allow(player.UserId, Constants.Remotes.CCTVPingRequest, serverTimeSec) then
		return
	end
	if typeof(payload) ~= "table" or typeof(payload.cameraId) ~= "string" then
		return
	end
	if payload.alertKind ~= nil and typeof(payload.alertKind) ~= "string" then
		return
	end
	RoundManager.handleCCTVPing(player, payload, serverTimeSec)
end)

FlashlightAimUnreliable.OnServerEvent:Connect(function(player: Player, payload: any)
	if
		not limiter:allow(player.UserId, Constants.Remotes.FlashlightAimUnreliable, serverTimeSec)
	then
		return
	end
	if typeof(payload) ~= "table" then
		return
	end
	if not isFiniteNumber(payload.pitchDeg) or not isFiniteNumber(payload.yawDeg) then
		return
	end
	PlayerStateService.setFlashlightAim(player, payload.pitchDeg, payload.yawDeg)
end)

Players.PlayerAdded:Connect(bindPlayer)
Players.PlayerRemoving:Connect(unbindPlayer)
for _, existingPlayer in ipairs(Players:GetPlayers()) do
	bindPlayer(existingPlayer)
end

-- Core server step + 10Hz batched network replication loop
local NETWORK_INTERVAL_SEC = 1.0 / BalanceConfig.NETWORK_HZ
local CLOCK_SYNC_INTERVAL_SEC = 1.0
local networkAccum = 0.0
local clockSyncAccum = 0.0

local function stepServer(dt: number)
	if not isFiniteNumber(dt) or dt <= 0 then
		return
	end
	local clampedDt = math.min(dt, 0.25)
	serverTimeSec += clampedDt

	RoundManager.step(clampedDt)
	local roundState = RoundManager.getState()

	local entityPositions = EntityAIService.getEntityPositions()
	local hotspot = PlayerStateService.step(clampedDt, {
		mapLayout = MapLayout,
		entityPositions = entityPositions,
		powerRestored = ObjectiveService.isPowerRestored(),
		blackoutActive = DirectorService.isBlackoutActive(),
		nowSec = serverTimeSec,
	})

	ObjectiveService.step(clampedDt, serverTimeSec)

	DirectorService.step(clampedDt, {
		phase = roundState.phase,
		hotspot = hotspot,
		averageSanity = PlayerStateService.getAverageSanity(),
		floorOccupancy = PlayerStateService.getFloorOccupancy(),
		nowSec = serverTimeSec,
	})

	EntityAIService.step(clampedDt, serverTimeSec)

	if typeof(MapControllers.step) == "function" then
		MapControllers.step(clampedDt)
	end

	-- 10Hz batched replication (keeps egress well under 28 KB/s per client for 20 players)
	networkAccum += clampedDt
	if networkAccum >= NETWORK_INTERVAL_SEC then
		networkAccum -= NETWORK_INTERVAL_SEC
		local vitalsBatch = PlayerStateService.buildVitalsBatch(serverTimeSec)
		PlayerVitalsSync:FireAllClients(vitalsBatch)

		local aimBatch = PlayerStateService.buildAimBatch()
		if aimBatch then
			FlashlightAimUnreliable:FireAllClients(aimBatch)
		end

		if ObjectiveService.isDirty() then
			ObjectiveService.clearDirty()
			ObjectiveSync:FireAllClients(ObjectiveService.getSnapshot())
		end
	end

	-- 1Hz phase clock sync
	clockSyncAccum += clampedDt
	if clockSyncAccum >= CLOCK_SYNC_INTERVAL_SEC then
		clockSyncAccum -= CLOCK_SYNC_INTERVAL_SEC
		RoundStateSync:FireAllClients(RoundManager.getState())
	end
end

RunService.Heartbeat:Connect(stepServer)

-- Exported Server API table for headless Lune inspection & deterministic stepping
return {
	step = stepServer,
	Services = {
		PlayerStateService = PlayerStateService,
		ObjectiveService = ObjectiveService,
		DirectorService = DirectorService,
		EntityAIService = EntityAIService,
		RoundManager = RoundManager,
	},
	MapControllers = MapControllers,
	RateLimiter = limiter,
}
