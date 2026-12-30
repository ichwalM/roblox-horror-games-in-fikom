--!strict
--[[
	EntityRigBuilder.luau
	v2.0.0 Hyper-Detailed 3D Horror Rig Builder & Keyframe Animator
	for "MALAM DI GEDUNG FIKOM" (FIKOM UMI Makassar).
	- SangPengujiMalam (~8.6 studs, 100+ sculpted parts): weathered corpse-lecturer
	  cranium, cheekbones, sunken nose cavity, cracked brow, deep eye cavities with
	  tiny glowing pinpoint pupils, unhinged jaw with upper/lower jagged teeth rows,
	  cervical + full vertebrae column, collarbone, 6 paired protruding curved ribs,
	  torn black academic coat/toga & tatters, articulated arms with 4 razor claws/hand,
	  wet black hair strands, shadow smoke + crimson ember mist ParticleEmitters.
	- ManekinPenyiaran (~6.4 studs, 80+ sculpted parts): cracked pale fiberglass/porcelain
	  test dummy with corroded metal ball joints, vertical bleeding fracture & hollow
	  eye/mouth slits, sparse hair & dangling sensor cables, torn dark-emerald FIKOM
	  almamater vest, long spindly mannequin fingers, uncanny weeping-angel pose transforms.
	- 100% compatible with Roblox Studio and headless Lune MockRoblox simulations.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

type SubAttachment = {
	part: BasePart,
	localCF: CFrame,
}

export type RigParts = {
	model: Model,
	root: BasePart,
	torso: BasePart,
	head: BasePart,
	jaw: BasePart?,
	leftArm: BasePart,
	rightArm: BasePart,
	leftForeArm: BasePart?,
	rightForeArm: BasePart?,
	leftLeg: BasePart,
	rightLeg: BasePart,
	leftEye: BasePart?,
	rightEye: BasePart?,
	accent: BasePart?,
	cloak: BasePart?,
	light: PointLight?,
	headAttachments: { SubAttachment },
	torsoAttachments: { SubAttachment },
	jawAttachments: { SubAttachment },
	leftUpperArmAttachments: { SubAttachment },
	rightUpperArmAttachments: { SubAttachment },
	leftHandAttachments: { SubAttachment },
	rightHandAttachments: { SubAttachment },
	leftLegAttachments: { SubAttachment },
	rightLegAttachments: { SubAttachment },
	animPhase: number,
	twitchSeed: number,
}

local EntityRigBuilder = {}

local ACTIVE_RIGS: { [string]: RigParts } = {}

local function createPart(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	transparency: number?,
	shape: Enum.PartType?,
	castShadow: boolean?
): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = if castShadow ~= nil then castShadow else true
	part.Transparency = transparency or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if shape ~= nil then
		pcall(function()
			part.Shape = shape
		end)
	end
	part.Parent = parent
	return part
end

local function attachShadowSmoke(host: BasePart, rate: number, darkColor: Color3)
	pcall(function()
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "HorrorShadowMist"
		emitter.Color = ColorSequence.new(darkColor)
		emitter.LightEmission = 0
		emitter.LightInfluence = 0.2
		emitter.Rate = rate
		emitter.Lifetime = NumberRange.new(0.9, 2.0)
		emitter.Speed = NumberRange.new(0.5, 2.1)
		emitter.SpreadAngle = Vector2.new(38, 38)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.75),
			NumberSequenceKeypoint.new(0.5, 1.9),
			NumberSequenceKeypoint.new(1, 2.8),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.52),
			NumberSequenceKeypoint.new(0.6, 0.78),
			NumberSequenceKeypoint.new(1, 1.0),
		})
		emitter.Parent = host
	end)
end

local function attachEmberMist(host: BasePart, rate: number, emberColor: Color3)
	pcall(function()
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "CrimsonEmberMist"
		emitter.Color = ColorSequence.new(emberColor, Color3.fromRGB(48, 6, 8))
		emitter.LightEmission = 0.65
		emitter.LightInfluence = 0.1
		emitter.Rate = rate
		emitter.Lifetime = NumberRange.new(0.6, 1.4)
		emitter.Speed = NumberRange.new(0.8, 2.6)
		emitter.SpreadAngle = Vector2.new(45, 45)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.16),
			NumberSequenceKeypoint.new(0.5, 0.34),
			NumberSequenceKeypoint.new(1, 0.05),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(0.7, 0.72),
			NumberSequenceKeypoint.new(1, 1.0),
		})
		emitter.Parent = host
	end)
end

local function addSub(list: { SubAttachment }, part: BasePart, localCF: CFrame)
	table.insert(list, { part = part, localCF = localCF })
end

local function applyAttachments(parentCF: CFrame, list: { SubAttachment })
	for _, sub in ipairs(list) do
		sub.part.CFrame = parentCF * sub.localCF
	end
end

