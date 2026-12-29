--!strict
--[[
	EntityRigBuilder.luau
	v1.3.2 High-Detail Anatomically Uncanny 3D Horror Rig Builder & Keyframe Animator
	for "MALAM DI GEDUNG FIKOM" (FIKOM UMI Makassar).
	- Uses organic Part shapes (Ball cranium/sockets, Cylinder limbs/ribs/claws) + tattered layered
	  robes, long hanging hair strands, black shadow smoke ParticleEmitters, & erratic neck-crack twitches.
	- Parented under Workspace[Constants.ENTITIES_ROOT_NAME] ("FikomEntities").
	- Explicit CFrame transforms per part so animation works identically in Roblox Studio
	  and headless Lune MockRoblox simulations.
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
	leftHandAttachments: { SubAttachment },
	rightHandAttachments: { SubAttachment },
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
		emitter.Lifetime = NumberRange.new(0.8, 1.8)
		emitter.Speed = NumberRange.new(0.6, 2.2)
		emitter.SpreadAngle = Vector2.new(35, 35)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.7),
			NumberSequenceKeypoint.new(0.5, 1.8),
			NumberSequenceKeypoint.new(1, 2.6),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.6, 0.78),
			NumberSequenceKeypoint.new(1, 1.0),
		})
		emitter.Parent = host
	end)
end

