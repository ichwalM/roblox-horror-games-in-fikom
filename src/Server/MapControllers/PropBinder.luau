--!strict
--[[
	PropBinder.luau
	Binds CollectionService tags & canonical attributes onto all Gedung FIKOM interactive props
	loaded from src/Workspace/FikomBuilding.rbxmx. Also provides an idempotent headless fallback
	builder when running inside Lune MockRoblox tests without pre-loaded .rbxmx geometry.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CodingPuzzleData = require(Shared:WaitForChild("CodingPuzzleData"))
local Constants = require(Shared:WaitForChild("Constants"))
local MapLayout = require(Shared:WaitForChild("MapLayout"))
local Types = require(Shared:WaitForChild("Types"))

export type PromptSpec = {
	actionText: string,
	objectText: string,
	holdDuration: number,
	maxDistance: number,
	requiresLineOfSight: boolean,
	action: Types.InteractAction,
	enabled: boolean?,
}

type PropVisualBaseline = {
	transparency: number,
	canCollide: boolean,
	lightEnabled: boolean?,
}

local PropBinder = {}

local interactivesById: { [string]: BasePart } = {}
local promptsById: { [string]: ProximityPrompt } = {}
local baselinesByInstance: { [BasePart]: PropVisualBaseline } = {}

local PROMPT_NAME = "FikomPrompt"

local function recordBaseline(part: BasePart)
	if baselinesByInstance[part] ~= nil then
		return
	end
	local light = part:FindFirstChildWhichIsA("Light")
	baselinesByInstance[part] = {
		transparency = part.Transparency,
		canCollide = part.CanCollide,
		lightEnabled = if light then light.Enabled else nil,
	}
end

local function ensureProximityPrompt(
	part: BasePart,
	id: string,
	tag: string,
	floor: string,
	room: string,
	spec: PromptSpec
): ProximityPrompt
	local existing = part:FindFirstChild(PROMPT_NAME)
	local prompt: ProximityPrompt
	if existing and existing:IsA("ProximityPrompt") then
		prompt = existing
	else
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = PROMPT_NAME
		prompt.Parent = part
	end

	prompt.ActionText = spec.actionText
	prompt.ObjectText = spec.objectText
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = spec.holdDuration
	prompt.MaxActivationDistance = math.min(spec.maxDistance, 10)
	prompt.RequiresLineOfSight = spec.requiresLineOfSight
	prompt.Enabled = if spec.enabled ~= nil then spec.enabled else true

	prompt:SetAttribute("Id", id)
	prompt:SetAttribute("Tag", tag)
	prompt:SetAttribute("Floor", floor)
	prompt:SetAttribute("Room", room)
	prompt:SetAttribute("Action", spec.action)

	promptsById[id] = prompt
	return prompt
end

local function resolvePart(propIdOrInstance: string | Instance): BasePart?
	if typeof(propIdOrInstance) == "string" then
		return interactivesById[propIdOrInstance]
	end
	if propIdOrInstance:IsA("BasePart") then
		return propIdOrInstance
	end
	return nil
end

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
	allowFallbackCreate: boolean,
	promptSpec: PromptSpec?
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
		local part: BasePart? = nil
		if found and found:IsA("BasePart") then
			ensureTag(found, tag)
			for k, v in pairs(attrs) do
				if found:GetAttribute(k) == nil then
					found:SetAttribute(k, v)
				end
			end
			interactivesById[spec.id] = found
			part = found
		elseif allowFallbackCreate then
			local ff = getOrCreateFloorFolder(mapRoot, spec.floor)
			local created = makeMarker(ff, spec.id, spec.position, defaultSize, tag, attrs)
			interactivesById[spec.id] = created
			part = created
		end
		if part then
			recordBaseline(part)
			if promptSpec then
				ensureProximityPrompt(part, spec.id, tag, spec.floor, spec.room, promptSpec)
			end
		end
	end
end

function PropBinder.bindAndEnsure(mapRoot: Folder): number
	table.clear(interactivesById)
	table.clear(promptsById)
	table.clear(baselinesByInstance)

	-- Detect whether static .rbxmx geometry is already present
	local hasStaticFloors = (mapRoot:FindFirstChild(Constants.FloorFolders.F1, true) ~= nil)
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
		local attrs = { SpawnIndex = idx, Floor = "F1", Room = "F1_WS_WorkingSpace" }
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
		local part: BasePart? = nil
		if found and found:IsA("BasePart") then
			ensureTag(found, Constants.Tags.FikomDoor)
			for k, v in pairs(attrs) do
				found:SetAttribute(k, v)
			end
			interactivesById[spec.id] = found
			part = found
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
			part = d
		end
		if part then
			recordBaseline(part)
			ensureProximityPrompt(part, spec.id, Constants.Tags.FikomDoor, spec.floor, spec.room, {
				actionText = "Buka Pintu",
				objectText = "Pintu Ruangan",
				holdDuration = 0,
				maxDistance = 9,
				requiresLineOfSight = false,
				action = Constants.InteractActions.ToggleDoor,
			})
		end
	end

	-- 2 Exit Shutters
	for _, spec in ipairs(MapLayout.ExitShutters) do
		local found = mapRoot:FindFirstChild(spec.id, true)
		local attrs = { Id = spec.id, Floor = spec.floor, Room = spec.room, IsOpen = false }
		local part: BasePart? = nil
		if found and found:IsA("BasePart") then
			ensureTag(found, Constants.Tags.FikomExitShutter)
			for k, v in pairs(attrs) do
				found:SetAttribute(k, v)
			end
			interactivesById[spec.id] = found
			part = found
		elseif allowFallbackCreate then
			local ff = getOrCreateFloorFolder(mapRoot, spec.floor)
			local shutter = makeMarker(
				ff,
				spec.id,
				spec.position,
				Vector3.new(spec.width, spec.height, 1.8),
				Constants.Tags.FikomExitShutter,
				attrs
			)
			interactivesById[spec.id] = shutter
			part = shutter
		end
		if part then
			recordBaseline(part)
			ensureProximityPrompt(
				part,
				spec.id,
				Constants.Tags.FikomExitShutter,
				spec.floor,
				spec.room,
				{
					actionText = "Pintu Terkunci",
					objectText = "Gerbang Utama OS",
					holdDuration = 0.5,
					maxDistance = 10,
					requiresLineOfSight = false,
					action = Constants.InteractActions.TriggerExit,
					enabled = false,
				}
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
		allowFallbackCreate,
		{
			actionText = "Sembunyi",
			objectText = "Loker Besi",
			holdDuration = 0,
			maxDistance = 8,
			requiresLineOfSight = false,
			action = Constants.InteractActions.EnterHide,
		}
	)
	bindAnchorList(
		mapRoot,
		MapLayout.UnderDesks,
		Constants.Tags.FikomUnderDesk,
		Vector3.new(6.4, 0.5, 4),
		function()
			return { OccupantUserId = 0 }
		end,
		allowFallbackCreate,
		{
			actionText = "Sembunyi di Kolong",
			objectText = "Meja",
			holdDuration = 0,
			maxDistance = 8,
			requiresLineOfSight = false,
			action = Constants.InteractActions.EnterHide,
		}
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
		allowFallbackCreate,
		{
			actionText = "Ambil Rekaman",
			objectText = "Kaset / Berkas Skripsi",
			holdDuration = 0.4,
			maxDistance = 8,
			requiresLineOfSight = false,
			action = Constants.InteractActions.CollectTape,
		}
	)
	bindAnchorList(
		mapRoot,
		MapLayout.Breakers,
		Constants.Tags.FikomBreaker,
		Vector3.new(4, 6.2, 1.8),
		function()
			return { IsOn = false }
		end,
		allowFallbackCreate,
		{
			actionText = "Tarik Tuas MCB",
			objectText = "Panel Listrik F1",
			holdDuration = 0.75,
			maxDistance = 8,
			requiresLineOfSight = false,
			action = Constants.InteractActions.FlipBreaker,
		}
	)
	bindAnchorList(
		mapRoot,
		MapLayout.FuseSockets,
		Constants.Tags.FikomFuseSocket,
		Vector3.new(2.4, 3.2, 1.2),
		function()
			return { HasFuse = false }
		end,
		allowFallbackCreate,
		{
			actionText = "Pasang Sekring",
			objectText = "Soket Panel Listrik",
			holdDuration = 0.5,
			maxDistance = 8,
			requiresLineOfSight = false,
			action = Constants.InteractActions.InsertFuse,
		}
	)
	bindAnchorList(
		mapRoot,
		MapLayout.FuseSpawns,
		Constants.Tags.FikomFuseItem,
		Vector3.new(1.4, 0.8, 0.8),
		function()
			return { PickedUp = false }
		end,
		allowFallbackCreate,
		{
			actionText = "Ambil Sekring",
			objectText = "Sekring Cadangan",
			holdDuration = 0.3,
			maxDistance = 8,
			requiresLineOfSight = false,
			action = Constants.InteractActions.PickupFuse,
		}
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
		allowFallbackCreate,
		{
			actionText = "Aktifkan Server",
			objectText = "Terminal Server Darurat",
			holdDuration = 0.8,
			maxDistance = 9,
			requiresLineOfSight = false,
			action = Constants.InteractActions.OperateRadio,
		}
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
	local termPart: BasePart? = nil
	local termFound = mapRoot:FindFirstChild("CCTV_TERMINAL", true)
	if termFound and termFound:IsA("BasePart") then
		ensureTag(termFound, Constants.Tags.FikomCCTV)
		termFound:SetAttribute("CameraId", "TERMINAL")
		termFound:SetAttribute("Floor", "F1")
		termFound:SetAttribute("Room", "F1_AR_Admin")
		interactivesById["TERMINAL"] = termFound
		termPart = termFound
	elseif allowFallbackCreate then
		local ff = getOrCreateFloorFolder(mapRoot, "F1")
		local created = makeMarker(
			ff,
			"CCTV_TERMINAL",
			MapLayout.CCTVTerminal.position,
			Vector3.new(10, 4.4, 3.8),
			Constants.Tags.FikomCCTV,
			{ CameraId = "TERMINAL", Floor = "F1", Room = "F1_AR_Admin" }
		)
		interactivesById["TERMINAL"] = created
		termPart = created
	end
	if termPart then
		recordBaseline(termPart)
		ensureProximityPrompt(termPart, "TERMINAL", Constants.Tags.FikomCCTV, "F1", "F1_AR_Admin", {
			actionText = "Pantau 16 CCTV",
			objectText = "Admin & CCTV (AR)",
			holdDuration = 0,
			maxDistance = 9,
			requiresLineOfSight = false,
			action = Constants.InteractActions.AccessCCTV,
		})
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

	-- Bind v1.3.0 Coding Terminals & Clue Boards (FikomCodeTerminal, FikomClueBoard)
	for _, term in ipairs(CodingPuzzleData.Terminals) do
		local found = mapRoot:FindFirstChild(term.id, true)
		local attrs: { [string]: any } = {
			Id = term.id,
			Floor = term.floor,
			Room = term.room,
			Difficulty = term.difficulty,
			Tier = term.tierNumber,
		}
		local part: BasePart? = nil
		if found and found:IsA("BasePart") then
			ensureTag(found, Constants.Tags.FikomCodeTerminal)
			for k, v in pairs(attrs) do
				found:SetAttribute(k, v)
			end
			interactivesById[term.id] = found
			part = found
		elseif allowFallbackCreate then
			local ff = getOrCreateFloorFolder(mapRoot, term.floor)
			local created = makeMarker(
				ff,
				term.id,
				term.position,
				Vector3.new(4.2, 4.4, 2.2),
				Constants.Tags.FikomCodeTerminal,
				attrs
			)
			interactivesById[term.id] = created
			part = created
		end
		if part then
			recordBaseline(part)
			ensureProximityPrompt(
				part,
				term.id,
				Constants.Tags.FikomCodeTerminal,
				term.floor,
				term.room,
				{
					actionText = string.format("Buka Kode (Lv.%d)", term.tierNumber),
					objectText = term.title,
					holdDuration = 0,
					maxDistance = 10,
					requiresLineOfSight = false,
					action = Constants.InteractActions.OpenTerminal,
				}
			)
		end
	end

	for _, clue in ipairs(CodingPuzzleData.ClueBoards) do
		local found = mapRoot:FindFirstChild(clue.id, true)
		local attrs: { [string]: any } = {
			Id = clue.id,
			Floor = clue.floor,
			Room = clue.room,
			TargetTerminalId = clue.targetTerminalId,
		}
		local part: BasePart? = nil
		if found and found:IsA("BasePart") then
			ensureTag(found, Constants.Tags.FikomClueBoard)
			for k, v in pairs(attrs) do
				found:SetAttribute(k, v)
			end
			interactivesById[clue.id] = found
			part = found
		elseif allowFallbackCreate then
			local ff = getOrCreateFloorFolder(mapRoot, clue.floor)
			local created = makeMarker(
				ff,
				clue.id,
				clue.position,
				Vector3.new(6.0, 3.6, 0.5),
				Constants.Tags.FikomClueBoard,
				attrs
			)
			interactivesById[clue.id] = created
			part = created
		end
		if part then
			recordBaseline(part)
			ensureProximityPrompt(
				part,
				clue.id,
				Constants.Tags.FikomClueBoard,
				clue.floor,
				clue.room,
				{
					actionText = "Catat Clue Kode",
					objectText = clue.title,
					holdDuration = 0,
					maxDistance = 10,
					requiresLineOfSight = false,
					action = Constants.InteractActions.ReadClueBoard,
				}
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

function PropBinder.getPromptById(id: string): ProximityPrompt?
	return promptsById[id]
end

function PropBinder.getAllPrompts(): { ProximityPrompt }
	local out: { ProximityPrompt } = {}
	for _, prompt in pairs(promptsById) do
		table.insert(out, prompt)
	end
	return out
end

function PropBinder.setPromptEnabled(propIdOrInstance: string | Instance, enabled: boolean): boolean
	local part = resolvePart(propIdOrInstance)
	if not part then
		return false
	end
	local prompt = part:FindFirstChild(PROMPT_NAME)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = enabled
		return true
	end
	return false
end

function PropBinder.setPropCollected(
	propIdOrInstance: string | Instance,
	collected: boolean
): boolean
	local part = resolvePart(propIdOrInstance)
	if not part then
		return false
	end
	recordBaseline(part)
	local base = baselinesByInstance[part]
	local light = part:FindFirstChildWhichIsA("Light")
	local prompt = part:FindFirstChild(PROMPT_NAME)

	if collected then
		part.Transparency = 1
		part.CanCollide = false
		if light then
			light.Enabled = false
		end
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Enabled = false
		end
	else
		part.Transparency = if base then base.transparency else 0
		part.CanCollide = if base then base.canCollide else false
		if light and base and base.lightEnabled ~= nil then
			light.Enabled = base.lightEnabled
		end
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Enabled = true
		end
	end
	return true
end

function PropBinder.resetInteractiveProps()
	for _, spec in ipairs(MapLayout.ThesisTapeSpawns) do
		local inst = interactivesById[spec.id]
		if inst then
			inst:SetAttribute("Collected", false)
			PropBinder.setPropCollected(inst, false)
		end
	end
	for _, spec in ipairs(MapLayout.FuseSpawns) do
		local inst = interactivesById[spec.id]
		if inst then
			inst:SetAttribute("PickedUp", false)
			PropBinder.setPropCollected(inst, false)
		end
	end
	for _, spec in ipairs(MapLayout.FuseSockets) do
		local inst = interactivesById[spec.id]
		if inst then
			inst:SetAttribute("HasFuse", false)
			PropBinder.setPromptEnabled(inst, true)
		end
	end
	for _, spec in ipairs(MapLayout.Breakers) do
		local inst = interactivesById[spec.id]
		if inst then
			inst:SetAttribute("IsOn", false)
			PropBinder.setPromptEnabled(inst, true)
		end
	end
	local radio = interactivesById[MapLayout.RadioConsole.id]
	if radio then
		radio:SetAttribute("Active", false)
		radio:SetAttribute("ProgressSec", 0)
		PropBinder.setPromptEnabled(radio, true)
	end
	local terminal = interactivesById["TERMINAL"]
	if terminal then
		PropBinder.setPromptEnabled(terminal, true)
	end
end

PropBinder.resetProps = PropBinder.resetInteractiveProps

return PropBinder
