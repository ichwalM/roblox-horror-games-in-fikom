--!strict
--[[
	VitalsCodec.luau
	Fixed-width Luau `buffer` binary codec for PlayerVitalsSync (v1.1.0).
	Header (6B): u8 version, u8 count, f32 serverTime
	Record (20B/player):
	  [0..7]   f64 userId
	  [8]      u8 flagsA = status(3b) | movement(2b<<3) | floor(2b<<5) | flashlightOn(1b<<7)
	  [9]      u8 flagsB = roomIdx(5b, 0=nil/1..21) | carryingFuse(1b<<5) | voiceActive(1b<<6)
	  [10..15] u8 health, stamina, sanity, battery, crowdNoise, tapesCollected
	  [16..17] u16 bleedoutTenths (0..65535 => 0..6553.5s)
	  [18]     u8 reviveProgressPct (0..100 => 0.0..1.0)
	  [19]     u8 voiceNoise (0..100)
	20 players = 6 + 20 * 20 = 406 bytes/tick = 3.96 KB/s @ 10Hz (< 6.00 KB/s target).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local VitalsCodec = {}

VitalsCodec.VERSION = Constants.VitalsCodec.VERSION
VitalsCodec.HEADER_BYTES = Constants.VitalsCodec.HEADER_BYTES
VitalsCodec.RECORD_BYTES = Constants.VitalsCodec.RECORD_BYTES

local STATUS_ORDER: { Types.PlayerStatus } = Constants.PlayerStatusOrder :: any
local MOVEMENT_ORDER: { Types.MovementState } = Constants.MovementStateOrder :: any
local FLOOR_ORDER: { Types.FloorId } = Constants.FloorOrder :: any
local ROOM_ORDER: { Types.RoomId } = Constants.RoomOrder :: any

local STATUS_TO_INDEX: { [string]: number } = {}
for idx, val in ipairs(STATUS_ORDER) do
	STATUS_TO_INDEX[val] = idx - 1
end

local MOVEMENT_TO_INDEX: { [string]: number } = {}
for idx, val in ipairs(MOVEMENT_ORDER) do
	MOVEMENT_TO_INDEX[val] = idx - 1
end

local FLOOR_TO_INDEX: { [string]: number } = {}
for idx, val in ipairs(FLOOR_ORDER) do
	FLOOR_TO_INDEX[val] = idx - 1
end

local ROOM_TO_INDEX: { [string]: number } = {}
for idx, val in ipairs(ROOM_ORDER) do
	ROOM_TO_INDEX[val] = idx -- 1..21 (0 reserved for nil)
end

local function clampByte(val: number?): number
	if type(val) ~= "number" or val ~= val then
		return 0
	end
	return math.clamp(math.floor(val + 0.5), 0, 255)
end

local function clampPct(val: number?): number
	if type(val) ~= "number" or val ~= val then
		return 0
	end
	return math.clamp(math.floor(val + 0.5), 0, 100)
end

function VitalsCodec.getByteLength(playerCount: number): number
	local count = math.clamp(math.floor(playerCount), 0, 255)
	return VitalsCodec.HEADER_BYTES + count * VitalsCodec.RECORD_BYTES
end

function VitalsCodec.isBufferPacket(packet: any): boolean
	return typeof(packet) == "buffer"
end

function VitalsCodec.encodeBatch(payload: Types.PlayerVitalsBatchPayload): buffer
	local players = payload.players or {}
	local count = math.clamp(#players, 0, 255)
	local buf = buffer.create(VitalsCodec.HEADER_BYTES + count * VitalsCodec.RECORD_BYTES)

	buffer.writeu8(buf, 0, VitalsCodec.VERSION)
	buffer.writeu8(buf, 1, count)
	local serverTime = if type(payload.serverTime) == "number"
			and payload.serverTime == payload.serverTime
		then payload.serverTime
		else 0
	buffer.writef32(buf, 2, serverTime)

	for i = 1, count do
		local rec = players[i]
		local base = VitalsCodec.HEADER_BYTES + (i - 1) * VitalsCodec.RECORD_BYTES

		local userId = if type(rec.userId) == "number" and rec.userId == rec.userId
			then rec.userId
			else 0
		buffer.writef64(buf, base + 0, userId)

		local statusIdx = STATUS_TO_INDEX[rec.status] or 0
		local moveIdx = MOVEMENT_TO_INDEX[rec.movement] or 0
		local floorIdx = FLOOR_TO_INDEX[rec.floor] or 1
		local flashBit = if rec.flashlightOn then 1 else 0
		local flagsA = bit32.bor(
			bit32.band(statusIdx, 0x07),
			bit32.lshift(bit32.band(moveIdx, 0x03), 3),
			bit32.lshift(bit32.band(floorIdx, 0x03), 5),
			bit32.lshift(flashBit, 7)
		)
		buffer.writeu8(buf, base + 8, flagsA)

		local roomIdx = if rec.room ~= nil then (ROOM_TO_INDEX[rec.room] or 0) else 0
		local fuseBit = if rec.carryingFuse then 1 else 0
		local voiceBit = if rec.voiceActive then 1 else 0
		local flagsB = bit32.bor(
			bit32.band(roomIdx, 0x1F),
			bit32.lshift(fuseBit, 5),
			bit32.lshift(voiceBit, 6)
		)
		buffer.writeu8(buf, base + 9, flagsB)

		buffer.writeu8(buf, base + 10, clampPct(rec.health))
		buffer.writeu8(buf, base + 11, clampPct(rec.stamina))
		buffer.writeu8(buf, base + 12, clampPct(rec.sanity))
		buffer.writeu8(buf, base + 13, clampPct(rec.battery))
		buffer.writeu8(buf, base + 14, clampPct(rec.crowdNoise))
		buffer.writeu8(buf, base + 15, clampByte(rec.tapesCollected))

		local bleedoutTenths = 0
		if
			type(rec.bleedoutRemaining) == "number"
			and rec.bleedoutRemaining == rec.bleedoutRemaining
		then
			bleedoutTenths = math.clamp(math.floor(rec.bleedoutRemaining * 10 + 0.5), 0, 65535)
		end
		buffer.writeu16(buf, base + 16, bleedoutTenths)

		local revPct = 0
		if type(rec.reviveProgress) == "number" and rec.reviveProgress == rec.reviveProgress then
			revPct = math.clamp(math.floor(rec.reviveProgress * 100 + 0.5), 0, 100)
		end
		buffer.writeu8(buf, base + 18, revPct)
		buffer.writeu8(buf, base + 19, clampPct(rec.voiceNoise))
	end

	return buf
end

function VitalsCodec.decodeBatch(
	packet: Types.VitalsWirePacket,
	nameLookup: ((number) -> string)?
): Types.PlayerVitalsBatchPayload
	if typeof(packet) ~= "buffer" then
		-- Legacy table fallback for backward compatibility
		if type(packet) == "table" and type((packet :: any).players) == "table" then
			return packet :: Types.PlayerVitalsBatchPayload
		end
		return {
			serverTime = 0,
			players = {},
		}
	end

	local buf = packet :: buffer
	local bufLen = buffer.len(buf)
	if bufLen < VitalsCodec.HEADER_BYTES then
		return {
			serverTime = 0,
			players = {},
		}
	end

	local version = buffer.readu8(buf, 0)
	if version ~= VitalsCodec.VERSION then
		return {
			serverTime = 0,
			players = {},
		}
	end

	local count = buffer.readu8(buf, 1)
	local serverTime = buffer.readf32(buf, 2)
	local maxCount = math.floor((bufLen - VitalsCodec.HEADER_BYTES) / VitalsCodec.RECORD_BYTES)
	local safeCount = math.min(count, maxCount)

	local players: { Types.PlayerVitalRecord } = table.create(safeCount)
	for i = 1, safeCount do
		local base = VitalsCodec.HEADER_BYTES + (i - 1) * VitalsCodec.RECORD_BYTES
		local userId = buffer.readf64(buf, base + 0)
		local flagsA = buffer.readu8(buf, base + 8)
		local flagsB = buffer.readu8(buf, base + 9)

		local statusIdx = bit32.band(flagsA, 0x07) + 1
		local moveIdx = bit32.band(bit32.rshift(flagsA, 3), 0x03) + 1
		local floorIdx = bit32.band(bit32.rshift(flagsA, 5), 0x03) + 1
		local flashlightOn = bit32.band(bit32.rshift(flagsA, 7), 0x01) == 1

		local roomIdx = bit32.band(flagsB, 0x1F)
		local carryingFuse = bit32.band(bit32.rshift(flagsB, 5), 0x01) == 1
		local voiceActive = bit32.band(bit32.rshift(flagsB, 6), 0x01) == 1

		local status: Types.PlayerStatus = STATUS_ORDER[statusIdx] or "Alive"
		local movement: Types.MovementState = MOVEMENT_ORDER[moveIdx] or "Walk"
		local floor: Types.FloorId = FLOOR_ORDER[floorIdx] or "F1"
		local room: Types.RoomId? = if roomIdx > 0 then ROOM_ORDER[roomIdx] else nil

		local health = buffer.readu8(buf, base + 10)
		local stamina = buffer.readu8(buf, base + 11)
		local sanity = buffer.readu8(buf, base + 12)
		local battery = buffer.readu8(buf, base + 13)
		local crowdNoise = buffer.readu8(buf, base + 14)
		local tapesCollected = buffer.readu8(buf, base + 15)
		local bleedoutRemaining = buffer.readu16(buf, base + 16) / 10
		local reviveProgress = buffer.readu8(buf, base + 18) / 100
		local voiceNoise = buffer.readu8(buf, base + 19)

		local displayName = if nameLookup ~= nil
			then nameLookup(userId)
			else ("Mahasiswa_" .. tostring(userId))

		players[i] = {
			userId = userId,
			name = displayName,
			status = status,
			movement = movement,
			floor = floor,
			room = room,
			health = health,
			stamina = stamina,
			sanity = sanity,
			battery = battery,
			crowdNoise = crowdNoise,
			flashlightOn = flashlightOn,
			bleedoutRemaining = bleedoutRemaining,
			carryingFuse = carryingFuse,
			tapesCollected = tapesCollected,
			reviveProgress = reviveProgress,
			voiceActive = voiceActive,
			voiceNoise = voiceNoise,
		}
	end

	return {
		serverTime = serverTime,
		players = players,
	}
end

return VitalsCodec
