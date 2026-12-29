--!strict
--[[
	LightingBlackoutController.luau
	Controls floor-level fluorescent fixtures, localized room flickers, Phase 3 blackout surges,
	and AssetManifest.LightingPresets transitions across Gedung FIKOM (B1..F3).
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local AssetManifest = require(game:GetService("ReplicatedStorage").Shared.AssetManifest)
local Constants = require(game:GetService("ReplicatedStorage").Shared.Constants)
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)

export type FixtureRecord = {
	instance: BasePart,
	light: Light?,
	floor: Types.FloorId,
	room: Types.RoomId,
	baseBrightness: number,
	powered: boolean,
}

local LightingBlackoutController = {}

local fixtures: { FixtureRecord } = {}
local floorPower: { [Types.FloorId]: boolean } = {
	B1 = true,
	F1 = true,
	F2 = true,
	F3 = true,
}
local buildingBlackout = false
local roomFlickerTimers: { [string]: number } = {}
local flickerAccum = 0

local function ensureActivePostEffects()
	local fxFolder = Lighting:FindFirstChild("HorrorEffects")
	if fxFolder then
		for _, child in ipairs(fxFolder:GetChildren()) do
			if not Lighting:FindFirstChild(child.Name) then
				child:Clone().Parent = Lighting
			end
		end
	end
end

local function applyFixtureVisual(rec: FixtureRecord, effectiveOn: boolean, flickerDim: number?)
	if rec.light then
		rec.light.Enabled = effectiveOn
		if effectiveOn then
			rec.light.Brightness = rec.baseBrightness * (flickerDim or 1.0)
		end
	end
	rec.instance:SetAttribute("Powered", effectiveOn)
	if effectiveOn then
		rec.instance.Material = Enum.Material.Neon
	else
		rec.instance.Material = Enum.Material.SmoothPlastic
	end
end

local function refreshAllFixtures()
	for _, rec in ipairs(fixtures) do
		local isOn = (not buildingBlackout) and (floorPower[rec.floor] ~= false)
		rec.powered = isOn
		applyFixtureVisual(rec, isOn, 1.0)
	end
end

function LightingBlackoutController.bind(mapRoot: Folder)
	table.clear(fixtures)
	table.clear(roomFlickerTimers)
	buildingBlackout = false
	floorPower = { B1 = true, F1 = true, F2 = true, F3 = true }
	ensureActivePostEffects()

	for _, desc in ipairs(mapRoot:GetDescendants()) do
		if
			desc:IsA("BasePart")
			and CollectionService:HasTag(desc, Constants.Tags.FikomLightFixture)
		then
			local floorAttr = desc:GetAttribute("Floor")
			local roomAttr = desc:GetAttribute("Room")
			local floor: Types.FloorId = if typeof(floorAttr) == "string"
				then floorAttr :: Types.FloorId
				else "F1"
			local room: Types.RoomId = if typeof(roomAttr) == "string"
				then roomAttr :: Types.RoomId
				else "F1_MainLobby"
			local lightInst = desc:FindFirstChildWhichIsA("Light")
			local baseBright = if lightInst then lightInst.Brightness else 1.0
			table.insert(fixtures, {
				instance = desc,
				light = lightInst,
				floor = floor,
				room = room,
				baseBrightness = baseBright,
				powered = true,
			})
		end
	end
end

function LightingBlackoutController.setFloorPower(floor: Types.FloorId, powered: boolean)
	floorPower[floor] = powered
	for _, rec in ipairs(fixtures) do
		if rec.floor == floor then
			local isOn = (not buildingBlackout) and powered
			rec.powered = isOn
			applyFixtureVisual(rec, isOn, 1.0)
		end
	end
end

function LightingBlackoutController.setBuildingBlackout(blackout: boolean)
	buildingBlackout = blackout
	refreshAllFixtures()
	if blackout then
		LightingBlackoutController.setLightingPreset("BlackoutHunt")
	else
		LightingBlackoutController.setLightingPreset("LockdownAmbient")
	end
end

function LightingBlackoutController.flickerRoomLights(roomId: Types.RoomId, durationSec: number?)
	local dur = durationSec or 2.5
	if dur <= 0 then
		return
	end
	roomFlickerTimers[roomId] = math.max(roomFlickerTimers[roomId] or 0, dur)
end

function LightingBlackoutController.setLightingPreset(presetName: Types.LightingPresetName)
	local preset = AssetManifest.getLightingPreset(presetName)
	if not preset then
		return
	end
	if preset.lighting then
		for k, v in pairs(preset.lighting) do
			pcall(function()
				(Lighting :: any)[k] = v
			end)
		end
	end
	if preset.atmosphere then
		local atmo = Lighting:FindFirstChildWhichIsA("Atmosphere")
		if atmo then
			for k, v in pairs(preset.atmosphere) do
				pcall(function()
					(atmo :: any)[k] = v
				end)
			end
		end
	end
	if preset.colorCorrection then
		local cc = Lighting:FindFirstChildWhichIsA("ColorCorrectionEffect")
		if cc then
			for k, v in pairs(preset.colorCorrection) do
				pcall(function()
					(cc :: any)[k] = v
				end)
			end
		end
	end
	if preset.bloom then
		local bloom = Lighting:FindFirstChildWhichIsA("BloomEffect")
		if bloom then
			for k, v in pairs(preset.bloom) do
				pcall(function()
					(bloom :: any)[k] = v
				end)
			end
		end
	end
end

function LightingBlackoutController.step(dt: number)
	if dt <= 0 then
		return
	end
	flickerAccum += dt
	local hasActive = false
	for roomId, remaining in pairs(roomFlickerTimers) do
		local nextRem = remaining - dt
		if nextRem <= 0 then
			roomFlickerTimers[roomId] = nil
			for _, rec in ipairs(fixtures) do
				if rec.room == roomId then
					applyFixtureVisual(rec, rec.powered, 1.0)
				end
			end
		else
			roomFlickerTimers[roomId] = nextRem
			hasActive = true
		end
	end
	if hasActive then
		local pulseOn = math.sin(flickerAccum * 26.0) > -0.25
		local dim = if pulseOn then 0.95 else 0.12
		for _, rec in ipairs(fixtures) do
			if roomFlickerTimers[rec.room] ~= nil and rec.powered then
				applyFixtureVisual(rec, pulseOn, dim)
			end
		end
	end
end

function LightingBlackoutController.isBlackout(): boolean
	return buildingBlackout
end

function LightingBlackoutController.reset()
	buildingBlackout = false
	floorPower = { B1 = true, F1 = true, F2 = true, F3 = true }
	table.clear(roomFlickerTimers)
	refreshAllFixtures()
	LightingBlackoutController.setLightingPreset("LockdownAmbient")
end

return LightingBlackoutController
