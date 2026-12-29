--!strict
--[[
	LockerHidingController.luau
	Strict single-occupant hiding locker (28) and under-desk (12) manager for 20-player lobbies.
	Guarantees zero double-occupancy race conditions across concurrent player requests.
]]

local CollectionService = game:GetService("CollectionService")

local Constants = require(game:GetService("ReplicatedStorage").Shared.Constants)
local MapLayout = require(game:GetService("ReplicatedStorage").Shared.MapLayout)

export type HidingSpot = {
	id: string,
	kind: "Locker" | "UnderDesk",
	instance: BasePart,
	insidePosition: Vector3,
	exitPosition: Vector3,
	occupantUserId: number?,
}

local LockerHidingController = {}

local spotsById: { [string]: HidingSpot } = {}
local userToSpotId: { [number]: string } = {}

local function registerSpot(part: Instance, kind: "Locker" | "UnderDesk")
	if not part:IsA("BasePart") then
		return
	end
	local attrId = part:GetAttribute("Id")
	local id = if typeof(attrId) == "string" and attrId ~= "" then attrId else part.Name
	local basePos = part.Position
	local look = part.CFrame.LookVector
	local exitOffset = Vector3.new(look.X, 0, look.Z)
	if exitOffset.Magnitude < 0.01 then
		exitOffset = Vector3.new(0, 0, 1)
	else
		exitOffset = exitOffset.Unit
	end
	local insidePos = if kind == "Locker"
		then Vector3.new(basePos.X, basePos.Y - 0.5, basePos.Z)
		else Vector3.new(basePos.X, basePos.Y - 1.2, basePos.Z)
	local exitPos = basePos + exitOffset * Constants.HIDING_EXIT_OFFSET_STUDS

	part:SetAttribute("OccupantUserId", 0)
	spotsById[id] = {
		id = id,
		kind = kind,
		instance = part,
		insidePosition = insidePos,
		exitPosition = exitPos,
		occupantUserId = nil,
	}
end

function LockerHidingController.bind(mapRoot: Folder)
	table.clear(spotsById)
	table.clear(userToSpotId)

	for _, desc in ipairs(mapRoot:GetDescendants()) do
		if desc:IsA("BasePart") then
			if CollectionService:HasTag(desc, Constants.Tags.FikomLocker) then
				registerSpot(desc, "Locker")
			elseif CollectionService:HasTag(desc, Constants.Tags.FikomUnderDesk) then
				registerSpot(desc, "UnderDesk")
			end
		end
	end

	-- Fallback bind by MapLayout IDs
	for _, spec in ipairs(MapLayout.Lockers) do
		if not spotsById[spec.id] then
			local inst = mapRoot:FindFirstChild(spec.id, true)
			if inst and inst:IsA("BasePart") then
				CollectionService:AddTag(inst, Constants.Tags.FikomLocker)
				registerSpot(inst, "Locker")
			end
		end
	end
	for _, spec in ipairs(MapLayout.UnderDesks) do
		if not spotsById[spec.id] then
			local inst = mapRoot:FindFirstChild(spec.id, true)
			if inst and inst:IsA("BasePart") then
				CollectionService:AddTag(inst, Constants.Tags.FikomUnderDesk)
				registerSpot(inst, "UnderDesk")
			end
		end
	end
end

function LockerHidingController.tryEnterHidingSpot(
	spotId: string,
	userId: number
): (boolean, Vector3?)
	local spot = spotsById[spotId]
	if not spot then
		return false, nil
	end
	-- Re-entrant request from same occupant succeeds cleanly
	if spot.occupantUserId == userId then
		return true, spot.insidePosition
	end
	-- Strict single-occupant lock
	if spot.occupantUserId ~= nil then
		return false, nil
	end
	-- Prevent player from simultaneously occupying two spots
	local existingSpotId = userToSpotId[userId]
	if existingSpotId and existingSpotId ~= spotId then
		return false, nil
	end

	spot.occupantUserId = userId
	userToSpotId[userId] = spotId
	spot.instance:SetAttribute("OccupantUserId", userId)
	return true, spot.insidePosition
end

function LockerHidingController.exitHidingSpot(spotId: string, userId: number): (boolean, Vector3?)
	local spot = spotsById[spotId]
	if not spot then
		return false, nil
	end
	if spot.occupantUserId ~= userId then
		return false, nil
	end
	spot.occupantUserId = nil
	userToSpotId[userId] = nil
	spot.instance:SetAttribute("OccupantUserId", 0)
	return true, spot.exitPosition
end

function LockerHidingController.forceEvictPlayer(userId: number): Vector3?
	local spotId = userToSpotId[userId]
	if not spotId then
		return nil
	end
	local spot = spotsById[spotId]
	userToSpotId[userId] = nil
	if spot then
		spot.occupantUserId = nil
		spot.instance:SetAttribute("OccupantUserId", 0)
		return spot.exitPosition
	end
	return nil
end

function LockerHidingController.getOccupant(spotId: string): number?
	local spot = spotsById[spotId]
	return if spot then spot.occupantUserId else nil
end

function LockerHidingController.getPlayerSpot(userId: number): string?
	return userToSpotId[userId]
end

function LockerHidingController.reset()
	table.clear(userToSpotId)
	for _, spot in pairs(spotsById) do
		spot.occupantUserId = nil
		spot.instance:SetAttribute("OccupantUserId", 0)
	end
end

function LockerHidingController.getSpotCount(): number
	local n = 0
	for _ in pairs(spotsById) do
		n += 1
	end
	return n
end

return LockerHidingController
