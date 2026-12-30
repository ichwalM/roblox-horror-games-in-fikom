--!strict
--[[
	Jumpscare3DController.luau
	v2.0.0 REAL 3D CAMERA-SPACE HORROR JUMPSCARE (inspired by Doors / The Mimic / DreadOut).
	Spawns a high-detail 3D sculpted pale cracked skull, gaunt cheekbones, sunken nasal bridge,
	hollow black sockets with piercing pinpoint pupils & wet dark tear tracks, violently
	unhinging jawbone revealing upper & lower jagged teeth, 8+ wet flying black hair strands,
	and twin multi-clawed skeletal hands, lit by dual cinematic horror lights (cold surgical
	overhead rim-light + harsh crimson under-chin strobe) lunging from 4.4 -> 1.55 studs.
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
	isHair: boolean?,
	isHand: boolean?,
	handSide: number?,
	animPhase: number?,
}

local Jumpscare3DController = {}
Jumpscare3DController.__index = Jumpscare3DController

local LUNGE_START_STUDS = 5.0
local LUNGE_END_STUDS = 2.75

local function makePiece(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?,
	trans: number?,
	reflectance: number?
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
	if reflectance ~= nil then
		pcall(function()
			p.Reflectance = reflectance
		end)
	end
	if shape ~= nil then
		pcall(function()
			p.Shape = shape
		end)
	end
	p.Parent = parent
	return p
end

local function attachHorrorMist(parent: BasePart)
	pcall(function()
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "VisageDreadMist"
		emitter.Rate = 28
		emitter.Lifetime = NumberRange.new(0.35, 0.7)
		emitter.Speed = NumberRange.new(1.5, 4.2)
		emitter.SpreadAngle = Vector2.new(45, 45)
		emitter.Color = ColorSequence.new(Color3.fromRGB(16, 4, 8), Color3.fromRGB(92, 10, 14))
		emitter.Size = NumberSequence.new(0.45, 1.35)
		emitter.Transparency = NumberSequence.new(0.45, 1.0)
		emitter.LightEmission = 0.05
		emitter.Parent = parent
	end)
end

function Jumpscare3DController.new(): Controller
	local self = setmetatable({
		_model = nil :: Model?,
		_pieces = {} :: { RigPiece },
		_flashLight = nil :: PointLight?,
		_rimLight = nil :: PointLight?,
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
	self._rimLight = nil
end

function Jumpscare3DController._buildVisage(self: any)
	self:_cleanupModel()

	local model = Instance.new("Model")
	model.Name = "FikomJumpscare3DVisage"
	model.Parent = Workspace

	local pieces: { RigPiece } = {}
	local function add(
		p: BasePart,
		cf: CFrame,
		isJaw: boolean?,
		isHair: boolean?,
		isHand: boolean?,
		handSide: number?,
		animPhase: number?
	)
		table.insert(pieces, {
			part = p,
			localCF = cf,
			isJaw = isJaw,
			isHair = isHair,
			isHand = isHand,
			handSide = handSide,
			animPhase = animPhase,
		})
	end

	-- 1. Pale cracked weathered cranium facing +Z toward camera
	local cranium = makePiece(
		model,
		"Cranium",
		Vector3.new(1.52, 1.88, 1.48),
		Color3.fromRGB(198, 190, 182),
		Enum.Material.Slate,
		Enum.PartType.Ball
	)
	add(cranium, CFrame.new(0, 0.16, 0))
	attachHorrorMist(cranium)

	-- Skull fracture fissures across forehead, temple, and zygoma
	local crackSpecs = {
		{ x = -0.22, y = 0.62, z = 0.56, w = 0.04, h = 0.56, d = 0.12, rz = 24, rx = -18 },
		{ x = 0.34, y = 0.54, z = 0.50, w = 0.035, h = 0.48, d = 0.12, rz = -32, rx = -14 },
		{ x = -0.46, y = 0.30, z = 0.44, w = 0.035, h = 0.38, d = 0.12, rz = 48, rx = 0 },
		{ x = 0.16, y = 0.78, z = 0.44, w = 0.03, h = 0.36, d = 0.10, rz = -12, rx = -28 },
	}
	for ci, cs in ipairs(crackSpecs) do
		local crack = makePiece(
			model,
			"SkullCrack_" .. tostring(ci),
			Vector3.new(cs.w, cs.h, cs.d),
			Color3.fromRGB(24, 14, 16),
			Enum.Material.Slate
		)
		add(
			crack,
			CFrame.new(cs.x, cs.y, cs.z) * CFrame.Angles(math.rad(cs.rx), 0, math.rad(cs.rz))
		)
	end

	-- 2. Furrowed shadowed brow ridges & sunken nasal bridge (blended cleanly into cranium)
	for sideIdx, side in ipairs({ -1, 1 }) do
		local brow = makePiece(
			model,
			"BrowRidge_" .. tostring(sideIdx),
			Vector3.new(0.56, 0.16, 0.38),
			Color3.fromRGB(168, 158, 150),
			Enum.Material.Slate,
			Enum.PartType.Ball
		)
		add(
			brow,
			CFrame.new(side * 0.32, 0.48, 0.46)
				* CFrame.Angles(math.rad(10), math.rad(-side * 12), math.rad(-side * 14))
		)

		-- Gaunt protruding cheekbones & deep hollow cheeks underneath
		local cheekBone = makePiece(
			model,
			"Cheekbone_" .. tostring(sideIdx),
			Vector3.new(0.42, 0.18, 0.42),
			Color3.fromRGB(158, 148, 140),
			Enum.Material.Slate,
			Enum.PartType.Ball
		)
		add(
			cheekBone,
			CFrame.new(side * 0.48, -0.10, 0.50)
				* CFrame.Angles(0, math.rad(side * 22), math.rad(-side * 18))
		)

		local hollowCheek = makePiece(
			model,
			"SunkenCheek_" .. tostring(sideIdx),
			Vector3.new(0.36, 0.44, 0.34),
			Color3.fromRGB(46, 38, 40),
			Enum.Material.Slate,
			Enum.PartType.Ball
		)
		add(hollowCheek, CFrame.new(side * 0.44, -0.30, 0.40))
	end

	local nasalBridge = makePiece(
		model,
		"NasalBridge",
		Vector3.new(0.15, 0.34, 0.26),
		Color3.fromRGB(142, 134, 128),
		Enum.Material.Slate
	)
	add(nasalBridge, CFrame.new(0, 0.04, 0.64) * CFrame.Angles(math.rad(-16), 0, 0))

	for ni, nx in ipairs({ -0.065, 0.065 }) do
		local nostril = makePiece(
			model,
			"NasalCavity_" .. tostring(ni),
			Vector3.new(0.085, 0.19, 0.16),
			Color3.fromRGB(4, 2, 4),
			Enum.Material.SmoothPlastic
		)
		add(
			nostril,
			CFrame.new(nx, -0.14, 0.70)
				* CFrame.Angles(math.rad(-10), 0, math.rad(if nx < 0 then 14 else -14))
		)
	end

	-- 3. Deep hollow black eye sockets + piercing pinpoint pupils + wet dark tear tracks
	for idx, sx in ipairs({ -0.34, 0.34 }) do
		local orbitalRim = makePiece(
			model,
			"OrbitalRim_" .. tostring(idx),
			Vector3.new(0.56, 0.68, 0.30),
			Color3.fromRGB(96, 86, 84),
			Enum.Material.Slate,
			Enum.PartType.Ball
		)
		add(orbitalRim, CFrame.new(sx, 0.22, 0.56))

		local sock = makePiece(
			model,
			"EyeSocket_" .. tostring(idx),
			Vector3.new(0.46, 0.58, 0.42),
			Color3.fromRGB(2, 0, 3),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Ball
		)
		add(sock, CFrame.new(sx, 0.22, 0.60))

		local pupilGlow = makePiece(
			model,
			"Pupil_" .. tostring(idx),
			Vector3.new(0.07, 0.11, 0.08),
			Color3.fromRGB(255, 22, 28),
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
		add(pupilGlow, CFrame.new(sx, 0.22, 0.79))

		local pupilCore = makePiece(
			model,
			"PupilCore_" .. tostring(idx),
			Vector3.new(0.032, 0.048, 0.09),
			Color3.fromRGB(255, 240, 228),
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
		add(pupilCore, CFrame.new(sx, 0.22, 0.81))

		local tearMain = makePiece(
			model,
			"TearTrack_" .. tostring(idx),
			Vector3.new(0.13, 0.68, 0.12),
			Color3.fromRGB(14, 2, 5),
			Enum.Material.SmoothPlastic,
			nil,
			0,
			0.35
		)
		add(
			tearMain,
			CFrame.new(sx, -0.22, 0.66) * CFrame.Angles(0, 0, math.rad(if sx < 0 then -6 else 6))
		)

		local tearBranch = makePiece(
			model,
			"TearStreak_" .. tostring(idx),
			Vector3.new(0.06, 0.46, 0.10),
			Color3.fromRGB(18, 3, 6),
			Enum.Material.SmoothPlastic,
			nil,
			0,
			0.4
		)
		add(
			tearBranch,
			CFrame.new(sx * 1.18, -0.36, 0.62)
				* CFrame.Angles(0, 0, math.rad(if sx < 0 then 12 else -12))
		)
	end

	-- 4. Upper palate + upper jagged teeth (anchored to cranium)
	local upperVoid = makePiece(
		model,
		"UpperMouthVoid",
		Vector3.new(0.68, 0.46, 0.52),
		Color3.fromRGB(2, 0, 2),
		Enum.Material.SmoothPlastic,
		Enum.PartType.Ball
	)
	add(upperVoid, CFrame.new(0, -0.34, 0.50))

	local upperGum = makePiece(
		model,
		"UpperGum",
		Vector3.new(0.72, 0.10, 0.28),
		Color3.fromRGB(58, 8, 12),
		Enum.Material.Slate
	)
	add(upperGum, CFrame.new(0, -0.24, 0.64))

	for ti = -3, 3 do
		local height = if math.abs(ti) == 2 then 0.21 elseif ti == 0 then 0.16 else 0.18
		local upperTooth = makePiece(
			model,
			"UpperTooth_" .. tostring(ti + 4),
			Vector3.new(0.055, height, 0.065),
			Color3.fromRGB(194, 182, 164),
			Enum.Material.Slate
		)
		add(
			upperTooth,
			CFrame.new(ti * 0.095, -0.32 - (height - 0.16) * 0.35, 0.74 - math.abs(ti) * 0.035)
				* CFrame.Angles(math.rad(6), 0, math.rad(ti * 5))
		)
	end

	-- 5. Violently unhinging lower jawbone (`isJaw = true`) revealing lower jagged teeth & throat
	local lowerVoid = makePiece(
		model,
		"MouthVoid",
		Vector3.new(0.74, 0.88, 0.56),
		Color3.fromRGB(2, 0, 2),
		Enum.Material.SmoothPlastic,
		Enum.PartType.Ball
	)
	add(lowerVoid, CFrame.new(0, -0.58, 0.50), true)

	local mandibleChin = makePiece(
		model,
		"MandibleChin",
		Vector3.new(0.84, 0.24, 0.52),
		Color3.fromRGB(154, 144, 136),
		Enum.Material.Slate
	)
	add(mandibleChin, CFrame.new(0, -0.84, 0.48), true)

	for rIdx, side in ipairs({ -1, 1 }) do
		local ramus = makePiece(
			model,
			"MandibleRamus_" .. tostring(rIdx),
			Vector3.new(0.16, 0.52, 0.24),
			Color3.fromRGB(136, 126, 120),
			Enum.Material.Slate
		)
		add(
			ramus,
			CFrame.new(side * 0.40, -0.60, 0.36)
				* CFrame.Angles(math.rad(16), 0, math.rad(side * 12)),
			true
		)
	end

	local lowerGum = makePiece(
		model,
		"LowerGum",
		Vector3.new(0.68, 0.09, 0.26),
		Color3.fromRGB(54, 8, 14),
		Enum.Material.Slate
	)
	add(lowerGum, CFrame.new(0, -0.69, 0.62), true)

	for ti = -3, 3 do
		local height = if math.abs(ti) == 2 then 0.22 elseif math.abs(ti) == 1 then 0.17 else 0.19
		local lowerTooth = makePiece(
			model,
			"LowerTooth_" .. tostring(ti + 4),
			Vector3.new(0.055, height, 0.065),
			Color3.fromRGB(186, 174, 156),
			Enum.Material.Slate
		)
		add(
			lowerTooth,
			CFrame.new(ti * 0.092, -0.58 + (height - 0.17) * 0.25, 0.72 - math.abs(ti) * 0.035)
				* CFrame.Angles(math.rad(-8), 0, math.rad(-ti * 6)),
			true
		)
	end

	-- 6. 12 wet disheveled pitch-black hair curtains & 8+ flying strands
	local hairList = {
		{ x = 0, y = 0.90, z = -0.05, w = 1.66, h = 0.40, d = 1.42, rz = 0, fly = false, p = 0 },
		{ x = 0, y = -0.22, z = -0.68, w = 1.94, h = 2.9, d = 0.44, rz = 0, fly = false, p = 0.4 },
		{
			x = -0.78,
			y = -0.10,
			z = 0.04,
			w = 0.30,
			h = 2.6,
			d = 0.84,
			rz = 6,
			fly = false,
			p = 1.0,
		},
		{
			x = 0.78,
			y = -0.10,
			z = 0.04,
			w = 0.30,
			h = 2.6,
			d = 0.84,
			rz = -6,
			fly = false,
			p = 1.7,
		},
		{
			x = -0.54,
			y = 0.12,
			z = 0.54,
			w = 0.12,
			h = 1.95,
			d = 0.12,
			rz = 8,
			fly = true,
			p = 0.2,
		},
		{
			x = 0.56,
			y = 0.08,
			z = 0.53,
			w = 0.12,
			h = 1.98,
			d = 0.12,
			rz = -8,
			fly = true,
			p = 1.3,
		},
		{
			x = -0.88,
			y = 0.32,
			z = 0.26,
			w = 0.10,
			h = 2.15,
			d = 0.18,
			rz = 22,
			fly = true,
			p = 2.1,
		},
		{
			x = 0.88,
			y = 0.28,
			z = 0.26,
			w = 0.10,
			h = 2.15,
			d = 0.18,
			rz = -22,
			fly = true,
			p = 2.9,
		},
		{
			x = -0.32,
			y = 0.78,
			z = 0.48,
			w = 0.08,
			h = 1.15,
			d = 0.10,
			rz = 14,
			fly = true,
			p = 3.6,
		},
		{
			x = 0.28,
			y = 0.76,
			z = 0.48,
			w = 0.08,
			h = 1.20,
			d = 0.10,
			rz = -15,
			fly = true,
			p = 4.2,
		},
		{
			x = -0.68,
			y = -0.24,
			z = 0.42,
			w = 0.09,
			h = 1.75,
			d = 0.12,
			rz = 18,
			fly = true,
			p = 5.0,
		},
		{
			x = 0.68,
			y = -0.24,
			z = 0.42,
			w = 0.09,
			h = 1.75,
			d = 0.12,
			rz = -18,
			fly = true,
			p = 5.8,
		},
	}
	for hi, h in ipairs(hairList) do
		local strand = makePiece(
			model,
			"Hair_" .. tostring(hi),
			Vector3.new(h.w, h.h, h.d),
			Color3.fromRGB(5, 4, 7),
			Enum.Material.Fabric,
			nil,
			0,
			0.15
		)
		add(
			strand,
			CFrame.new(h.x, h.y, h.z) * CFrame.Angles(0, 0, math.rad(h.rz)),
			false,
			h.fly,
			false,
			nil,
			h.p
		)
	end

	-- 7. Twin multi-clawed skeletal hands framing bottom-left & bottom-right corners
	for sideIdx, side in ipairs({ -1, 1 }) do
		local handRootCF = CFrame.new(side * 1.10, -0.74, 0.56)
			* CFrame.Angles(math.rad(-26), math.rad(-side * 18), math.rad(side * 24))

		local palm = makePiece(
			model,
			"HandPalm_" .. tostring(sideIdx),
			Vector3.new(0.28, 0.44, 0.20),
			Color3.fromRGB(114, 104, 98),
			Enum.Material.Slate
		)
		add(palm, handRootCF, false, false, true, side, sideIdx * 1.3)

		local wrist = makePiece(
			model,
			"HandWrist_" .. tostring(sideIdx),
			Vector3.new(0.20, 0.56, 0.18),
			Color3.fromRGB(92, 82, 78),
			Enum.Material.Slate
		)
		add(
			wrist,
			handRootCF * CFrame.new(0, -0.44, -0.06),
			false,
			false,
			true,
			side,
			sideIdx * 1.3
		)

		for fi = 1, 4 do
			local spread = (fi - 2.5) * 0.085
			local fanDeg = (fi - 2.5) * -12
			local fingerCF = handRootCF
				* CFrame.new(spread, 0.36, 0.05)
				* CFrame.Angles(math.rad(18), 0, math.rad(fanDeg))
			local finger = makePiece(
				model,
				string.format("HandFinger_%d_%d", sideIdx, fi),
				Vector3.new(0.055, 0.42, 0.06),
				Color3.fromRGB(132, 122, 114),
				Enum.Material.Slate
			)
			add(finger, fingerCF, false, false, true, side, sideIdx * 1.3 + fi * 0.45)

			local claw = makePiece(
				model,
				string.format("HandClaw_%d_%d", sideIdx, fi),
				Vector3.new(0.035, 0.22, 0.045),
				Color3.fromRGB(18, 6, 8),
				Enum.Material.SmoothPlastic
			)
			add(
				claw,
				fingerCF * CFrame.new(0, 0.28, 0.05) * CFrame.Angles(math.rad(34), 0, 0),
				false,
				false,
				true,
				side,
				sideIdx * 1.3 + fi * 0.45
			)
		end
	end

	-- 8. Dual cinematic horror lights positioned cleanly IN FRONT of the face (+Z = 1.45..2.05) so NearPlane NEVER clips & skull catches full terrifying detail:
	-- (A) Cold surgical overhead rim-light carving out hair, cheekbones & skull cracks
	local rimHost = makePiece(
		model,
		"RimLightHost",
		Vector3.new(0.18, 0.18, 0.18),
		Color3.fromRGB(190, 226, 255),
		Enum.Material.SmoothPlastic,
		nil,
		1.0
	)
	local rimLight = Instance.new("PointLight")
	rimLight.Name = "JumpscareSurgicalRim"
	rimLight.Color = Color3.fromRGB(205, 232, 255)
	rimLight.Brightness = 4.8
	rimLight.Range = 16
	rimLight.Shadows = false
	rimLight.Parent = rimHost
	add(rimHost, CFrame.new(0, 1.45, 1.45))

	-- (B) Harsh crimson-white front/under-chin horror strobe illuminating pale skull, sockets & jagged teeth
	local flashHost = makePiece(
		model,
		"FlashLightHost",
		Vector3.new(0.18, 0.18, 0.18),
		Color3.fromRGB(255, 84, 78),
		Enum.Material.SmoothPlastic,
		nil,
		1.0
	)
	local flashLight = Instance.new("PointLight")
	flashLight.Name = "JumpscareStrobe"
	flashLight.Color = Color3.fromRGB(255, 110, 96)
	flashLight.Brightness = 7.2
	flashLight.Range = 18
	flashLight.Shadows = false
	flashLight.Parent = flashHost
	add(flashHost, CFrame.new(0, -0.35, 1.95))

	self._model = model
	self._pieces = pieces
	self._flashLight = flashLight
	self._rimLight = rimLight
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

	-- Fast terrifying lunge from 4.4 studs straight into 1.55 studs in front of camera
	local progress = math.clamp(self._clock / math.max(0.14, self._duration * 0.22), 0, 1)
	local inv = 1 - progress
	local easeOut = 1 - inv * inv * inv
	local dist = LUNGE_START_STUDS - easeOut * (LUNGE_START_STUDS - LUNGE_END_STUDS)

	-- Intense camera-locked multi-harmonic tremor (bounded rotation so skull stays dead-center)
	local t = self._clock
	local jitterX = math.sin(t * 94.0) * 0.08 + math.cos(t * 53.0) * 0.04
	local jitterY = math.cos(t * 82.0) * 0.07 + math.sin(t * 47.0) * 0.035
	local jitterZ = math.sin(t * 68.0) * 0.06
	local pitch = math.sin(t * 49.0) * math.rad(3.5)
	local yaw = math.cos(t * 41.0) * math.rad(4.5)
	local roll = math.sin(t * 58.0) * math.rad(7.5)

	local anchorCF = cam.CFrame
		* CFrame.new(jitterX, jitterY - 0.06, -dist + jitterZ)
		* CFrame.Angles(pitch, yaw, roll)

	local jawDrop = -0.22 - math.abs(math.sin(t * 38.0)) * 0.18
	local jawAngle = math.rad(-14 - math.abs(math.sin(t * 42.0)) * 12)

	for _, item in ipairs(self._pieces) do
		if item.isJaw then
			item.part.CFrame = anchorCF
				* CFrame.new(0, jawDrop, -0.04)
				* CFrame.Angles(jawAngle, 0, 0)
				* item.localCF
		elseif item.isHair then
			local phase = item.animPhase or 0
			local whipX = math.sin(t * 28.0 + phase) * math.rad(14)
			local whipZ = math.cos(t * 34.0 + phase) * math.rad(18)
			item.part.CFrame = anchorCF * item.localCF * CFrame.Angles(whipX, 0, whipZ)
		elseif item.isHand then
			local side = item.handSide or 1
			local phase = item.animPhase or 0
			local clawThrust = math.max(0, math.sin(t * 26.0 + phase)) * 0.22
			local clawTwist = math.sin(t * 39.0 + phase) * math.rad(11)
			item.part.CFrame = anchorCF
				* CFrame.new(-side * clawThrust * 0.35, clawThrust * 0.28, clawThrust)
				* item.localCF
				* CFrame.Angles(clawTwist, 0, clawTwist * side)
		else
			item.part.CFrame = anchorCF * item.localCF
		end
	end

	if self._flashLight then
		local strobe = math.sin(t * 68.0) > 0
		local doubleFlash = math.cos(t * 112.0) > 0.72
		if doubleFlash then
			self._flashLight.Color = Color3.fromRGB(255, 226, 220)
			self._flashLight.Brightness = 8.4
		elseif strobe then
			self._flashLight.Color = Color3.fromRGB(255, 92, 82)
			self._flashLight.Brightness = 7.4
		else
			self._flashLight.Color = Color3.fromRGB(220, 44, 48)
			self._flashLight.Brightness = 4.6
		end
	end

	if self._rimLight then
		local rimPulse = 3.8 + math.sin(t * 44.0) * 1.4
		self._rimLight.Brightness = rimPulse
	end
end

function Jumpscare3DController.destroy(self: any)
	self._remaining = 0
	self:_cleanupModel()
end

return Jumpscare3DController