local function buildSangPengujiMalam(model: Model): RigParts
	local headAtt: { SubAttachment } = {}
	local torsoAtt: { SubAttachment } = {}
	local jawAtt: { SubAttachment } = {}
	local leftUpperAtt: { SubAttachment } = {}
	local rightUpperAtt: { SubAttachment } = {}
	local leftHandAtt: { SubAttachment } = {}
	local rightHandAtt: { SubAttachment } = {}
	local leftLegAtt: { SubAttachment } = {}
	local rightLegAtt: { SubAttachment } = {}

	local bonePale = Color3.fromRGB(168, 158, 144)
	local boneDark = Color3.fromRGB(122, 112, 102)
	local bruiseShadow = Color3.fromRGB(58, 48, 52)
	local coatBlack = Color3.fromRGB(11, 10, 14)
	local coatInner = Color3.fromRGB(16, 13, 18)

	local root = createPart(
		model,
		"HumanoidRootPart",
		Vector3.new(2.4, 8.2, 1.8),
		Color3.fromRGB(10, 10, 14),
		Enum.Material.SmoothPlastic,
		1.0,
		nil,
		false
	)
	local torso =
		createPart(model, "Torso", Vector3.new(1.72, 3.25, 0.96), coatInner, Enum.Material.Fabric)
	local cloak = createPart(
		model,
		"TogaCloak",
		Vector3.new(2.65, 5.2, 1.48),
		coatBlack,
		Enum.Material.Fabric
	)
	attachShadowSmoke(cloak, 14, Color3.fromRGB(8, 6, 12))
	attachEmberMist(cloak, 7, Color3.fromRGB(165, 22, 24))

	local pelvis = createPart(
		model,
		"PelvisBase",
		Vector3.new(1.58, 0.62, 0.92),
		Color3.fromRGB(22, 18, 22),
		Enum.Material.Fabric
	)
	addSub(torsoAtt, pelvis, CFrame.new(0, -1.75, 0.04))

	-- Torn academic coat mantle, parted lapels & faded dark-crimson faculty sash
	local shoulderMantle = createPart(
		model,
		"ShoulderMantle",
		Vector3.new(3.25, 0.56, 1.52),
		Color3.fromRGB(15, 13, 19),
		Enum.Material.Fabric
	)
	addSub(torsoAtt, shoulderMantle, CFrame.new(0, 1.54, 0.06))

	for sideIdx, side in ipairs({ -1, 1 }) do
		local label = if sideIdx == 1 then "CoatLapelL" else "CoatLapelR"
		local lapel = createPart(
			model,
			label,
			Vector3.new(0.46, 2.75, 0.24),
			Color3.fromRGB(14, 12, 18),
			Enum.Material.Fabric,
			0,
			nil,
			false
		)
		addSub(
			torsoAtt,
			lapel,
			CFrame.new(side * 0.72, 0.12, -0.46) * CFrame.Angles(0, 0, math.rad(side * -7))
		)

		local shredName = if sideIdx == 1 then "ShoulderShredL" else "ShoulderShredR"
		local shred = createPart(
			model,
			shredName,
			Vector3.new(0.32, 1.45, 0.42),
			coatBlack,
			Enum.Material.Fabric,
			0.08,
			nil,
			false
		)
		addSub(
			torsoAtt,
			shred,
			CFrame.new(side * 1.48, 0.92, 0.28)
				* CFrame.Angles(math.rad(12), 0, math.rad(side * 14))
		)
	end

	local sash = createPart(
		model,
		"TogaSash",
		Vector3.new(0.34, 2.95, 0.18),
		Color3.fromRGB(64, 14, 18),
		Enum.Material.Fabric,
		0,
		nil,
		false
	)
	addSub(torsoAtt, sash, CFrame.new(-0.26, 0.22, -0.5) * CFrame.Angles(0, 0, math.rad(-22)))

	-- Hunched collarbones + sternum shard + 6 protruding curved ribs (L/R pairs)
	for sideIdx, side in ipairs({ -1, 1 }) do
		local cName = if sideIdx == 1 then "CollarboneL" else "CollarboneR"
		local clavicle = createPart(
			model,
			cName,
			Vector3.new(0.96, 0.16, 0.16),
			bonePale,
			Enum.Material.Slate,
			0,
			Enum.PartType.Cylinder,
			false
		)
		addSub(
			torsoAtt,
			clavicle,
			CFrame.new(side * 0.56, 1.38, -0.42)
				* CFrame.Angles(math.rad(12), math.rad(side * 16), math.rad(side * -14))
		)
	end

	local sternum = createPart(
		model,
		"SternumShard",
		Vector3.new(0.24, 1.55, 0.22),
		boneDark,
		Enum.Material.Concrete,
		0,
		nil,
		false
	)
	addSub(torsoAtt, sternum, CFrame.new(0, 0.56, -0.54))

	for ri = 1, 6 do
		local ribY = 1.24 - ri * 0.34
		local ribSpread = 0.44 - ri * 0.025
		local ribLen = 0.94 - ri * 0.055
		local ribL = createPart(
			model,
			"RibL_" .. tostring(ri),
			Vector3.new(ribLen, 0.14, 0.18),
			bonePale,
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(
			torsoAtt,
			ribL,
			CFrame.new(-ribSpread, ribY, -0.46)
				* CFrame.Angles(math.rad(14), math.rad(-26), math.rad(-14))
		)
		local ribR = createPart(
			model,
			"RibR_" .. tostring(ri),
			Vector3.new(ribLen, 0.14, 0.18),
			bonePale,
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(
			torsoAtt,
			ribR,
			CFrame.new(ribSpread, ribY, -0.46)
				* CFrame.Angles(math.rad(14), math.rad(26), math.rad(14))
		)
	end

	-- Full protruding vertebrae column along hunched back
	for vi = 1, 7 do
		local vNode = createPart(
			model,
			"Vertebra_" .. tostring(vi),
			Vector3.new(0.28, 0.28, 0.34),
			if vi % 2 == 0 then bonePale else boneDark,
			Enum.Material.Concrete,
			0,
			nil,
			false
		)
		addSub(
			torsoAtt,
			vNode,
			CFrame.new(0, 1.48 - vi * 0.44, 0.54) * CFrame.Angles(math.rad(10), 0, 0)
		)
	end

	-- 6 draped tattered cloth shreds around coat hem
	for ti = 1, 6 do
		local offset = -1.15 + (ti - 1) * 0.46
		local tatter = createPart(
			model,
			"RobeTatter_" .. tostring(ti),
			Vector3.new(0.38, 2.15 + (ti % 3) * 0.38, 0.22),
			coatBlack,
			Enum.Material.Fabric,
			0.1,
			nil,
			false
		)
		addSub(
			torsoAtt,
			tatter,
			CFrame.new(offset, -2.65, 0.42) * CFrame.Angles(math.rad(8), 0, math.rad(offset * 5))
		)
	end

	-- Sculpted corpse-lecturer cranium, bruised shadows, cheekbones, cracked brow, teeth & jaw
	local head = createPart(
		model,
		"Head",
		Vector3.new(1.44, 1.76, 1.52),
		bonePale,
		Enum.Material.Slate,
		0,
		Enum.PartType.Ball
	)
	local craniumPlate = createPart(
		model,
		"CraniumPlate",
		Vector3.new(1.18, 0.58, 1.24),
		Color3.fromRGB(106, 98, 92),
		Enum.Material.Concrete,
		0,
		Enum.PartType.Ball,
		false
	)
	addSub(headAtt, craniumPlate, CFrame.new(0, 0.56, 0.04))

	for sideIdx, side in ipairs({ -1, 1 }) do
		local temple = createPart(
			model,
			if sideIdx == 1 then "BruisedTempleL" else "BruisedTempleR",
			Vector3.new(0.28, 0.62, 0.72),
			bruiseShadow,
			Enum.Material.Concrete,
			0,
			nil,
			false
		)
		addSub(headAtt, temple, CFrame.new(side * 0.62, 0.16, -0.18))

		local cheek = createPart(
			model,
			if sideIdx == 1 then "CheekL" else "CheekR",
			Vector3.new(0.42, 0.32, 0.48),
			Color3.fromRGB(126, 118, 110),
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(
			headAtt,
			cheek,
			CFrame.new(side * 0.44, -0.14, -0.52)
				* CFrame.Angles(math.rad(-10), math.rad(side * 18), math.rad(side * -12))
		)
	end

	local brow = createPart(
		model,
		"BrowRidge",
		Vector3.new(1.22, 0.24, 0.54),
		boneDark,
		Enum.Material.Concrete,
		0,
		nil,
		false
	)
	addSub(headAtt, brow, CFrame.new(0, 0.36, -0.56) * CFrame.Angles(0, 0, math.rad(-3)))

	local browCrack = createPart(
		model,
		"BrowCrack",
		Vector3.new(0.11, 0.42, 0.24),
		Color3.fromRGB(18, 10, 12),
		Enum.Material.Slate,
		0,
		nil,
		false
	)
	addSub(headAtt, browCrack, CFrame.new(-0.14, 0.46, -0.66) * CFrame.Angles(0, 0, math.rad(16)))

	local noseBridge = createPart(
		model,
		"NoseBridge",
		Vector3.new(0.18, 0.34, 0.3),
		boneDark,
		Enum.Material.Concrete,
		0,
		nil,
		false
	)
	addSub(headAtt, noseBridge, CFrame.new(0, 0.08, -0.7))

	local noseCavity = createPart(
		model,
		"NoseCavity",
		Vector3.new(0.22, 0.26, 0.22),
		Color3.fromRGB(10, 5, 7),
		Enum.Material.SmoothPlastic,
		0,
		nil,
		false
	)
	addSub(headAtt, noseCavity, CFrame.new(0, -0.06, -0.74))

	local socketL = createPart(
		model,
		"SocketL",
		Vector3.new(0.44, 0.52, 0.38),
		Color3.fromRGB(2, 1, 3),
		Enum.Material.SmoothPlastic,
		0,
		Enum.PartType.Ball,
		false
	)
	local socketR = createPart(
		model,
		"SocketR",
		Vector3.new(0.44, 0.52, 0.38),
		Color3.fromRGB(2, 1, 3),
		Enum.Material.SmoothPlastic,
		0,
		Enum.PartType.Ball,
		false
	)
	addSub(headAtt, socketL, CFrame.new(-0.32, 0.14, -0.62))
	addSub(headAtt, socketR, CFrame.new(0.32, 0.14, -0.62))

	-- Tiny piercing glowing blood-red pinpoint pupils + cold-white glint cores
	local leftEye = createPart(
		model,
		"LeftEye",
		Vector3.new(0.075, 0.085, 0.075),
		Color3.fromRGB(255, 36, 32),
		Enum.Material.Neon,
		0,
		Enum.PartType.Ball,
		false
	)
	local rightEye = createPart(
		model,
		"RightEye",
		Vector3.new(0.075, 0.085, 0.075),
		Color3.fromRGB(255, 36, 32),
		Enum.Material.Neon,
		0,
		Enum.PartType.Ball,
		false
	)
	local glintL = createPart(
		model,
		"EyeGlintL",
		Vector3.new(0.035, 0.035, 0.035),
		Color3.fromRGB(245, 248, 255),
		Enum.Material.Neon,
		0,
		Enum.PartType.Ball,
		false
	)
	local glintR = createPart(
		model,
		"EyeGlintR",
		Vector3.new(0.035, 0.035, 0.035),
		Color3.fromRGB(245, 248, 255),
		Enum.Material.Neon,
		0,
		Enum.PartType.Ball,
		false
	)
	addSub(headAtt, glintL, CFrame.new(-0.32, 0.14, -0.81))
	addSub(headAtt, glintR, CFrame.new(0.32, 0.14, -0.81))

	local jawVoid = createPart(
		model,
		"JawVoid",
		Vector3.new(0.72, 0.82, 0.56),
		Color3.fromRGB(3, 1, 3),
		Enum.Material.SmoothPlastic,
		0,
		nil,
		false
	)
	addSub(headAtt, jawVoid, CFrame.new(0, -0.52, -0.44))

	local upperGum = createPart(
		model,
		"UpperGum",
		Vector3.new(0.76, 0.14, 0.44),
		Color3.fromRGB(54, 16, 18),
		Enum.Material.Slate,
		0,
		nil,
		false
	)
	addSub(headAtt, upperGum, CFrame.new(0, -0.26, -0.54))

	local jaw = createPart(
		model,
		"LowerJaw",
		Vector3.new(0.84, 0.34, 0.8),
		Color3.fromRGB(108, 100, 94),
		Enum.Material.Slate,
		0,
		nil,
		false
	)

	-- Upper & lower jagged teeth rows
	for ti = 1, 5 do
		local tx = (ti - 3) * 0.145
		local tLen = if ti % 2 == 0 then 0.19 else 0.14
		local toothU = createPart(
			model,
			"ToothU_" .. tostring(ti),
			Vector3.new(0.065, tLen, 0.075),
			Color3.fromRGB(152, 142, 126),
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(
			headAtt,
			toothU,
			CFrame.new(tx, -0.36, -0.71) * CFrame.Angles(0, 0, math.rad((ti - 3) * 5))
		)

		local toothL = createPart(
			model,
			"ToothL_" .. tostring(ti),
			Vector3.new(0.065, tLen, 0.075),
			Color3.fromRGB(146, 136, 120),
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(
			jawAtt,
			toothL,
			CFrame.new(tx, 0.21, -0.34) * CFrame.Angles(0, 0, math.rad((3 - ti) * 6))
		)
	end

	-- Exposed cervical spine segments (3 neck vertebrae)
	for ci = 1, 3 do
		local cNode = createPart(
			model,
			"CervicalSpine_" .. tostring(ci),
			Vector3.new(0.32, 0.28, 0.32),
			if ci == 2 then bonePale else bruiseShadow,
			Enum.Material.Concrete,
			0,
			nil,
			false
		)
		addSub(headAtt, cNode, CFrame.new(0, -0.68 - ci * 0.28, 0.12))
	end

	local hoodBack = createPart(
		model,
		"TatteredHood",
		Vector3.new(1.74, 1.92, 1.12),
		coatBlack,
		Enum.Material.Fabric,
		0,
		nil,
		false
	)
	addSub(headAtt, hoodBack, CFrame.new(0, 0.14, 0.36))

	-- Torn hanging wet black hair strands
	local hairSpecs = {
		{ x = -0.68, y = -0.35, z = 0.02, w = 0.2, h = 2.25, d = 0.42 },
		{ x = 0.68, y = -0.3, z = 0.04, w = 0.2, h = 2.35, d = 0.42 },
		{ x = -0.52, y = -0.15, z = -0.42, w = 0.14, h = 1.65, d = 0.14 },
		{ x = 0.54, y = -0.22, z = -0.38, w = 0.13, h = 1.85, d = 0.14 },
		{ x = 0, y = 0.72, z = 0.12, w = 1.38, h = 0.26, d = 1.25 },
		{ x = 0, y = -0.45, z = 0.58, w = 1.48, h = 2.65, d = 0.26 },
	}
	for hi, hs in ipairs(hairSpecs) do
		local strand = createPart(
			model,
			"HairStrand_" .. tostring(hi),
			Vector3.new(hs.w, hs.h, hs.d),
			Color3.fromRGB(6, 6, 8),
			Enum.Material.Fabric,
			0,
			nil,
			false
		)
		addSub(headAtt, strand, CFrame.new(hs.x, hs.y, hs.z))
	end

	local accent = createPart(
		model,
		"ProjectorLantern",
		Vector3.new(0.32, 0.32, 0.32),
		Color3.fromRGB(185, 22, 26),
		Enum.Material.Neon,
		0.45,
		Enum.PartType.Ball,
		false
	)
	local light = Instance.new("PointLight")
	light.Name = "LanternGlow"
	light.Color = Color3.fromRGB(205, 28, 30)
	light.Brightness = 1.35
	light.Range = 18
	light.Shadows = false
	light.Parent = accent

	-- Articulated elongated arms + 4 asymmetrical razor-clawed fingers per hand
	local leftArm =
		createPart(model, "LeftArm", Vector3.new(0.38, 2.25, 0.38), coatInner, Enum.Material.Fabric)
	local rightArm = createPart(
		model,
		"RightArm",
		Vector3.new(0.38, 2.25, 0.38),
		coatInner,
		Enum.Material.Fabric
	)
	local shoulderL = createPart(
		model,
		"ShoulderJointL",
		Vector3.new(0.48, 0.48, 0.48),
		Color3.fromRGB(24, 20, 22),
		Enum.Material.Slate,
		0,
		Enum.PartType.Ball,
		false
	)
	local shoulderR = createPart(
		model,
		"ShoulderJointR",
		Vector3.new(0.48, 0.48, 0.48),
		Color3.fromRGB(24, 20, 22),
		Enum.Material.Slate,
		0,
		Enum.PartType.Ball,
		false
	)
	addSub(leftUpperAtt, shoulderL, CFrame.new(0, 1.08, 0))
	addSub(rightUpperAtt, shoulderR, CFrame.new(0, 1.08, 0))

	local elbowL = createPart(
		model,
		"ElbowJointL",
		Vector3.new(0.36, 0.36, 0.36),
		bonePale,
		Enum.Material.Slate,
		0,
		Enum.PartType.Ball,
		false
	)
	local elbowR = createPart(
		model,
		"ElbowJointR",
		Vector3.new(0.36, 0.36, 0.36),
		bonePale,
		Enum.Material.Slate,
		0,
		Enum.PartType.Ball,
		false
	)
	addSub(leftUpperAtt, elbowL, CFrame.new(0, -1.12, 0))
	addSub(rightUpperAtt, elbowR, CFrame.new(0, -1.12, 0))

	local leftForeArm = createPart(
		model,
		"LeftForeArm",
		Vector3.new(0.28, 2.25, 0.28),
		Color3.fromRGB(108, 100, 94),
		Enum.Material.Slate
	)
	local rightForeArm = createPart(
		model,
		"RightForeArm",
		Vector3.new(0.28, 2.25, 0.28),
		Color3.fromRGB(108, 100, 94),
		Enum.Material.Slate
	)

	local palmL = createPart(
		model,
		"PalmL",
		Vector3.new(0.36, 0.42, 0.22),
		Color3.fromRGB(98, 90, 84),
		Enum.Material.Slate,
		0,
		nil,
		false
	)
	local palmR = createPart(
		model,
		"PalmR",
		Vector3.new(0.36, 0.42, 0.22),
		Color3.fromRGB(98, 90, 84),
		Enum.Material.Slate,
		0,
		nil,
		false
	)
	addSub(leftHandAtt, palmL, CFrame.new(0, -1.24, -0.04))
	addSub(rightHandAtt, palmR, CFrame.new(0, -1.24, -0.04))

	local clawLengths = { 0.78, 1.02, 0.94, 0.72 }
	local clawOffsetsX = { -0.15, -0.05, 0.06, 0.16 }
	local clawSplaysZ = { -16, -5, 7, 19 }
	for ci = 1, 4 do
		local cLen = clawLengths[ci]
		local cx = clawOffsetsX[ci]
		local cz = clawSplaysZ[ci]

		local clawL = createPart(
			model,
			"ClawL_" .. tostring(ci),
			Vector3.new(0.065, cLen, 0.065),
			Color3.fromRGB(46, 24, 24),
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(
			leftHandAtt,
			clawL,
			CFrame.new(cx, -1.42 - cLen * 0.42, -0.12)
				* CFrame.Angles(math.rad(-24), 0, math.rad(cz))
		)

		local clawR = createPart(
			model,
			"ClawR_" .. tostring(ci),
			Vector3.new(0.065, cLen, 0.065),
			Color3.fromRGB(46, 24, 24),
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(
			rightHandAtt,
			clawR,
			CFrame.new(-cx, -1.42 - cLen * 0.42, -0.12)
				* CFrame.Angles(math.rad(-24), 0, math.rad(-cz))
		)
	end

	-- Articulated skeletal legs (upper thigh, knee joint, gaunt shin, foot)
	local leftLeg =
		createPart(model, "LeftLeg", Vector3.new(0.44, 1.65, 0.44), coatBlack, Enum.Material.Fabric)
	local rightLeg = createPart(
		model,
		"RightLeg",
		Vector3.new(0.44, 1.65, 0.44),
		coatBlack,
		Enum.Material.Fabric
	)
	local kneeL = createPart(
		model,
		"KneeJointL",
		Vector3.new(0.36, 0.36, 0.36),
		Color3.fromRGB(78, 70, 66),
		Enum.Material.Slate,
		0,
		Enum.PartType.Ball,
		false
	)
	local kneeR = createPart(
		model,
		"KneeJointR",
		Vector3.new(0.36, 0.36, 0.36),
		Color3.fromRGB(78, 70, 66),
		Enum.Material.Slate,
		0,
		Enum.PartType.Ball,
		false
	)
	local shinL = createPart(
		model,
		"ShinL",
		Vector3.new(0.32, 1.65, 0.32),
		Color3.fromRGB(84, 76, 72),
		Enum.Material.Slate
	)
	local shinR = createPart(
		model,
		"ShinR",
		Vector3.new(0.32, 1.65, 0.32),
		Color3.fromRGB(84, 76, 72),
		Enum.Material.Slate
	)
	local footL = createPart(
		model,
		"FootL",
		Vector3.new(0.42, 0.24, 0.85),
		Color3.fromRGB(22, 18, 20),
		Enum.Material.Concrete
	)
	local footR = createPart(
		model,
		"FootR",
		Vector3.new(0.42, 0.24, 0.85),
		Color3.fromRGB(22, 18, 20),
		Enum.Material.Concrete
	)
	addSub(leftLegAtt, kneeL, CFrame.new(0, -0.82, -0.04))
	addSub(leftLegAtt, shinL, CFrame.new(0, -1.62, 0.04))
	addSub(leftLegAtt, footL, CFrame.new(0, -2.42, -0.18))
	addSub(rightLegAtt, kneeR, CFrame.new(0, -0.82, -0.04))
	addSub(rightLegAtt, shinR, CFrame.new(0, -1.62, 0.04))
	addSub(rightLegAtt, footR, CFrame.new(0, -2.42, -0.18))

	return {
		model = model,
		root = root,
		torso = torso,
		head = head,
		jaw = jaw,
		leftArm = leftArm,
		rightArm = rightArm,
		leftForeArm = leftForeArm,
		rightForeArm = rightForeArm,
		leftLeg = leftLeg,
		rightLeg = rightLeg,
		leftEye = leftEye,
		rightEye = rightEye,
		accent = accent,
		cloak = cloak,
		light = light,
		headAttachments = headAtt,
		torsoAttachments = torsoAtt,
		jawAttachments = jawAtt,
		leftUpperArmAttachments = leftUpperAtt,
		rightUpperArmAttachments = rightUpperAtt,
		leftHandAttachments = leftHandAtt,
		rightHandAttachments = rightHandAtt,
		leftLegAttachments = leftLegAtt,
		rightLegAttachments = rightLegAtt,
		animPhase = 0,
		twitchSeed = 1.7,
	}
end

local function buildManekinPenyiaran(model: Model): RigParts
	local headAtt: { SubAttachment } = {}
	local torsoAtt: { SubAttachment } = {}
	local jawAtt: { SubAttachment } = {}
	local leftUpperAtt: { SubAttachment } = {}
	local rightUpperAtt: { SubAttachment } = {}
	local leftHandAtt: { SubAttachment } = {}
	local rightHandAtt: { SubAttachment } = {}
	local leftLegAtt: { SubAttachment } = {}
	local rightLegAtt: { SubAttachment } = {}

	local porcelain = Color3.fromRGB(192, 186, 178)
	local porcelainDark = Color3.fromRGB(172, 166, 158)
	local corrodedMetal = Color3.fromRGB(68, 56, 48)
	local emeraldVest = Color3.fromRGB(12, 42, 28)
	local bloodCrack = Color3.fromRGB(48, 8, 10)

	local root = createPart(
		model,
		"HumanoidRootPart",
		Vector3.new(1.9, 6.4, 1.3),
		Color3.fromRGB(18, 20, 18),
		Enum.Material.SmoothPlastic,
		1.0,
		nil,
		false
	)
	local torso = createPart(
		model,
		"Torso",
		Vector3.new(1.48, 2.55, 0.84),
		porcelain,
		Enum.Material.SmoothPlastic
	)
	attachShadowSmoke(torso, 7, Color3.fromRGB(12, 14, 16))

	local pelvis = createPart(
		model,
		"Pelvis",
		Vector3.new(1.34, 0.52, 0.78),
		porcelainDark,
		Enum.Material.SmoothPlastic
	)
	addSub(torsoAtt, pelvis, CFrame.new(0, -1.42, 0))

	-- Cracked chest sensor cavity + torn dark-emerald FIKOM almamater vest
	local chestCavity = createPart(
		model,
		"ChestCavity",
		Vector3.new(0.58, 0.74, 0.24),
		Color3.fromRGB(12, 10, 14),
		Enum.Material.Slate,
		0,
		nil,
		false
	)
	addSub(torsoAtt, chestCavity, CFrame.new(0.06, 0.22, -0.36))

	local sensorBoard = createPart(
		model,
		"ChestSensorBoard",
		Vector3.new(0.42, 0.52, 0.14),
		Color3.fromRGB(28, 44, 34),
		Enum.Material.Metal,
		0,
		nil,
		false
	)
	addSub(torsoAtt, sensorBoard, CFrame.new(0.06, 0.22, -0.4))

	local vestBack = createPart(
		model,
		"VestBack",
		Vector3.new(1.56, 2.45, 0.32),
		Color3.fromRGB(10, 36, 24),
		Enum.Material.Fabric
	)
	addSub(torsoAtt, vestBack, CFrame.new(0, 0.04, 0.32))

	for sideIdx, side in ipairs({ -1, 1 }) do
		local panel = createPart(
			model,
			if sideIdx == 1 then "VestPanelL" else "VestPanelR",
			Vector3.new(0.52, 2.25, 0.28),
			emeraldVest,
			Enum.Material.Fabric
		)
		addSub(
			torsoAtt,
			panel,
			CFrame.new(side * 0.54, 0.02, -0.32) * CFrame.Angles(0, 0, math.rad(side * -4))
		)

		local collar = createPart(
			model,
			if sideIdx == 1 then "VestCollarL" else "VestCollarR",
			Vector3.new(0.32, 0.78, 0.26),
			Color3.fromRGB(14, 48, 32),
			Enum.Material.Fabric,
			0,
			nil,
			false
		)
		addSub(
			torsoAtt,
			collar,
			CFrame.new(side * 0.44, 1.05, -0.34) * CFrame.Angles(0, 0, math.rad(side * 16))
		)
	end

	local fikomPatch = createPart(
		model,
		"FikomPatch",
		Vector3.new(0.28, 0.32, 0.08),
		Color3.fromRGB(126, 114, 52),
		Enum.Material.Fabric,
		0,
		nil,
		false
	)
	addSub(torsoAtt, fikomPatch, CFrame.new(-0.52, 0.56, -0.46))

	for hi = 1, 4 do
		local hx = -0.62 + (hi - 1) * 0.41
		local hem = createPart(
			model,
			"VestHem_" .. tostring(hi),
			Vector3.new(0.32, 0.92 + (hi % 2) * 0.35, 0.16),
			emeraldVest,
			Enum.Material.Fabric,
			0.08,
			nil,
			false
		)
		addSub(torsoAtt, hem, CFrame.new(hx, -1.35, -0.34) * CFrame.Angles(0, 0, math.rad(hx * 8)))
	end

	local skirt = createPart(
		model,
		"TornShroud",
		Vector3.new(1.74, 2.55, 1.02),
		Color3.fromRGB(16, 18, 20),
		Enum.Material.Fabric
	)
	addSub(torsoAtt, skirt, CFrame.new(0, -1.78, 0.06))

	-- Dangling exposed sensor cables from chest cavity, waist & back
	local cableSpecs = {
		{ x = 0.14, y = -0.42, z = -0.48, len = 1.15, rz = 12, color = Color3.fromRGB(22, 22, 26) },
		{
			x = -0.06,
			y = -0.58,
			z = -0.45,
			len = 1.42,
			rz = -8,
			color = Color3.fromRGB(108, 52, 24),
		},
		{ x = 0.28, y = -0.82, z = 0.44, len = 1.35, rz = 15, color = Color3.fromRGB(26, 26, 30) },
		{
			x = -0.34,
			y = -0.76,
			z = 0.42,
			len = 1.12,
			rz = -14,
			color = Color3.fromRGB(84, 34, 26),
		},
		{ x = 0.02, y = 1.24, z = 0.38, len = 0.95, rz = 6, color = Color3.fromRGB(24, 24, 28) },
	}
	for ci, cs in ipairs(cableSpecs) do
		local cable = createPart(
			model,
			"SensorCable_" .. tostring(ci),
			Vector3.new(cs.len, 0.055, 0.055),
			cs.color,
			Enum.Material.CorrodedMetal,
			0,
			Enum.PartType.Cylinder,
			false
		)
		addSub(
			torsoAtt,
			cable,
			CFrame.new(cs.x, cs.y, cs.z) * CFrame.Angles(0, 0, math.rad(90 + cs.rz))
		)
	end

	-- Corroded metal ball joints (neck, shoulders, hips)
	local neckJoint = createPart(
		model,
		"NeckJoint",
		Vector3.new(0.38, 0.38, 0.38),
		corrodedMetal,
		Enum.Material.CorrodedMetal,
		0,
		Enum.PartType.Ball,
		false
	)
	addSub(torsoAtt, neckJoint, CFrame.new(0, 1.44, 0))

	for sideIdx, side in ipairs({ -1, 1 }) do
		local sJoint = createPart(
			model,
			if sideIdx == 1 then "ShoulderJointL" else "ShoulderJointR",
			Vector3.new(0.42, 0.42, 0.42),
			corrodedMetal,
			Enum.Material.CorrodedMetal,
			0,
			Enum.PartType.Ball,
			false
		)
		addSub(torsoAtt, sJoint, CFrame.new(side * 0.92, 1.05, 0))

		local hJoint = createPart(
			model,
			if sideIdx == 1 then "HipJointL" else "HipJointR",
			Vector3.new(0.38, 0.38, 0.38),
			corrodedMetal,
			Enum.Material.CorrodedMetal,
			0,
			Enum.PartType.Ball,
			false
		)
		addSub(torsoAtt, hJoint, CFrame.new(side * 0.42, -1.48, 0))
	end

	-- Cracked pale fiberglass/porcelain head + vertical bleeding fracture + hollow dark slits
	local head = createPart(
		model,
		"Head",
		Vector3.new(1.22, 1.44, 1.24),
		porcelain,
		Enum.Material.Slate,
		0,
		Enum.PartType.Ball
	)
	local facePlate = createPart(
		model,
		"FacePlate",
		Vector3.new(1.02, 1.22, 0.42),
		Color3.fromRGB(198, 192, 184),
		Enum.Material.SmoothPlastic,
		0,
		Enum.PartType.Ball,
		false
	)
	addSub(headAtt, facePlate, CFrame.new(0, -0.02, -0.44))

	-- Delicate bleeding hairline fracture down the pale fiberglass face + sunken void eye sockets
	local fractureParts = {
		{ x = 0.05, y = 0.38, z = -0.62, w = 0.028, h = 0.44, rz = -8 },
		{ x = 0.0, y = 0.02, z = -0.64, w = 0.032, h = 0.40, rz = 11 },
		{ x = -0.05, y = -0.32, z = -0.61, w = 0.026, h = 0.38, rz = -10 },
	}
	for fi, fp in ipairs(fractureParts) do
		local frac = createPart(
			model,
			"VerticalFracture_" .. tostring(fi),
			Vector3.new(fp.w, fp.h, 0.06),
			Color3.fromRGB(16, 4, 6),
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(headAtt, frac, CFrame.new(fp.x, fp.y, fp.z) * CFrame.Angles(0, 0, math.rad(fp.rz)))
	end

	for bi = 1, 2 do
		local bleed = createPart(
			model,
			"BleedingSeam_" .. tostring(bi),
			Vector3.new(0.045, 0.46, 0.05),
			bloodCrack,
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(
			headAtt,
			bleed,
			CFrame.new(if bi == 1 then 0.04 else -0.04, 0.20 - bi * 0.28, -0.625)
		)
	end

	local socketL = createPart(
		model,
		"SocketL",
		Vector3.new(0.28, 0.26, 0.24),
		Color3.fromRGB(4, 2, 5),
		Enum.Material.SmoothPlastic,
		0,
		Enum.PartType.Ball,
		false
	)
	local socketR = createPart(
		model,
		"SocketR",
		Vector3.new(0.28, 0.26, 0.24),
		Color3.fromRGB(4, 2, 5),
		Enum.Material.SmoothPlastic,
		0,
		Enum.PartType.Ball,
		false
	)
	addSub(headAtt, socketL, CFrame.new(-0.25, 0.1, -0.54))
	addSub(headAtt, socketR, CFrame.new(0.25, 0.1, -0.54))

	local eyeSlitL = createPart(
		model,
		"EyeSlitL",
		Vector3.new(0.26, 0.06, 0.12),
		Color3.fromRGB(2, 1, 3),
		Enum.Material.SmoothPlastic,
		0,
		nil,
		false
	)
	local eyeSlitR = createPart(
		model,
		"EyeSlitR",
		Vector3.new(0.26, 0.06, 0.12),
		Color3.fromRGB(2, 1, 3),
		Enum.Material.SmoothPlastic,
		0,
		nil,
		false
	)
	addSub(headAtt, eyeSlitL, CFrame.new(-0.26, 0.1, -0.61) * CFrame.Angles(0, 0, math.rad(7)))
	addSub(headAtt, eyeSlitR, CFrame.new(0.26, 0.1, -0.61) * CFrame.Angles(0, 0, math.rad(-7)))

	local leftEye = createPart(
		model,
		"LeftEye",
		Vector3.new(0.06, 0.06, 0.06),
		Color3.fromRGB(238, 244, 255),
		Enum.Material.Neon,
		0,
		Enum.PartType.Ball,
		false
	)
	local rightEye = createPart(
		model,
		"RightEye",
		Vector3.new(0.06, 0.06, 0.06),
		Color3.fromRGB(238, 244, 255),
		Enum.Material.Neon,
		0,
		Enum.PartType.Ball,
		false
	)

	local jaw = createPart(
		model,
		"HollowMouth",
		Vector3.new(0.46, 0.11, 0.24),
		Color3.fromRGB(5, 2, 4),
		Enum.Material.SmoothPlastic,
		0,
		nil,
		false
	)
	for sideIdx, side in ipairs({ -1, 1 }) do
		local mCrack = createPart(
			model,
			if sideIdx == 1 then "MouthCrackL" else "MouthCrackR",
			Vector3.new(0.18, 0.055, 0.12),
			Color3.fromRGB(16, 4, 6),
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(
			headAtt,
			mCrack,
			CFrame.new(side * 0.28, -0.28, -0.57) * CFrame.Angles(0, 0, math.rad(side * 24))
		)

		local earBolt = createPart(
			model,
			if sideIdx == 1 then "EarSensorL" else "EarSensorR",
			Vector3.new(0.18, 0.22, 0.22),
			corrodedMetal,
			Enum.Material.CorrodedMetal,
			0,
			Enum.PartType.Cylinder,
			false
		)
		addSub(headAtt, earBolt, CFrame.new(side * 0.62, 0.04, 0))
	end

	-- Sparse disheveled black hair strands
	local hairCrown = createPart(
		model,
		"HairCrown",
		Vector3.new(1.24, 0.3, 1.2),
		Color3.fromRGB(10, 10, 12),
		Enum.Material.Fabric,
		0,
		nil,
		false
	)
	addSub(headAtt, hairCrown, CFrame.new(0, 0.62, 0.06))

	local manHair = {
		{ x = -0.58, y = -0.24, z = 0.06, w = 0.14, h = 1.85, d = 0.32 },
		{ x = 0.58, y = -0.28, z = 0.08, w = 0.14, h = 1.92, d = 0.32 },
		{ x = -0.44, y = -0.14, z = -0.42, w = 0.09, h = 1.45, d = 0.09 },
		{ x = 0.45, y = -0.22, z = -0.38, w = 0.08, h = 1.55, d = 0.09 },
		{ x = -0.18, y = -0.42, z = 0.54, w = 0.34, h = 2.15, d = 0.18 },
		{ x = 0.22, y = -0.38, z = 0.52, w = 0.32, h = 2.05, d = 0.18 },
	}
	for hi, hs in ipairs(manHair) do
		local strand = createPart(
			model,
			"HairStrand_" .. tostring(hi),
			Vector3.new(hs.w, hs.h, hs.d),
			Color3.fromRGB(8, 8, 10),
			Enum.Material.Fabric,
			0,
			nil,
			false
		)
		addSub(headAtt, strand, CFrame.new(hs.x, hs.y, hs.z))
	end

	local accent = createPart(
		model,
		"TallyLight",
		Vector3.new(0.24, 0.2, 0.2),
		Color3.fromRGB(190, 24, 24),
		Enum.Material.Neon,
		0.35,
		Enum.PartType.Ball,
		false
	)
	local light = Instance.new("PointLight")
	light.Name = "TallyGlow"
	light.Color = Color3.fromRGB(210, 32, 36)
	light.Brightness = 0.8
	light.Range = 11
	light.Shadows = false
	light.Parent = accent

	-- Articulated fiberglass arms, corroded elbow/wrist ball joints & 5 spindly fingers/hand
	local leftArm = createPart(
		model,
		"LeftArm",
		Vector3.new(0.32, 1.65, 0.32),
		porcelain,
		Enum.Material.SmoothPlastic
	)
	local rightArm = createPart(
		model,
		"RightArm",
		Vector3.new(0.32, 1.65, 0.32),
		porcelain,
		Enum.Material.SmoothPlastic
	)
	local cuffL = createPart(
		model,
		"SleeveCuffL",
		Vector3.new(0.42, 0.65, 0.42),
		emeraldVest,
		Enum.Material.Fabric,
		0,
		nil,
		false
	)
	local cuffR = createPart(
		model,
		"SleeveCuffR",
		Vector3.new(0.42, 0.65, 0.42),
		emeraldVest,
		Enum.Material.Fabric,
		0,
		nil,
		false
	)
	local elbowL = createPart(
		model,
		"ElbowJointL",
		Vector3.new(0.32, 0.32, 0.32),
		corrodedMetal,
		Enum.Material.CorrodedMetal,
		0,
		Enum.PartType.Ball,
		false
	)
	local elbowR = createPart(
		model,
		"ElbowJointR",
		Vector3.new(0.32, 0.32, 0.32),
		corrodedMetal,
		Enum.Material.CorrodedMetal,
		0,
		Enum.PartType.Ball,
		false
	)
	addSub(leftUpperAtt, cuffL, CFrame.new(0, 0.46, 0))
	addSub(rightUpperAtt, cuffR, CFrame.new(0, 0.46, 0))
	addSub(leftUpperAtt, elbowL, CFrame.new(0, -0.84, 0))
	addSub(rightUpperAtt, elbowR, CFrame.new(0, -0.84, 0))

	local leftForeArm = createPart(
		model,
		"LeftForeArm",
		Vector3.new(0.25, 1.65, 0.25),
		Color3.fromRGB(178, 172, 164),
		Enum.Material.SmoothPlastic
	)
	local rightForeArm = createPart(
		model,
		"RightForeArm",
		Vector3.new(0.25, 1.65, 0.25),
		Color3.fromRGB(178, 172, 164),
		Enum.Material.SmoothPlastic
	)

	local wristL = createPart(
		model,
		"WristJointL",
		Vector3.new(0.24, 0.24, 0.24),
		corrodedMetal,
		Enum.Material.CorrodedMetal,
		0,
		Enum.PartType.Ball,
		false
	)
	local wristR = createPart(
		model,
		"WristJointR",
		Vector3.new(0.24, 0.24, 0.24),
		corrodedMetal,
		Enum.Material.CorrodedMetal,
		0,
		Enum.PartType.Ball,
		false
	)
	local palmL = createPart(
		model,
		"PalmL",
		Vector3.new(0.28, 0.36, 0.16),
		porcelainDark,
		Enum.Material.SmoothPlastic,
		0,
		nil,
		false
	)
	local palmR = createPart(
		model,
		"PalmR",
		Vector3.new(0.28, 0.36, 0.16),
		porcelainDark,
		Enum.Material.SmoothPlastic,
		0,
		nil,
		false
	)
	local armCableL = createPart(
		model,
		"ArmCableL",
		Vector3.new(0.045, 0.72, 0.045),
		corrodedMetal,
		Enum.Material.CorrodedMetal,
		0,
		nil,
		false
	)
	local armCableR = createPart(
		model,
		"ArmCableR",
		Vector3.new(0.045, 0.72, 0.045),
		corrodedMetal,
		Enum.Material.CorrodedMetal,
		0,
		nil,
		false
	)
	addSub(leftHandAtt, wristL, CFrame.new(0, -0.84, 0))
	addSub(rightHandAtt, wristR, CFrame.new(0, -0.84, 0))
	addSub(leftHandAtt, palmL, CFrame.new(0, -1.04, -0.02))
	addSub(rightHandAtt, palmR, CFrame.new(0, -1.04, -0.02))
	addSub(
		leftHandAtt,
		armCableL,
		CFrame.new(-0.12, -0.58, 0.12) * CFrame.Angles(0, 0, math.rad(14))
	)
	addSub(
		rightHandAtt,
		armCableR,
		CFrame.new(0.12, -0.58, 0.12) * CFrame.Angles(0, 0, math.rad(-14))
	)

	local fingerLengths = { 0.56, 0.72, 0.76, 0.68, 0.54 }
	local fingerOffsetsX = { -0.15, -0.07, 0.01, 0.09, 0.16 }
	local fingerSplays = { -22, -9, 2, 11, 20 }
	for fi = 1, 5 do
		local fLen = fingerLengths[fi]
		local fx = fingerOffsetsX[fi]
		local fz = fingerSplays[fi]

		local fingerL = createPart(
			model,
			"FingerL_" .. tostring(fi),
			Vector3.new(0.048, fLen, 0.048),
			porcelainDark,
			Enum.Material.SmoothPlastic,
			0,
			nil,
			false
		)
		addSub(
			leftHandAtt,
			fingerL,
			CFrame.new(fx, -1.2 - fLen * 0.42, -0.06)
				* CFrame.Angles(math.rad(-14), 0, math.rad(fz))
		)

		local fingerR = createPart(
			model,
			"FingerR_" .. tostring(fi),
			Vector3.new(0.048, fLen, 0.048),
			porcelainDark,
			Enum.Material.SmoothPlastic,
			0,
			nil,
			false
		)
		addSub(
			rightHandAtt,
			fingerR,
			CFrame.new(-fx, -1.2 - fLen * 0.42, -0.06)
				* CFrame.Angles(math.rad(-14), 0, math.rad(-fz))
		)
	end

	-- Articulated legs + corroded knee joints + fiberglass shins & feet
	local leftLeg = createPart(
		model,
		"LeftLeg",
		Vector3.new(0.42, 1.35, 0.42),
		Color3.fromRGB(16, 18, 20),
		Enum.Material.Fabric
	)
	local rightLeg = createPart(
		model,
		"RightLeg",
		Vector3.new(0.42, 1.35, 0.42),
		Color3.fromRGB(16, 18, 20),
		Enum.Material.Fabric
	)
	local kneeL = createPart(
		model,
		"KneeJointL",
		Vector3.new(0.34, 0.34, 0.34),
		corrodedMetal,
		Enum.Material.CorrodedMetal,
		0,
		Enum.PartType.Ball,
		false
	)
	local kneeR = createPart(
		model,
		"KneeJointR",
		Vector3.new(0.34, 0.34, 0.34),
		corrodedMetal,
		Enum.Material.CorrodedMetal,
		0,
		Enum.PartType.Ball,
		false
	)
	local shinL = createPart(
		model,
		"ShinL",
		Vector3.new(0.32, 1.35, 0.32),
		Color3.fromRGB(176, 170, 162),
		Enum.Material.SmoothPlastic
	)
	local shinR = createPart(
		model,
		"ShinR",
		Vector3.new(0.32, 1.35, 0.32),
		Color3.fromRGB(176, 170, 162),
		Enum.Material.SmoothPlastic
	)
	local footL = createPart(
		model,
		"FootL",
		Vector3.new(0.38, 0.2, 0.72),
		Color3.fromRGB(158, 152, 146),
		Enum.Material.SmoothPlastic
	)
	local footR = createPart(
		model,
		"FootR",
		Vector3.new(0.38, 0.2, 0.72),
		Color3.fromRGB(158, 152, 146),
		Enum.Material.SmoothPlastic
	)
	addSub(leftLegAtt, kneeL, CFrame.new(0, -0.68, -0.02))
	addSub(leftLegAtt, shinL, CFrame.new(0, -1.34, 0.02))
	addSub(leftLegAtt, footL, CFrame.new(0, -2.02, -0.14))
	addSub(rightLegAtt, kneeR, CFrame.new(0, -0.68, -0.02))
	addSub(rightLegAtt, shinR, CFrame.new(0, -1.34, 0.02))
	addSub(rightLegAtt, footR, CFrame.new(0, -2.02, -0.14))

	return {
		model = model,
		root = root,
		torso = torso,
		head = head,
		jaw = jaw,
		leftArm = leftArm,
		rightArm = rightArm,
		leftForeArm = leftForeArm,
		rightForeArm = rightForeArm,
		leftLeg = leftLeg,
		rightLeg = rightLeg,
		leftEye = leftEye,
		rightEye = rightEye,
		accent = accent,
		cloak = nil,
		light = light,
		headAttachments = headAtt,
		torsoAttachments = torsoAtt,
		jawAttachments = jawAtt,
		leftUpperArmAttachments = leftUpperAtt,
		rightUpperArmAttachments = rightUpperAtt,
		leftHandAttachments = leftHandAtt,
		rightHandAttachments = rightHandAtt,
		leftLegAttachments = leftLegAtt,
		rightLegAttachments = rightLegAtt,
		animPhase = 0,
		twitchSeed = 3.1,
	}
end

local function updateSangPengujiPose(
	parts: RigParts,
	baseCF: CFrame,
	state: string,
	isHunt: boolean,
	swing: number
)
	local hunch = if isHunt then math.rad(-26) else math.rad(-15)
	local torsoCF = baseCF * CFrame.new(0, 1.85, 0) * CFrame.Angles(hunch, 0, 0)
	parts.torso.CFrame = torsoCF
	applyAttachments(torsoCF, parts.torsoAttachments)

	if parts.cloak then
		parts.cloak.CFrame = baseCF * CFrame.new(0, 0.65, 0.24) * CFrame.Angles(hunch * 0.52, 0, 0)
	end

	-- Unsettling erratic head-snap twitch + aggressive Hunt forward snap
	local twitchWave = math.sin(parts.animPhase * 4.3 + parts.twitchSeed)
		* math.cos(parts.animPhase * 9.1)
	local headSnap = math.abs(twitchWave) > 0.64
	local headRoll = if headSnap
		then math.rad((if isHunt then 32 else 24) * (if twitchWave > 0 then 1 else -1))
		else math.rad(5 * twitchWave)
	local headYaw = if headSnap then math.rad(14 * (if twitchWave > 0 then -1 else 1)) else 0
	local headPitch = if isHunt then math.rad(18) else math.rad(10)

	local headCF = torsoCF
		* CFrame.new(0, 2.55, if isHunt then -0.46 else -0.34)
		* CFrame.Angles(headPitch, headYaw, headRoll)
	parts.head.CFrame = headCF
	applyAttachments(headCF, parts.headAttachments)

	if parts.leftEye then
		parts.leftEye.CFrame = headCF * CFrame.new(-0.32, 0.14, -0.78)
	end
	if parts.rightEye then
		parts.rightEye.CFrame = headCF * CFrame.new(0.32, 0.14, -0.78)
	end
	if parts.jaw then
		local jawDropY = if isHunt then -0.74 else -0.52
		local jawAngle = if isHunt then math.rad(-26) else math.rad(-10)
		local jawCF = headCF * CFrame.new(0, jawDropY, -0.34) * CFrame.Angles(jawAngle, 0, 0)
		parts.jaw.CFrame = jawCF
		applyAttachments(jawCF, parts.jawAttachments)
	end
	if parts.accent then
		parts.accent.CFrame = headCF * CFrame.new(0, -0.42, -0.64)
	end
	if parts.light then
		if state == "EnragedBlackout" then
			parts.light.Color = Color3.fromRGB(255, 22, 22)
			parts.light.Brightness = 2.8
			parts.light.Range = 26
		elseif isHunt then
			parts.light.Color = Color3.fromRGB(235, 34, 28)
			parts.light.Brightness = 2.1
			parts.light.Range = 22
		else
			parts.light.Color = Color3.fromRGB(185, 26, 28)
			parts.light.Brightness = 1.25
			parts.light.Range = 16
		end
	end

	local armReach = if isHunt then math.rad(-66) else math.rad(-18)
	local elbowBend = if isHunt then math.rad(-34) else math.rad(-22)
	local leftUpperCF = torsoCF
		* CFrame.new(-1.32, 1.38, 0)
		* CFrame.Angles(armReach + swing, 0, math.rad(11))
		* CFrame.new(0, -1.05, 0)
	local rightUpperCF = torsoCF
		* CFrame.new(1.32, 1.38, 0)
		* CFrame.Angles(armReach - swing, 0, math.rad(-11))
		* CFrame.new(0, -1.05, 0)
	parts.leftArm.CFrame = leftUpperCF
	parts.rightArm.CFrame = rightUpperCF
	applyAttachments(leftUpperCF, parts.leftUpperArmAttachments)
	applyAttachments(rightUpperCF, parts.rightUpperArmAttachments)

	if parts.leftForeArm then
		local lfCF = leftUpperCF
			* CFrame.new(0, -1.1, 0)
			* CFrame.Angles(elbowBend, 0, math.rad(-6))
			* CFrame.new(0, -1.05, 0)
		parts.leftForeArm.CFrame = lfCF
		applyAttachments(lfCF, parts.leftHandAttachments)
	end
	if parts.rightForeArm then
		local rfCF = rightUpperCF
			* CFrame.new(0, -1.1, 0)
			* CFrame.Angles(elbowBend, 0, math.rad(6))
			* CFrame.new(0, -1.05, 0)
		parts.rightForeArm.CFrame = rfCF
		applyAttachments(rfCF, parts.rightHandAttachments)
	end

	local leftLegCF = baseCF
		* CFrame.new(-0.5, -0.05, 0)
		* CFrame.Angles(-swing * 0.85, 0, 0)
		* CFrame.new(0, -0.82, 0)
	local rightLegCF = baseCF
		* CFrame.new(0.5, -0.05, 0)
		* CFrame.Angles(swing * 0.85, 0, 0)
		* CFrame.new(0, -0.82, 0)
	parts.leftLeg.CFrame = leftLegCF
	parts.rightLeg.CFrame = rightLegCF
	applyAttachments(leftLegCF, parts.leftLegAttachments)
	applyAttachments(rightLegCF, parts.rightLegAttachments)
end

local function updateManekinPose(parts: RigParts, baseCF: CFrame, observed: boolean, swing: number)
	-- Uncanny weeping-angel pose: twisted cant when FrozenObserved vs lunge when WeepingStalk
	local torsoPitch = if observed then math.rad(-7) else math.rad(-22)
	local torsoYaw = if observed then math.rad(16) else 0
	local torsoRoll = if observed then math.rad(-14) else 0
	local torsoCF = baseCF * CFrame.new(0, 1.35, 0) * CFrame.Angles(torsoPitch, torsoYaw, torsoRoll)
	parts.torso.CFrame = torsoCF
	applyAttachments(torsoCF, parts.torsoAttachments)

	local headPitch = if observed then math.rad(12) else math.rad(18)
	local headYaw = if observed then math.rad(-24) else 0
	local headRoll = if observed then math.rad(38) else math.rad(-8)
	local headCF = torsoCF
		* CFrame.new(0, 1.88, -0.08)
		* CFrame.Angles(headPitch, headYaw, headRoll)
	parts.head.CFrame = headCF
	applyAttachments(headCF, parts.headAttachments)

	if parts.leftEye then
		parts.leftEye.CFrame = headCF * CFrame.new(-0.26, 0.1, -0.67)
	end
	if parts.rightEye then
		parts.rightEye.CFrame = headCF * CFrame.new(0.26, 0.1, -0.67)
	end
	if parts.jaw then
		parts.jaw.CFrame = headCF * CFrame.new(0, if observed then -0.28 else -0.34, -0.58)
	end
	if parts.accent then
		parts.accent.CFrame = headCF * CFrame.new(0, 0.78, -0.08)
		parts.accent.Color = if observed
			then Color3.fromRGB(0, 177, 64)
			else Color3.fromRGB(220, 24, 28)
	end
	if parts.light then
		parts.light.Color = if observed
			then Color3.fromRGB(0, 177, 64)
			else Color3.fromRGB(210, 32, 36)
		parts.light.Brightness = if observed then 0.45 else 1.2
	end

	local leftPitch = if observed then math.rad(-18) else math.rad(-86)
	local rightPitch = if observed then math.rad(-6) else math.rad(-86)
	local leftUpperCF = torsoCF
		* CFrame.new(-0.96, 1.05, 0)
		* CFrame.Angles(leftPitch + swing * 0.35, 0, math.rad(9))
		* CFrame.new(0, -0.82, 0)
	local rightUpperCF = torsoCF
		* CFrame.new(0.96, 1.05, 0)
		* CFrame.Angles(rightPitch - swing * 0.35, 0, math.rad(-9))
		* CFrame.new(0, -0.82, 0)
	parts.leftArm.CFrame = leftUpperCF
	parts.rightArm.CFrame = rightUpperCF
	applyAttachments(leftUpperCF, parts.leftUpperArmAttachments)
	applyAttachments(rightUpperCF, parts.rightUpperArmAttachments)

	local elbowBend = if observed then math.rad(-32) else math.rad(-14)
	if parts.leftForeArm then
		local lfCF = leftUpperCF
			* CFrame.new(0, -0.86, 0)
			* CFrame.Angles(elbowBend, 0, 0)
			* CFrame.new(0, -0.82, 0)
		parts.leftForeArm.CFrame = lfCF
		applyAttachments(lfCF, parts.leftHandAttachments)
	end
	if parts.rightForeArm then
		local rfCF = rightUpperCF
			* CFrame.new(0, -0.86, 0)
			* CFrame.Angles(elbowBend, 0, 0)
			* CFrame.new(0, -0.82, 0)
		parts.rightForeArm.CFrame = rfCF
		applyAttachments(rfCF, parts.rightHandAttachments)
	end

	local leftLegCF = baseCF
		* CFrame.new(-0.42, -0.05, 0)
		* CFrame.Angles(-swing * 0.45, 0, 0)
		* CFrame.new(0, -0.68, 0)
	local rightLegCF = baseCF
		* CFrame.new(0.42, -0.05, 0)
		* CFrame.Angles(swing * 0.45, 0, 0)
		* CFrame.new(0, -0.68, 0)
	parts.leftLeg.CFrame = leftLegCF
	parts.rightLeg.CFrame = rightLegCF
	applyAttachments(leftLegCF, parts.leftLegAttachments)
	applyAttachments(rightLegCF, parts.rightLegAttachments)
end

function EntityRigBuilder.ensureRoot(): Folder
	local existing = Workspace:FindFirstChild(Constants.ENTITIES_ROOT_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = Constants.ENTITIES_ROOT_NAME
	folder.Parent = Workspace
	return folder
end

function EntityRigBuilder.getRoot(): Folder?
	local existing = Workspace:FindFirstChild(Constants.ENTITIES_ROOT_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end
	return nil
end

function EntityRigBuilder.getRig(entityId: string): Model?
	local entry = ACTIVE_RIGS[entityId]
	if entry and entry.model and entry.model.Parent ~= nil then
		return entry.model
	end
	return nil
end

function EntityRigBuilder.createRig(
	entityId: string,
	entityType: Types.EntityType,
	position: Vector3
): Model
	local rootFolder = EntityRigBuilder.ensureRoot()

	local old = ACTIVE_RIGS[entityId]
	if old and old.model then
		old.model:Destroy()
	end
	local existingChild = rootFolder:FindFirstChild(entityId)
	if existingChild then
		existingChild:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = entityId
	model:SetAttribute("EntityId", entityId)
	model:SetAttribute("EntityType", entityType)
	model:SetAttribute("State", "Idle")
	model:SetAttribute("IsObserved", false)

	local rigParts = if entityType == Constants.Entities.SangPengujiMalam
		then buildSangPengujiMalam(model)
		else buildManekinPenyiaran(model)

	model.PrimaryPart = rigParts.root
	model.Parent = rootFolder
	ACTIVE_RIGS[entityId] = rigParts

	EntityRigBuilder.updateRigPose(model, entityType, position, 0, "Idle", 0, false)
	return model
end

function EntityRigBuilder.updateRigPose(
	rig: Model,
	entityType: Types.EntityType,
	position: Vector3,
	yawRad: number,
	state: string,
	dt: number,
	isObserved: boolean?
)
	local entityId = rig:GetAttribute("EntityId")
	local parts = if typeof(entityId) == "string" then ACTIVE_RIGS[entityId] else nil
	if not parts then
		return
	end

	local observed = isObserved == true
	rig:SetAttribute("State", state)
	rig:SetAttribute("IsObserved", observed)

	local isHunt = state == "Hunt" or state == "EnragedBlackout"
	local isMoving = state ~= "Idle" and state ~= "FrozenObserved" and not observed

	if isMoving and dt > 0 then
		local animRate = if isHunt then 10.6 else 4.9
		parts.animPhase = (parts.animPhase + dt * animRate) % (math.pi * 2)
	end

	local swing = if isMoving then math.sin(parts.animPhase) * (if isHunt then 0.62 else 0.3) else 0
	local bob = if isMoving then math.abs(math.cos(parts.animPhase)) * 0.16 else 0

	-- Keep feet planted on floor Y=0.0..0.2 while preserving high test Y
	local targetRootY = if entityType == Constants.Entities.SangPengujiMalam then 3.35 else 2.75
	local groundedY = if position.Y >= -1.0 and position.Y <= 10.0 then targetRootY else position.Y
	local baseCF = CFrame.new(position.X, groundedY + bob, position.Z) * CFrame.Angles(0, yawRad, 0)
	parts.root.CFrame = baseCF

	if entityType == Constants.Entities.SangPengujiMalam then
		updateSangPengujiPose(parts, baseCF, state, isHunt, swing)
	else
		updateManekinPose(parts, baseCF, observed, swing)
	end
end

function EntityRigBuilder.destroyAll()
	for entityId, entry in pairs(ACTIVE_RIGS) do
		if entry.model then
			entry.model:Destroy()
		end
		ACTIVE_RIGS[entityId] = nil
	end
	local root = EntityRigBuilder.getRoot()
	if root then
		for _, child in ipairs(root:GetChildren()) do
			if child:IsA("Model") then
				child:Destroy()
			end
		end
	end
end

return EntityRigBuilder
