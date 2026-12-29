--!strict
--[[
	Jumpscare3DController.luau
	v1.3.2 REAL 3D CAMERA-SPACE HORROR JUMPSCARE (inspired by Doors / The Mimic / DreadOut).
	When triggered (Compile Error or caught by an entity), spawns a detailed 3D sculpted ghostly
	skull/apparition head + draped black hair + glowing slit pupils + unhinged jaw directly
	in front of workspace.CurrentCamera, lunging violently from 4.0 -> 1.65 studs with harsh
	strobing crimson/cold-white PointLight flashes and violent camera shake!
	100% Zero-403 & headless-safe.
]]

local Workspace = game:GetService("Workspace")

export type Controller = {
	trigger: (self: Controller, durationSec: number?) -> (),
	step: (self: Controller, dt: number) -> (),
	isActive: (self: Controller) -> boolean,
	destroy: (self: Controller) -> (),
}

type RigPiece = {
	part: BasePart,
	localCF: CFrame,
	isJaw: boolean?,
}

local Jumpscare3DController = {}
Jumpscare3DController.__index = Jumpscare3DController

local function makePiece(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?,
	trans: number?
): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Transparency = trans or 0
	if shape ~= nil then
		pcall(function()
			p.Shape = shape
		end)
	end
	p.Parent = parent
	return p
end

function Jumpscare3DController.new(): Controller
	local self = setmetatable({
		_model = nil :: Model?,
		_pieces = {} :: { RigPiece },
		_flashLight = nil :: PointLight?,
		_remaining = 0.0,
		_duration = 1.15,
		_clock = 0.0,
	}, Jumpscare3DController)
	return (self :: any) :: Controller
end

function Jumpscare3DController._cleanupModel(self: any)
	if self._model then
		self._model:Destroy()
		self._model = nil
	end
	table.clear(self._pieces)
	self._flashLight = nil
end

