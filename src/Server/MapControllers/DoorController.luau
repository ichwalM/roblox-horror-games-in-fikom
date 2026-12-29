--!strict
--[[
	DoorController.luau
	Server-side controller for FikomDoor (24 interior doors) and FikomExitShutter (2 B1 exit shutters).
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local MapLayout = require(Shared:WaitForChild("MapLayout"))

export type DoorState = {
	id: string,
	instance: BasePart,
	closedCFrame: CFrame,
	openCFrame: CFrame,
	isOpen: boolean,
	locked: boolean,
	isShutter: boolean,
}

local DoorController = {}

local doorsById: { [string]: DoorState } = {}
local shuttersById: { [string]: DoorState } = {}

local function registerPart(part: Instance, isShutter: boolean)
	if not part:IsA("BasePart") then
		return
	end
	local attrId = part:GetAttribute("Id")
	local id = if typeof(attrId) == "string" and attrId ~= "" then attrId else part.Name
	local closedCF = part.CFrame
	local openCF: CFrame
	if isShutter then
		openCF = closedCF + Vector3.new(0, part.Size.Y - 0.5, 0)
	else
		local hingeOffset = part.Size.X * 0.5
		openCF = closedCF
			* CFrame.new(-hingeOffset, 0, 0)
			* CFrame.Angles(0, math.rad(88), 0)
			* CFrame.new(hingeOffset, 0, 0)
	end
	local state: DoorState = {
		id = id,
		instance = part,
		closedCFrame = closedCF,
		openCFrame = openCF,
		isOpen = part:GetAttribute("IsOpen") == true,
		locked = part:GetAttribute("Locked") == true,
		isShutter = isShutter,
	}
	if isShutter then
		shuttersById[id] = state
	else
		doorsById[id] = state
	end
end

function DoorController.bind(mapRoot: Folder)
	table.clear(doorsById)
	table.clear(shuttersById)

	for _, desc in ipairs(mapRoot:GetDescendants()) do
		if desc:IsA("BasePart") then
			if CollectionService:HasTag(desc, Constants.Tags.FikomDoor) then
				registerPart(desc, false)
			elseif CollectionService:HasTag(desc, Constants.Tags.FikomExitShutter) then
				registerPart(desc, true)
			end
		end
	end

	-- Fallback lookup via MapLayout IDs if tag wasn't yet attached
	for _, spec in ipairs(MapLayout.Doors) do
		if not doorsById[spec.id] then
			local inst = mapRoot:FindFirstChild(spec.id, true)
			if inst and inst:IsA("BasePart") then
				CollectionService:AddTag(inst, Constants.Tags.FikomDoor)
				registerPart(inst, false)
			end
		end
	end
	for _, spec in ipairs(MapLayout.ExitShutters) do
		if not shuttersById[spec.id] then
			local inst = mapRoot:FindFirstChild(spec.id, true)
			if inst and inst:IsA("BasePart") then
				CollectionService:AddTag(inst, Constants.Tags.FikomExitShutter)
				registerPart(inst, true)
			end
		end
	end
end

local function syncDoorPrompt(st: DoorState)
	local prompt = st.instance:FindFirstChild("FikomPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		if st.isShutter then
			prompt.ActionText = if st.isOpen then "Keluar Gedung" else "Pintu Terkunci"
			prompt.Enabled = st.isOpen
		elseif st.locked then
			prompt.ActionText = "Terkunci"
		else
			prompt.ActionText = if st.isOpen then "Tutup Pintu" else "Buka Pintu"
		end
	end
end

function DoorController.toggleDoor(doorId: string, forceOpen: boolean?): boolean
	local st = doorsById[doorId]
	if not st then
		return false
	end
	if st.locked and forceOpen ~= false then
		return false
	end
	local targetOpen = if forceOpen ~= nil then forceOpen else not st.isOpen
	st.isOpen = targetOpen
	st.instance.CFrame = if targetOpen then st.openCFrame else st.closedCFrame
	st.instance.CanCollide = not targetOpen
	st.instance:SetAttribute("IsOpen", targetOpen)
	syncDoorPrompt(st)
	return targetOpen
end

function DoorController.setDoorLocked(doorId: string, locked: boolean)
	local st = doorsById[doorId]
	if not st then
		return
	end
	st.locked = locked
	st.instance:SetAttribute("Locked", locked)
	if locked and st.isOpen then
		st.isOpen = false
		st.instance.CFrame = st.closedCFrame
		st.instance.CanCollide = true
		st.instance:SetAttribute("IsOpen", false)
	end
	syncDoorPrompt(st)
end

function DoorController.isDoorOpen(doorId: string): boolean
	local st = doorsById[doorId]
	return st ~= nil and st.isOpen
end

function DoorController.setExitShuttersOpen(isOpen: boolean)
	for _, st in pairs(shuttersById) do
		st.isOpen = isOpen
		st.instance.CFrame = if isOpen then st.openCFrame else st.closedCFrame
		st.instance.CanCollide = not isOpen
		st.instance:SetAttribute("IsOpen", isOpen)
		syncDoorPrompt(st)
	end
end

function DoorController.areExitShuttersOpen(): boolean
	for _, st in pairs(shuttersById) do
		if st.isOpen then
			return true
		end
	end
	return false
end

function DoorController.reset()
	for _, st in pairs(doorsById) do
		st.isOpen = false
		st.locked = false
		st.instance.CFrame = st.closedCFrame
		st.instance.CanCollide = true
		st.instance:SetAttribute("IsOpen", false)
		st.instance:SetAttribute("Locked", false)
		syncDoorPrompt(st)
	end
	DoorController.setExitShuttersOpen(false)
end

function DoorController.getDoorCount(): number
	local n = 0
	for _ in pairs(doorsById) do
		n += 1
	end
	return n
end

function DoorController.getShutterCount(): number
	local n = 0
	for _ in pairs(shuttersById) do
		n += 1
	end
	return n
end

return DoorController
