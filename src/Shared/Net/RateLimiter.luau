--!strict
--[[
	RateLimiter.luau
	Server-side per-player token-bucket rate limiter & anti-exploit runtime validators
	for "MALAM DI GEDUNG FIKOM" (20-Player Cooperative Horror).
	Owned by `net-ui-dev`.
]]

export type BucketRule = {
	capacity: number,
	refillPerSec: number,
	minIntervalSec: number?,
}

export type RulesMap = { [string]: BucketRule }

type TokenState = {
	tokens: number,
	lastRefillSec: number,
	lastAllowSec: number,
}

export type Limiter = {
	allow: (self: Limiter, playerId: number, action: string?, nowSec: number?) -> boolean,
	removePlayer: (self: Limiter, playerId: number) -> (),
	resetPlayer: (self: Limiter, playerId: number) -> (),
	clearAll: (self: Limiter) -> (),
	getPlayerCount: (self: Limiter) -> number,
}

local RateLimiter = {}
RateLimiter.__index = RateLimiter

-- Canonical default per-action rules aligned with docs/ARCHITECTURE.md Section 5.
local DEFAULT_RULES: RulesMap = {
	default = {
		capacity = 6,
		refillPerSec = 4,
		minIntervalSec = 0.05,
	},
	InteractRequest = {
		capacity = 5,
		refillPerSec = 3,
		minIntervalSec = 0.1,
	},
	ToggleFlashlight = {
		capacity = 4,
		refillPerSec = 2,
		minIntervalSec = 0.12,
	},
	MovementStateRequest = {
		capacity = 8,
		refillPerSec = 5,
		minIntervalSec = 0.06,
	},
	ReviveRequest = {
		capacity = 4,
		refillPerSec = 2,
		minIntervalSec = 0.15,
	},
	CCTVPingRequest = {
		capacity = 2,
		refillPerSec = 1,
		minIntervalSec = 0.5,
	},
	FlashlightAimUnreliable = {
		capacity = 15,
		refillPerSec = 12,
		minIntervalSec = 0.05,
	},
}

RateLimiter.DEFAULT_RULES = DEFAULT_RULES

-- Static Anti-Exploit Runtime Validators

function RateLimiter.isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function RateLimiter.isFiniteVector3(value: any): boolean
	if typeof(value) ~= "Vector3" then
		return false
	end
	local v = value :: Vector3
	return RateLimiter.isFiniteNumber(v.X)
		and RateLimiter.isFiniteNumber(v.Y)
		and RateLimiter.isFiniteNumber(v.Z)
end

function RateLimiter.isValidUnitVector(value: any, tolerance: number?): boolean
	if not RateLimiter.isFiniteVector3(value) then
		return false
	end
	local tol = if tolerance ~= nil and RateLimiter.isFiniteNumber(tolerance)
		then math.max(tolerance, 1e-4)
		else 0.08
	local mag = (value :: Vector3).Magnitude
	return RateLimiter.isFiniteNumber(mag) and math.abs(mag - 1.0) <= tol
end

function RateLimiter.isWithinDistance(a: Vector3, b: Vector3, maxDistance: number): boolean
	if
		not RateLimiter.isFiniteVector3(a)
		or not RateLimiter.isFiniteVector3(b)
		or not RateLimiter.isFiniteNumber(maxDistance)
		or maxDistance < 0
	then
		return false
	end
	return (a - b).Magnitude <= maxDistance
end

local function cloneRule(rule: BucketRule): BucketRule
	return {
		capacity = math.max(1, rule.capacity),
		refillPerSec = math.max(0.01, rule.refillPerSec),
		minIntervalSec = if rule.minIntervalSec ~= nil and rule.minIntervalSec > 0
			then rule.minIntervalSec
			else 0,
	}
end

--[[
	Constructs a RateLimiter supporting two call forms:
	1) RateLimiter.new(rulesTable?) — action-keyed per-player token bucket (defaults to DEFAULT_RULES)
	2) RateLimiter.new(capacity, refillPerSec, minIntervalSec?) — single-rule limiter (SHARED_CONTRACTS)
]]
function RateLimiter.new(
	rulesOrCapacity: (RulesMap | number)?,
	refillPerSec: number?,
	minIntervalSec: number?
): Limiter
	local rules: RulesMap = {}
	local defaultRule: BucketRule = cloneRule(DEFAULT_RULES.default)

	if type(rulesOrCapacity) == "number" then
		defaultRule = cloneRule({
			capacity = rulesOrCapacity,
			refillPerSec = refillPerSec or 2,
			minIntervalSec = minIntervalSec,
		})
		rules.default = defaultRule
	else
		for key, rule in pairs(DEFAULT_RULES) do
			rules[key] = cloneRule(rule)
		end
		if type(rulesOrCapacity) == "table" then
			for key, rule in pairs(rulesOrCapacity :: RulesMap) do
				if type(key) == "string" and type(rule) == "table" then
					rules[key] = cloneRule(rule)
				end
			end
		end
		defaultRule = rules.default or cloneRule(DEFAULT_RULES.default)
	end

	local self = setmetatable({
		_rules = rules,
		_defaultRule = defaultRule,
		_buckets = {} :: { [number]: { [string]: TokenState } },
	}, RateLimiter)

	return (self :: any) :: Limiter
end

function RateLimiter.allow(
	self: any,
	playerId: number,
	actionOrNow: (string | number)?,
	nowSec: number?
): boolean
	if not RateLimiter.isFiniteNumber(playerId) then
		return false
	end

	local actionKey = "default"
	local now: number = 0
	if type(actionOrNow) == "string" then
		actionKey = actionOrNow
		now = if nowSec ~= nil and RateLimiter.isFiniteNumber(nowSec) then nowSec else os.clock()
	elseif type(actionOrNow) == "number" and RateLimiter.isFiniteNumber(actionOrNow) then
		now = actionOrNow
	else
		now = if nowSec ~= nil and RateLimiter.isFiniteNumber(nowSec) then nowSec else os.clock()
	end

	local rule: BucketRule = self._rules[actionKey] or self._defaultRule
	local playerBuckets: { [string]: TokenState }? = self._buckets[playerId]
	if playerBuckets == nil then
		playerBuckets = {}
		self._buckets[playerId] = playerBuckets
	end

	local state: TokenState? = (playerBuckets :: { [string]: TokenState })[actionKey]
	if state == nil then
		local fresh: TokenState = {
			tokens = rule.capacity - 1,
			lastRefillSec = now,
			lastAllowSec = now,
		}
		(playerBuckets :: { [string]: TokenState })[actionKey] = fresh
		return true
	end

	local current = state :: TokenState
	local elapsed = math.max(0, now - current.lastRefillSec)
	current.tokens = math.min(rule.capacity, current.tokens + elapsed * rule.refillPerSec)
	current.lastRefillSec = now

	local minInterval = rule.minIntervalSec or 0
	if minInterval > 0 and (now - current.lastAllowSec) < minInterval then
		return false
	end

	if current.tokens < 1 then
		return false
	end

	current.tokens -= 1
	current.lastAllowSec = now
	return true
end

function RateLimiter.removePlayer(self: any, playerId: number)
	self._buckets[playerId] = nil
end

function RateLimiter.resetPlayer(self: any, playerId: number)
	self._buckets[playerId] = nil
end

function RateLimiter.clearAll(self: any)
	table.clear(self._buckets)
end

function RateLimiter.getPlayerCount(self: any): number
	local count = 0
	for _ in pairs(self._buckets) do
		count += 1
	end
	return count
end

return RateLimiter
