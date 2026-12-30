--!strict
--[[
	EntityAIService.luau
	Server-authoritative AI for both horror entities in "MALAM DI GEDUNG FIKOM":
	1. "Sang Penguji Malam" (Primary Stalker):
	   Multi-floor waypoint graph BFS navigation (MapLayout + PathfindingService fallback),
	   FSM: Patrol -> InvestigateNoise -> Stalk -> Hunt -> SearchLocker -> EnragedBlackout,
	   anti-zerg aggro rotation across 20 players, skipping hiding players unless seen/noisy.
	2. "Manekin Penyiaran" (Weeping-Angel Anomaly):
	   Line-of-sight & player camera look-vector dot-product freeze logic with raycast occlusion.
]]

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BalanceConfig = require(Shared:WaitForChild("BalanceConfig"))
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local EntityRigBuilder = require(script.Parent:WaitForChild("EntityRigBuilder"))

export type StalkerInternalState =
	"Patrol"
	| "InvestigateNoise"
	| "Stalk"
	| "Hunt"
	| "SearchLocker"
	| "EnragedBlackout"

export type StalkerAgent = {
	id: string,
	entityType: Types.EntityType,
	internalState: StalkerInternalState,
	floor: Types.FloorId,
	room: Types.RoomId?,
	position: Vector3,
	yawRad: number,
	currentWaypointId: string?,
	pathQueue: { Vector3 },
	targetUserId: number?,
	noiseTargetPos: Vector3?,
	noiseTargetFloor: Types.FloorId?,
	stateTimer: number,
	attackCooldown: number,
	currentSpeed: number,
	lastTargetSwitchTime: number,
	recentlyTargeted: { [number]: number },
}

export type MannequinAgent = {
	id: string,
	entityType: Types.EntityType,
	state: "FrozenObserved" | "WeepingStalk",
	floor: Types.FloorId,
	room: Types.RoomId?,
	position: Vector3,
	yawRad: number,
	targetUserId: number?,
	attackCooldown: number,
	currentSpeed: number,
	observedByUserId: number?,
}

export type ServiceDeps = {
	playerStateService: any,
	mapLayout: any?,
	onCue: ((payload: Types.DirectorCuePayload, targetPlayer: Player?) -> ())?,
}

local EntityAIService = {}

local DEPS: ServiceDeps = {} :: ServiceDeps
local SCALING: Types.MatchScaling = BalanceConfig.getMatchScaling(1)
local STALKER: StalkerAgent? = nil
local MANNEQUINS: { MannequinAgent } = {}
local ENRAGED_BLACKOUT = false
local ACTIVE = false
local LAST_CLOCK_SEC = 0.0
local STALKER_SPEED_MULTIPLIER = 1.0
local MANNEQUIN_MULTIPLIER = 1.0
local MAX_MANNEQUINS = 2
local BANISH_REMAINING_SEC = 0.0
local SPAWN_GRACE_REMAINING_SEC = 0.0

local CATCH_DIST_STALKER = 5.5
local CATCH_DIST_MANNEQUIN = 4.8
local MANNEQUIN_ENGAGE_RANGE = 68.0
local STALK_DETECT_RANGE = 42.0
local HUNT_DETECT_RANGE = 30.0
local SEARCH_DURATION_SEC = 5.0
local ATTACK_COOLDOWN_SEC = 2.8
local WAYPOINT_REACH_DIST = 2.5

local FALLBACK_PATROL_POINTS: { { floor: Types.FloorId, room: Types.RoomId, pos: Vector3 } } = {
	{ floor = "F1", room = "F1_DS_Dean", pos = Vector3.new(-68, 4, -18) },
	{ floor = "F1", room = "F1_DeanCorridor", pos = Vector3.new(-42, 4, -8) },
	{ floor = "F1", room = "F1_MR_Meeting", pos = Vector3.new(-28, 4, -24) },
	{ floor = "F1", room = "F1_WS_WorkingSpace", pos = Vector3.new(0, 4, 0) },
	{ floor = "F1", room = "F1_ProdiTI", pos = Vector3.new(34, 4, -24) },
	{ floor = "F1", room = "F1_ER1_Logistics", pos = Vector3.new(58, 4, -6) },
	{ floor = "F1", room = "F1_EL_StudentExec", pos = Vector3.new(30, 4, 24) },
	{ floor = "F1", room = "F1_LR_Lecturer", pos = Vector3.new(52, 4, 28) },
}

local FALLBACK_INDEX = 1