local function addSub(list: { SubAttachment }, part: BasePart, localCF: CFrame)
	table.insert(list, { part = part, localCF = localCF })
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

	local headAtt: { SubAttachment } = {}
	local torsoAtt: { SubAttachment } = {}
	local leftHandAtt: { SubAttachment } = {}
	local rightHandAtt: { SubAttachment } = {}

	local rigParts: RigParts

	if entityType == Constants.Entities.SangPengujiMalam then
		-- "Sang Penguji Malam": Towering ~8.2-stud gaunt skeletal lecturer draped in tattered shadow shroud
		local root = createPart(
			model,
			"HumanoidRootPart",
			Vector3.new(2.2, 7.6, 1.6),
			Color3.fromRGB(10, 10, 14),
			Enum.Material.SmoothPlastic,
			1.0,
			nil,
			false
		)
		local torso = createPart(
			model,
			"Torso",
			Vector3.new(1.8, 3.3, 1.05),
			Color3.fromRGB(14, 12, 16),
			Enum.Material.Fabric
		)
		local cloak = createPart(
			model,
			"TogaCloak",
			Vector3.new(2.6, 4.9, 1.55),
			Color3.fromRGB(10, 9, 13),
			Enum.Material.Fabric
		)
		attachShadowSmoke(cloak, 12, Color3.fromRGB(8, 6, 12))

		-- Tattered academic robe hem strips + exposed pale bone ribcage + hunched shoulder mantle
		for ri = 1, 4 do
			local rib = createPart(
				model,
				"Rib_" .. tostring(ri),
				Vector3.new(1.75 - ri * 0.12, 0.16, 0.95),
				Color3.fromRGB(132, 124, 114),
				Enum.Material.Slate,
				0,
				nil,
				false
			)
			addSub(torsoAtt, rib, CFrame.new(0, 0.95 - ri * 0.42, -0.22))
		end
		local spine = createPart(
			model,
			"SpineColumn",
			Vector3.new(0.42, 3.6, 0.42),
			Color3.fromRGB(118, 110, 102),
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(torsoAtt, spine, CFrame.new(0, 0.15, 0.56))
		local shoulderMantle = createPart(
			model,
			"ShoulderMantle",
			Vector3.new(3.1, 0.65, 1.55),
			Color3.fromRGB(16, 14, 20),
			Enum.Material.Fabric
		)
		addSub(torsoAtt, shoulderMantle, CFrame.new(0, 1.55, 0.05))
		for ti = -2, 2 do
			local tatter = createPart(
				model,
				"RobeTatter_" .. tostring(ti + 3),
				Vector3.new(0.45, 2.2 + math.abs(ti) * 0.35, 0.25),
				Color3.fromRGB(9, 8, 12),
				Enum.Material.Fabric,
				0.12,
				nil,
				false
			)
			addSub(
				torsoAtt,
				tatter,
				CFrame.new(ti * 0.52, -2.55, 0.48) * CFrame.Angles(math.rad(6), 0, math.rad(ti * 4))
			)
		end

		-- Sculpted gaunt ash-pale cranium (Ball) + cheekbones + brow + hollow black eye sockets + drooping void jaw
		local head = createPart(
			model,
			"Head",
			Vector3.new(1.42, 1.72, 1.48),
			Color3.fromRGB(122, 114, 108),
			Enum.Material.Slate,
			0,
			Enum.PartType.Ball
		)
		local neck = createPart(
			model,
			"NeckStalk",
			Vector3.new(0.42, 0.95, 0.42),
			Color3.fromRGB(48, 42, 44),
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(headAtt, neck, CFrame.new(0, -0.95, 0.1))
		local brow = createPart(
			model,
			"BrowRidge",
			Vector3.new(1.18, 0.24, 0.55),
			Color3.fromRGB(94, 86, 82),
			Enum.Material.Slate,
			0,
			nil,
			false
		)
		addSub(headAtt, brow, CFrame.new(0, 0.34, -0.58))
		local socketL = createPart(
			model,
			"SocketL",
			Vector3.new(0.44, 0.52, 0.38),
			Color3.fromRGB(3, 1, 4),
			Enum.Material.SmoothPlastic,
			0,
			Enum.PartType.Ball,
			false
		)
		local socketR = createPart(
			model,
			"SocketR",
			Vector3.new(0.44, 0.52, 0.38),
			Color3.fromRGB(3, 1, 4),
			Enum.Material.SmoothPlastic,
			0,
			Enum.PartType.Ball,
			false
		)
		addSub(headAtt, socketL, CFrame.new(-0.32, 0.1, -0.62))
		addSub(headAtt, socketR, CFrame.new(0.32, 0.1, -0.62))

		local leftEye = createPart(
			model,
			"LeftEye",
			Vector3.new(0.12, 0.16, 0.12),
			Color3.fromRGB(255, 42, 42),
			Enum.Material.Neon,
			0,
			Enum.PartType.Ball,
			false
		)
		local rightEye = createPart(
			model,
			"RightEye",
			Vector3.new(0.12, 0.16, 0.12),
			Color3.fromRGB(255, 42, 42),
			Enum.Material.Neon,
			0,
			Enum.PartType.Ball,
			false
		)
		local jaw = createPart(
			model,
			"DroopingJaw",
			Vector3.new(0.84, 0.92, 0.72),
			Color3.fromRGB(6, 2, 4),
			Enum.Material.SmoothPlastic,
			0,
			nil,
			false
		)
		local hoodBack = createPart(
			model,
			"TatteredHood",
			Vector3.new(1.75, 1.95, 1.15),
			Color3.fromRGB(11, 10, 14),
			Enum.Material.Fabric,
			0,
			nil,
			false
		)
		addSub(headAtt, hoodBack, CFrame.new(0, 0.15, 0.35))

		local accent = createPart(
			model,
			"ProjectorLantern",
			Vector3.new(0.36, 0.36, 0.36),
			Color3.fromRGB(185, 22, 26),
			Enum.Material.Neon,
			0.35,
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

		-- Elongated gaunt arms (upper + forearm) + 3 spindly clawed fingers per hand!
		local leftArm = createPart(
			model,
			"LeftArm",
			Vector3.new(0.42, 2.2, 0.42),
			Color3.fromRGB(16, 14, 20),
			Enum.Material.Fabric
		)
		local rightArm = createPart(
			model,
			"RightArm",
			Vector3.new(0.42, 2.2, 0.42),
			Color3.fromRGB(16, 14, 20),
			Enum.Material.Fabric
		)
		local leftForeArm = createPart(
			model,
			"LeftForeArm",
			Vector3.new(0.32, 2.1, 0.32),
			Color3.fromRGB(92, 84, 80),
			Enum.Material.Slate
		)
		local rightForeArm = createPart(
			model,
			"RightForeArm",
			Vector3.new(0.32, 2.1, 0.32),
			Color3.fromRGB(92, 84, 80),
			Enum.Material.Slate
		)
		for ci = -1, 1 do
			local clawL = createPart(
				model,
				"ClawL_" .. tostring(ci + 2),
				Vector3.new(0.08, 0.85, 0.08),
				Color3.fromRGB(32, 24, 24),
				Enum.Material.Slate,
				0,
				nil,
				false
			)
			addSub(
				leftHandAtt,
				clawL,
				CFrame.new(ci * 0.13, -1.35, -0.1)
					* CFrame.Angles(math.rad(-22), 0, math.rad(ci * 12))
			)
			local clawR = createPart(
				model,
				"ClawR_" .. tostring(ci + 2),
				Vector3.new(0.08, 0.85, 0.08),
				Color3.fromRGB(32, 24, 24),
				Enum.Material.Slate,
				0,
				nil,
				false
			)
			addSub(
				rightHandAtt,
				clawR,
				CFrame.new(ci * 0.13, -1.35, -0.1)
					* CFrame.Angles(math.rad(-22), 0, math.rad(ci * 12))
			)
		end

		local leftLeg = createPart(
			model,
			"LeftLeg",
			Vector3.new(0.55, 3.2, 0.55),
			Color3.fromRGB(10, 9, 13),
			Enum.Material.Fabric
		)
		local rightLeg = createPart(
			model,
			"RightLeg",
			Vector3.new(0.55, 3.2, 0.55),
			Color3.fromRGB(10, 9, 13),
			Enum.Material.Fabric
		)

		rigParts = {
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
			leftHandAttachments = leftHandAtt,
			rightHandAttachments = rightHandAtt,
			animPhase = 0,
			twitchSeed = 1.7,
		}
	else
		-- "ManekinPenyiaran / Sosok Lorong FIKOM": Uncanny Indonesian Campus Apparition
		-- Cracked pale porcelain visage, long disheveled black hair curtains, torn dark-emerald almamater!
		local root = createPart(
			model,
			"HumanoidRootPart",
			Vector3.new(1.8, 6.2, 1.2),
			Color3.fromRGB(18, 20, 18),
			Enum.Material.SmoothPlastic,
			1.0,
			nil,
			false
		)
		local torso = createPart(
			model,
			"Torso",
			Vector3.new(1.6, 2.7, 0.9),
			Color3.fromRGB(12, 34, 24), -- Torn dark-emerald FIKOM almamater
			Enum.Material.Fabric
		)
		local skirt = createPart(
			model,
			"TornShroud",
			Vector3.new(1.9, 3.2, 1.15),
			Color3.fromRGB(16, 18, 20),
			Enum.Material.Fabric
		)
		addSub(torsoAtt, skirt, CFrame.new(0, -1.75, 0.04))
		attachShadowSmoke(torso, 7, Color3.fromRGB(12, 14, 16))

		-- Organic pale cracked head (Ball) + hollow dark eye sockets + long hanging black hair strands
		local head = createPart(
			model,
			"Head",
			Vector3.new(1.22, 1.46, 1.24),
			Color3.fromRGB(186, 180, 172),
			Enum.Material.Slate,
			0,
			Enum.PartType.Ball
		)
		local socketL = createPart(
			model,
			"SocketL",
			Vector3.new(0.36, 0.44, 0.3),
			Color3.fromRGB(3, 2, 4),
			Enum.Material.SmoothPlastic,
			0,
			Enum.PartType.Ball,
			false
		)
		local socketR = createPart(
			model,
			"SocketR",
			Vector3.new(0.36, 0.44, 0.3),
			Color3.fromRGB(3, 2, 4),
			Enum.Material.SmoothPlastic,
			0,
			Enum.PartType.Ball,
			false
		)
		addSub(headAtt, socketL, CFrame.new(-0.26, 0.08, -0.52))
		addSub(headAtt, socketR, CFrame.new(0.26, 0.08, -0.52))

		local leftEye = createPart(
			model,
			"LeftEye",
			Vector3.new(0.09, 0.09, 0.09),
			Color3.fromRGB(240, 245, 255),
			Enum.Material.Neon,
			0,
			Enum.PartType.Ball,
			false
		)
		local rightEye = createPart(
			model,
			"RightEye",
			Vector3.new(0.09, 0.09, 0.09),
			Color3.fromRGB(240, 245, 255),
			Enum.Material.Neon,
			0,
			Enum.PartType.Ball,
			false
		)
		local jaw = createPart(
			model,
			"HollowMouth",
			Vector3.new(0.56, 0.64, 0.42),
			Color3.fromRGB(6, 2, 4),
			Enum.Material.SmoothPlastic,
			0,
			Enum.PartType.Ball,
			false
		)
		-- 6 Long wet disheveled pitch-black hair curtains framing face & draping down back
		local hairSpecs = {
			{ x = 0, y = 0.25, z = 0.46, w = 1.48, h = 2.85, d = 0.36 },
			{ x = -0.62, y = -0.35, z = 0.05, w = 0.28, h = 2.6, d = 0.72 },
			{ x = 0.62, y = -0.35, z = 0.05, w = 0.28, h = 2.6, d = 0.72 },
			{ x = -0.44, y = -0.15, z = -0.42, w = 0.2, h = 2.1, d = 0.16 },
			{ x = 0.46, y = -0.25, z = -0.4, w = 0.18, h = 2.25, d = 0.16 },
			{ x = 0, y = 0.66, z = 0.04, w = 1.32, h = 0.32, d = 1.28 },
		}
		for hi, hs in ipairs(hairSpecs) do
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
			Vector3.new(0.28, 0.22, 0.22),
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

		local leftArm = createPart(
			model,
			"LeftArm",
			Vector3.new(0.36, 1.9, 0.36),
			Color3.fromRGB(14, 34, 24),
			Enum.Material.Fabric
		)
		local rightArm = createPart(
			model,
			"RightArm",
			Vector3.new(0.36, 1.9, 0.36),
			Color3.fromRGB(14, 34, 24),
			Enum.Material.Fabric
		)
		local leftForeArm = createPart(
			model,
			"LeftForeArm",
			Vector3.new(0.28, 1.85, 0.28),
			Color3.fromRGB(174, 168, 160),
			Enum.Material.Slate
		)
		local rightForeArm = createPart(
			model,
			"RightForeArm",
			Vector3.new(0.28, 1.85, 0.28),
			Color3.fromRGB(174, 168, 160),
			Enum.Material.Slate
		)
		for ci = -1, 1 do
			local clawL = createPart(
				model,
				"FingerL_" .. tostring(ci + 2),
				Vector3.new(0.06, 0.65, 0.06),
				Color3.fromRGB(142, 134, 128),
				Enum.Material.Slate,
				0,
				nil,
				false
			)
			addSub(leftHandAtt, clawL, CFrame.new(ci * 0.1, -1.15, -0.06))
			local clawR = createPart(
				model,
				"FingerR_" .. tostring(ci + 2),
				Vector3.new(0.06, 0.65, 0.06),
				Color3.fromRGB(142, 134, 128),
				Enum.Material.Slate,
				0,
				nil,
				false
			)
			addSub(rightHandAtt, clawR, CFrame.new(ci * 0.1, -1.15, -0.06))
		end

		local leftLeg = createPart(
			model,
			"LeftLeg",
			Vector3.new(0.45, 2.7, 0.45),
			Color3.fromRGB(14, 14, 16),
			Enum.Material.Fabric
		)
		local rightLeg = createPart(
			model,
			"RightLeg",
			Vector3.new(0.45, 2.7, 0.45),
			Color3.fromRGB(14, 14, 16),
			Enum.Material.Fabric
		)

		rigParts = {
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
			leftHandAttachments = leftHandAtt,
			rightHandAttachments = rightHandAtt,
			animPhase = 0,
			twitchSeed = 3.1,
		}
	end

	model.PrimaryPart = rigParts.root
	model.Parent = rootFolder
	ACTIVE_RIGS[entityId] = rigParts

	EntityRigBuilder.updateRigPose(model, entityType, position, 0, "Idle", 0, false)
	return model
end

local function applyAttachments(parentCF: CFrame, list: { SubAttachment })
	for _, sub in ipairs(list) do
		sub.part.CFrame = parentCF * sub.localCF
	end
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
		local animRate = if isHunt then 10.2 else 4.8
		parts.animPhase = (parts.animPhase + dt * animRate) % (math.pi * 2)
	end

	local swing = if isMoving then math.sin(parts.animPhase) * (if isHunt then 0.6 else 0.28) else 0
	local bob = if isMoving then math.abs(math.cos(parts.animPhase)) * 0.18 else 0

	-- Grounded floor height (keeps feet cleanly planted on floor Y=0.2)
	local groundedY = if position.Y >= -1.0 and position.Y < 2.95 then 2.95 else position.Y
	local baseCF = CFrame.new(position.X, groundedY + bob, position.Z) * CFrame.Angles(0, yawRad, 0)
	parts.root.CFrame = baseCF

	if entityType == Constants.Entities.SangPengujiMalam then
		local hunch = if isHunt then math.rad(-22) else math.rad(-14)
		local torsoCF = baseCF * CFrame.new(0, 1.95, 0) * CFrame.Angles(hunch, 0, 0)
		parts.torso.CFrame = torsoCF
		applyAttachments(torsoCF, parts.torsoAttachments)

		if parts.cloak then
			parts.cloak.CFrame = baseCF
				* CFrame.new(0, 0.75, 0.22)
				* CFrame.Angles(hunch * 0.55, 0, 0)
		end

		-- Uncanny erratic neck-crack head twitch
		local twitchPulse = math.sin(parts.animPhase * 4.3 + parts.twitchSeed)
		local headRoll = if math.abs(twitchPulse) > 0.82
			then math.rad(26 * (if twitchPulse > 0 then 1 else -1))
			else math.rad(6 * twitchPulse)
		local headCF = torsoCF
			* CFrame.new(0, 2.45, -0.35)
			* CFrame.Angles(math.rad(10), 0, headRoll)
		parts.head.CFrame = headCF
		applyAttachments(headCF, parts.headAttachments)

		if parts.leftEye then
			parts.leftEye.CFrame = headCF * CFrame.new(-0.32, 0.1, -0.78)
		end
		if parts.rightEye then
			parts.rightEye.CFrame = headCF * CFrame.new(0.32, 0.1, -0.78)
		end
		if parts.jaw then
			local jawDrop = if isHunt then -0.68 else -0.48
			parts.jaw.CFrame = headCF * CFrame.new(0, jawDrop, -0.42)
		end
		if parts.accent then
			parts.accent.CFrame = headCF * CFrame.new(0, -0.45, -0.65)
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

		local armReach = if isHunt then math.rad(-58) else math.rad(-18)
		local leftUpperCF = torsoCF
			* CFrame.new(-1.35, 1.35, 0)
			* CFrame.Angles(armReach + swing, 0, math.rad(10))
			* CFrame.new(0, -1.0, 0)
		local rightUpperCF = torsoCF
			* CFrame.new(1.35, 1.35, 0)
			* CFrame.Angles(armReach - swing, 0, math.rad(-10))
			* CFrame.new(0, -1.0, 0)
		parts.leftArm.CFrame = leftUpperCF
		parts.rightArm.CFrame = rightUpperCF

		if parts.leftForeArm then
			local lfCF = leftUpperCF
				* CFrame.new(0, -1.05, 0)
				* CFrame.Angles(math.rad(-28), 0, math.rad(-6))
				* CFrame.new(0, -0.95, 0)
			parts.leftForeArm.CFrame = lfCF
			applyAttachments(lfCF, parts.leftHandAttachments)
		end
		if parts.rightForeArm then
			local rfCF = rightUpperCF
				* CFrame.new(0, -1.05, 0)
				* CFrame.Angles(math.rad(-28), 0, math.rad(6))
				* CFrame.new(0, -0.95, 0)
			parts.rightForeArm.CFrame = rfCF
			applyAttachments(rfCF, parts.rightHandAttachments)
		end

		parts.leftLeg.CFrame = baseCF
			* CFrame.new(-0.52, -0.05, 0)
			* CFrame.Angles(-swing * 0.85, 0, 0)
			* CFrame.new(0, -1.35, 0)
		parts.rightLeg.CFrame = baseCF
			* CFrame.new(0.52, -0.05, 0)
			* CFrame.Angles(swing * 0.85, 0, 0)
			* CFrame.new(0, -1.35, 0)
	else
		-- Sosok Lorong / ManekinPenyiaran: broken-neck frozen stare vs violent claw reach!
		local armPitch = if observed then math.rad(-12) else math.rad(-82)
		local headTilt = if observed then math.rad(34) else math.rad(-18)
		local torsoCF = baseCF * CFrame.new(0, 1.3, 0) * CFrame.Angles(math.rad(-6), 0, 0)
		parts.torso.CFrame = torsoCF
		applyAttachments(torsoCF, parts.torsoAttachments)

		local headCF = torsoCF * CFrame.new(0, 2.0, -0.08) * CFrame.Angles(0, 0, headTilt)
		parts.head.CFrame = headCF
		applyAttachments(headCF, parts.headAttachments)

		if parts.leftEye then
			parts.leftEye.CFrame = headCF * CFrame.new(-0.26, 0.08, -0.66)
		end
		if parts.rightEye then
			parts.rightEye.CFrame = headCF * CFrame.new(0.26, 0.08, -0.66)
		end
		if parts.jaw then
			parts.jaw.CFrame = headCF * CFrame.new(0, if observed then -0.34 else -0.46, -0.45)
		end
		if parts.accent then
			parts.accent.CFrame = headCF * CFrame.new(0, 0.82, -0.1)
			parts.accent.Color = if observed
				then Color3.fromRGB(0, 177, 64)
				else Color3.fromRGB(220, 24, 28)
		end
		if parts.light then
			parts.light.Color = if observed
				then Color3.fromRGB(0, 177, 64)
				else Color3.fromRGB(210, 32, 36)
			parts.light.Brightness = if observed then 0.45 else 1.15
		end

		local leftUpperCF = torsoCF
			* CFrame.new(-1.05, 1.05, 0)
			* CFrame.Angles(armPitch + swing * 0.35, 0, math.rad(8))
			* CFrame.new(0, -0.85, 0)
		local rightUpperCF = torsoCF
			* CFrame.new(1.05, 1.05, 0)
			* CFrame.Angles(armPitch - swing * 0.35, 0, math.rad(-8))
			* CFrame.new(0, -0.85, 0)
		parts.leftArm.CFrame = leftUpperCF
		parts.rightArm.CFrame = rightUpperCF

		if parts.leftForeArm then
			local lfCF = leftUpperCF
				* CFrame.new(0, -0.9, 0)
				* CFrame.Angles(math.rad(-18), 0, 0)
				* CFrame.new(0, -0.85, 0)
			parts.leftForeArm.CFrame = lfCF
			applyAttachments(lfCF, parts.leftHandAttachments)
		end
		if parts.rightForeArm then
			local rfCF = rightUpperCF
				* CFrame.new(0, -0.9, 0)
				* CFrame.Angles(math.rad(-18), 0, 0)
				* CFrame.new(0, -0.85, 0)
			parts.rightForeArm.CFrame = rfCF
			applyAttachments(rfCF, parts.rightHandAttachments)
		end

		parts.leftLeg.CFrame = baseCF
			* CFrame.new(-0.42, -0.15, 0)
			* CFrame.Angles(-swing * 0.45, 0, 0)
			* CFrame.new(0, -1.2, 0)
		parts.rightLeg.CFrame = baseCF
			* CFrame.new(0.42, -0.15, 0)
			* CFrame.Angles(swing * 0.45, 0, 0)
			* CFrame.new(0, -1.2, 0)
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
