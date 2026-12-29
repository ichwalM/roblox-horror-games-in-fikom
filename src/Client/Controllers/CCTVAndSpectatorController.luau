--!strict
--[[
	CCTVAndSpectatorController.luau
	16-camera FIKOM UMI Makassar Lantai 1 night-vision CCTV switcher (CAM-01..CAM-16, WITA)
	& Spectator Overwatch controller. Supports Admin/Security terminal access, Dead/Spectating
	camera loop across alive teammates, and CCTVPingRequest entity warning pings with cooldown.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BalanceConfig = require(Shared:WaitForChild("BalanceConfig"))
local Constants = require(Shared:WaitForChild("Constants"))
local LoreData = require(Shared:WaitForChild("LoreData"))
local Types = require(Shared:WaitForChild("Types"))

export type CameraViewState = {
	mode: "Gameplay" | "CCTV" | "Spectator",
	cameraId: string,
	cameraIndex: number,
	cameraCount: number,
	cameraLabel: string,
	cameraFloor: Types.FloorId,
	statusHint: string,
	pingCooldownRemaining: number,
	spectatingUserId: number?,
	spectatingName: string?,
}

export type Callbacks = {
	onPingRequest: ((payload: Types.CCTVPingRequestPayload) -> ())?,
	onViewStateChanged: ((state: CameraViewState) -> ())?,
	onSwitchSound: (() -> ())?,
}

export type Controller = {
	setCallbacks: (self: Controller, callbacks: Callbacks) -> (),
	setMapLayout: (self: Controller, mapLayout: any) -> (),
	openCCTV: (self: Controller, cameraId: string?) -> (),
	closeCCTV: (self: Controller) -> (),
	toggleCCTV: (self: Controller) -> boolean,
	selectCamera: (self: Controller, cameraIdOrIndex: string | number) -> (),
	cycleCamera: (self: Controller, delta: number) -> (),
	sendPing: (self: Controller, alertKind: ("Entity" | "Objective" | "Hazard")?) -> boolean,
	setLocalStatus: (self: Controller, status: Types.PlayerStatus) -> (),
	updateRoster: (self: Controller, records: { Types.PlayerVitalRecord }) -> (),
	cycleSpectatorTarget: (self: Controller, delta: number) -> (),
	toggleSpectatorOverwatch: (self: Controller) -> (),
	isInCCTV: (self: Controller) -> boolean,
	getState: (self: Controller) -> CameraViewState,
	step: (self: Controller, dt: number) -> (),
	destroy: (self: Controller) -> (),
}

local CCTVAndSpectatorController = {}
CCTVAndSpectatorController.__index = CCTVAndSpectatorController

local function buildFallbackCFrame(roomCenter: Vector3, roomSize: Vector3?): CFrame
	local size = roomSize or Vector3.new(28, 12, 28)
	local camPos = roomCenter + Vector3.new(size.X * 0.36, size.Y * 0.32, size.Z * 0.36)
	local lookTarget = roomCenter - Vector3.new(size.X * 0.12, 1.5, size.Z * 0.12)
	return CFrame.lookAt(camPos, lookTarget)
end

function CCTVAndSpectatorController.new(callbacks: Callbacks?, mapLayout: any?): Controller
	local self = setmetatable({
		_callbacks = (callbacks or {}) :: Callbacks,
		_mapLayout = mapLayout,
		_mode = "Gameplay" :: "Gameplay" | "CCTV" | "Spectator",
		_localStatus = Constants.PlayerStatuses.Alive :: Types.PlayerStatus,
		_camIndex = 1,
		_pingCooldownRemaining = 0,
		_roster = {} :: { Types.PlayerVitalRecord },
		_spectatorIndex = 1,
		_spectatingUserId = nil :: number?,
		_spectatingName = nil :: string?,
		_nightVisionEffect = nil :: ColorCorrectionEffect?,
		_camCFrames = {} :: { [string]: CFrame },
	}, CCTVAndSpectatorController)

	return (self :: any) :: Controller
end

function CCTVAndSpectatorController.setCallbacks(self: any, callbacks: Callbacks)
	self._callbacks = callbacks
end

function CCTVAndSpectatorController.setMapLayout(self: any, mapLayout: any)
	self._mapLayout = mapLayout
	table.clear(self._camCFrames)
end

function CCTVAndSpectatorController._resolveCameraCFrame(self: any, camId: string): CFrame
	local cached = self._camCFrames[camId]
	if cached then
		return cached
	end

	-- 1. Check MapLayout CCTV table (if exposed by map-builder)
	local layout = self._mapLayout
	if layout then
		local camTable = layout.CCTVCameras or layout.CameraCFrames
		if type(camTable) == "table" then
			local entry = camTable[camId]
			if typeof(entry) == "CFrame" then
				self._camCFrames[camId] = entry
				return entry
			elseif type(entry) == "table" then
				if typeof(entry.cframe) == "CFrame" then
					self._camCFrames[camId] = entry.cframe
					return entry.cframe
				elseif
					typeof(entry.position) == "Vector3" and typeof(entry.lookAt) == "Vector3"
				then
					local cf = CFrame.lookAt(entry.position, entry.lookAt)
					self._camCFrames[camId] = cf
					return cf
				end
			end
		end
	end

	-- 2. Check LoreData camera coordinates
	local loreCam = LoreData.getCameraById(camId)
	if loreCam then
		if
			typeof((loreCam :: any).position) == "Vector3"
			and typeof((loreCam :: any).lookAt) == "Vector3"
		then
			local cf = CFrame.lookAt((loreCam :: any).position, (loreCam :: any).lookAt)
			self._camCFrames[camId] = cf
			return cf
		end

		-- 3. Fallback to MapLayout.Rooms[room]
		if layout and type(layout.Rooms) == "table" then
			local roomSpec = layout.Rooms[loreCam.room]
			if roomSpec and typeof(roomSpec.center) == "Vector3" then
				local cf = buildFallbackCFrame(roomSpec.center, roomSpec.size)
				self._camCFrames[camId] = cf
				return cf
			end
		end
	end

	-- 4. Safe default elevated FIKOM UMI Makassar campus overview
	local floorHeights = { F1 = 16, F2 = 34, F3 = 52, F4 = 70 }
	local floorY = if loreCam then (floorHeights[loreCam.floor] or 16) else 16
	local fallback = CFrame.lookAt(Vector3.new(48, floorY, 48), Vector3.new(0, floorY - 6, 0))
	self._camCFrames[camId] = fallback
	return fallback
end

function CCTVAndSpectatorController._setNightVision(self: any, enabled: boolean)
	if enabled then
		if not self._nightVisionEffect or self._nightVisionEffect.Parent == nil then
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = Constants.LightingEffectNames.CCTVNightVision
			cc.Brightness = 0.22
			cc.Contrast = 0.25
			cc.Saturation = -0.82
			cc.TintColor = Color3.fromRGB(142, 255, 168)
			cc.Parent = Lighting
			self._nightVisionEffect = cc
		end
		self._nightVisionEffect.Enabled = true
	else
		if self._nightVisionEffect then
			self._nightVisionEffect.Enabled = false
		end
	end
end

function CCTVAndSpectatorController.getState(self: any): CameraViewState
	local camCount = math.max(1, #LoreData.CCTVCameras)
	local camSpec = LoreData.CCTVCameras[self._camIndex] or LoreData.CCTVCameras[1]
	local rawLabel = if camSpec then camSpec.label else "CAM-01 // OS BARAT UTARA"
	local labelWithTime = if string.find(rawLabel, "WITA", 1, true)
		then rawLabel
		else (rawLabel .. " // 23:45 WITA")
	return {
		mode = self._mode,
		cameraId = if camSpec then camSpec.id else "CAM-01",
		cameraIndex = math.clamp(self._camIndex, 1, camCount),
		cameraCount = camCount,
		cameraLabel = labelWithTime,
		cameraFloor = if camSpec then camSpec.floor :: Types.FloorId else "F1",
		statusHint = if camSpec then camSpec.statusHint else "",
		pingCooldownRemaining = math.max(0, self._pingCooldownRemaining),
		spectatingUserId = self._spectatingUserId,
		spectatingName = self._spectatingName,
	}
end

function CCTVAndSpectatorController._emitState(self: any)
	if self._callbacks.onViewStateChanged then
		self._callbacks.onViewStateChanged(self:getState())
	end
end

function CCTVAndSpectatorController._applyCamera(self: any)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	if self._mode == "CCTV" then
		local camSpec = LoreData.CCTVCameras[self._camIndex] or LoreData.CCTVCameras[1]
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = self:_resolveCameraCFrame(camSpec.id)
		self:_setNightVision(true)
	elseif self._mode == "Spectator" then
		self:_setNightVision(false)
		camera.CameraType = Enum.CameraType.Custom
		local targetPlayer = if self._spectatingUserId
			then Players:GetPlayerByUserId(self._spectatingUserId)
			else nil
		local targetChar = if targetPlayer then targetPlayer.Character else nil
		local targetHum = if targetChar then targetChar:FindFirstChildOfClass("Humanoid") else nil
		if targetHum then
			camera.CameraSubject = targetHum
		end
	else
		self:_setNightVision(false)
		camera.CameraType = Enum.CameraType.Custom
		local localPlayer = Players.LocalPlayer
		local char = if localPlayer then localPlayer.Character else nil
		local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
		if hum then
			camera.CameraSubject = hum
		end
	end
end

function CCTVAndSpectatorController.openCCTV(self: any, cameraId: string?)
	if cameraId then
		for idx, spec in ipairs(LoreData.CCTVCameras) do
			if spec.id == cameraId then
				self._camIndex = idx
				break
			end
		end
	end
	self._mode = "CCTV"
	self:_applyCamera()
	if self._callbacks.onSwitchSound then
		self._callbacks.onSwitchSound()
	end
	self:_emitState()
end

function CCTVAndSpectatorController.closeCCTV(self: any)
	local isEliminated = self._localStatus == Constants.PlayerStatuses.Dead
		or self._localStatus == Constants.PlayerStatuses.Spectating
		or self._localStatus == Constants.PlayerStatuses.Escaped
	if isEliminated then
		self._mode = "Spectator"
		self:_pickValidSpectatorTarget(0)
	else
		self._mode = "Gameplay"
	end
	self:_applyCamera()
	self:_emitState()
end

function CCTVAndSpectatorController.toggleCCTV(self: any): boolean
	if self._mode == "CCTV" then
		self:closeCCTV()
		return false
	end
	self:openCCTV(nil)
	return true
end

function CCTVAndSpectatorController.selectCamera(self: any, cameraIdOrIndex: string | number)
	if type(cameraIdOrIndex) == "number" then
		local count = #LoreData.CCTVCameras
		self._camIndex = ((math.floor(cameraIdOrIndex) - 1) % count) + 1
	else
		for idx, spec in ipairs(LoreData.CCTVCameras) do
			if spec.id == cameraIdOrIndex then
				self._camIndex = idx
				break
			end
		end
	end
	if self._mode == "CCTV" then
		self:_applyCamera()
	end
	if self._callbacks.onSwitchSound then
		self._callbacks.onSwitchSound()
	end
	self:_emitState()
end

function CCTVAndSpectatorController.cycleCamera(self: any, delta: number)
	local count = #LoreData.CCTVCameras
	self._camIndex = ((self._camIndex - 1 + delta) % count) + 1
	if self._mode == "CCTV" then
		self:_applyCamera()
	end
	if self._callbacks.onSwitchSound then
		self._callbacks.onSwitchSound()
	end
	self:_emitState()
end

function CCTVAndSpectatorController.sendPing(
	self: any,
	alertKind: ("Entity" | "Objective" | "Hazard")?
): boolean
	if self._pingCooldownRemaining > 0 then
		return false
	end
	local camSpec = LoreData.CCTVCameras[self._camIndex] or LoreData.CCTVCameras[1]
	if not camSpec then
		return false
	end

	self._pingCooldownRemaining = BalanceConfig.CCTV_PING_COOLDOWN_SEC
	if self._callbacks.onPingRequest then
		self._callbacks.onPingRequest({
			cameraId = camSpec.id,
			alertKind = alertKind or "Entity",
		})
	end
	self:_emitState()
	return true
end

function CCTVAndSpectatorController.setLocalStatus(self: any, status: Types.PlayerStatus)
	self._localStatus = status
	local isEliminated = status == Constants.PlayerStatuses.Dead
		or status == Constants.PlayerStatuses.Spectating
		or status == Constants.PlayerStatuses.Escaped
	if isEliminated and self._mode == "Gameplay" then
		self._mode = "Spectator"
		self:_pickValidSpectatorTarget(0)
		self:_applyCamera()
		self:_emitState()
	elseif not isEliminated and self._mode == "Spectator" then
		self._mode = "Gameplay"
		self:_applyCamera()
		self:_emitState()
	end
end

function CCTVAndSpectatorController.updateRoster(self: any, records: { Types.PlayerVitalRecord })
	self._roster = records
	if self._mode == "Spectator" then
		self:_pickValidSpectatorTarget(0)
	end
end

function CCTVAndSpectatorController._pickValidSpectatorTarget(self: any, delta: number)
	local candidates: { Types.PlayerVitalRecord } = {}
	for _, rec in ipairs(self._roster) do
		if
			rec.status == Constants.PlayerStatuses.Alive
			or rec.status == Constants.PlayerStatuses.Hidden
			or rec.status == Constants.PlayerStatuses.Downed
		then
			table.insert(candidates, rec)
		end
	end

	if #candidates == 0 then
		self._spectatingUserId = nil
		self._spectatingName = nil
		return
	end

	self._spectatorIndex = ((self._spectatorIndex - 1 + delta) % #candidates) + 1
	local chosen = candidates[self._spectatorIndex]
	self._spectatingUserId = chosen.userId
	self._spectatingName = chosen.name
end

function CCTVAndSpectatorController.cycleSpectatorTarget(self: any, delta: number)
	if self._mode ~= "Spectator" then
		self._mode = "Spectator"
	end
	self:_pickValidSpectatorTarget(delta)
	self:_applyCamera()
	self:_emitState()
end

function CCTVAndSpectatorController.toggleSpectatorOverwatch(self: any)
	if self._mode == "CCTV" then
		self:closeCCTV()
	else
		self:openCCTV(nil)
	end
end

function CCTVAndSpectatorController.isInCCTV(self: any): boolean
	return self._mode == "CCTV"
end

function CCTVAndSpectatorController.step(self: any, dt: number)
	if dt <= 0 or dt ~= dt then
		return
	end
	if self._pingCooldownRemaining > 0 then
		self._pingCooldownRemaining = math.max(0, self._pingCooldownRemaining - math.min(dt, 0.25))
		if self._pingCooldownRemaining <= 0 then
			self:_emitState()
		end
	end
end

function CCTVAndSpectatorController.destroy(self: any)
	self._mode = "Gameplay"
	self:_setNightVision(false)
	if self._nightVisionEffect then
		self._nightVisionEffect:Destroy()
		self._nightVisionEffect = nil
	end
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
end

return CCTVAndSpectatorController
