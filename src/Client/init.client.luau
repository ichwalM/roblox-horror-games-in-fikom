--!strict
--[[
	init.client.luau
	Client bootstrap for "MALAM DI GEDUNG FIKOM" (20-Player Cooperative Horror).
	Connects Remotes, MovementStaminaController, FlashlightController,
	HorrorAtmosphereController, CCTVAndSpectatorController, and HudBuilder cleanly,
	with defensive teardown on character respawn.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Remotes = require(Shared:WaitForChild("Net"):WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local Controllers = script:WaitForChild("Controllers")
local MovementStaminaController = require(Controllers:WaitForChild("MovementStaminaController"))
local FlashlightController = require(Controllers:WaitForChild("FlashlightController"))
local HorrorAtmosphereController = require(Controllers:WaitForChild("HorrorAtmosphereController"))
local CCTVAndSpectatorController = require(Controllers:WaitForChild("CCTVAndSpectatorController"))
local HudBuilder = require(script:WaitForChild("UI"):WaitForChild("HudBuilder"))

local localPlayer = Players.LocalPlayer
local localUserId = if localPlayer then localPlayer.UserId else 0

-- Optional MapLayout (provided by map-builder in Shared.MapLayout)
local mapLayout: any = nil
local mapLayoutInst = Shared:FindFirstChild("MapLayout")
if mapLayoutInst then
	local ok, loaded = pcall(require, mapLayoutInst)
	if ok then
		mapLayout = loaded
	end
end

-- Wait cleanly for all canonical remotes created by Server
local roundStateEvent = Remotes.waitForRemote(Constants.Remotes.RoundStateSync) :: RemoteEvent
local vitalsSyncEvent = Remotes.waitForRemote(Constants.Remotes.PlayerVitalsSync) :: RemoteEvent
local objectiveSyncEvent = Remotes.waitForRemote(Constants.Remotes.ObjectiveSync) :: RemoteEvent
local interactEvent = Remotes.waitForRemote(Constants.Remotes.InteractRequest) :: RemoteEvent
local toggleFlashlightEvent =
	Remotes.waitForRemote(Constants.Remotes.ToggleFlashlight) :: RemoteEvent
local movementEvent = Remotes.waitForRemote(Constants.Remotes.MovementStateRequest) :: RemoteEvent
local reviveEvent = Remotes.waitForRemote(Constants.Remotes.ReviveRequest) :: RemoteEvent
local cctvPingEvent = Remotes.waitForRemote(Constants.Remotes.CCTVPingRequest) :: RemoteEvent
local directorCueEvent = Remotes.waitForRemote(Constants.Remotes.DirectorCue) :: RemoteEvent
local matchSummaryEvent = Remotes.waitForRemote(Constants.Remotes.MatchSummarySync) :: RemoteEvent
local aimUnreliableEvent =
	Remotes.waitForRemote(Constants.Remotes.FlashlightAimUnreliable) :: UnreliableRemoteEvent

-- Instantiate Controllers
local atmosphere = HorrorAtmosphereController.new()
local movement = MovementStaminaController.new()
local flashlight = FlashlightController.new()
local cctv = CCTVAndSpectatorController.new(nil, mapLayout)
local hud = HudBuilder.build({
	onSprintTouch = function(active: boolean)
		movement:setTouchSprint(active)
	end,
	onCrouchToggle = function()
		movement:toggleTouchCrouch()
	end,
	onFlashlightToggle = function()
		flashlight:toggle(nil)
	end,
	onInteractPress = function()
		movement:triggerInteract()
	end,
	onCCTVToggle = function()
		cctv:toggleCCTV()
	end,
	onCCTVPrev = function()
		cctv:cycleCamera(-1)
	end,
	onCCTVNext = function()
		cctv:cycleCamera(1)
	end,
	onCCTVSelect = function(cameraId: string)
		cctv:selectCamera(cameraId)
	end,
	onCCTVPing = function()
		cctv:sendPing("Entity")
	end,
	onCCTVClose = function()
		cctv:closeCCTV()
	end,
	onSpectatorPrev = function()
		cctv:cycleSpectatorTarget(-1)
	end,
	onSpectatorNext = function()
		cctv:cycleSpectatorTarget(1)
	end,
	onSpectatorOverwatch = function()
		cctv:toggleSpectatorOverwatch()
	end,
	onUIClick = function()
		atmosphere:playSoundKey("UIClick", 0.9)
	end,
})

local INTERACT_ACTION_BY_TAG: { [Types.FikomTag]: Types.InteractAction } = {
	FikomDoor = Constants.InteractActions.ToggleDoor,
	FikomLocker = Constants.InteractActions.EnterHide,
	FikomUnderDesk = Constants.InteractActions.EnterHide,
	FikomBreaker = Constants.InteractActions.FlipBreaker,
	FikomFuseSocket = Constants.InteractActions.InsertFuse,
	FikomFuseItem = Constants.InteractActions.PickupFuse,
	FikomThesisTape = Constants.InteractActions.CollectTape,
	FikomRadioConsole = Constants.InteractActions.OperateRadio,
	FikomCCTV = Constants.InteractActions.AccessCCTV,
	FikomExitShutter = Constants.InteractActions.TriggerExit,
}

local localStatus: Types.PlayerStatus = Constants.PlayerStatuses.Alive
local localSanity = 100
local localCrowdNoise = 0
local localThreatIntensity = 0
local currentHumanoid: Humanoid? = nil
local currentReviveTargetUserId: number? = nil

local function getInstancePosition(inst: Instance): Vector3?
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		if inst.PrimaryPart then
			return inst.PrimaryPart.Position
		end
		local part = inst:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.Position
		end
	end
	return nil
end

local function findNearestInteractable(): (Instance?, Types.FikomTag?, string?)
	local char = if localPlayer then localPlayer.Character else nil
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not hrp or not hrp:IsA("BasePart") then
		return nil, nil, nil
	end

	local origin = hrp.Position
	local bestInst: Instance? = nil
	local bestTag: Types.FikomTag? = nil
	local bestId: string? = nil
	local bestDist = Constants.MAX_INTERACT_DISTANCE

	for tagName in pairs(INTERACT_ACTION_BY_TAG) do
		local tagged = CollectionService:GetTagged(tagName)
		for _, inst in ipairs(tagged) do
			local pos = getInstancePosition(inst)
			if pos then
				local dist = (pos - origin).Magnitude
				if dist <= bestDist then
					bestDist = dist
					bestInst = inst
					bestTag = tagName :: Types.FikomTag
					local idAttr = inst:GetAttribute("Id") or inst:GetAttribute("CameraId")
					bestId = if type(idAttr) == "string" then idAttr else inst.Name
				end
			end
		end
	end

	return bestInst, bestTag, bestId
end

local function findNearestDownedTeammate(): (number?, string?)
	local char = if localPlayer then localPlayer.Character else nil
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not hrp or not hrp:IsA("BasePart") then
		return nil, nil
	end
	local origin = hrp.Position
	local bestUid: number? = nil
	local bestName: string? = nil
	local bestDist = Constants.MAX_REVIVE_DISTANCE

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.UserId ~= localUserId and plr.Character then
			local otherRoot = plr.Character:FindFirstChild("HumanoidRootPart")
			if otherRoot and otherRoot:IsA("BasePart") then
				local dist = (otherRoot.Position - origin).Magnitude
				if
					dist <= bestDist
					and plr:GetAttribute("Status") == Constants.PlayerStatuses.Downed
				then
					bestDist = dist
					bestUid = plr.UserId
					bestName = plr.Name
				end
			end
		end
	end
	return bestUid, bestName
end

local function dispatchInteract()
	-- If hidden, request ExitHide immediately.
	if localStatus == Constants.PlayerStatuses.Hidden then
		local payload: Types.InteractRequestPayload = {
			targetId = "",
			tag = Constants.Tags.FikomLocker,
			action = Constants.InteractActions.ExitHide,
			targetInstance = nil,
		}
		interactEvent:FireServer(payload)
		return
	end

	-- Prioritize reviving nearby downed teammates.
	local downedUid, downedName = findNearestDownedTeammate()
	if downedUid then
		local payload: Types.ReviveRequestPayload = {
			targetUserId = downedUid,
			active = true,
		}
		currentReviveTargetUserId = downedUid
		reviveEvent:FireServer(payload)
		hud:showReviveProgress(0.1, downedName)
		return
	end

	local targetInst, tag, targetId = findNearestInteractable()
	if not targetInst or not tag or not targetId then
		return
	end

	if tag == Constants.Tags.FikomCCTV then
		cctv:toggleCCTV()
		return
	end

	local action = INTERACT_ACTION_BY_TAG[tag]
	if action then
		local payload: Types.InteractRequestPayload = {
			targetId = targetId,
			tag = tag,
			action = action,
			targetInstance = targetInst,
		}
		interactEvent:FireServer(payload)
	end
end

-- Wire Controller Callbacks
movement:setCallbacks({
	onMovementStateRequest = function(state: Types.MovementState)
		local payload: Types.MovementStateRequestPayload = { state = state }
		movementEvent:FireServer(payload)
	end,
	onInteractKeyPressed = dispatchInteract,
	onToggleCCTVKeyPressed = function()
		if
			cctv:isInCCTV()
			or localStatus == Constants.PlayerStatuses.Dead
			or localStatus == Constants.PlayerStatuses.Spectating
			or localStatus == Constants.PlayerStatuses.Escaped
		then
			cctv:toggleCCTV()
		end
	end,
})

flashlight:setCallbacks({
	onToggleRequest = function(enabled: boolean?)
		local payload: Types.ToggleFlashlightPayload = { enabled = enabled }
		toggleFlashlightEvent:FireServer(payload)
	end,
	onAimUpdate = function(payload: Types.ClientFlashlightAimPayload)
		aimUnreliableEvent:FireServer(payload)
	end,
	onClickSound = function()
		atmosphere:playSoundKey("FlashlightClick", 0.85)
	end,
})

atmosphere:setCallbacks({
	onSystemToast = function(title: string, message: string, urgent: boolean)
		hud:showToast(title, message, urgent)
	end,
	onCCTVPingAlert = function(payload: Types.DirectorCuePayload)
		local loc = payload.cameraId or payload.room or payload.floor or "GEDUNG"
		hud:showToast(
			"PING CCTV!",
			payload.message or ("Anomali terdeteksi di " .. tostring(loc)),
			true
		)
	end,
	onLoreUnlocked = function(loreId: string)
		hud:openLoreModal(loreId)
	end,
	onCrowdNoiseWarning = function(message: string, intensity: number)
		hud:showToast("PERINGATAN KEBISINGAN", message, intensity >= 0.7)
	end,
	onBlackoutChanged = function(active: boolean)
		flashlight:setBlackoutActive(active)
	end,
})

cctv:setCallbacks({
	onPingRequest = function(payload: Types.CCTVPingRequestPayload)
		cctvPingEvent:FireServer(payload)
	end,
	onViewStateChanged = function(state)
		movement:setInputLocked(state.mode == "CCTV")
		hud:updateCCTVState(
			state.mode,
			state.cameraId,
			state.cameraLabel,
			state.statusHint,
			state.pingCooldownRemaining,
			state.spectatingName
		)
	end,
	onSwitchSound = function()
		atmosphere:playSoundKey("UICCTVSwitch", 0.9)
	end,
})

-- Remote Listeners
local connections: { RBXScriptConnection } = {}

table.insert(
	connections,
	roundStateEvent.OnClientEvent:Connect(function(payload: Types.RoundStatePayload)
		hud:updateRoundState(payload)
	end)
)

table.insert(
	connections,
	objectiveSyncEvent.OnClientEvent:Connect(function(payload: Types.ObjectiveSyncPayload)
		hud:updateObjectives(payload)
	end)
)

table.insert(
	connections,
	vitalsSyncEvent.OnClientEvent:Connect(function(batch: Types.PlayerVitalsBatchPayload)
		if type(batch) ~= "table" or type(batch.players) ~= "table" then
			return
		end
		hud:updateVitalsBatch(batch.players, localUserId)
		flashlight:syncTeammateVitals(batch.players)
		cctv:updateRoster(batch.players)

		for _, rec in ipairs(batch.players) do
			if rec.userId == localUserId then
				localStatus = rec.status
				localSanity = rec.sanity
				localCrowdNoise = rec.crowdNoise
				movement:setLocalStatus(rec.status)
				movement:setLocalVitals(rec.stamina, rec.sanity, rec.crowdNoise, rec.movement)
				flashlight:setLocalState(rec.flashlightOn, rec.battery, rec.status)
				cctv:setLocalStatus(rec.status)
				if currentReviveTargetUserId and rec.status ~= Constants.PlayerStatuses.Alive then
					currentReviveTargetUserId = nil
					hud:showReviveProgress(0, nil)
				end
				break
			end
		end
	end)
)

table.insert(
	connections,
	aimUnreliableEvent.OnClientEvent:Connect(function(batch: Types.ServerFlashlightAimBatchPayload)
		flashlight:applyRemoteAimBatch(batch)
	end)
)

table.insert(
	connections,
	directorCueEvent.OnClientEvent:Connect(function(payload: Types.DirectorCuePayload)
		atmosphere:handleDirectorCue(payload)
		if payload.cueType == Constants.DirectorCueTypes.SoundStinger then
			localThreatIntensity = math.max(localThreatIntensity, payload.intensity or 0.75)
			movement:setChased(true)
			flashlight:setThreatIntensity(localThreatIntensity)
		end
	end)
)

table.insert(
	connections,
	matchSummaryEvent.OnClientEvent:Connect(function(payload: Types.MatchSummaryPayload)
		hud:showMatchSummary(payload :: any)
	end)
)

-- Character Respawn & Player Removal Cleanup
local function bindCharacter(character: Model)
	currentHumanoid = character:FindFirstChildOfClass("Humanoid")
	movement:onCharacterAdded(character)
	flashlight:onCharacterAdded(character)
	if cctv:isInCCTV() then
		cctv:closeCCTV()
	end
end

if localPlayer then
	if localPlayer.Character then
		bindCharacter(localPlayer.Character)
	end
	table.insert(connections, localPlayer.CharacterAdded:Connect(bindCharacter))
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			flashlight:removePlayer(player.UserId)
		end)
	)
end

-- Start Controllers
atmosphere:start()
movement:start()
flashlight:start()

-- Main Render Loop
table.insert(
	connections,
	RunService.RenderStepped:Connect(function(dt: number)
		localThreatIntensity = math.max(0, localThreatIntensity - dt * 0.14)
		if localThreatIntensity < 0.2 then
			movement:setChased(false)
		end

		movement:step(dt)
		flashlight:setThreatIntensity(localThreatIntensity)
		flashlight:step(dt)
		cctv:step(dt)

		atmosphere:setLocalContext(
			localSanity,
			localCrowdNoise,
			localThreatIntensity,
			cctv:isInCCTV()
		)
		local atmoFrame = atmosphere:step(dt)
		hud:updateAtmosphere(
			atmoFrame.sanityVignetteAlpha,
			atmoFrame.vhsScanlineAlpha,
			atmoFrame.dangerPulseAlpha
		)
		hud:step(dt)

		-- Combine smooth head-bob + camera trauma shake on Humanoid.CameraOffset
		if currentHumanoid and not cctv:isInCCTV() then
			currentHumanoid.CameraOffset = movement:getCameraBobOffset()
				+ atmoFrame.cameraTraumaOffset
		end
	end)
)

-- Ensure clean teardown if script is destroyed
script.Destroying:Connect(function()
	for _, conn in ipairs(connections) do
		conn:Disconnect()
	end
	table.clear(connections)
	movement:destroy()
	flashlight:destroy()
	atmosphere:destroy()
	cctv:destroy()
	hud:destroy()
end)
