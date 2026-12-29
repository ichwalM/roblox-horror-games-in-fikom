--!strict
--[[
	MapControllers/init.luau
	Server-side facade coordinating Gedung FIKOM doors, exit shutters, 28 hiding lockers,
	under-desk anchors, dynamic lighting/blackout control, and interactive prop bindings.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local DoorController = require(script.DoorController)
local LightingBlackoutController = require(script.LightingBlackoutController)
local LockerHidingController = require(script.LockerHidingController)
local PropBinder = require(script.PropBinder)

local MapControllers = {}

MapControllers.Doors = DoorController
MapControllers.Lighting = LightingBlackoutController
MapControllers.Lockers = LockerHidingController
MapControllers.Props = PropBinder

local activeMapRoot: Folder? = nil

local function resolveMapRoot(workspaceOrFolder: Instance?): Folder
	if workspaceOrFolder then
		if
			workspaceOrFolder:IsA("Folder")
			and workspaceOrFolder.Name == Constants.MAP_ROOT_NAME
		then
			return workspaceOrFolder
		end
		local existing = workspaceOrFolder:FindFirstChild(Constants.MAP_ROOT_NAME)
		if existing and existing:IsA("Folder") then
			return existing
		end
		local created = Instance.new("Folder")
		created.Name = Constants.MAP_ROOT_NAME
		created.Parent = workspaceOrFolder
		return created
	end

	local existing = Workspace:FindFirstChild(Constants.MAP_ROOT_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = Constants.MAP_ROOT_NAME
	created.Parent = Workspace
	return created
end

function MapControllers.init(workspaceRoot: Instance?): Folder
	local root = resolveMapRoot(workspaceRoot)
	activeMapRoot = root

	PropBinder.bindAndEnsure(root)
	DoorController.bind(root)
	LockerHidingController.bind(root)
	LightingBlackoutController.bind(root)

	return root
end

function MapControllers.getMapRoot(): Folder?
	return activeMapRoot
end

function MapControllers.resetForNewRound()
	PropBinder.resetInteractiveProps()
	DoorController.reset()
	LockerHidingController.reset()
	LightingBlackoutController.reset()
end

function MapControllers.setPropCollected(
	propIdOrInstance: string | Instance,
	collected: boolean
): boolean
	return PropBinder.setPropCollected(propIdOrInstance, collected)
end

function MapControllers.setPromptEnabled(
	propIdOrInstance: string | Instance,
	enabled: boolean
): boolean
	return PropBinder.setPromptEnabled(propIdOrInstance, enabled)
end

function MapControllers.resetInteractiveProps()
	PropBinder.resetInteractiveProps()
end

function MapControllers.getPromptById(id: string): ProximityPrompt?
	return PropBinder.getPromptById(id)
end

function MapControllers.getAllPrompts(): { ProximityPrompt }
	return PropBinder.getAllPrompts()
end

function MapControllers.toggleDoor(doorId: string, forceOpen: boolean?): boolean
	return DoorController.toggleDoor(doorId, forceOpen)
end

function MapControllers.setDoorLocked(doorId: string, locked: boolean)
	DoorController.setDoorLocked(doorId, locked)
end

function MapControllers.tryEnterHidingSpot(spotId: string, userId: number): (boolean, Vector3?)
	return LockerHidingController.tryEnterHidingSpot(spotId, userId)
end

function MapControllers.exitHidingSpot(spotId: string, userId: number): (boolean, Vector3?)
	return LockerHidingController.exitHidingSpot(spotId, userId)
end

function MapControllers.forceEvictPlayer(userId: number): Vector3?
	return LockerHidingController.forceEvictPlayer(userId)
end

function MapControllers.getLockerOccupant(spotId: string): number?
	return LockerHidingController.getOccupant(spotId)
end

function MapControllers.getPlayerHidingSpot(userId: number): string?
	return LockerHidingController.getPlayerSpot(userId)
end

function MapControllers.setFloorPower(floor: Types.FloorId, powered: boolean)
	LightingBlackoutController.setFloorPower(floor, powered)
end

function MapControllers.setRoomsPower(roomIds: { Types.RoomId }, powered: boolean)
	LightingBlackoutController.setRoomsPower(roomIds, powered)
end

function MapControllers.flickerRoomLights(roomId: Types.RoomId, durationSec: number?)
	LightingBlackoutController.flickerRoomLights(roomId, durationSec)
end

function MapControllers.setBuildingBlackout(blackout: boolean)
	LightingBlackoutController.setBuildingBlackout(blackout)
end

function MapControllers.setLightingPreset(presetName: Types.LightingPresetName)
	LightingBlackoutController.setLightingPreset(presetName)
end

function MapControllers.setExitShuttersOpen(isOpen: boolean)
	DoorController.setExitShuttersOpen(isOpen)
end

-- Alias matching SHARED_CONTRACTS.md singular spelling
MapControllers.setExitShutterOpen = MapControllers.setExitShuttersOpen

function MapControllers.step(dt: number)
	LightingBlackoutController.step(dt)
end

function MapControllers.getInteractiveById(id: string): BasePart?
	return PropBinder.getById(id)
end

return MapControllers
