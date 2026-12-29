--!strict
--[[
	FlashlightController.luau
	Client-predicted SpotLight & <= 10Hz UnreliableRemoteEvent beam sync for "MALAM DI GEDUNG FIKOM".
	Supports PC 'F' key + Mobile touch button, battery flicker/depletion, entity-proximity
	flicker interference, and pooled 3rd-person teammate flashlight beams for 20 players.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BalanceConfig = require(Shared:WaitForChild("BalanceConfig"))
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

export type Callbacks = {
	onToggleRequest: ((enabled: boolean?) -> ())?,
	onAimUpdate: ((payload: Types.ClientFlashlightAimPayload) -> ())?,
	onClickSound: (() -> ())?,
}

type RemoteBeamRig = {
	userId: number,
	holder: BasePart,
	light: SpotLight,
	targetPitchDeg: number,
	targetYawDeg: number,
	currentPitchDeg: number,
	currentYawDeg: number,
	flashlightOn: boolean,
	battery: number,
}

export type Controller = {
	setCallbacks: (self: Controller, callbacks: Callbacks) -> (),
	start: (self: Controller) -> (),
	stop: (self: Controller) -> (),
	onCharacterAdded: (self: Controller, character: Model) -> (),
	toggle: (self: Controller, forceState: boolean?) -> (),
	setLocalState: (
		self: Controller,
		enabled: boolean,
		battery: number,
		status: Types.PlayerStatus
	) -> (),
	setThreatIntensity: (self: Controller, intensity: number) -> (),
	setBlackoutActive: (self: Controller, active: boolean) -> (),
	setInputLocked: (self: Controller, locked: boolean) -> (),
	isEnabled: (self: Controller) -> boolean,
	getBattery: (self: Controller) -> number,
	applyRemoteAimBatch: (self: Controller, batch: Types.ServerFlashlightAimBatchPayload) -> (),
	syncTeammateVitals: (self: Controller, records: { Types.PlayerVitalRecord }) -> (),
	removePlayer: (self: Controller, userId: number) -> (),
	step: (self: Controller, dt: number) -> (),
	destroy: (self: Controller) -> (),
}

local FlashlightController = {}
FlashlightController.__index = FlashlightController

local AIM_SEND_INTERVAL_SEC = 1 / BalanceConfig.FLASHLIGHT_AIM_HZ -- 0.125s (8Hz <= 10Hz cap)
local AIM_MIN_DELTA_DEG = 0.5
local LOCAL_BASE_BRIGHTNESS = 4.4
local LOCAL_RANGE_STUDS = 64
local LOCAL_ANGLE_DEG = 46
local REMOTE_BASE_BRIGHTNESS = 2.2
local REMOTE_RANGE_STUDS = 44
local REMOTE_ANGLE_DEG = 40
local BEAM_COLOR = Color3.fromRGB(242, 248, 232)

local function clampPitch(deg: number): number
	return math.clamp(deg, -80, 80)
end

local function clampYaw(deg: number): number
	local wrapped = ((deg + 180) % 360) - 180
	return math.clamp(wrapped, -180, 180)
end

local function extractPitchYawDeg(lookVector: Vector3): (number, number)
	local pitchRad = math.asin(math.clamp(lookVector.Y, -1, 1))
	local yawRad = math.atan2(-lookVector.X, -lookVector.Z)
	return clampPitch(math.deg(pitchRad)), clampYaw(math.deg(yawRad))
end

local function createBeamHolder(name: string, parent: Instance): (BasePart, SpotLight)
	local holder = Instance.new("Part")
	holder.Name = name
	holder.Size = Vector3.new(0.25, 0.25, 0.25)
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	holder.Parent = parent

	local spot = Instance.new("SpotLight")
	spot.Name = "FikomFlashlightBeam"
	spot.Color = BEAM_COLOR
	spot.Face = Enum.NormalId.Front
	spot.Shadows = true
	spot.Enabled = false
	spot.Parent = holder

	local fill = Instance.new("PointLight")
	fill.Name = "FikomFlashlightFill"
	fill.Color = Color3.fromRGB(210, 222, 206)
	fill.Brightness = 0.65
	fill.Range = 14
	fill.Shadows = false
	fill.Enabled = false
	fill.Parent = holder

	return holder, spot
end

function FlashlightController.new(callbacks: Callbacks?): Controller
	local self = setmetatable({
		_callbacks = (callbacks or {}) :: Callbacks,
		_connections = {} :: { RBXScriptConnection },
		_started = false,

		_predictedOn = false,
		_serverOn = false,
		_battery = BalanceConfig.MAX_FLASHLIGHT_BATTERY,
		_localStatus = Constants.PlayerStatuses.Alive :: Types.PlayerStatus,
		_threatIntensity = 0,
		_blackoutActive = false,
		_inputLocked = false,

		_aimSendAccum = 0,
		_lastSentPitch = 0,
		_lastSentYaw = 0,
		_flickerClock = 0,
		_flickerMultiplier = 1,

		_character = nil :: Model?,
		_beamFolder = nil :: Folder?,
		_localHolder = nil :: BasePart?,
		_localLight = nil :: SpotLight?,
		_remoteRigs = {} :: { [number]: RemoteBeamRig },
	}, FlashlightController)

	return (self :: any) :: Controller
end

function FlashlightController.setCallbacks(self: any, callbacks: Callbacks)
	self._callbacks = callbacks
end

function FlashlightController._ensureBeamFolder(self: any): Folder
	if self._beamFolder and self._beamFolder.Parent ~= nil then
		return self._beamFolder
	end
	local existing = workspace:FindFirstChild("FikomClientFlashlights")
	if existing and existing:IsA("Folder") then
		self._beamFolder = existing
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "FikomClientFlashlights"
	folder.Parent = workspace
	self._beamFolder = folder
	return folder
end

function FlashlightController._ensureLocalLight(self: any): (BasePart, SpotLight)
	if
		self._localHolder
		and self._localHolder.Parent ~= nil
		and self._localLight
		and self._localLight.Parent ~= nil
	then
		return self._localHolder, self._localLight
	end
	local folder = self:_ensureBeamFolder()
	local holder, spot = createBeamHolder("LocalFlashlightHolder", folder)
	spot.Brightness = LOCAL_BASE_BRIGHTNESS
	spot.Range = LOCAL_RANGE_STUDS
	spot.Angle = LOCAL_ANGLE_DEG
	spot.Shadows = true
	self._localHolder = holder
	self._localLight = spot
	return holder, spot
end

function FlashlightController.start(self: any)
	if self._started then
		return
	end
	self._started = true
	self:_ensureLocalLight()

	local localPlayer = Players.LocalPlayer
	if localPlayer and localPlayer.Character then
		self:onCharacterAdded(localPlayer.Character)
	end

	table.insert(
		self._connections,
		UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
			if gameProcessed or self._inputLocked then
				return
			end
			if input.KeyCode == Enum.KeyCode.F then
				self:toggle(nil)
			end
		end)
	)
end

function FlashlightController.stop(self: any)
	self._started = false
	for _, conn in ipairs(self._connections) do
		conn:Disconnect()
	end
	table.clear(self._connections)
end

function FlashlightController.onCharacterAdded(self: any, character: Model)
	self._character = character
	self:_ensureLocalLight()
end

function FlashlightController._canUseFlashlight(self: any): boolean
	if self._battery <= 0 then
		return false
	end
	return self._localStatus == Constants.PlayerStatuses.Alive
end

function FlashlightController.toggle(self: any, forceState: boolean?)
	if self._localStatus ~= Constants.PlayerStatuses.Alive then
		return
	end
	local nextState = if forceState ~= nil then forceState else not self._predictedOn
	if nextState and self._battery <= 0 then
		nextState = false
	end

	self._predictedOn = nextState
	if self._callbacks.onClickSound then
		self._callbacks.onClickSound()
	end
	if self._callbacks.onToggleRequest then
		self._callbacks.onToggleRequest(nextState)
	end
end

function FlashlightController.setLocalState(
	self: any,
	enabled: boolean,
	battery: number,
	status: Types.PlayerStatus
)
	self._serverOn = enabled
	self._battery = math.clamp(battery, 0, BalanceConfig.MAX_FLASHLIGHT_BATTERY)
	self._localStatus = status
	if self._battery <= 0 or status ~= Constants.PlayerStatuses.Alive then
		self._predictedOn = false
	else
		self._predictedOn = enabled
	end
end

function FlashlightController.setThreatIntensity(self: any, intensity: number)
	self._threatIntensity = math.clamp(intensity, 0, 1)
end

function FlashlightController.setBlackoutActive(self: any, active: boolean)
	self._blackoutActive = active
end

function FlashlightController.setInputLocked(self: any, locked: boolean)
	self._inputLocked = locked
end

function FlashlightController.isEnabled(self: any): boolean
	return self._predictedOn and self:_canUseFlashlight()
end

function FlashlightController.getBattery(self: any): number
	return self._battery
end

function FlashlightController._getOrCreateRemoteRig(self: any, userId: number): RemoteBeamRig
	local existing = self._remoteRigs[userId]
	if existing then
		return existing
	end
	local folder = self:_ensureBeamFolder()
	local holder, spot = createBeamHolder("RemoteFlashlight_" .. tostring(userId), folder)
	spot.Brightness = REMOTE_BASE_BRIGHTNESS
	spot.Range = REMOTE_RANGE_STUDS
	spot.Angle = REMOTE_ANGLE_DEG
	spot.Shadows = false

	local rig: RemoteBeamRig = {
		userId = userId,
		holder = holder,
		light = spot,
		targetPitchDeg = 0,
		targetYawDeg = 0,
		currentPitchDeg = 0,
		currentYawDeg = 0,
		flashlightOn = false,
		battery = BalanceConfig.MAX_FLASHLIGHT_BATTERY,
	}
	self._remoteRigs[userId] = rig
	return rig
end

function FlashlightController.applyRemoteAimBatch(
	self: any,
	batch: Types.ServerFlashlightAimBatchPayload
)
	if type(batch) ~= "table" or type(batch.entries) ~= "table" then
		return
	end
	local localPlayer = Players.LocalPlayer
	local localUserId = if localPlayer then localPlayer.UserId else -1

	for _, entry in ipairs(batch.entries) do
		if
			type(entry) == "table"
			and type(entry.userId) == "number"
			and entry.userId ~= localUserId
			and type(entry.pitchDeg) == "number"
			and type(entry.yawDeg) == "number"
			and entry.pitchDeg == entry.pitchDeg
			and entry.yawDeg == entry.yawDeg
		then
			local rig = self:_getOrCreateRemoteRig(entry.userId)
			rig.targetPitchDeg = clampPitch(entry.pitchDeg)
			rig.targetYawDeg = clampYaw(entry.yawDeg)
		end
	end
end

function FlashlightController.syncTeammateVitals(self: any, records: { Types.PlayerVitalRecord })
	local localPlayer = Players.LocalPlayer
	local localUserId = if localPlayer then localPlayer.UserId else -1
	local seen: { [number]: boolean } = {}

	for _, rec in ipairs(records) do
		if rec.userId ~= localUserId then
			seen[rec.userId] = true
			local rig = self:_getOrCreateRemoteRig(rec.userId)
			rig.flashlightOn = rec.flashlightOn
				and rec.battery > 0
				and rec.status == Constants.PlayerStatuses.Alive
			rig.battery = rec.battery
		end
	end

	-- Remove rigs for players who left the server
	local toRemove: { number } = {}
	for userId in pairs(self._remoteRigs) do
		if not seen[userId] then
			table.insert(toRemove, userId)
		end
	end
	for _, userId in ipairs(toRemove) do
		self:removePlayer(userId)
	end
end

function FlashlightController.removePlayer(self: any, userId: number)
	local rig = self._remoteRigs[userId]
	if rig then
		rig.holder:Destroy()
		self._remoteRigs[userId] = nil
	end
end

function FlashlightController._computeFlicker(self: any, dt: number): number
	self._flickerClock += dt
	local mult = 1.0

	if self._battery > 0 and self._battery <= BalanceConfig.FLASHLIGHT_LOW_BATTERY_PCT then
		local lowFactor = 1.0 - (self._battery / BalanceConfig.FLASHLIGHT_LOW_BATTERY_PCT)
		local wave = math.sin(self._flickerClock * 23.0) * math.cos(self._flickerClock * 11.3)
		if wave > (0.65 - lowFactor * 0.35) then
			mult *= 0.28
		else
			mult *= (0.72 + (1.0 - lowFactor) * 0.28)
		end
	end

	if self._threatIntensity > 0.2 then
		local tWave = math.sin(self._flickerClock * 37.0) * math.sin(self._flickerClock * 17.7)
		if tWave > (0.85 - self._threatIntensity * 0.52) then
			mult *= 0.12
		end
	end

	self._flickerMultiplier = mult
	return mult
end

function FlashlightController.step(self: any, dt: number)
	if dt <= 0 or dt ~= dt then
		return
	end
	local clampedDt = math.min(dt, 0.1)
	local flicker = self:_computeFlicker(clampedDt)

	local camera = workspace.CurrentCamera
	local holder, localLight = self:_ensureLocalLight()
	local localOn = self:isEnabled()

	if camera then
		holder.CFrame = camera.CFrame
	elseif self._character then
		local head = self._character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			holder.CFrame = head.CFrame
		end
	end

	local rangeBoost = if self._blackoutActive then 1.15 else 1.0
	localLight.Enabled = localOn
	localLight.Brightness = LOCAL_BASE_BRIGHTNESS * flicker * rangeBoost
	localLight.Range = LOCAL_RANGE_STUDS * rangeBoost
	local fillLight = holder:FindFirstChild("FikomFlashlightFill")
	if fillLight and fillLight:IsA("PointLight") then
		fillLight.Enabled = localOn
		fillLight.Brightness = 0.65 * flicker
	end

	-- Throttled <= 10Hz UnreliableRemoteEvent aim updates
	self._aimSendAccum += clampedDt
	if self._aimSendAccum >= AIM_SEND_INTERVAL_SEC then
		self._aimSendAccum = 0
		if localOn and camera and self._callbacks.onAimUpdate then
			local pitchDeg, yawDeg = extractPitchYawDeg(camera.CFrame.LookVector)
			local deltaP = math.abs(pitchDeg - self._lastSentPitch)
			local deltaY = math.abs(yawDeg - self._lastSentYaw)
			if deltaP >= AIM_MIN_DELTA_DEG or deltaY >= AIM_MIN_DELTA_DEG then
				self._lastSentPitch = math.floor(pitchDeg * 10 + 0.5) / 10
				self._lastSentYaw = math.floor(yawDeg * 10 + 0.5) / 10
				self._callbacks.onAimUpdate({
					pitchDeg = self._lastSentPitch,
					yawDeg = self._lastSentYaw,
				})
			end
		end
	end

	-- Update 3rd-person teammate flashlight beams smoothly
	local lerpAlpha = math.clamp(clampedDt * 12.0, 0, 1)
	for userId, rig in pairs(self._remoteRigs) do
		local player = Players:GetPlayerByUserId(userId)
		local char = if player then player.Character else nil
		local anchor = if char
			then (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
			else nil

		if anchor and anchor:IsA("BasePart") and rig.flashlightOn then
			rig.currentPitchDeg += (rig.targetPitchDeg - rig.currentPitchDeg) * lerpAlpha
			local yawDiff = ((rig.targetYawDeg - rig.currentYawDeg + 540) % 360) - 180
			rig.currentYawDeg = clampYaw(rig.currentYawDeg + yawDiff * lerpAlpha)

			local rot = CFrame.fromOrientation(
				math.rad(rig.currentPitchDeg),
				math.rad(rig.currentYawDeg),
				0
			)
			rig.holder.CFrame = CFrame.new(anchor.Position) * rot
			rig.light.Enabled = true
			local battFactor = math.clamp(rig.battery / 40, 0.35, 1.0)
			rig.light.Brightness = REMOTE_BASE_BRIGHTNESS * battFactor
		else
			rig.light.Enabled = false
		end
	end
end

function FlashlightController.destroy(self: any)
	self:stop()
	for userId in pairs(self._remoteRigs) do
		self:removePlayer(userId)
	end
	if self._localHolder then
		self._localHolder:Destroy()
		self._localHolder = nil
		self._localLight = nil
	end
	if self._beamFolder then
		self._beamFolder:Destroy()
		self._beamFolder = nil
	end
	self._character = nil
end

return FlashlightController
