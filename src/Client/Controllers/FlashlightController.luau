--!strict
--[[
	FlashlightController.luau
	Client-predicted SpotLight & <= 10Hz UnreliableRemoteEvent beam sync for "MALAM DI GEDUNG FIKOM".
	Supports PC 'F' key + Mobile touch button, battery flicker/depletion, entity-proximity
	electromagnetic flicker interference (threatIntensity > 0.42), realistic local multi-cone
	SpotLight beam (main crisp beam + inner hot-spot + wide soft spill, Shadows=true local only),
	and pooled 3rd-person teammate flashlight beams (Shadows=false) for 20 players.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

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

local LOCAL_MAIN_BRIGHTNESS = 5.2
local LOCAL_MAIN_RANGE_STUDS = 72
local LOCAL_MAIN_ANGLE_DEG = 40

local LOCAL_HOTSPOT_BRIGHTNESS = 3.2
local LOCAL_HOTSPOT_RANGE_STUDS = 86
local LOCAL_HOTSPOT_ANGLE_DEG = 19

local LOCAL_SPILL_BRIGHTNESS = 1.25
local LOCAL_SPILL_RANGE_STUDS = 36
local LOCAL_SPILL_ANGLE_DEG = 72

local LOCAL_FILL_BRIGHTNESS = 0.72
local LOCAL_FILL_RANGE_STUDS = 16

local REMOTE_BASE_BRIGHTNESS = 2.2
local REMOTE_RANGE_STUDS = 44
local REMOTE_ANGLE_DEG = 40

local BEAM_COLOR = Color3.fromRGB(246, 250, 236)
local HOTSPOT_COLOR = Color3.fromRGB(255, 252, 242)
local SPILL_COLOR = Color3.fromRGB(205, 218, 206)
local EMI_SAG_COLOR = Color3.fromRGB(196, 224, 198)
local LOW_BATT_COLOR = Color3.fromRGB(242, 206, 152)

local EMI_THREAT_THRESHOLD = 0.42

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

local function createBeamHolder(
	name: string,
	parent: Instance,
	withLocalRealism: boolean
): (BasePart, SpotLight)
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
	spot.Shadows = withLocalRealism
	spot.Enabled = false
	spot.Parent = holder

	if withLocalRealism then
		local hotspot = Instance.new("SpotLight")
		hotspot.Name = "FikomFlashlightHotspot"
		hotspot.Color = HOTSPOT_COLOR
		hotspot.Face = Enum.NormalId.Front
		hotspot.Brightness = LOCAL_HOTSPOT_BRIGHTNESS
		hotspot.Range = LOCAL_HOTSPOT_RANGE_STUDS
		hotspot.Angle = LOCAL_HOTSPOT_ANGLE_DEG
		hotspot.Shadows = false
		hotspot.Enabled = false
		hotspot.Parent = holder

		local spill = Instance.new("SpotLight")
		spill.Name = "FikomFlashlightSpill"
		spill.Color = SPILL_COLOR
		spill.Face = Enum.NormalId.Front
		spill.Brightness = LOCAL_SPILL_BRIGHTNESS
		spill.Range = LOCAL_SPILL_RANGE_STUDS
		spill.Angle = LOCAL_SPILL_ANGLE_DEG
		spill.Shadows = false
		spill.Enabled = false
		spill.Parent = holder

		local fill = Instance.new("PointLight")
		fill.Name = "FikomFlashlightFill"
		fill.Color = SPILL_COLOR
		fill.Brightness = LOCAL_FILL_BRIGHTNESS
		fill.Range = LOCAL_FILL_RANGE_STUDS
		fill.Shadows = false
		fill.Enabled = false
		fill.Parent = holder
	end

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
		_localHotspot = nil :: SpotLight?,
		_localSpill = nil :: SpotLight?,
		_localFill = nil :: PointLight?,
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
	local existing = Workspace:FindFirstChild("FikomClientFlashlights")
	if existing and existing:IsA("Folder") then
		self._beamFolder = existing
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "FikomClientFlashlights"
	folder.Parent = Workspace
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
	local holder, spot = createBeamHolder("LocalFlashlightHolder", folder, true)
	spot.Brightness = LOCAL_MAIN_BRIGHTNESS
	spot.Range = LOCAL_MAIN_RANGE_STUDS
	spot.Angle = LOCAL_MAIN_ANGLE_DEG
	spot.Shadows = true
	self._localHolder = holder
	self._localLight = spot

	local hotspot = holder:FindFirstChild("FikomFlashlightHotspot")
	self._localHotspot = if hotspot and hotspot:IsA("SpotLight") then hotspot else nil

	local spill = holder:FindFirstChild("FikomFlashlightSpill")
	self._localSpill = if spill and spill:IsA("SpotLight") then spill else nil

	local fill = holder:FindFirstChild("FikomFlashlightFill")
	self._localFill = if fill and fill:IsA("PointLight") then fill else nil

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
	local holder, spot = createBeamHolder("RemoteFlashlight_" .. tostring(userId), folder, false)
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
	local t = self._flickerClock
	local mult = 1.0

	if self._battery > 0 and self._battery <= BalanceConfig.FLASHLIGHT_LOW_BATTERY_PCT then
		local lowFactor = 1.0 - (self._battery / BalanceConfig.FLASHLIGHT_LOW_BATTERY_PCT)
		local wave = math.sin(t * 23.0) * math.cos(t * 11.3)
		if wave > (0.65 - lowFactor * 0.35) then
			mult *= 0.28
		else
			mult *= (0.72 + (1.0 - lowFactor) * 0.28)
		end
	end

	-- Realistic proximity electromagnetic interference when entities draw near (> 0.42)
	if self._threatIntensity > EMI_THREAT_THRESHOLD then
		local emi = math.clamp(
			(self._threatIntensity - EMI_THREAT_THRESHOLD) / (1.0 - EMI_THREAT_THRESHOLD),
			0,
			1
		)
		local burstGate = math.sin(t * 7.3) + 0.5 * math.cos(t * 13.1)
		local sputter = math.sin(t * 47.0) * math.cos(t * 29.3)
		if burstGate > (0.78 - emi * 0.72) then
			if sputter > (0.28 - emi * 0.45) then
				mult *= (0.04 + (1.0 - emi) * 0.10)
			elseif sputter < -0.55 then
				mult *= (1.08 + emi * 0.14)
			else
				mult *= (0.42 - emi * 0.22)
			end
		elseif math.sin(t * 31.0) > (0.94 - emi * 0.25) then
			mult *= 0.35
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

	local camera = Workspace.CurrentCamera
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
	local emiRatio = if self._threatIntensity > EMI_THREAT_THRESHOLD
		then math.clamp(
			(self._threatIntensity - EMI_THREAT_THRESHOLD) / (1.0 - EMI_THREAT_THRESHOLD),
			0,
			1
		)
		else 0
	local battSag = if self._battery > 0
			and self._battery <= BalanceConfig.FLASHLIGHT_LOW_BATTERY_PCT
		then 1.0 - (self._battery / BalanceConfig.FLASHLIGHT_LOW_BATTERY_PCT)
		else 0
	local beamColor = BEAM_COLOR:Lerp(EMI_SAG_COLOR, emiRatio * 0.45)
		:Lerp(LOW_BATT_COLOR, battSag * 0.55)
	local rangeJitter = 1.0 - math.max(0, 1.0 - flicker) * 0.16

	localLight.Enabled = localOn
	localLight.Color = beamColor
	localLight.Brightness = LOCAL_MAIN_BRIGHTNESS * flicker * rangeBoost
	localLight.Range = LOCAL_MAIN_RANGE_STUDS * rangeBoost * rangeJitter

	if self._localHotspot then
		self._localHotspot.Enabled = localOn
		self._localHotspot.Color = HOTSPOT_COLOR:Lerp(beamColor, 0.35)
		self._localHotspot.Brightness = LOCAL_HOTSPOT_BRIGHTNESS * flicker * rangeBoost
		self._localHotspot.Range = LOCAL_HOTSPOT_RANGE_STUDS * rangeBoost * rangeJitter
	end
	if self._localSpill then
		self._localSpill.Enabled = localOn
		self._localSpill.Color = SPILL_COLOR:Lerp(beamColor, 0.3)
		self._localSpill.Brightness = LOCAL_SPILL_BRIGHTNESS * flicker * rangeBoost
		self._localSpill.Range = LOCAL_SPILL_RANGE_STUDS * rangeBoost
	end
	if self._localFill then
		self._localFill.Enabled = localOn
		self._localFill.Brightness = LOCAL_FILL_BRIGHTNESS * flicker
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

	-- Update 3rd-person teammate flashlight beams smoothly (Shadows = false for 20P perf)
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
		self._localHotspot = nil
		self._localSpill = nil
		self._localFill = nil
	end
	if self._beamFolder then
		self._beamFolder:Destroy()
		self._beamFolder = nil
	end
	self._character = nil
end

return FlashlightController
