--!strict
--[[
	ProfileService.luau
	Persistent player profile & 12-tape Lore Archive service for "MALAM DI GEDUNG FIKOM" (v1.1.0).
	Uses DataStoreService wrapped in pcall with bounded retries, gracefully degrading to
	in-memory session profiles in unpublished Studio places or headless Lune simulations.
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

export type ServiceDeps = {
	onProfileSync: ((player: Player, payload: Types.ProfileSyncPayload) -> ())?,
	dataStoreOverride: any?,
}

local ProfileService = {}

local DEPS: ServiceDeps = {}
local DATASTORE: any = nil
local DATASTORE_INITIALIZED = false

local PROFILES: { [number]: Types.PlayerProfileData } = {}
local PLAYER_REFS: { [number]: Player } = {}

local function getDataStore(): any
	if DEPS.dataStoreOverride then
		return DEPS.dataStoreOverride
	end
	if DATASTORE_INITIALIZED then
		return DATASTORE
	end
	DATASTORE_INITIALIZED = true
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(Constants.Profile.DATASTORE_NAME)
	end)
	if ok and store then
		DATASTORE = store
	else
		DATASTORE = nil
	end
	return DATASTORE
end

local function makeDefaultProfile(): Types.PlayerProfileData
	return {
		schemaVersion = Constants.Profile.SCHEMA_VERSION,
		matchesPlayed = 0,
		matchesEscaped = 0,
		totalTapesCollected = 0,
		totalRevives = 0,
		totalCctvPings = 0,
		unlockedTapeIds = {},
		unlockedTitles = {},
		equippedTitle = nil,
		lastModifierPlayed = nil,
	}
end

local function sanitizeProfile(raw: any): Types.PlayerProfileData
	local profile = makeDefaultProfile()
	if typeof(raw) ~= "table" then
		return profile
	end
	if typeof(raw.matchesPlayed) == "number" and raw.matchesPlayed >= 0 then
		profile.matchesPlayed = math.floor(raw.matchesPlayed)
	end
	if typeof(raw.matchesEscaped) == "number" and raw.matchesEscaped >= 0 then
		profile.matchesEscaped = math.floor(raw.matchesEscaped)
	end
	if typeof(raw.totalTapesCollected) == "number" and raw.totalTapesCollected >= 0 then
		profile.totalTapesCollected = math.floor(raw.totalTapesCollected)
	end
	if typeof(raw.totalRevives) == "number" and raw.totalRevives >= 0 then
		profile.totalRevives = math.floor(raw.totalRevives)
	end
	if typeof(raw.totalCctvPings) == "number" and raw.totalCctvPings >= 0 then
		profile.totalCctvPings = math.floor(raw.totalCctvPings)
	end
	if typeof(raw.unlockedTapeIds) == "table" then
		local seen: { [string]: boolean } = {}
		for _, id in ipairs(raw.unlockedTapeIds) do
			if typeof(id) == "string" and #id > 0 and not seen[id] then
				seen[id] = true
				table.insert(profile.unlockedTapeIds, id)
			end
		end
	end
	if typeof(raw.unlockedTitles) == "table" then
		local seenTitles: { [string]: boolean } = {}
		for _, t in ipairs(raw.unlockedTitles) do
			if typeof(t) == "string" and #t > 0 and not seenTitles[t] then
				seenTitles[t] = true
				table.insert(profile.unlockedTitles, t)
			end
		end
	end
	if typeof(raw.equippedTitle) == "string" then
		profile.equippedTitle = raw.equippedTitle
	end
	if
		typeof(raw.lastModifierPlayed) == "string"
		and Constants.NightModifiers[raw.lastModifierPlayed] ~= nil
	then
		profile.lastModifierPlayed = raw.lastModifierPlayed :: Types.NightModifierId
	end
	return profile
end

local function cloneProfile(profile: Types.PlayerProfileData): Types.PlayerProfileData
	return {
		schemaVersion = profile.schemaVersion,
		matchesPlayed = profile.matchesPlayed,
		matchesEscaped = profile.matchesEscaped,
		totalTapesCollected = profile.totalTapesCollected,
		totalRevives = profile.totalRevives,
		totalCctvPings = profile.totalCctvPings,
		unlockedTapeIds = table.clone(profile.unlockedTapeIds),
		unlockedTitles = table.clone(profile.unlockedTitles),
		equippedTitle = profile.equippedTitle,
		lastModifierPlayed = profile.lastModifierPlayed,
	}
end

local function makeKey(userId: number): string
	return "player_" .. tostring(userId)
end

local function hasValue(list: { string }, target: string): boolean
	for _, v in ipairs(list) do
		if v == target then
			return true
		end
	end
	return false
end

local function grantTitle(profile: Types.PlayerProfileData, title: string)
	if not hasValue(profile.unlockedTitles, title) then
		table.insert(profile.unlockedTitles, title)
		if profile.equippedTitle == nil then
			profile.equippedTitle = title
		end
	end
end

local function syncToClient(userId: number, newlyUnlockedTapeId: string?)
	local player = PLAYER_REFS[userId]
	local profile = PROFILES[userId]
	if not player or not profile or not DEPS.onProfileSync then
		return
	end
	DEPS.onProfileSync(player, {
		userId = userId,
		profile = cloneProfile(profile),
		newlyUnlockedTapeId = newlyUnlockedTapeId,
	})
end

function ProfileService.init(deps: ServiceDeps?)
	if deps then
		DEPS = deps
		if deps.dataStoreOverride then
			DATASTORE = deps.dataStoreOverride
			DATASTORE_INITIALIZED = true
		end
	end
end

function ProfileService.loadProfile(player: Player): Types.PlayerProfileData
	local userId = player.UserId
	PLAYER_REFS[userId] = player

	local existing = PROFILES[userId]
	if existing then
		syncToClient(userId, nil)
		return cloneProfile(existing)
	end

	local store = getDataStore()
	local loadedRaw: any = nil
	if store then
		local key = makeKey(userId)
		for _ = 1, Constants.Profile.MAX_RETRIES do
			local ok, result = pcall(function()
				return store:GetAsync(key)
			end)
			if ok then
				loadedRaw = result
				break
			end
		end
	end

	local profile = sanitizeProfile(loadedRaw)
	PROFILES[userId] = profile
	syncToClient(userId, nil)
	return cloneProfile(profile)
end

function ProfileService.getProfile(userId: number): Types.PlayerProfileData?
	local profile = PROFILES[userId]
	if not profile then
		return nil
	end
	return cloneProfile(profile)
end

function ProfileService.unlockTape(userId: number, tapeId: string): boolean
	if typeof(tapeId) ~= "string" or #tapeId == 0 then
		return false
	end
	local profile = PROFILES[userId]
	if not profile then
		profile = makeDefaultProfile()
		PROFILES[userId] = profile
	end

	local isNew = false
	if not hasValue(profile.unlockedTapeIds, tapeId) then
		table.insert(profile.unlockedTapeIds, tapeId)
		isNew = true
	end
	profile.totalTapesCollected += 1

	if #profile.unlockedTapeIds >= 12 then
		grantTitle(profile, "Arsiparis Skripsi 1998")
	elseif #profile.unlockedTapeIds >= 3 then
		grantTitle(profile, "Peneliti Malam")
	end

	syncToClient(userId, if isNew then tapeId else nil)
	return isNew
end

function ProfileService.recordMatchResult(
	userId: number,
	stats: Types.PlayerMatchStat,
	escaped: boolean,
	modifierId: Types.NightModifierId?
)
	local profile = PROFILES[userId]
	if not profile then
		profile = makeDefaultProfile()
		PROFILES[userId] = profile
	end

	profile.matchesPlayed += 1
	if escaped then
		profile.matchesEscaped += 1
		grantTitle(profile, "Penyintas FIKOM")
	end
	if stats then
		profile.totalRevives += math.max(0, stats.revivesPerformed or 0)
		profile.totalCctvPings += math.max(0, stats.cctvPingsSent or 0)
	end
	if modifierId and Constants.NightModifiers[modifierId] ~= nil then
		profile.lastModifierPlayed = modifierId
	end

	if profile.totalRevives >= 3 then
		grantTitle(profile, "Penyelamat Regu")
	end
	if profile.totalCctvPings >= 5 then
		grantTitle(profile, "Mata CCTV")
	end

	syncToClient(userId, nil)
end

function ProfileService.saveProfile(userId: number): boolean
	local profile = PROFILES[userId]
	if not profile then
		return false
	end
	local store = getDataStore()
	if not store then
		return false
	end

	local key = makeKey(userId)
	local snapshot = cloneProfile(profile)
	for _ = 1, Constants.Profile.MAX_RETRIES do
		local ok = pcall(function()
			store:SetAsync(key, snapshot)
		end)
		if ok then
			return true
		end
	end
	return false
end

function ProfileService.saveAll()
	for userId in pairs(PROFILES) do
		ProfileService.saveProfile(userId)
	end
end

function ProfileService.removePlayer(userId: number)
	ProfileService.saveProfile(userId)
	PROFILES[userId] = nil
	PLAYER_REFS[userId] = nil
end

return ProfileService
