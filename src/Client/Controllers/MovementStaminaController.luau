--!strict
--[[
	MovementStaminaController.luau
	PC + Mobile movement & stamina controller for "MALAM DI GEDUNG FIKOM" (20P).
	Handles Shift sprint, C/LCtrl crouch, E interact, smooth head-bob, chase FOV kick,
	and server-synced MovementStateRequest transitions (server remains authoritative).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BalanceConfig = require(Shared:WaitForChild("BalanceConfig"))
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

export type Callbacks = {
	onMovementStateRequest: ((state: Types.MovementState) -> ())?,
	onInteractKeyPressed: (() -> ())?,
	onToggleCCTVKeyPressed: (() -> ())?,
}

export type Controller = {
	setCallbacks: (self: Controller, callbacks: Callbacks) -> (),
	start: (self: Controller) -> (),
	stop: (self: Controller) -> (),
	onCharacterAdded: (self: Controller, character: Model) -> (),
	setLocalStatus: (self: Controller, status: Types.PlayerStatus) -> (),
	setLocalVitals: (
		self: Controller,
		stamina: number,
		sanity: number,
		crowdNoise: number,
		movement: Types.MovementState?
	) -> (),
	setChased: (self: Controller, chased: boolean) -> (),
	setInputLocked: (self: Controller, locked: boolean) -> (),
	setTouchSprint: (self: Controller, active: boolean) -> (),
	setTouchCrouch: (self: Controller, active: boolean) -> (),
	toggleTouchCrouch: (self: Controller) -> boolean,
	triggerInteract: (self: Controller) -> (),
	getRequestedState: (self: Controller) -> Types.MovementState,
	getCameraBobOffset: (self: Controller) -> Vector3,
	step: (self: Controller, dt: number) -> (),
	destroy: (self: Controller) -> (),
}

local MovementStaminaController = {}
MovementStaminaController.__index = MovementStaminaController

local BASE_FOV = 70.0
local SPRINT_FOV_BOOST = 9.0
local CHASE_FOV_BOOST = 5.5
local CROUCH_FOV_OFFSET = -5.0
local FOV_LERP_SPEED = 7.5

local BOB_FREQ_WALK = 8.2
local BOB_FREQ_SPRINT = 12.6
local BOB_FREQ_CROUCH = 5.4
local BOB_AMP_WALK_X = 0.08
local BOB_AMP_WALK_Y = 0.14
local BOB_AMP_SPRINT_X = 0.16
local BOB_AMP_SPRINT_Y = 0.28
local BOB_AMP_CROUCH_X = 0.04
local BOB_AMP_CROUCH_Y = 0.07

local function isActionableStatus(status: Types.PlayerStatus): boolean
	return status == Constants.PlayerStatuses.Alive
end

function MovementStaminaController.new(callbacks: Callbacks?): Controller
	local self = setmetatable({
		_callbacks = (callbacks or {}) :: Callbacks,
		_connections = {} :: { RBXScriptConnection },
		_started = false,
		_inputLocked = false,
		_isChased = false,

		_localStatus = Constants.PlayerStatuses.Alive :: Types.PlayerStatus,
		_stamina = BalanceConfig.MAX_STAMINA,
		_sanity = BalanceConfig.MAX_SANITY,
		_crowdNoise = 0,
		_serverMovement = Constants.MovementStates.Walk :: Types.MovementState,

		_keySprint = false,
		_keyCrouch = false,
		_touchSprint = false,
		_touchCrouch = false,
		_requestedState = Constants.MovementStates.Walk :: Types.MovementState,
		_sprintExhausted = false,

		_bobPhase = 0,
		_bobOffset = Vector3.zero,
		_currentFov = BASE_FOV,

		_character = nil :: Model?,
		_humanoid = nil :: Humanoid?,
		_rootPart = nil :: BasePart?,
	}, MovementStaminaController)

	return (self :: any) :: Controller
end

function MovementStaminaController.setCallbacks(self: any, callbacks: Callbacks)
	self._callbacks = callbacks
end

function MovementStaminaController._computeDesiredState(self: any): Types.MovementState
	if self._localStatus == Constants.PlayerStatuses.Hidden then
		return Constants.MovementStates.Hidden
	end
	if self._inputLocked or not isActionableStatus(self._localStatus) then
		return Constants.MovementStates.Walk
	end

	local wantsSprint = self._keySprint or self._touchSprint
	local wantsCrouch = self._keyCrouch or self._touchCrouch

	if self._stamina <= 0.5 then
		self._sprintExhausted = true
	elseif self._stamina >= BalanceConfig.STAMINA_MIN_TO_SPRINT then
		self._sprintExhausted = false
	end

	if wantsSprint and not wantsCrouch and not self._sprintExhausted then
		return Constants.MovementStates.Sprint
	end
	if wantsCrouch then
		return Constants.MovementStates.Crouch
	end
	return Constants.MovementStates.Walk
end

function MovementStaminaController._syncMovementRequest(self: any)
	local desired = self:_computeDesiredState()
	if desired == self._requestedState then
		return
	end
	self._requestedState = desired
	if desired ~= Constants.MovementStates.Hidden and self._callbacks.onMovementStateRequest then
		self._callbacks.onMovementStateRequest(desired)
	end
end

function MovementStaminaController.start(self: any)
	if self._started then
		return
	end
	self._started = true

	local localPlayer = Players.LocalPlayer
	if localPlayer and localPlayer.Character then
		self:onCharacterAdded(localPlayer.Character)
	end

	table.insert(
		self._connections,
		UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
			if gameProcessed then
				return
			end
			local key = input.KeyCode
			if key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.RightShift then
				self._keySprint = true
				self:_syncMovementRequest()
			elseif key == Enum.KeyCode.C or key == Enum.KeyCode.LeftControl then
				self._keyCrouch = true
				self:_syncMovementRequest()
			elseif key == Enum.KeyCode.E then
				self:triggerInteract()
			elseif key == Enum.KeyCode.Tab or key == Enum.KeyCode.V then
				if self._callbacks.onToggleCCTVKeyPressed then
					self._callbacks.onToggleCCTVKeyPressed()
				end
			end
		end)
	)

	table.insert(
		self._connections,
		UserInputService.InputEnded:Connect(function(input: InputObject)
			local key = input.KeyCode
			if key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.RightShift then
				self._keySprint = false
				self:_syncMovementRequest()
			elseif key == Enum.KeyCode.C or key == Enum.KeyCode.LeftControl then
				self._keyCrouch = false
				self:_syncMovementRequest()
			end
		end)
	)

	table.insert(
		self._connections,
		UserInputService.WindowFocusReleased:Connect(function()
			self._keySprint = false
			self._keyCrouch = false
			self._touchSprint = false
			self:_syncMovementRequest()
		end)
	)
end

function MovementStaminaController.stop(self: any)
	self._started = false
	for _, conn in ipairs(self._connections) do
		conn:Disconnect()
	end
	table.clear(self._connections)
	self._bobOffset = Vector3.zero
end

function MovementStaminaController.onCharacterAdded(self: any, character: Model)
	self._character = character
	self._humanoid = character:FindFirstChildOfClass("Humanoid")
	local hrp = character:FindFirstChild("HumanoidRootPart")
	self._rootPart = if hrp and hrp:IsA("BasePart") then hrp else nil
	self._bobPhase = 0
	self._bobOffset = Vector3.zero
	self._keySprint = false
	self._keyCrouch = false
	self._touchSprint = false
	self._touchCrouch = false
	self._requestedState = Constants.MovementStates.Walk
	self._sprintExhausted = false
end

function MovementStaminaController.setLocalStatus(self: any, status: Types.PlayerStatus)
	self._localStatus = status
	if status == Constants.PlayerStatuses.Hidden then
		self._keySprint = false
		self._touchSprint = false
	end
	self:_syncMovementRequest()
end

function MovementStaminaController.setLocalVitals(
	self: any,
	stamina: number,
	sanity: number,
	crowdNoise: number,
	movement: Types.MovementState?
)
	self._stamina = math.clamp(stamina, 0, BalanceConfig.MAX_STAMINA)
	self._sanity = math.clamp(sanity, 0, BalanceConfig.MAX_SANITY)
	self._crowdNoise = math.clamp(crowdNoise, 0, 100)
	if movement ~= nil then
		self._serverMovement = movement
	end
	self:_syncMovementRequest()
end

function MovementStaminaController.setChased(self: any, chased: boolean)
	self._isChased = chased
end

function MovementStaminaController.setInputLocked(self: any, locked: boolean)
	self._inputLocked = locked
	if locked then
		self._keySprint = false
		self._touchSprint = false
	end
	self:_syncMovementRequest()
end

function MovementStaminaController.setTouchSprint(self: any, active: boolean)
	self._touchSprint = active
	self:_syncMovementRequest()
end

function MovementStaminaController.setTouchCrouch(self: any, active: boolean)
	self._touchCrouch = active
	self:_syncMovementRequest()
end

function MovementStaminaController.toggleTouchCrouch(self: any): boolean
	self._touchCrouch = not self._touchCrouch
	self:_syncMovementRequest()
	return self._touchCrouch
end

function MovementStaminaController.triggerInteract(self: any)
	if self._inputLocked then
		return
	end
	if self._callbacks.onInteractKeyPressed then
		self._callbacks.onInteractKeyPressed()
	end
end

function MovementStaminaController.getRequestedState(self: any): Types.MovementState
	return self._requestedState
end

function MovementStaminaController.getCameraBobOffset(self: any): Vector3
	return self._bobOffset
end

function MovementStaminaController.step(self: any, dt: number)
	if dt <= 0 or dt ~= dt then
		return
	end

	local clampedDt = math.min(dt, 0.1)
	local hum: Humanoid? = self._humanoid
	local root: BasePart? = self._rootPart
	if self._character and (not hum or not root) then
		hum = self._character:FindFirstChildOfClass("Humanoid")
		local hrp = self._character:FindFirstChild("HumanoidRootPart")
		root = if hrp and hrp:IsA("BasePart") then hrp else nil
		self._humanoid = hum
		self._rootPart = root
	end

	local effectiveState = self:_computeDesiredState()
	if effectiveState ~= self._requestedState then
		self:_syncMovementRequest()
	end

	-- Compute horizontal speed for procedural head-bob
	local horizontalSpeed = 0
	if root then
		local vel = root.AssemblyLinearVelocity
		horizontalSpeed = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
	elseif hum and hum.MoveDirection then
		horizontalSpeed = hum.MoveDirection.Magnitude * Constants.SPEED_WALK
	end

	local targetBob = Vector3.zero
	if
		isActionableStatus(self._localStatus)
		and not self._inputLocked
		and horizontalSpeed > 0.75
	then
		local freq = BOB_FREQ_WALK
		local ampX = BOB_AMP_WALK_X
		local ampY = BOB_AMP_WALK_Y

		if effectiveState == Constants.MovementStates.Sprint then
			freq = BOB_FREQ_SPRINT
			ampX = BOB_AMP_SPRINT_X
			ampY = BOB_AMP_SPRINT_Y
		elseif effectiveState == Constants.MovementStates.Crouch then
			freq = BOB_FREQ_CROUCH
			ampX = BOB_AMP_CROUCH_X
			ampY = BOB_AMP_CROUCH_Y
		end

		self._bobPhase += clampedDt * freq
		local speedFactor = math.clamp(horizontalSpeed / Constants.SPEED_WALK, 0.35, 1.65)
		local crouchY = if effectiveState == Constants.MovementStates.Crouch then -0.85 else 0
		targetBob = Vector3.new(
			math.cos(self._bobPhase * 0.5) * ampX * speedFactor,
			math.sin(self._bobPhase) * ampY * speedFactor + crouchY,
			0
		)
	elseif effectiveState == Constants.MovementStates.Crouch then
		targetBob = Vector3.new(0, -0.85, 0)
	end

	local bobAlpha = math.clamp(clampedDt * 10.0, 0, 1)
	self._bobOffset = self._bobOffset:Lerp(targetBob, bobAlpha)

	-- Update camera FOV smoothly for sprint / chase panic / crouch
	local camera = workspace.CurrentCamera
	if camera and camera.CameraType ~= Enum.CameraType.Scriptable then
		local targetFov = BASE_FOV
		if effectiveState == Constants.MovementStates.Sprint and horizontalSpeed > 2.0 then
			targetFov += SPRINT_FOV_BOOST
		elseif effectiveState == Constants.MovementStates.Crouch then
			targetFov += CROUCH_FOV_OFFSET
		end
		if self._isChased then
			targetFov += CHASE_FOV_BOOST
		end
		if self._sanity < 30 then
			targetFov += (30 - self._sanity) * 0.1
		end
		local fovAlpha = math.clamp(clampedDt * FOV_LERP_SPEED, 0, 1)
		self._currentFov += (targetFov - self._currentFov) * fovAlpha
		camera.FieldOfView = self._currentFov
	end
end

function MovementStaminaController.destroy(self: any)
	self:stop()
	self._character = nil
	self._humanoid = nil
	self._rootPart = nil
end

return MovementStaminaController