function Jumpscare3DController._buildVisage(self: any)
	self:_cleanupModel()

	local model = Instance.new("Model")
	model.Name = "FikomJumpscare3DVisage"
	model.Parent = Workspace

	local pieces: { RigPiece } = {}
	local function add(p: BasePart, cf: CFrame, isJaw: boolean?)
		table.insert(pieces, { part = p, localCF = cf, isJaw = isJaw })
	end

	-- Gaunt pale-ash cracked organic cranium facing camera (+Z toward camera)
	local cranium = makePiece(
		model,
		"Cranium",
		Vector3.new(1.55, 1.92, 1.5),
		Color3.fromRGB(168, 160, 154),
		Enum.Material.Slate,
		Enum.PartType.Ball
	)
	add(cranium, CFrame.new(0, 0.12, 0))

	-- Sunken cheekbones & shadowed brow ridge
	local brow = makePiece(
		model,
		"Brow",
		Vector3.new(1.32, 0.28, 0.5),
		Color3.fromRGB(122, 114, 110),
		Enum.Material.Slate
	)
	add(brow, CFrame.new(0, 0.48, 0.56))

	-- Deep hollow pitch-black eye cavities + tiny piercing crimson/white pupils + dark tear streaks
	for idx, sx in ipairs({ -0.34, 0.34 }) do
		local sock = makePiece(
			model,
			"EyeSocket_" .. tostring(idx),
			Vector3.new(0.48, 0.62, 0.38),
			Color3.fromRGB(2, 0, 3),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Ball
		)
		add(sock, CFrame.new(sx, 0.2, 0.62))

		local pupil = makePiece(
			model,
			"Pupil_" .. tostring(idx),
			Vector3.new(0.09, 0.22, 0.1),
			Color3.fromRGB(255, 24, 28),
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
		add(pupil, CFrame.new(sx, 0.2, 0.8))

		local tear = makePiece(
			model,
			"Tear_" .. tostring(idx),
			Vector3.new(0.14, 0.72, 0.14),
			Color3.fromRGB(18, 2, 4),
			Enum.Material.Slate
		)
		add(tear, CFrame.new(sx, -0.22, 0.68))
	end

	-- Unhinged screaming dark void mouth + jagged pale teeth (drops violently open!)
	local mouthVoid = makePiece(
		model,
		"MouthVoid",
		Vector3.new(0.76, 1.05, 0.56),
		Color3.fromRGB(2, 0, 2),
		Enum.Material.SmoothPlastic,
		Enum.PartType.Ball
	)
	add(mouthVoid, CFrame.new(0, -0.58, 0.55), true)

	for ti = -2, 2 do
		local tooth = makePiece(
			model,
			"Tooth_" .. tostring(ti + 3),
			Vector3.new(0.07, 0.18, 0.08),
			Color3.fromRGB(186, 174, 162),
			Enum.Material.Slate
		)
		add(tooth, CFrame.new(ti * 0.13, -0.22, 0.8), true)
	end

	-- Long wet disheveled pitch-black hair curtains framing face + gnarled hands lunging from sides!
	local hairList = {
		{ x = -0.78, y = -0.1, z = 0.05, w = 0.32, h = 2.6, d = 0.85 },
		{ x = 0.78, y = -0.1, z = 0.05, w = 0.32, h = 2.6, d = 0.85 },
		{ x = 0, y = 0.88, z = -0.05, w = 1.65, h = 0.42, d = 1.4 },
		{ x = -0.52, y = 0.12, z = 0.55, w = 0.14, h = 1.9, d = 0.14 },
		{ x = 0.54, y = 0.06, z = 0.54, w = 0.14, h = 1.95, d = 0.14 },
		{ x = 0, y = -0.2, z = -0.68, w = 1.9, h = 2.8, d = 0.45 },
	}
	for hi, h in ipairs(hairList) do
		local strand = makePiece(
			model,
			"Hair_" .. tostring(hi),
			Vector3.new(h.w, h.h, h.d),
			Color3.fromRGB(6, 5, 8),
			Enum.Material.Fabric
		)
		add(strand, CFrame.new(h.x, h.y, h.z))
	end

	-- Two lunging skeletal clawed hands framing bottom left/right of camera
	for sideIdx, side in ipairs({ -1, 1 }) do
		local hand = makePiece(
			model,
			"Hand_" .. tostring(sideIdx),
			Vector3.new(0.28, 0.75, 0.26),
			Color3.fromRGB(108, 98, 92),
			Enum.Material.Slate
		)
		add(
			hand,
			CFrame.new(side * 1.15, -0.68, 0.55)
				* CFrame.Angles(math.rad(-25), 0, math.rad(side * 24))
		)
	end

	-- Dramatic close-range horror strobe light illuminating the sculpted skull
	local lightHost = makePiece(
		model,
		"FlashLightHost",
		Vector3.new(0.2, 0.2, 0.2),
		Color3.fromRGB(255, 255, 255),
		Enum.Material.SmoothPlastic,
		nil,
		1.0
	)
	local light = Instance.new("PointLight")
	light.Name = "JumpscareStrobe"
	light.Color = Color3.fromRGB(255, 42, 42)
	light.Brightness = 5.5
	light.Range = 14
	light.Shadows = false
	light.Parent = lightHost
	add(lightHost, CFrame.new(0, -0.3, 1.35))

	self._model = model
	self._pieces = pieces
	self._flashLight = light
end

function Jumpscare3DController.trigger(self: any, durationSec: number?)
	self._duration = math.clamp(durationSec or 1.15, 0.45, 2.5)
	self._remaining = self._duration
	self._clock = 0
	self:_buildVisage()
end

function Jumpscare3DController.isActive(self: any): boolean
	return self._remaining > 0
end

function Jumpscare3DController.step(self: any, dt: number)
	if self._remaining <= 0 then
		return
	end
	self._remaining = math.max(0, self._remaining - dt)
	self._clock += dt

	if self._remaining <= 0 then
		self:_cleanupModel()
		return
	end

	local cam = Workspace.CurrentCamera
	if not cam or not self._model then
		return
	end

	-- Fast terrifying lunge from 4.0 studs straight into 1.65 studs in front of camera!
	local progress = math.clamp(self._clock / math.max(0.15, self._duration * 0.24), 0, 1)
	local easeOut = 1 - (1 - progress) * (1 - progress)
	local dist = 4.0 - easeOut * 2.35

	local jitterX = math.sin(self._clock * 88.0) * 0.14
	local jitterY = math.cos(self._clock * 76.0) * 0.12
	local roll = math.sin(self._clock * 54.0) * math.rad(14)

	-- Position directly in front of camera, facing camera
	local anchorCF = cam.CFrame
		* CFrame.new(jitterX, jitterY - 0.08, -dist)
		* CFrame.Angles(0, 0, roll)

	local jawDrop = math.sin(self._clock * 36.0) * 0.12 - 0.12
	for _, item in ipairs(self._pieces) do
		if item.isJaw then
			item.part.CFrame = anchorCF * item.localCF * CFrame.new(0, jawDrop, 0)
		else
			item.part.CFrame = anchorCF * item.localCF
		end
	end

	if self._flashLight then
		local strobe = math.sin(self._clock * 62.0) > 0
		self._flashLight.Color = if strobe
			then Color3.fromRGB(255, 34, 38)
			else Color3.fromRGB(215, 232, 255)
		self._flashLight.Brightness = if strobe then 6.5 else 3.8
	end
end

function Jumpscare3DController.destroy(self: any)
	self._remaining = 0
	self:_cleanupModel()
end

return Jumpscare3DController
