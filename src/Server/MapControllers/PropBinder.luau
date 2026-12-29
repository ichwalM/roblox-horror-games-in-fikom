--!strict
--[[
	PropBinder.luau
	Binds CollectionService tags & canonical attributes onto all Gedung FIKOM interactive props
	loaded from src/Workspace/FikomBuilding.rbxmx. Also provides an idempotent headless fallback
	builder when running inside Lune MockRoblox tests without pre-loaded .rbxmx geometry.
]]

local CollectionService = game:GetService("CollectionService")

local Constants = require(game:GetService("ReplicatedStorage").Shared.Constants)
local MapLayout = require(game:GetService("ReplicatedStorage").Shared.MapLayout)
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)

local PropBinder = {}

local interactivesById: { [string]: BasePart } = {}

local function ensureTag(inst: Instance, tag: string)
	if not CollectionService:HasTag(inst, tag) then
		CollectionService:AddTag(inst, tag)
	end
end

local function makeMarker(
	parent: Folder,
	name: string,
	pos: Vector3,
	size: Vector3,
	tag: string,
	attrs: { [string]: any },
	isSpawn: boolean?
): BasePart
	local part: BasePart
	if isSpawn then
		local sp = Instance.new("SpawnLocation")
		sp.Neutral = true
		sp.Enabled = true
		part = sp
	else
		part = Instance.new("Part")
	end
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = pos
	part.CanCollide = (
		tag == Constants.Tags.FikomDoor
		or tag == Constants.Tags.FikomExitShutter
		or tag == Constants.Tags.FikomLocker
	)
	part.Parent = parent
	ensureTag(part, tag)
	for k, v in pairs(attrs) do
		part:SetAttribute(k, v)
	end
	return part
end

local function getOrCreateFloorFolder(mapRoot: Folder, floor: Types.FloorId): Folder
	local building = mapRoot:FindFirstChild("FikomBuilding")
	local container: Instance = if building then building else mapRoot
	local folderName = Constants.FloorFolders[floor]
	local existing = container:FindFirstChild(folderName)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = folderName
	created.Parent = container
	return created
end

local function bindAnchorList(
	mapRoot: Folder,
	list: { MapLayout.AnchorSpec },
	tag: string,
	defaultSize: Vector3,
	extraAttrs: (id: string) -> { [string]: any },
	allowFallbackCreate: boolean
)
	for _, spec in ipairs(list) do
		local found = mapRoot:FindFirstChild(spec.id, true)
		local attrs: { [string]: any } = {
			Id = spec.id,
			Floor = spec.floor,
			Room = spec.room,
		}
		for k, v in pairs(extraAttrs(spec.id)) do
			attrs[k] = v
		end
		if found and found:IsA("BasePart") then
			ensureTag(found, tag)
			for k, v in pairs(attrs) do
				if found:GetAttribute(k) == nil then
					found:SetAttribute(k, v)
				end
			end
			interactivesById[spec.id] = found
		elseif allowFallbackCreate then
			local ff = getOrCreateFloorFolder(mapRoot, spec.floor)
			local created = makeMarker(ff, spec.id, spec.position, defaultSize, tag, attrs)
			interactivesById[spec.id] = created
		end
	end
end

