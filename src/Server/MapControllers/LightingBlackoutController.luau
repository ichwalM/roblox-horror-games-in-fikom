--!strict
--[[
	LightingBlackoutController.luau
	Controls floor-level fluorescent fixtures, localized room flickers, Phase 3 blackout surges,
	and AssetManifest.LightingPresets transitions across Gedung FIKOM UMI Makassar (F1..F4).
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetManifest = require(Shared:WaitForChild("AssetManifest"))
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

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
	F1 = true,
	F2 = true,
	F3 = true,
	F4 = true,
}
local buildingBlackout = false
local roomFlickerTimers: { [string]: number } = {}
local flickerAccum = 0

local MANAGED_EFFECTS: { { name: string, className: string } } = {
	{ name = Constants.LightingEffectNames.Atmosphere, className = "Atmosphere" },
	{ name = Constants.LightingEffectNames.ColorCorrection, className = "ColorCorrectionEffect" },
	{ name = Constants.LightingEffectNames.Bloom, className = "BloomEffect" },
	{ name = Constants.LightingEffectNames.DepthOfField, className = "DepthOfFieldEffect" },
}

-- Resolve/clone canonical post-effects DIRECTLY under Lighting.
-- Never touches Constants.LightingEffectNames.CCTVNightVision ("FikomCCTVNightVision").
local function resolveManagedEffect(name: string, className: string): Instance
	local direct = Lighting:FindFirstChild(name)
	if direct and direct.ClassName == className then
		return direct
	end
	local fxFolder = Lighting:FindFirstChild("HorrorEffects")
	if fxFolder then
		local template = fxFolder:FindFirstChild(name)
		if template and template.ClassName == className then
			local cloned = template:Clone()
			cloned.Name = name
			cloned.Parent = Lighting
			return cloned
		end
	end
	local created = Instance.new(className)
	created.Name = name
	created.Parent = Lighting
	return created
end

local function ensureActivePostEffects()
	for _, spec in ipairs(MANAGED_EFFECTS) do
		resolveManagedEffect(spec.name, spec.className)
	end
end

local function applyProps(target: Instance, props: { [string]: any }?)
	if not props then
		return
	end
	for k, v in pairs(props) do
		pcall(function()
			(target :: any)[k] = v
		end)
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
	floorPower = { F1 = true, F2 = true, F3 = true, F4 = true }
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
				else "F1_WS_WorkingSpace"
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

function LightingBlackoutController.setRoomsPower(roomIds: { Types.RoomId }, powered: boolean)
	local lookup: { [string]: boolean } = {}
	for _, rid in ipairs(roomIds) do
		lookup[rid] = true
	end
	for _, rec in ipairs(fixtures) do
		if lookup[rec.room] then
			local isOn = (not buildingBlackout) and powered
			rec.powered = isOn
			applyFixtureVisual(rec, isOn, 1.0)
		end
	end
end

function LightingBlackoutController.setAllInteriorRoomsDark()
	buildingBlackout = false
	for _, rec in ipairs(fixtures) do
		rec.powered = false
		applyFixtureVisual(rec, false, 1.0)
	end
	LightingBlackoutController.setLightingPreset("LockdownAmbient")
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
	applyProps(Lighting, preset.lighting)
	if preset.atmosphere then
		local atmo = resolveManagedEffect(Constants.LightingEffectNames.Atmosphere, "Atmosphere")
		applyProps(atmo, preset.atmosphere)
	end
	if preset.colorCorrection then
		local cc = resolveManagedEffect(
			Constants.LightingEffectNames.ColorCorrection,
			"ColorCorrectionEffect"
		)
		applyProps(cc, preset.colorCorrection)
	end
	if preset.bloom then
		local bloom = resolveManagedEffect(Constants.LightingEffectNames.Bloom, "BloomEffect")
		applyProps(bloom, preset.bloom)
	end
	if preset.depthOfField then
		local dof =
			resolveManagedEffect(Constants.LightingEffectNames.DepthOfField, "DepthOfFieldEffect")
		applyProps(dof, preset.depthOfField)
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
	floorPower = { F1 = true, F2 = true, F3 = true, F4 = true }
	table.clear(roomFlickerTimers)
	refreshAllFixtures()
	LightingBlackoutController.setLightingPreset("LockdownAmbient")
end

return LightingBlackoutController