local function mapInternalToSnapshotState(internal: StalkerInternalState): Types.EntityState
	if internal == "Patrol" then
		return Constants.EntityStates.Patrol
	elseif internal == "InvestigateNoise" then
		return Constants.EntityStates.InvestigateNoise
	elseif internal == "Stalk" then
		return Constants.EntityStates.InvestigateNoise
	elseif internal == "Hunt" or internal == "EnragedBlackout" then
		return Constants.EntityStates.Hunt
	elseif internal == "SearchLocker" then
		return Constants.EntityStates.Search
	end
	return Constants.EntityStates.Idle
end

local function updateLocation(
	agent: { position: Vector3, floor: Types.FloorId, room: Types.RoomId? }
)
	local mapLayout = DEPS.mapLayout
	if mapLayout and typeof(mapLayout.getRoomAtPosition) == "function" then
		local f, r = mapLayout.getRoomAtPosition(agent.position)
		if f then
			agent.floor = f
		end
		agent.room = r
	end
end

local function getWaypointMap(): { [string]: any }?
	if DEPS.mapLayout and typeof(DEPS.mapLayout.Waypoints) == "table" then
		return DEPS.mapLayout.Waypoints
	end
	return nil
end

local function findNearestWaypointId(pos: Vector3, floorFilter: Types.FloorId?): string?
	local mapLayout = DEPS.mapLayout
	if mapLayout and typeof(mapLayout.getNearestWaypoint) == "function" then
		return mapLayout.getNearestWaypoint(pos, floorFilter)
	end
	local waypoints = getWaypointMap()
	if not waypoints then
		return nil
	end
	local bestId: string? = nil
	local bestDist = math.huge
	for id, node in pairs(waypoints) do
		if node and node.position then
			if floorFilter == nil or node.floor == floorFilter then
				local d = (node.position - pos).Magnitude
				if d < bestDist then
					bestDist = d
					bestId = id
				end
			end
		end
	end
	return bestId
end

local function bfsWaypointPath(startId: string, goalId: string): { Vector3 }
	local waypoints = getWaypointMap()
	if not waypoints then
		return {}
	end
	if DEPS.mapLayout and typeof(DEPS.mapLayout.findPath) == "function" then
		local ids = DEPS.mapLayout.findPath(startId, goalId)
		if typeof(ids) == "table" and #ids > 0 then
			local pts: { Vector3 } = {}
			for _, id in ipairs(ids) do
				local node = waypoints[id]
				if node and node.position then
					table.insert(pts, node.position)
				end
			end
			if #pts > 0 then
				return pts
			end
		end
	end

	-- Built-in BFS fallback over MapLayout.Waypoints adjacency graph
	if not waypoints[startId] or not waypoints[goalId] then
		return {}
	end
	if startId == goalId then
		return { waypoints[goalId].position }
	end

	local queue: { string } = { startId }
	local cameFrom: { [string]: string } = {}
	local visited: { [string]: boolean } = { [startId] = true }
	local head = 1

	while head <= #queue do
		local current = queue[head]
		head += 1
		if current == goalId then
			break
		end
		local node = waypoints[current]
		local neighbors = if node and typeof(node.neighbors) == "table" then node.neighbors else {}
		if
			DEPS.mapLayout
			and typeof(DEPS.mapLayout.getNeighbors) == "function"
			and #neighbors == 0
		then
			neighbors = DEPS.mapLayout.getNeighbors(current) or {}
		end
		for _, nxt in ipairs(neighbors) do
			if not visited[nxt] and waypoints[nxt] then
				visited[nxt] = true
				cameFrom[nxt] = current
				table.insert(queue, nxt)
			end
		end
	end

	if not visited[goalId] then
		return {}
	end

	local rev: { Vector3 } = {}
	local cur: string? = goalId
	while cur and cur ~= startId do
		table.insert(rev, waypoints[cur].position)
		cur = cameFrom[cur]
	end

	local path: { Vector3 } = {}
	for i = #rev, 1, -1 do
		table.insert(path, rev[i])
	end
	return path
end

local function computePath(fromPos: Vector3, toPos: Vector3, goalFloor: Types.FloorId?): { Vector3 }
	local startWp = findNearestWaypointId(fromPos, nil)
	local goalWp = findNearestWaypointId(toPos, goalFloor)
	if startWp and goalWp then
		local wpPath = bfsWaypointPath(startWp, goalWp)
		if #wpPath > 0 then
			table.insert(wpPath, toPos)
			return wpPath
		end
	end

	-- Fallback to Roblox PathfindingService
	local ok, pathObj = pcall(function()
		local p = PathfindingService:CreatePath({
			AgentRadius = 2.0,
			AgentHeight = 6.0,
			AgentCanJump = false,
		})
		p:ComputeAsync(fromPos, toPos)
		return p
	end)
	if ok and pathObj and pathObj.Status == Enum.PathStatus.Success then
		local pts: { Vector3 } = {}
		for _, wp in ipairs(pathObj:GetWaypoints()) do
			table.insert(pts, wp.Position)
		end
		if #pts > 0 then
			return pts
		end
	end

	return { toPos }
