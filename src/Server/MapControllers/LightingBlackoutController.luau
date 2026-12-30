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
	baseRange: number,
	baseColor: Color3,
	basePartColor: Color3,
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
local roomFlickerDurations: { [string]: number } = {}
local flickerAccum = 0

local COLD_NEON_BUZZ_COLOR = Color3.fromRGB(168, 212, 232)
local COOL_DEAD_TUBE_COLOR = Color3.fromRGB(72, 78, 84)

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

local function computeRoomPhaseOffset(roomId: string): number
	local hash = 0
	for i = 1, #roomId do
		hash = (hash * 31 + string.byte(roomId, i)) % 997
	end
	return (hash / 997) * 6.28318
end

local function applyFixtureVisual(
	rec: FixtureRecord,
	effectiveOn: boolean,
	flickerDim: number?,
	tintAlpha: number?,
	authoritativePowered: boolean?
)
	local dim = flickerDim or 1.0
	local alpha = math.clamp(tintAlpha or 0.0, 0.0, 1.0)
	local reportedPower = if authoritativePowered ~= nil then authoritativePowered else effectiveOn

	if rec.light then
		local flickerCutout = (dim <= 0.01)
		local isRangedLight = rec.light:IsA("PointLight")
			or rec.light:IsA("SpotLight")
			or rec.light:IsA("SurfaceLight")
		if effectiveOn then
			rec.light.Enabled = true
			rec.light.Brightness = rec.baseBrightness * dim
			if isRangedLight then
				(rec.light :: PointLight).Range = rec.baseRange
					* (0.86 + 0.14 * math.clamp(dim, 0.0, 1.2))
			end
			rec.light.Color = rec.baseColor:Lerp(COLD_NEON_BUZZ_COLOR, alpha)
		elseif flickerCutout then
			-- Brief flicker stutter dip drops to black momentarily
			rec.light.Enabled = false
			rec.light.Brightness = 0.0
		else
			-- Keep dim navigable emergency moonlight in unpowered rooms so doorways & walls stay visible
			rec.light.Enabled = true
			local emergencyScale = if buildingBlackout then 0.14 else 0.28
			local minB = if buildingBlackout then 0.10 else 0.22
			local maxB = if buildingBlackout then 0.18 else 0.34
			rec.light.Brightness = math.clamp(rec.baseBrightness * emergencyScale, minB, maxB)
			if isRangedLight then
				(rec.light :: PointLight).Range = rec.baseRange * 0.90
			end
			rec.light.Color = Color3.fromRGB(138, 166, 206)
		end
	end

	rec.instance:SetAttribute("Powered", reportedPower)
	if effectiveOn then
		rec.instance.Material = Enum.Material.Neon
		rec.instance.Color = rec.basePartColor:Lerp(COLD_NEON_BUZZ_COLOR, alpha * 0.65)
	else
		rec.instance.Material = Enum.Material.SmoothPlastic
		rec.instance.Color = if alpha > 0.01
			then rec.basePartColor:Lerp(COOL_DEAD_TUBE_COLOR, 0.55)
			else rec.basePartColor
	end
end

local function refreshAllFixtures()
	for _, rec in ipairs(fixtures) do
		local isOn = (not buildingBlackout) and (floorPower[rec.floor] ~= false)
		rec.powered = isOn
		applyFixtureVisual(rec, isOn, 1.0, 0.0, isOn)
	end
end

function LightingBlackoutController.bind(mapRoot: Folder)
	table.clear(fixtures)
	table.clear(roomFlickerTimers)
	table.clear(roomFlickerDurations)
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
			local baseRange = 32.0
			if
				lightInst
				and (
					lightInst:IsA("PointLight")
					or lightInst:IsA("SpotLight")
					or lightInst:IsA("SurfaceLight")
				)
			then
				baseRange = (lightInst :: PointLight).Range
			end
			local baseColor = if lightInst and lightInst.Color then lightInst.Color else desc.Color
			table.insert(fixtures, {
				instance = desc,
				light = lightInst,
				floor = floor,
				room = room,
				baseBrightness = baseBright,
				baseRange = baseRange,
				baseColor = baseColor,
				basePartColor = desc.Color,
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
			applyFixtureVisual(rec, isOn, 1.0, 0.0, isOn)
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
			applyFixtureVisual(rec, isOn, 1.0, 0.0, isOn)
		end
	end
end

function LightingBlackoutController.setRoomLight(roomId: Types.RoomId, powered: boolean)
	LightingBlackoutController.setRoomsPower({ roomId }, powered)
end

function LightingBlackoutController.setAllInteriorRoomsDark()
	buildingBlackout = false
	table.clear(roomFlickerTimers)
	table.clear(roomFlickerDurations)
	for _, rec in ipairs(fixtures) do
		rec.powered = false
		applyFixtureVisual(rec, false, 1.0, 0.0, false)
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
	local nextDur = math.max(roomFlickerTimers[roomId] or 0, dur)
	roomFlickerTimers[roomId] = nextDur
	roomFlickerDurations[roomId] = math.max(roomFlickerDurations[roomId] or 0, nextDur)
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

local function computeFluorescentFlicker(
	roomId: string,
	remaining: number,
	totalDur: number,
	powered: boolean
): (boolean, number, number)
	local phase = flickerAccum + computeRoomPhaseOffset(roomId)
	local buzz = math.sin(phase * 47.0) * 0.45
		+ math.sin(phase * 19.3) * 0.35
		+ math.cos(phase * 7.1) * 0.20
	local stutterDrop = math.sin(phase * 5.7 + 0.8) < -0.52
	local settleAlpha = math.clamp(remaining / math.min(0.4, math.max(0.15, totalDur * 0.3)), 0, 1)

	if not powered then
		-- Dying ballast cold spark when a dark/unpowered room receives a flicker surge
		local sparkOn = (not buildingBlackout) and (buzz > 0.72) and not stutterDrop
		local sparkDim = if sparkOn then 0.26 * settleAlpha else 0.0
		return sparkOn, sparkDim, if sparkOn then 0.85 else 0.15
	end

	local pulseOn = (not stutterDrop) and (buzz > -0.34)
	if not pulseOn then
		-- Subtle residual filament glow rather than instant dead cut on short dips
		local residualOn = buzz > -0.58 and not stutterDrop
		return residualOn, if residualOn then 0.14 else 0.0, 0.75 * settleAlpha
	end

	local rawDim = math.clamp(0.76 + buzz * 0.28, 0.22, 1.08)
	local dim = 1.0 + (rawDim - 1.0) * settleAlpha
	local coldTint = math.clamp((1.0 - rawDim) * 1.15, 0.0, 0.8) * settleAlpha
	return true, dim, coldTint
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
			roomFlickerDurations[roomId] = nil
			for _, rec in ipairs(fixtures) do
				if rec.room == roomId then
					applyFixtureVisual(rec, rec.powered, 1.0, 0.0, rec.powered)
				end
			end
		else
			roomFlickerTimers[roomId] = nextRem
			hasActive = true
		end
	end
	if hasActive then
		for _, rec in ipairs(fixtures) do
			local rem = roomFlickerTimers[rec.room]
			if rem ~= nil then
				local totalDur = roomFlickerDurations[rec.room] or rem
				local effectiveOn, dim, coldTint =
					computeFluorescentFlicker(rec.room, rem, totalDur, rec.powered)
				applyFixtureVisual(rec, effectiveOn, dim, coldTint, rec.powered)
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
	table.clear(roomFlickerDurations)
	refreshAllFixtures()
	LightingBlackoutController.setLightingPreset("LockdownAmbient")
end

return LightingBlackoutController
