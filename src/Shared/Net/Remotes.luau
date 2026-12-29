--!strict
--[[
	Remotes.luau
	Single source of truth registry for all 11 remotes in Constants.Remotes under
	ReplicatedStorage.Remotes (10 RemoteEvents + 1 UnreliableRemoteEvent).
	Also includes a 10Hz batching helper and payload byte-size estimator to verify
	the < 28 KB/s per-client server egress budget at 20 concurrent players.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

export type Batcher<T> = {
	push: (self: Batcher<T>, item: T) -> (),
	step: (self: Batcher<T>, dt: number, flushFn: (batch: { T }) -> ()) -> boolean,
	flush: (self: Batcher<T>, flushFn: (batch: { T }) -> ()) -> boolean,
	pendingCount: (self: Batcher<T>) -> number,
	clear: (self: Batcher<T>) -> (),
}

local Remotes = {}

local ORDERED_REMOTE_NAMES: { Types.RemoteName } = {
	Constants.Remotes.RoundStateSync,
	Constants.Remotes.PlayerVitalsSync,
	Constants.Remotes.ObjectiveSync,
	Constants.Remotes.InteractRequest,
	Constants.Remotes.ToggleFlashlight,
	Constants.Remotes.MovementStateRequest,
	Constants.Remotes.ReviveRequest,
	Constants.Remotes.CCTVPingRequest,
	Constants.Remotes.DirectorCue,
	Constants.Remotes.MatchSummarySync,
	Constants.Remotes.ProfileSync,
	Constants.Remotes.CodingPuzzleSync,
	Constants.Remotes.CodingPuzzleSubmit,
	Constants.Remotes.FlashlightAimUnreliable,
}

Remotes.ORDERED_REMOTE_NAMES = table.freeze(ORDERED_REMOTE_NAMES)

local function isUnreliableName(name: string): boolean
	return (Constants.UnreliableRemotes :: { [string]: boolean? })[name] == true
end

local function isValidRemoteName(name: string): boolean
	return (Constants.Remotes :: { [string]: string? })[name] ~= nil
end

local function getFolder(): Folder?
	local found = ReplicatedStorage:FindFirstChild(Constants.REMOTES_FOLDER_NAME)
	if found and found:IsA("Folder") then
		return found
	end
	return nil
end

--[[
	Idempotently creates ReplicatedStorage.Remotes and all 11 canonical remote instances.
	Server-side bootstrap entry point (aliased as `Remotes.initServer`).
]]
function Remotes.ensureRemotes(): Folder
	local folder = getFolder()
	if not folder then
		local created = Instance.new("Folder")
		created.Name = Constants.REMOTES_FOLDER_NAME
		created.Parent = ReplicatedStorage
		folder = created
	end

	local targetFolder = folder :: Folder
	for _, remoteName in ipairs(ORDERED_REMOTE_NAMES) do
		local expectedClass = if isUnreliableName(remoteName)
			then "UnreliableRemoteEvent"
			else "RemoteEvent"
		local existing = targetFolder:FindFirstChild(remoteName)
		if existing == nil then
			local inst = Instance.new(expectedClass)
			inst.Name = remoteName
			inst.Parent = targetFolder
		elseif existing.ClassName ~= expectedClass then
			existing:Destroy()
			local inst = Instance.new(expectedClass)
			inst.Name = remoteName
			inst.Parent = targetFolder
		end
	end

	return targetFolder
end

Remotes.initServer = Remotes.ensureRemotes

function Remotes.getRemote(name: Types.RemoteName): Instance
	if not isValidRemoteName(name) then
		error(string.format("[Remotes] Unknown remote name: %s", tostring(name)), 2)
	end
	local folder = Remotes.ensureRemotes()
	local inst = folder:FindFirstChild(name)
	if inst == nil then
		error(string.format("[Remotes] Missing remote instance: %s", tostring(name)), 2)
	end
	return inst
end

function Remotes.getEvent(name: Types.RemoteName): RemoteEvent
	if isUnreliableName(name) then
		error(
			string.format(
				"[Remotes] '%s' is an UnreliableRemoteEvent; use getUnreliableEvent()",
				tostring(name)
			),
			2
		)
	end
	local inst = Remotes.getRemote(name)
	if not inst:IsA("RemoteEvent") then
		error(string.format("[Remotes] '%s' is not a RemoteEvent", tostring(name)), 2)
	end
	return inst
end

function Remotes.getUnreliableEvent(name: Types.RemoteName): UnreliableRemoteEvent
	if not isUnreliableName(name) then
		error(
			string.format(
				"[Remotes] '%s' is a reliable RemoteEvent; use getEvent()",
				tostring(name)
			),
			2
		)
	end
	local inst = Remotes.getRemote(name)
	if not inst:IsA("UnreliableRemoteEvent") then
		error(string.format("[Remotes] '%s' is not an UnreliableRemoteEvent", tostring(name)), 2)
	end
	return inst
end

function Remotes.waitForRemote(name: Types.RemoteName, timeoutSec: number?): Instance
	if not isValidRemoteName(name) then
		error(string.format("[Remotes] Unknown remote name: %s", tostring(name)), 2)
	end
	local timeout = timeoutSec or 10.0
	local folder = ReplicatedStorage:WaitForChild(Constants.REMOTES_FOLDER_NAME, timeout)
	if not folder then
		error(
			string.format(
				"[Remotes] Timed out waiting for ReplicatedStorage.%s",
				Constants.REMOTES_FOLDER_NAME
			),
			2
		)
	end
	local inst = folder:WaitForChild(name, timeout)
	if not inst then
		error(string.format("[Remotes] Timed out waiting for remote '%s'", tostring(name)), 2)
	end
	return inst
end

-- Approximate Roblox binary replication wire cost of a Luau payload (bytes),
-- accounting for dictionary-interned repeated table keys and compact integer packing.
local function estimateValueBytes(
	value: any,
	visited: { [any]: boolean },
	seenKeys: { [string]: boolean },
	depth: number
): number
	if depth > 10 then
		return 1
	end
	local t = typeof(value)
	if t == "nil" then
		return 1
	elseif t == "boolean" then
		return 1
	elseif t == "number" then
		local n = value :: number
		if n == math.floor(n) and n >= 0 and n <= 255 then
			return 2
		end
		return 5
	elseif t == "string" then
		return 2 + #(value :: string)
	elseif t == "buffer" then
		return 2 + buffer.len(value :: buffer)
	elseif t == "Vector3" then
		return 13
	elseif t == "Vector2" then
		return 9
	elseif t == "CFrame" then
		return 25
	elseif t == "Color3" then
		return 7
	elseif t == "Instance" then
		return 5
	elseif t == "EnumItem" then
		return 2
	elseif t == "table" then
		if visited[value] then
			return 2
		end
		visited[value] = true
		local bytes = 2
		for k, v in pairs(value :: { [any]: any }) do
			if type(k) == "number" then
				bytes += 1
			elseif type(k) == "string" then
				if seenKeys[k] then
					bytes += 1
				else
					seenKeys[k] = true
					bytes += 2 + #k
				end
			else
				bytes += estimateValueBytes(k, visited, seenKeys, depth + 1)
			end
			bytes += estimateValueBytes(v, visited, seenKeys, depth + 1)
		end
		return bytes
	end
	return 8
end

function Remotes.estimatePayloadBytes(payload: any): number
	local visited: { [any]: boolean } = {}
	local seenKeys: { [string]: boolean } = {}
	return estimateValueBytes(payload, visited, seenKeys, 0)
end

--[[
	Estimates steady-state server egress (KB/s per client) given payload size and send Hz.
]]
function Remotes.estimateEgressKBps(payload: any, hz: number?): number
	local rate = hz or Constants.NETWORK_HZ
	local bytesPerSec = Remotes.estimatePayloadBytes(payload) * math.max(0, rate)
	return bytesPerSec / 1024
end

-- Lightweight 10Hz accumulator batcher for outbound high-frequency queues.
function Remotes.createBatcher<T>(intervalSec: number?): Batcher<T>
	local interval = if intervalSec ~= nil and intervalSec > 0
		then intervalSec
		else Constants.NETWORK_TICK_SEC
	local accum = 0
	local queue: { T } = {}

	local batcher = {}

	function batcher.push(_self: any, item: T)
		table.insert(queue, item)
	end

	function batcher.flush(_self: any, flushFn: (batch: { T }) -> ()): boolean
		if #queue == 0 then
			return false
		end
		local snapshot = table.clone(queue)
		table.clear(queue)
		accum = 0
		flushFn(snapshot)
		return true
	end

	function batcher.step(_self: any, dt: number, flushFn: (batch: { T }) -> ()): boolean
		if dt > 0 and dt == dt then
			accum += dt
		end
		if accum < interval then
			return false
		end
		accum -= interval
		if accum > interval then
			accum = 0
		end
		if #queue == 0 then
			return false
		end
		local snapshot = table.clone(queue)
		table.clear(queue)
		flushFn(snapshot)
		return true
	end

	function batcher.pendingCount(_self: any): number
		return #queue
	end

	function batcher.clear(_self: any)
		table.clear(queue)
		accum = 0
	end

	return (batcher :: any) :: Batcher<T>
end

return Remotes