function PropBinder.bindAndEnsure(mapRoot: Folder): number
	table.clear(interactivesById)

	-- Detect whether static .rbxmx geometry is already present
	local hasStaticFloors = (
		mapRoot:FindFirstChild(Constants.FloorFolders.B1, true) ~= nil
		and mapRoot:FindFirstChild(Constants.FloorFolders.F1, true) ~= nil
	)
	local allowFallbackCreate = not hasStaticFloors

	-- Ensure floor folders exist in headless fallback mode
	if allowFallbackCreate then
		for _, fid in ipairs(Constants.FloorOrder) do
			getOrCreateFloorFolder(mapRoot, fid :: Types.FloorId)
		end
	end

	-- 20 Spawns
	for idx, pos in ipairs(MapLayout.SpawnPositions) do
		local name = string.format("Spawn_%02d", idx)
		local found = mapRoot:FindFirstChild(name, true)
		local attrs = { SpawnIndex = idx, Floor = "F1", Room = "F1_MainLobby" }
		if found and found:IsA("BasePart") then
			ensureTag(found, Constants.Tags.FikomSpawn)
			for k, v in pairs(attrs) do
				found:SetAttribute(k, v)
			end
			interactivesById[name] = found
		elseif allowFallbackCreate then
			local ff = getOrCreateFloorFolder(mapRoot, "F1")
			interactivesById[name] = makeMarker(
				ff,
				name,
				pos,
				Vector3.new(5, 0.8, 5),
				Constants.Tags.FikomSpawn,
				attrs,
				true
			)
		end
	end

	-- 24 Doors
	for _, spec in ipairs(MapLayout.Doors) do
		local found = mapRoot:FindFirstChild(spec.id, true)
		local attrs =
			{ Id = spec.id, Floor = spec.floor, Room = spec.room, IsOpen = false, Locked = false }
		if found and found:IsA("BasePart") then
			ensureTag(found, Constants.Tags.FikomDoor)
			for k, v in pairs(attrs) do
				found:SetAttribute(k, v)
			end
			interactivesById[spec.id] = found
		elseif allowFallbackCreate then
			local ff = getOrCreateFloorFolder(mapRoot, spec.floor)
			local d = makeMarker(
				ff,
				spec.id,
				spec.position,
				Vector3.new(spec.width - 0.5, 9.8, 0.9),
				Constants.Tags.FikomDoor,
				attrs
			)
			d.CFrame = CFrame.new(spec.position) * CFrame.Angles(0, math.rad(spec.rotationYDeg), 0)
			interactivesById[spec.id] = d
		end
	end

	-- 2 Exit Shutters
	for _, spec in ipairs(MapLayout.ExitShutters) do
		local found = mapRoot:FindFirstChild(spec.id, true)
		local attrs = { Id = spec.id, Floor = spec.floor, Room = spec.room, IsOpen = false }
		if found and found:IsA("BasePart") then
			ensureTag(found, Constants.Tags.FikomExitShutter)
			for k, v in pairs(attrs) do
				found:SetAttribute(k, v)
			end
			interactivesById[spec.id] = found
		elseif allowFallbackCreate then
			local ff = getOrCreateFloorFolder(mapRoot, spec.floor)
			interactivesById[spec.id] = makeMarker(
				ff,
				spec.id,
				spec.position,
				Vector3.new(spec.width, spec.height, 1.8),
				Constants.Tags.FikomExitShutter,
				attrs
			)
		end
	end

	-- 28 Lockers & 12 Under-Desks
	bindAnchorList(
		mapRoot,
		MapLayout.Lockers,
		Constants.Tags.FikomLocker,
		Vector3.new(3.4, 8, 2.8),
		function()
			return { OccupantUserId = 0 }
		end,
		allowFallbackCreate
	)
	bindAnchorList(
		mapRoot,
		MapLayout.UnderDesks,
		Constants.Tags.FikomUnderDesk,
		Vector3.new(6.4, 0.5, 4),
		function()
			return { OccupantUserId = 0 }
		end,
		allowFallbackCreate
	)

	-- 12 Thesis Tapes, 3 Breakers, 8 Fuse Sockets, 10 Fuse Items
	bindAnchorList(
		mapRoot,
		MapLayout.ThesisTapeSpawns,
		Constants.Tags.FikomThesisTape,
		Vector3.new(1.6, 0.4, 1.1),
		function()
			return { Collected = false }
		end,
		allowFallbackCreate
	)
	bindAnchorList(
		mapRoot,
		MapLayout.Breakers,
		Constants.Tags.FikomBreaker,
		Vector3.new(4, 6.2, 1.8),
		function()
			return { IsOn = false }
		end,
		allowFallbackCreate
	)
	bindAnchorList(
		mapRoot,
		MapLayout.FuseSockets,
		Constants.Tags.FikomFuseSocket,
		Vector3.new(2.4, 3.2, 1.2),
		function()
			return { HasFuse = false }
		end,
		allowFallbackCreate
	)
	bindAnchorList(
		mapRoot,
		MapLayout.FuseSpawns,
		Constants.Tags.FikomFuseItem,
		Vector3.new(1.4, 0.8, 0.8),
		function()
			return { PickedUp = false }
		end,
		allowFallbackCreate
	)

	-- Radio Console
	bindAnchorList(
		mapRoot,
		{ MapLayout.RadioConsole },
		Constants.Tags.FikomRadioConsole,
		Vector3.new(14, 4.4, 6),
		function()
			return { Active = false, ProgressSec = 0 }
		end,
		allowFallbackCreate
	)

	-- 8 CCTV Cameras + Terminal
	for camId, cam in pairs(MapLayout.CCTVCameras) do
		local found = mapRoot:FindFirstChild(camId, true)
		local attrs = { CameraId = camId, Floor = cam.floor, Room = cam.room }
		if found and found:IsA("BasePart") then
			ensureTag(found, Constants.Tags.FikomCCTV)
			for k, v in pairs(attrs) do
				found:SetAttribute(k, v)
			end
			interactivesById[camId] = found
		elseif allowFallbackCreate then
			local ff = getOrCreateFloorFolder(mapRoot, cam.floor)
			local p = makeMarker(
				ff,
				camId,
				cam.position,
				Vector3.new(1.4, 1.0, 2.2),
				Constants.Tags.FikomCCTV,
				attrs
			)
			p.CFrame = cam.cframe
			interactivesById[camId] = p
		end
	end
	local termFound = mapRoot:FindFirstChild("CCTV_TERMINAL", true)
	if termFound and termFound:IsA("BasePart") then
		ensureTag(termFound, Constants.Tags.FikomCCTV)
		termFound:SetAttribute("CameraId", "TERMINAL")
		termFound:SetAttribute("Floor", "F1")
		termFound:SetAttribute("Room", "F1_SecurityCCTV")
		interactivesById["TERMINAL"] = termFound
	elseif allowFallbackCreate then
		local ff = getOrCreateFloorFolder(mapRoot, "F1")
		interactivesById["TERMINAL"] = makeMarker(
			ff,
			"CCTV_TERMINAL",
			MapLayout.CCTVTerminal.position,
			Vector3.new(16, 4.4, 4.5),
			Constants.Tags.FikomCCTV,
			{ CameraId = "TERMINAL", Floor = "F1", Room = "F1_SecurityCCTV" }
		)
	end

	-- Safe Zones
	for _, sz in ipairs(MapLayout.SafeZones) do
		local found = mapRoot:FindFirstChild(sz.id, true)
		local attrs = { ZoneType = sz.zoneType, Floor = sz.floor, Room = sz.room }
		if found and found:IsA("BasePart") then
			ensureTag(found, Constants.Tags.FikomSafeZone)
			for k, v in pairs(attrs) do
				found:SetAttribute(k, v)
			end
			interactivesById[sz.id] = found
		elseif allowFallbackCreate then
			local ff = getOrCreateFloorFolder(mapRoot, sz.floor)
			interactivesById[sz.id] =
				makeMarker(ff, sz.id, sz.center, sz.size, Constants.Tags.FikomSafeZone, attrs)
		end
	end

	-- Waypoints (55)
	for wpId, node in pairs(MapLayout.Waypoints) do
		local found = mapRoot:FindFirstChild(wpId, true)
		local attrs = {
			WaypointId = wpId,
			Floor = node.floor,
			Room = node.room,
			Neighbors = table.concat(node.neighbors, ","),
		}
		if found and found:IsA("BasePart") then
			ensureTag(found, Constants.Tags.FikomWaypoint)
			for k, v in pairs(attrs) do
				found:SetAttribute(k, v)
			end
			interactivesById[wpId] = found
		elseif allowFallbackCreate then
			local ff = getOrCreateFloorFolder(mapRoot, node.floor)
			interactivesById[wpId] = makeMarker(
				ff,
				wpId,
				node.position,
				Vector3.new(1.6, 1.6, 1.6),
				Constants.Tags.FikomWaypoint,
				attrs
			)
		end
	end

	-- Bind light fixture Floor/Room attributes if not yet present on static fixtures
	for _, desc in ipairs(mapRoot:GetDescendants()) do
		if
			desc:IsA("BasePart")
			and CollectionService:HasTag(desc, Constants.Tags.FikomLightFixture)
		then
			if desc:GetAttribute("Floor") == nil or desc:GetAttribute("Room") == nil then
				local fl, rm = MapLayout.getRoomAtPosition(desc.Position)
				desc:SetAttribute("Floor", fl)
				if rm then
					desc:SetAttribute("Room", rm)
				end
				desc:SetAttribute("Powered", true)
			end
		end
	end

	local totalBound = 0
	for _ in pairs(interactivesById) do
		totalBound += 1
	end
	return totalBound
end

function PropBinder.getById(id: string): BasePart?
	return interactivesById[id]
end

function PropBinder.resetProps()
	for _, spec in ipairs(MapLayout.ThesisTapeSpawns) do
		local inst = interactivesById[spec.id]
		if inst then
			inst:SetAttribute("Collected", false)
			inst.Transparency = 0
		end
	end
	for _, spec in ipairs(MapLayout.FuseSpawns) do
		local inst = interactivesById[spec.id]
		if inst then
			inst:SetAttribute("PickedUp", false)
			inst.Transparency = 0
		end
	end
	for _, spec in ipairs(MapLayout.FuseSockets) do
		local inst = interactivesById[spec.id]
		if inst then
			inst:SetAttribute("HasFuse", false)
		end
	end
	for _, spec in ipairs(MapLayout.Breakers) do
		local inst = interactivesById[spec.id]
		if inst then
			inst:SetAttribute("IsOn", false)
		end
	end
	local radio = interactivesById[MapLayout.RadioConsole.id]
	if radio then
		radio:SetAttribute("Active", false)
		radio:SetAttribute("ProgressSec", 0)
	end
end

return PropBinder