end

local function moveAlongPath(
	agent: { position: Vector3, pathQueue: { Vector3 } },
	speed: number,
	dt: number
)
	if #agent.pathQueue == 0 or speed <= 0 then
		return
	end
	local remainingMove = speed * dt
	while remainingMove > 0 and #agent.pathQueue > 0 do
		local nextPt = agent.pathQueue[1]
		local delta = nextPt - agent.position
		local dist = delta.Magnitude
		if dist <= remainingMove or dist <= WAYPOINT_REACH_DIST then
			agent.position = nextPt
			table.remove(agent.pathQueue, 1)
			remainingMove -= dist
		else
			agent.position += delta.Unit * remainingMove
			remainingMove = 0
		end
	end
end

local function pickRandomPatrolTarget(): (Vector3, Types.FloorId)
	local waypoints = getWaypointMap()
	if waypoints then
		local keys: { string } = {}
		for id, node in pairs(waypoints) do
			if
				SPAWN_GRACE_REMAINING_SEC <= 0
				or (node and node.room ~= Constants.Rooms.F1_WS_WorkingSpace)
			then
				table.insert(keys, id)
			end
		end
		if #keys > 0 then
			table.sort(keys)
			local node = waypoints[keys[((FALLBACK_INDEX - 1) % #keys) + 1]]
			FALLBACK_INDEX += 1
			return node.position, node.floor
		end
	end
	local fb = FALLBACK_PATROL_POINTS[((FALLBACK_INDEX - 1) % #FALLBACK_PATROL_POINTS) + 1]
	FALLBACK_INDEX += 1
	return fb.pos, fb.floor
end

local function selectBestTargetForStalker(stalker: StalkerAgent, nowSec: number): any?
	local states = DEPS.playerStateService.getAllStates()
	local bestState: any? = nil
	local bestScore = -math.huge

	for userId, pState in pairs(states) do
		local eligible = false
		if pState.status == Constants.PlayerStatuses.Alive then
			eligible = true
		elseif pState.status == Constants.PlayerStatuses.Hidden then
			-- Skip hiding players unless seen entering or generating loud noise
			if pState.seenEnteringHide or pState.crowdNoise >= BalanceConfig.NOISE_BAND_LOUD then
				eligible = true
			end
		end

		if eligible then
			local dist = (pState.position - stalker.position).Magnitude
			if
				SPAWN_GRACE_REMAINING_SEC > 0
				and pState.room == Constants.Rooms.F1_WS_WorkingSpace
				and pState.crowdNoise < BalanceConfig.NOISE_BAND_LOUD
				and dist > 20.0
			then
				eligible = false
			end
		end

		if eligible then
			local dist = (pState.position - stalker.position).Magnitude
			local sameFloorBonus = if pState.floor == stalker.floor then 18.0 else 0.0
			local noiseWeight = pState.crowdNoise * 1.5
			local lowSanityWeight = (100 - pState.sanity) * 0.4
			local lastHitTime = stalker.recentlyTargeted[userId] or -100
			local recentPenalty = if (nowSec - lastHitTime) < 12.0 then 35.0 else 0.0
			local score = noiseWeight
				+ lowSanityWeight
				+ sameFloorBonus
				- (dist * 0.6)
				- recentPenalty
			if score > bestScore then
				bestScore = score
				bestState = pState
			end
		end
	end

	return bestState
end

local function isMannequinObserved(mannequin: MannequinAgent): (boolean, number?)
	local states = DEPS.playerStateService.getAllStates()
	local range = Constants.MANNEQUIN_OBSERVE_RANGE_STUDS
	local dotThreshold = Constants.MANNEQUIN_OBSERVE_DOT_THRESHOLD

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	for userId, pState in pairs(states) do
		if pState.status == Constants.PlayerStatuses.Alive then
			local pPos = pState.position
			local toMannequin = mannequin.position - pPos
			local dist = toMannequin.Magnitude
			if dist <= range and dist > 0.01 then
				local lookVec = DEPS.playerStateService.getPlayerLookVector(userId)
				local dot = lookVec:Dot(toMannequin.Unit)
				if dot >= dotThreshold then
					-- Check unobstructed line of sight via Workspace:Raycast (excluding entity rigs!)
					local filter: { Instance } = {}
					if pState.player and pState.player.Character then
						table.insert(filter, pState.player.Character)
					end
					local entitiesRoot = EntityRigBuilder.getRoot()
					if entitiesRoot then
						table.insert(filter, entitiesRoot)
					end
					rayParams.FilterDescendantsInstances = filter
					local hit = Workspace:Raycast(pPos, toMannequin, rayParams)
					local blocked = false
					if hit and hit.Instance then
						local hitDist = (hit.Position - pPos).Magnitude
						-- Blocked only if an opaque solid wall lies meaningfully closer than mannequin
						if hitDist < dist - 2.0 and hit.Instance.Transparency < 0.5 then
							blocked = true
						end
					end
					if not blocked then
						return true, userId
					end
				end
			end
		end
	end

	return false, nil
end

local function getGroundedFloorY(posY: number, floor: Types.FloorId?, offset: number): number
	local baseH = 0.0
	if DEPS.mapLayout and typeof(DEPS.mapLayout.FloorHeights) == "table" and floor then
		local h = DEPS.mapLayout.FloorHeights[floor]
		if typeof(h) == "number" then
			baseH = h
		end
	end
	if posY >= baseH - 1.5 and posY <= baseH + 12.0 then
		return baseH + offset
	end
	return posY
end

local function emitCue(payload: Types.DirectorCuePayload, targetPlayer: Player?)
	if DEPS.onCue then
		DEPS.onCue(payload, targetPlayer)
	end
end

function EntityAIService.init(deps: ServiceDeps)
	DEPS = deps
end

local function rebuildMannequins(count: number)
	table.clear(MANNEQUINS)
	local manSpawns = {
		{
			room = Constants.Rooms.F1_LR_Lecturer,
			floor = Constants.Floors.F1,
			pos = Vector3.new(52, 4, 28),
		},
		{
			room = Constants.Rooms.F1_ProdiTI,
			floor = Constants.Floors.F1,
			pos = Vector3.new(34, 4, -24),
		},
		{
			room = Constants.Rooms.F1_MR_Meeting,
			floor = Constants.Floors.F1,
			pos = Vector3.new(-28, 4, -24),
		},
		{
			room = Constants.Rooms.F1_EL_StudentExec,
			floor = Constants.Floors.F1,
			pos = Vector3.new(30, 4, 24),
		},
	}
	for i = 1, count do
		local def = manSpawns[((i - 1) % #manSpawns) + 1]
		local spawnPos = def.pos
		if DEPS.mapLayout and typeof(DEPS.mapLayout.Rooms) == "table" then
			local roomSpec = DEPS.mapLayout.Rooms[def.room]
			if roomSpec and roomSpec.center then
				spawnPos = roomSpec.center
			end
		end
		local floorId = def.floor :: Types.FloorId
		spawnPos = Vector3.new(spawnPos.X, getGroundedFloorY(spawnPos.Y, floorId, 2.75), spawnPos.Z)
		local id = string.format("ManekinPenyiaran_%d", i)
		table.insert(MANNEQUINS, {
			id = id,
			entityType = Constants.Entities.ManekinPenyiaran,
			state = "FrozenObserved",
			floor = floorId,
			room = def.room :: Types.RoomId,
			position = spawnPos,
			yawRad = 0,
			targetUserId = nil,
			attackCooldown = 0,
			currentSpeed = 0,
			observedByUserId = nil,
		})
		EntityRigBuilder.createRig(id, Constants.Entities.ManekinPenyiaran, spawnPos)
	end
end

function EntityAIService.applyModifierSpec(spec: any)
	if not spec then
		STALKER_SPEED_MULTIPLIER = 1.0
		MANNEQUIN_MULTIPLIER = 1.0
		MAX_MANNEQUINS = 2
		return
	end
	STALKER_SPEED_MULTIPLIER = if typeof(spec.stalkerSpeedMultiplier) == "number"
		then spec.stalkerSpeedMultiplier
		else 1.0
	MANNEQUIN_MULTIPLIER = if typeof(spec.mannequinMultiplier) == "number"
		then spec.mannequinMultiplier
		else 1.0
	MAX_MANNEQUINS = if typeof(spec.maxMannequins) == "number" then spec.maxMannequins else 2

	if ACTIVE then
		local desired = math.clamp(
			math.floor(math.max(1, SCALING.mannequinCount) * MANNEQUIN_MULTIPLIER + 0.5),
			1,
			MAX_MANNEQUINS
		)
		if #MANNEQUINS ~= desired then
			-- Recreate only mannequins cleanly, keeping stalker rig intact
			for _, m in ipairs(MANNEQUINS) do
				local oldRig = EntityRigBuilder.getRig(m.id)
				if oldRig then
					oldRig:Destroy()
				end
			end
			rebuildMannequins(desired)
		end
	end
end

function EntityAIService.spawnForRound(scaling: Types.MatchScaling)
	SCALING = scaling
	ENRAGED_BLACKOUT = false
	ACTIVE = true
	SPAWN_GRACE_REMAINING_SEC = 25.0
	FALLBACK_INDEX = 1
	EntityRigBuilder.destroyAll()

	local stalkerStart = Vector3.new(-68, 4, -18)
	local stalkerFloor: Types.FloorId = Constants.Floors.F1
	local stalkerRoom: Types.RoomId? = Constants.Rooms.F1_DS_Dean

	if DEPS.mapLayout and typeof(DEPS.mapLayout.Rooms) == "table" then
		local deanRoom = DEPS.mapLayout.Rooms[Constants.Rooms.F1_DS_Dean]
			or DEPS.mapLayout.Rooms[Constants.Rooms.F1_DeanCorridor]
		if deanRoom and deanRoom.center then
			stalkerStart = deanRoom.center
		end
	end
	stalkerStart = Vector3.new(
		stalkerStart.X,
		getGroundedFloorY(stalkerStart.Y, stalkerFloor, 3.0),
		stalkerStart.Z
	)

	STALKER = {
		id = "SangPengujiMalam_1",
		entityType = Constants.Entities.SangPengujiMalam,
		internalState = "Patrol",
		floor = stalkerFloor,
		room = stalkerRoom,
		position = stalkerStart,
		yawRad = 0,
		currentWaypointId = findNearestWaypointId(stalkerStart, stalkerFloor),
		pathQueue = {},
		targetUserId = nil,
		noiseTargetPos = nil,
		noiseTargetFloor = nil,
		stateTimer = 0,
		attackCooldown = 0,
		currentSpeed = scaling.stalkerPatrolSpeed * STALKER_SPEED_MULTIPLIER,
		lastTargetSwitchTime = 0,
		recentlyTargeted = {},
	}
	EntityRigBuilder.createRig(STALKER.id, Constants.Entities.SangPengujiMalam, stalkerStart)

	local manCount = math.clamp(
		math.floor(math.max(1, scaling.mannequinCount) * MANNEQUIN_MULTIPLIER + 0.5),
		1,
		MAX_MANNEQUINS
	)
	rebuildMannequins(manCount)
end

function EntityAIService.stopAll()
	ACTIVE = false
	ENRAGED_BLACKOUT = false
	BANISH_REMAINING_SEC = 0
	if STALKER then
		STALKER.currentSpeed = 0
		table.clear(STALKER.pathQueue)
	end
	for _, m in ipairs(MANNEQUINS) do
		m.currentSpeed = 0
		m.state = "FrozenObserved"
	end
	EntityRigBuilder.destroyAll()
end

function EntityAIService.banishAll(durationSec: number?)
	local dur = durationSec or 60.0
	BANISH_REMAINING_SEC = math.max(BANISH_REMAINING_SEC, dur)
	ENRAGED_BLACKOUT = false
	if STALKER then
		STALKER.currentSpeed = 0
		STALKER.targetUserId = nil
		table.clear(STALKER.pathQueue)
	end
	for _, m in ipairs(MANNEQUINS) do
		m.currentSpeed = 0
		m.targetUserId = nil
		m.state = "FrozenObserved"
	end
	EntityRigBuilder.destroyAll()
end

function EntityAIService.isBanished(): boolean
	return BANISH_REMAINING_SEC > 0
end

function EntityAIService.setEnragedBlackout(enabled: boolean)
	ENRAGED_BLACKOUT = enabled
	if STALKER and enabled then
		STALKER.internalState = "EnragedBlackout"
		STALKER.stateTimer = 0
	end
end

function EntityAIService.notifyNoiseSpike(position: Vector3, floor: Types.FloorId, heat: number)
	if not STALKER or not ACTIVE then
		return
	end
	if heat < BalanceConfig.NOISE_BAND_ELEVATED then
		return
	end
	if heat >= BalanceConfig.NOISE_BAND_LOUD then
		SPAWN_GRACE_REMAINING_SEC = 0
	end
	STALKER.noiseTargetPos = position
	STALKER.noiseTargetFloor = floor
	if STALKER.internalState ~= "Hunt" and STALKER.internalState ~= "EnragedBlackout" then
		STALKER.internalState = "InvestigateNoise"
		STALKER.pathQueue = computePath(STALKER.position, position, floor)
		STALKER.stateTimer = 0
	elseif heat >= BalanceConfig.NOISE_BAND_ZERG_BEACON then
		-- Extreme zerg noise hijacks investigation/hunt immediately
		STALKER.pathQueue = computePath(STALKER.position, position, floor)
	end
end

local function stepStalker(stalker: StalkerAgent, dt: number, nowSec: number)
	stalker.stateTimer += dt
	stalker.attackCooldown = math.max(0, stalker.attackCooldown - dt)

	local bestTarget = selectBestTargetForStalker(stalker, nowSec)
	local distToTarget = if bestTarget
		then (bestTarget.position - stalker.position).Magnitude
		else math.huge

	-- FSM transitions
	if ENRAGED_BLACKOUT then
		stalker.internalState = "EnragedBlackout"
	elseif stalker.internalState == "Patrol" then
		if
			bestTarget
			and (
				distToTarget <= HUNT_DETECT_RANGE
				or bestTarget.crowdNoise >= BalanceConfig.NOISE_BAND_ZERG_BEACON
			)
		then
			stalker.internalState = "Hunt"
			stalker.targetUserId = bestTarget.userId
			stalker.stateTimer = 0
		elseif bestTarget and distToTarget <= STALK_DETECT_RANGE then
			stalker.internalState = "Stalk"
			stalker.targetUserId = bestTarget.userId
			stalker.stateTimer = 0
		elseif stalker.noiseTargetPos then
			stalker.internalState = "InvestigateNoise"
			stalker.pathQueue =
				computePath(stalker.position, stalker.noiseTargetPos, stalker.noiseTargetFloor)
			stalker.stateTimer = 0
		end
	elseif stalker.internalState == "InvestigateNoise" then
		if bestTarget and distToTarget <= HUNT_DETECT_RANGE then
			stalker.internalState = "Hunt"
			stalker.targetUserId = bestTarget.userId
			stalker.stateTimer = 0
		elseif #stalker.pathQueue == 0 or stalker.stateTimer >= 14.0 then
			stalker.noiseTargetPos = nil
			stalker.internalState = "SearchLocker"
			stalker.stateTimer = 0
		end
	elseif stalker.internalState == "Stalk" then
		if not bestTarget then
			stalker.internalState = "Patrol"
			stalker.targetUserId = nil
			stalker.stateTimer = 0
		elseif
			distToTarget <= HUNT_DETECT_RANGE
			or bestTarget.crowdNoise >= BalanceConfig.NOISE_BAND_LOUD
		then
			stalker.internalState = "Hunt"
			stalker.targetUserId = bestTarget.userId
			stalker.stateTimer = 0
		elseif distToTarget > STALK_DETECT_RANGE * 1.4 or stalker.stateTimer >= 12.0 then
			stalker.internalState = "Patrol"
			stalker.stateTimer = 0
		end
	elseif stalker.internalState == "Hunt" then
		if not bestTarget then
			stalker.internalState = "SearchLocker"
			stalker.targetUserId = nil
			stalker.stateTimer = 0
		elseif distToTarget > HUNT_DETECT_RANGE * 1.9 and stalker.stateTimer >= 8.0 then
			stalker.internalState = "SearchLocker"
			stalker.stateTimer = 0
		else
			stalker.targetUserId = bestTarget.userId
			DEPS.playerStateService.addChaseSurvivalTime(bestTarget.userId, dt)
		end
	elseif stalker.internalState == "SearchLocker" then
		if bestTarget and distToTarget <= HUNT_DETECT_RANGE then
			stalker.internalState = "Hunt"
			stalker.targetUserId = bestTarget.userId
			stalker.stateTimer = 0
		elseif stalker.stateTimer >= SEARCH_DURATION_SEC then
			stalker.internalState = "Patrol"
			stalker.targetUserId = nil
			stalker.stateTimer = 0
		end
	end

	-- Movement speed & pathing per state
	local speed = SCALING.stalkerPatrolSpeed
	if stalker.internalState == "Patrol" then
		speed = SCALING.stalkerPatrolSpeed
		if #stalker.pathQueue == 0 then
			local pt, fl = pickRandomPatrolTarget()
			stalker.pathQueue = computePath(stalker.position, pt, fl)
		end
	elseif stalker.internalState == "InvestigateNoise" then
		speed = SCALING.stalkerPatrolSpeed * 1.15
		if #stalker.pathQueue == 0 and stalker.noiseTargetPos then
			stalker.pathQueue =
				computePath(stalker.position, stalker.noiseTargetPos, stalker.noiseTargetFloor)
		end
	elseif stalker.internalState == "Stalk" then
		speed = SCALING.stalkerPatrolSpeed * 0.95
		if bestTarget then
			stalker.pathQueue = computePath(stalker.position, bestTarget.position, bestTarget.floor)
		end
	elseif stalker.internalState == "Hunt" then
		speed = SCALING.stalkerHuntSpeed
		if bestTarget then
			stalker.pathQueue = { bestTarget.position }
		end
	elseif stalker.internalState == "SearchLocker" then
		speed = SCALING.stalkerPatrolSpeed * 0.55
	elseif stalker.internalState == "EnragedBlackout" then
		speed = SCALING.stalkerHuntSpeed * 1.12
		if bestTarget then
			stalker.targetUserId = bestTarget.userId
			stalker.pathQueue = computePath(stalker.position, bestTarget.position, bestTarget.floor)
			DEPS.playerStateService.addChaseSurvivalTime(bestTarget.userId, dt)
		elseif #stalker.pathQueue == 0 then
			local pt, fl = pickRandomPatrolTarget()
			stalker.pathQueue = computePath(stalker.position, pt, fl)
		end
	end

	stalker.currentSpeed = speed * STALKER_SPEED_MULTIPLIER
	local prevPos = stalker.position
	moveAlongPath(stalker, stalker.currentSpeed, dt)
	local moveDelta = stalker.position - prevPos
	if moveDelta.Magnitude > 1e-3 then
		stalker.yawRad = math.atan2(-moveDelta.X, -moveDelta.Z)
	end
	updateLocation(stalker)
	stalker.position = Vector3.new(
		stalker.position.X,
		getGroundedFloorY(stalker.position.Y, stalker.floor, 3.0),
		stalker.position.Z
	)
	local stalkerRig = EntityRigBuilder.getRig(stalker.id)
	if stalkerRig then
		EntityRigBuilder.updateRigPose(
			stalkerRig,
			stalker.entityType,
			stalker.position,
			stalker.yawRad,
			stalker.internalState,
			dt,
			false
		)
	end

	-- Attack check
	if stalker.attackCooldown <= 0 and bestTarget then
		local catchDist = (bestTarget.position - stalker.position).Magnitude
		if catchDist <= CATCH_DIST_STALKER then
			local downed = DEPS.playerStateService.downPlayer(
				bestTarget.userId,
				Constants.Entities.SangPengujiMalam
			)
			if downed then
				stalker.attackCooldown = ATTACK_COOLDOWN_SEC
				stalker.recentlyTargeted[bestTarget.userId] = nowSec
				stalker.targetUserId = nil
				stalker.internalState = "SearchLocker"
				stalker.stateTimer = 0
				emitCue({
					cueType = Constants.DirectorCueTypes.Jumpscare,
					soundKey = "JumpscareScreech",
					floor = stalker.floor,
					room = stalker.room,
					worldPosition = stalker.position,
					message = "SANG PENGUJI MALAM MENANGKAPMU!",
					intensity = 1.0,
					durationSec = 1.15,
				}, bestTarget.player)
				emitCue({
					cueType = Constants.DirectorCueTypes.SoundStinger,
					soundKey = "FootstepEntityHeavy",
					floor = stalker.floor,
					room = stalker.room,
					worldPosition = stalker.position,
				}, nil)
			end
		end
	end
end

local function stepMannequin(mannequin: MannequinAgent, dt: number)
	mannequin.attackCooldown = math.max(0, mannequin.attackCooldown - dt)
	local observed, observerId = isMannequinObserved(mannequin)
	mannequin.observedByUserId = observerId

	if observed then
		mannequin.state = "FrozenObserved"
		mannequin.currentSpeed = 0
		mannequin.position = Vector3.new(
			mannequin.position.X,
			getGroundedFloorY(mannequin.position.Y, mannequin.floor, 2.75),
			mannequin.position.Z
		)
		local frozenRig = EntityRigBuilder.getRig(mannequin.id)
		if frozenRig then
			EntityRigBuilder.updateRigPose(
				frozenRig,
				mannequin.entityType,
				mannequin.position,
				mannequin.yawRad,
				"FrozenObserved",
				dt,
				true
			)
		end
		return
	end

	mannequin.state = "WeepingStalk"
	local nearestState: any? = nil
	local nearestDist = math.huge
	for _, pState in pairs(DEPS.playerStateService.getAllStates()) do
		if pState.status == Constants.PlayerStatuses.Alive then
			local d = (pState.position - mannequin.position).Magnitude
			if d <= MANNEQUIN_ENGAGE_RANGE and d < nearestDist then
				nearestDist = d
				nearestState = pState
			end
		end
	end

	if not nearestState then
		mannequin.currentSpeed = 0
		mannequin.targetUserId = nil
		mannequin.position = Vector3.new(
			mannequin.position.X,
			getGroundedFloorY(mannequin.position.Y, mannequin.floor, 2.75),
			mannequin.position.Z
		)
		local idleRig = EntityRigBuilder.getRig(mannequin.id)
		if idleRig then
			EntityRigBuilder.updateRigPose(
				idleRig,
				mannequin.entityType,
				mannequin.position,
				mannequin.yawRad,
				"Idle",
				dt,
				false
			)
		end
		return
	end

	mannequin.targetUserId = nearestState.userId
	local speed = SCALING.mannequinSpeed or 15.0
	mannequin.currentSpeed = speed

	-- Keep mannequin grounded on floor plane (do not sink Y when target is crouching/downed)
	local targetFloorY = getGroundedFloorY(nearestState.position.Y, mannequin.floor, 2.75)
	local targetY = if math.abs(targetFloorY - mannequin.position.Y) < 6.0
		then getGroundedFloorY(mannequin.position.Y, mannequin.floor, 2.75)
		else targetFloorY
	local targetPos = Vector3.new(nearestState.position.X, targetY, nearestState.position.Z)
	local delta = targetPos - mannequin.position
	local dist = delta.Magnitude
	local stepDist = speed * dt
	if dist > 1e-3 then
		mannequin.yawRad = math.atan2(-delta.X, -delta.Z)
	end
	if dist <= stepDist then
		mannequin.position = targetPos
	elseif dist > 1e-4 then
		mannequin.position += delta.Unit * stepDist
	end
	updateLocation(mannequin)
	local manRig = EntityRigBuilder.getRig(mannequin.id)
	if manRig then
		EntityRigBuilder.updateRigPose(
			manRig,
			mannequin.entityType,
			mannequin.position,
			mannequin.yawRad,
			"WeepingStalk",
			dt,
			false
		)
	end

	if mannequin.attackCooldown <= 0 then
		if (nearestState.position - mannequin.position).Magnitude <= CATCH_DIST_MANNEQUIN then
			local downed = DEPS.playerStateService.downPlayer(
				nearestState.userId,
				Constants.Entities.ManekinPenyiaran
			)
			if downed then
				mannequin.attackCooldown = ATTACK_COOLDOWN_SEC + 1.0
				emitCue({
					cueType = Constants.DirectorCueTypes.Jumpscare,
					soundKey = "JumpscareScreech",
					floor = mannequin.floor,
					room = mannequin.room,
					worldPosition = mannequin.position,
					message = "MANEKIN PENYIARAN MENYERGAPMU!",
					intensity = 1.0,
					durationSec = 1.1,
				}, nearestState.player)
				emitCue({
					cueType = Constants.DirectorCueTypes.SoundStinger,
					soundKey = "FootstepMannequinScrape",
					floor = mannequin.floor,
					room = mannequin.room,
					worldPosition = mannequin.position,
				}, nil)
			end
		end
	end
end

function EntityAIService.step(dt: number, nowSec: number?)
	if not ACTIVE or dt <= 0 then
		return
	end
	if BANISH_REMAINING_SEC > 0 then
		BANISH_REMAINING_SEC = math.max(0, BANISH_REMAINING_SEC - dt)
		return
	end
	if SPAWN_GRACE_REMAINING_SEC > 0 then
		SPAWN_GRACE_REMAINING_SEC = math.max(0, SPAWN_GRACE_REMAINING_SEC - dt)
	end
	local clockNow = nowSec or (LAST_CLOCK_SEC + dt)
	LAST_CLOCK_SEC = clockNow
	if STALKER then
		stepStalker(STALKER, dt, clockNow)
	end
	for _, m in ipairs(MANNEQUINS) do
		stepMannequin(m, dt)
	end
end

function EntityAIService.getEntityPositions(): { Vector3 }
	local list: { Vector3 } = {}
	if STALKER then
		table.insert(list, STALKER.position)
	end
	for _, m in ipairs(MANNEQUINS) do
		table.insert(list, m.position)
	end
	return list
end

function EntityAIService.getSnapshots(): { Types.EntityRuntimeSnapshot }
	local snaps: { Types.EntityRuntimeSnapshot } = {}
	if STALKER then
		table.insert(snaps, {
			id = STALKER.id,
			entityType = STALKER.entityType,
			state = mapInternalToSnapshotState(STALKER.internalState),
			floor = STALKER.floor,
			room = STALKER.room,
			position = STALKER.position,
			yawRad = STALKER.yawRad,
			targetUserId = STALKER.targetUserId,
			currentSpeed = STALKER.currentSpeed,
			rigName = STALKER.id,
			isObserved = false,
		})
	end
	for _, m in ipairs(MANNEQUINS) do
		table.insert(snaps, {
			id = m.id,
			entityType = m.entityType,
			state = m.state,
			floor = m.floor,
			room = m.room,
			position = m.position,
			yawRad = m.yawRad,
			targetUserId = m.targetUserId,
			currentSpeed = m.currentSpeed,
			rigName = m.id,
			isObserved = m.observedByUserId ~= nil,
		})
	end
	return snaps
end

function EntityAIService.getStalkerDetailed(): StalkerAgent?
	return STALKER
end

function EntityAIService.getMannequins(): { MannequinAgent }
	return MANNEQUINS
end

return EntityAIService
