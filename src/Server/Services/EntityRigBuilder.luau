--!strict
--[[
	EntityRigBuilder.luau
	Procedural 3D multi-part rig builder & keyframe animator for "MALAM DI GEDUNG FIKOM" (v1.1.0).
	Resolves P0-3 (entities previously had no 3D models in Workspace):
	- Parented under Workspace[Constants.ENTITIES_ROOT_NAME] ("FikomEntities").
	- Builds distinct stylized silhouettes for SangPengujiMalam & ManekinPenyiaran.
	- Uses explicit CFrame transforms per part so animation works identically in Roblox Studio
	  and headless Lune MockRoblox simulations.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

export type RigParts = {
	model: Model,
	root: BasePart,
	torso: BasePart,
	head: BasePart,
	leftArm: BasePart,
	rightArm: BasePart,
	leftLeg: BasePart,
	rightLeg: BasePart,
	leftEye: BasePart?,
	rightEye: BasePart?,
	accent: BasePart?,
	cloak: BasePart?,
	light: PointLight?,
	animPhase: number,
}

local EntityRigBuilder = {}

local ACTIVE_RIGS: { [string]: RigParts } = {}

local function createPart(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	transparency: number?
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
	part.CastShadow = true
	part.Transparency = transparency or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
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

	-- Destroy any stale rig with the same ID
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

	local rigParts: RigParts

	if entityType == Constants.Entities.SangPengujiMalam then
		local root = createPart(
			model,
			"HumanoidRootPart",
			Vector3.new(2.2, 6.2, 1.6),
			Color3.fromRGB(16, 16, 20),
			Enum.Material.SmoothPlastic,
			1.0
		)
		local torso = createPart(
			model,
			"Torso",
			Vector3.new(2.4, 3.2, 1.4),
			Color3.fromRGB(22, 20, 28),
			Enum.Material.Fabric
		)
		local cloak = createPart(
			model,
			"TogaCloak",
			Vector3.new(2.9, 4.4, 1.8),
			Color3.fromRGB(14, 12, 18),
			Enum.Material.Fabric
		)
		local head = createPart(
			model,
			"Head",
			Vector3.new(1.5, 1.85, 1.5),
			Color3.fromRGB(16, 12, 16),
			Enum.Material.Slate
		)
		local leftEye = createPart(
			model,
			"LeftEye",
			Vector3.new(0.28, 0.16, 0.16),
			Color3.fromRGB(255, 42, 42),
			Enum.Material.Neon
		)
		local rightEye = createPart(
			model,
			"RightEye",
			Vector3.new(0.28, 0.16, 0.16),
			Color3.fromRGB(255, 42, 42),
			Enum.Material.Neon
		)
		local accent = createPart(
			model,
			"ProjectorLantern",
			Vector3.new(0.65, 0.65, 0.5),
			Color3.fromRGB(190, 26, 26),
			Enum.Material.Neon
		)
		local light = Instance.new("PointLight")
		light.Name = "LanternGlow"
		light.Color = Color3.fromRGB(210, 32, 28)
		light.Brightness = 1.45
		light.Range = 18
		light.Shadows = false
		light.Parent = accent

		local leftArm = createPart(
			model,
			"LeftArm",
			Vector3.new(0.75, 3.0, 0.75),
			Color3.fromRGB(20, 18, 24),
			Enum.Material.Fabric
		)
		local rightArm = createPart(
			model,
			"RightArm",
			Vector3.new(0.75, 3.0, 0.75),
			Color3.fromRGB(20, 18, 24),
			Enum.Material.Fabric
		)
		local leftLeg = createPart(
			model,
			"LeftLeg",
			Vector3.new(0.85, 2.8, 0.85),
			Color3.fromRGB(14, 14, 18),
			Enum.Material.Fabric
		)
		local rightLeg = createPart(
			model,
			"RightLeg",
			Vector3.new(0.85, 2.8, 0.85),
			Color3.fromRGB(14, 14, 18),
			Enum.Material.Fabric
		)

		rigParts = {
			model = model,
			root = root,
			torso = torso,
			head = head,
			leftArm = leftArm,
			rightArm = rightArm,
			leftLeg = leftLeg,
			rightLeg = rightLeg,
			leftEye = leftEye,
			rightEye = rightEye,
			accent = accent,
			cloak = cloak,
			light = light,
			animPhase = 0,
		}
	else
		-- ManekinPenyiaran (Studio Broadcast Weeping-Angel Mannequin)
		local root = createPart(
			model,
			"HumanoidRootPart",
			Vector3.new(1.8, 5.6, 1.2),
			Color3.fromRGB(210, 206, 196),
			Enum.Material.SmoothPlastic,
			1.0
		)
		local torso = createPart(
			model,
			"Torso",
			Vector3.new(1.9, 2.5, 1.0),
			Color3.fromRGB(214, 208, 198),
			Enum.Material.SmoothPlastic
		)
		local head = createPart(
			model,
			"Head",
			Vector3.new(1.15, 1.35, 1.15),
			Color3.fromRGB(216, 210, 198),
			Enum.Material.SmoothPlastic
		)
		local leftEye = createPart(
			model,
			"LeftEye",
			Vector3.new(0.24, 0.28, 0.14),
			Color3.fromRGB(12, 8, 10),
			Enum.Material.SmoothPlastic
		)
		local rightEye = createPart(
			model,
			"RightEye",
			Vector3.new(0.24, 0.28, 0.14),
			Color3.fromRGB(12, 8, 10),
			Enum.Material.SmoothPlastic
		)
		local accent = createPart(
			model,
			"TallyLight",
			Vector3.new(0.45, 0.25, 0.35),
			Color3.fromRGB(190, 28, 28),
			Enum.Material.Neon
		)
		local light = Instance.new("PointLight")
		light.Name = "TallyGlow"
		light.Color = Color3.fromRGB(220, 42, 42)
		light.Brightness = 0.9
		light.Range = 10
		light.Shadows = false
		light.Parent = accent

		local leftArm = createPart(
			model,
			"LeftArm",
			Vector3.new(0.55, 2.3, 0.55),
			Color3.fromRGB(196, 192, 184),
			Enum.Material.SmoothPlastic
		)
		local rightArm = createPart(
			model,
			"RightArm",
			Vector3.new(0.55, 2.3, 0.55),
			Color3.fromRGB(196, 192, 184),
			Enum.Material.SmoothPlastic
		)
		local leftLeg = createPart(
			model,
			"LeftLeg",
			Vector3.new(0.6, 2.5, 0.6),
			Color3.fromRGB(190, 186, 178),
			Enum.Material.SmoothPlastic
		)
		local rightLeg = createPart(
			model,
			"RightLeg",
			Vector3.new(0.6, 2.5, 0.6),
			Color3.fromRGB(190, 186, 178),
			Enum.Material.SmoothPlastic
		)

		rigParts = {
			model = model,
			root = root,
			torso = torso,
			head = head,
			leftArm = leftArm,
			rightArm = rightArm,
			leftLeg = leftLeg,
			rightLeg = rightLeg,
			leftEye = leftEye,
			rightEye = rightEye,
			accent = accent,
			cloak = nil,
			light = light,
			animPhase = 0,
		}
	end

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
		local animRate = if isHunt then 9.5 else 5.2
		parts.animPhase = (parts.animPhase + dt * animRate) % (math.pi * 2)
	end

	local swing = if isMoving then math.sin(parts.animPhase) * (if isHunt then 0.55 else 0.3) else 0
	local bob = if isMoving then math.abs(math.cos(parts.animPhase)) * 0.16 else 0

	local groundedY = if position.Y >= -1.0 and position.Y < 2.65 then 2.65 else position.Y
	local baseCF = CFrame.new(position.X, groundedY + bob, position.Z) * CFrame.Angles(0, yawRad, 0)
	parts.root.CFrame = baseCF

	if entityType == Constants.Entities.SangPengujiMalam then
		local lean = if isHunt then math.rad(-12) else math.rad(-4)
		parts.torso.CFrame = baseCF * CFrame.new(0, 1.35, 0) * CFrame.Angles(lean, 0, 0)
		if parts.cloak then
			parts.cloak.CFrame = baseCF
				* CFrame.new(0, 0.35, 0.18)
				* CFrame.Angles(lean * 0.6, 0, 0)
		end
		local headTwitch = math.sin(parts.animPhase * 3.7) * math.rad(11)
		local headCF = baseCF
			* CFrame.new(0, 3.85, -0.15)
			* CFrame.Angles(lean * 0.5, 0, headTwitch)
		parts.head.CFrame = headCF
		if parts.leftEye then
			parts.leftEye.CFrame = headCF * CFrame.new(-0.34, 0.14, -0.76)
		end
		if parts.rightEye then
			parts.rightEye.CFrame = headCF * CFrame.new(0.34, 0.14, -0.76)
		end
		if parts.accent then
			parts.accent.CFrame = headCF * CFrame.new(0, -0.35, -0.78)
		end
		if parts.light then
			if state == "EnragedBlackout" then
				parts.light.Color = Color3.fromRGB(255, 24, 24)
				parts.light.Brightness = 3.2
				parts.light.Range = 28
			elseif isHunt then
				parts.light.Color = Color3.fromRGB(255, 58, 28)
				parts.light.Brightness = 2.4
				parts.light.Range = 22
			else
				parts.light.Color = Color3.fromRGB(235, 118, 48)
				parts.light.Brightness = 1.4
				parts.light.Range = 16
			end
		end
		parts.leftArm.CFrame = baseCF
			* CFrame.new(-1.55, 1.85, 0)
			* CFrame.Angles(swing + (if isHunt then math.rad(-35) else 0), 0, math.rad(6))
			* CFrame.new(0, -1.0, 0)
		parts.rightArm.CFrame = baseCF
			* CFrame.new(1.55, 1.85, 0)
			* CFrame.Angles(-swing + (if isHunt then math.rad(-35) else 0), 0, math.rad(-6))
			* CFrame.new(0, -1.0, 0)
		parts.leftLeg.CFrame = baseCF
			* CFrame.new(-0.55, -0.25, 0)
			* CFrame.Angles(-swing * 0.9, 0, 0)
			* CFrame.new(0, -1.1, 0)
		parts.rightLeg.CFrame = baseCF
			* CFrame.new(0.55, -0.25, 0)
			* CFrame.Angles(swing * 0.9, 0, 0)
			* CFrame.new(0, -1.1, 0)
	else
		-- ManekinPenyiaran pose: eerie stiff mannequin reach when unobserved, rigid freeze when observed
		local armPitch = if observed then math.rad(-18) else math.rad(-75)
		local headTilt = if observed then math.rad(14) else math.rad(-8)
		parts.torso.CFrame = baseCF * CFrame.new(0, 1.05, 0)
		local headCF = baseCF * CFrame.new(0, 2.95, 0) * CFrame.Angles(0, 0, headTilt)
		parts.head.CFrame = headCF
		if parts.leftEye then
			parts.leftEye.CFrame = headCF * CFrame.new(-0.26, 0.12, -0.58)
		end
		if parts.rightEye then
			parts.rightEye.CFrame = headCF * CFrame.new(0.26, 0.12, -0.58)
		end
		if parts.accent then
			parts.accent.CFrame = baseCF * CFrame.new(0, 3.65, -0.25)
			parts.accent.Color = if observed
				then Color3.fromRGB(0, 177, 64)
				else Color3.fromRGB(220, 28, 28)
		end
		if parts.light then
			parts.light.Color = if observed
				then Color3.fromRGB(0, 177, 64)
				else Color3.fromRGB(235, 36, 36)
			parts.light.Brightness = if observed then 0.6 else 1.4
		end
		parts.leftArm.CFrame = baseCF
			* CFrame.new(-1.25, 2.0, 0)
			* CFrame.Angles(armPitch + swing * 0.4, 0, math.rad(10))
			* CFrame.new(0, -0.95, 0)
		parts.rightArm.CFrame = baseCF
			* CFrame.new(1.25, 2.0, 0)
			* CFrame.Angles(armPitch - swing * 0.4, 0, math.rad(-10))
			* CFrame.new(0, -0.95, 0)
		parts.leftLeg.CFrame = baseCF
			* CFrame.new(-0.48, -0.15, 0)
			* CFrame.Angles(-swing * 0.5, 0, 0)
			* CFrame.new(0, -1.05, 0)
		parts.rightLeg.CFrame = baseCF
			* CFrame.new(0.48, -0.15, 0)
			* CFrame.Angles(swing * 0.5, 0, 0)
			* CFrame.new(0, -1.05, 0)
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
