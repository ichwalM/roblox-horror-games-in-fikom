--!strict
--[[
	HorrorAtmosphereController.luau
	Zero-403 procedural audio, dynamic Lighting presets, camera trauma shake, sanity vignette,
	VHS scanline intensity, and DirectorCue handler for "MALAM DI GEDUNG FIKOM" (20P).
	Uses ONLY AssetManifest.Sounds (`rbxasset://sounds/...`) with DSP effect chains.
	v2.0.0: Deepened terror feedback — tighter heartbeat tempo scaling, ragged panic-breathing
	& electromagnetic static tension layering, and crisp camera trauma shake during jumpscares
	and nearby stalker hunts.
]]

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetManifest = require(Shared:WaitForChild("AssetManifest"))
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

export type AtmosphereFrameState = {
	sanityVignetteAlpha: number,
	vhsScanlineAlpha: number,
	dangerPulseAlpha: number,
	cameraTraumaOffset: Vector3,
	flickerActive: boolean,
	blackoutActive: boolean,
	threatIntensity: number,
}

export type Callbacks = {
	onSystemToast: ((title: string, message: string, urgent: boolean) -> ())?,
	onCCTVPingAlert: ((payload: Types.DirectorCuePayload) -> ())?,
	onLoreUnlocked: ((loreId: string) -> ())?,
	onCrowdNoiseWarning: ((message: string, intensity: number) -> ())?,
	onBlackoutChanged: ((active: boolean) -> ())?,
	onJumpscare: ((message: string, durationSec: number) -> ())?,
	onExorcismPurge: ((message: string, durationSec: number) -> ())?,
}

export type Controller = {
	setCallbacks: (self: Controller, callbacks: Callbacks) -> (),
	start: (self: Controller) -> (),
	stop: (self: Controller) -> (),
	applyLightingPreset: (self: Controller, presetName: Types.LightingPresetName) -> (),
	playSoundKey: (
		self: Controller,
		soundKey: string,
		volumeScale: number?,
		worldPosition: Vector3?
	) -> Sound?,
	addTrauma: (self: Controller, amount: number) -> (),
	triggerFlickerPulse: (self: Controller, durationSec: number, intensity: number) -> (),
	setLocalContext: (
		self: Controller,
		sanity: number,
		crowdNoise: number,
		threatIntensity: number,
		inCCTV: boolean
	) -> (),
	handleDirectorCue: (self: Controller, payload: Types.DirectorCuePayload) -> (),
	getFrameState: (self: Controller) -> AtmosphereFrameState,
	step: (self: Controller, dt: number) -> AtmosphereFrameState,
	destroy: (self: Controller) -> (),
}

local HorrorAtmosphereController = {}
HorrorAtmosphereController.__index = HorrorAtmosphereController

local function applyEffectProperties(effect: Instance, props: { [string]: any })
	local effectAny = effect :: any
	for propName, propVal in pairs(props) do
		local ok = pcall(function()
			effectAny[propName] = propVal
		end)
		if not ok then
			-- Ignore unsupported DSP properties in headless mock runtimes.
			continue
		end
	end
end

local function buildSoundFromRecipe(
	recipeId: string,
	parent: Instance,
	volumeScale: number?
): Sound?
	local recipe = AssetManifest.getSound(recipeId)
	if not recipe then
		return nil
	end

	local sound = Instance.new("Sound")
	sound.Name = "FikomSFX_" .. recipeId
	local sid = if type(recipe.soundId) == "string" and #recipe.soundId > 0
		then recipe.soundId
		else recipe.fallbackSoundId
	sound.SoundId = sid
	sound.Volume = recipe.volume * (volumeScale or 1.0)
	sound.PlaybackSpeed = recipe.playbackSpeed
	sound.Looped = recipe.looped
	pcall(function()
		sound.RollOffMode = recipe.rollOffMode
		sound.RollOffMinDistance = recipe.rollOffMinDistance
		sound.RollOffMaxDistance = recipe.rollOffMaxDistance
	end)

	if type(recipe.effects) == "table" then
		for _, effectSpec in ipairs(recipe.effects) do
			local ok, effectInst = pcall(function()
				return Instance.new(effectSpec.className)
			end)
			if ok and effectInst then
				applyEffectProperties(effectInst, effectSpec.properties)
				effectInst.Parent = sound
			end
		end
	end

	sound.Parent = parent
	return sound
end

local function buildPanicBreathSound(parent: Instance): (Sound, Instance?)
	local sound = Instance.new("Sound")
	sound.Name = "FikomSFX_PanicBreath"
	sound.SoundId = AssetManifest.BuiltinSoundPaths.ACTION_FALLING
	sound.Volume = 0
	sound.PlaybackSpeed = 0.62
	sound.Looped = true
	pcall(function()
		sound.RollOffMode = Enum.RollOffMode.Linear
		sound.RollOffMinDistance = 1
		sound.RollOffMaxDistance = 10
	end)

	local eqOk, eqInst = pcall(function()
		return Instance.new("EqualizerSoundEffect")
	end)
	if eqOk and eqInst then
		applyEffectProperties(eqInst, { LowGain = -12.0, MidGain = 6.5, HighGain = -4.0 })
		eqInst.Parent = sound
	end

	local tremoloInst: Instance? = nil
	local trOk, tr = pcall(function()
		return Instance.new("TremoloSoundEffect")
	end)
	if trOk and tr then
		applyEffectProperties(tr, { Depth = 0.88, Duty = 0.42, Frequency = 0.9 })
		tr.Parent = sound
		tremoloInst = tr
	end

	local revOk, rev = pcall(function()
		return Instance.new("ReverbSoundEffect")
	end)
	if revOk and rev then
		applyEffectProperties(rev, {
			DecayTime = 1.6,
			Density = 0.75,
			Diffusion = 0.8,
			DryLevel = 0,
			WetLevel = -6,
		})
		rev.Parent = sound
	end

	sound.Parent = parent
	return sound, tremoloInst
end

local function findOrCreatePostEffect(className: string, name: string): Instance?
	-- Always resolve directly under Lighting by explicit canonical name
	-- so FikomCCTVNightVision is NEVER clobbered.
	local existing = Lighting:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing
	end
	local horrorEffects = Lighting:FindFirstChild("HorrorEffects")
	if horrorEffects then
		local template = horrorEffects:FindFirstChildOfClass(className)
		if template then
			local cloned = template:Clone()
			cloned.Name = name
			cloned.Parent = Lighting
			return cloned
		end
	end
	local ok, created = pcall(function()
		return Instance.new(className)
	end)
	if ok and created then
		created.Name = name
		created.Parent = Lighting
		return created
	end
	return nil
end

function HorrorAtmosphereController.new(callbacks: Callbacks?): Controller
	local self = setmetatable({
		_callbacks = (callbacks or {}) :: Callbacks,
		_started = false,

		_audioFolder = nil :: Folder?,
		_droneSound = nil :: Sound?,
		_fluorescentSound = nil :: Sound?,
		_heartbeatSound = nil :: Sound?,
		_heartbeatTremolo = nil :: Instance?,
		_heartbeatPitch = nil :: Instance?,
		_radioStaticSound = nil :: Sound?,
		_staticTremolo = nil :: Instance?,
		_breathSound = nil :: Sound?,
		_breathTremolo = nil :: Instance?,

		_sanity = 100,
		_crowdNoise = 0,
		_threatIntensity = 0,
		_inCCTV = false,

		_trauma = 0,
		_jumpscareTimer = 0,
		_shakeClock = 0,
		_pulseClock = 0,
		_flickerTimer = 0,
		_flickerIntensity = 0,
		_blackoutActive = false,
		_currentPreset = Constants.LightingPresets.LockdownAmbient :: Types.LightingPresetName,

		_frameState = {
			sanityVignetteAlpha = 0,
			vhsScanlineAlpha = 0.08,
			dangerPulseAlpha = 0,
			cameraTraumaOffset = Vector3.zero,
			flickerActive = false,
			blackoutActive = false,
			threatIntensity = 0,
		} :: AtmosphereFrameState,
	}, HorrorAtmosphereController)

	return (self :: any) :: Controller
end

function HorrorAtmosphereController.setCallbacks(self: any, callbacks: Callbacks)
	self._callbacks = callbacks
end

function HorrorAtmosphereController._ensureAudioFolder(self: any): Folder
	if self._audioFolder and self._audioFolder.Parent ~= nil then
		return self._audioFolder
	end
	local existing = SoundService:FindFirstChild("FikomClientAudio")
	if existing and existing:IsA("Folder") then
		self._audioFolder = existing
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "FikomClientAudio"
	folder.Parent = SoundService
	self._audioFolder = folder
	return folder
end

function HorrorAtmosphereController.start(self: any)
	if self._started then
		return
	end
	self._started = true
	local folder = self:_ensureAudioFolder()

	self._droneSound = buildSoundFromRecipe("AmbientCampusDrone", folder, 0.85)
	self._fluorescentSound = buildSoundFromRecipe("FluorescentHum", folder, 0.65)
	self._heartbeatSound = buildSoundFromRecipe("HeartbeatPulse", folder, 0.0)
	self._radioStaticSound = buildSoundFromRecipe("RadioStaticLoop", folder, 0.0)
	local breathSound, breathTremolo = buildPanicBreathSound(folder)
	self._breathSound = breathSound
	self._breathTremolo = breathTremolo

	if self._heartbeatSound then
		self._heartbeatTremolo = self._heartbeatSound:FindFirstChildOfClass("TremoloSoundEffect")
		self._heartbeatPitch = self._heartbeatSound:FindFirstChildOfClass("PitchShiftSoundEffect")
	end
	if self._radioStaticSound then
		self._staticTremolo = self._radioStaticSound:FindFirstChildOfClass("TremoloSoundEffect")
	end

	for _, s in ipairs({
		self._droneSound,
		self._fluorescentSound,
		self._heartbeatSound,
		self._radioStaticSound,
		self._breathSound,
	}) do
		if s then
			pcall(function()
				s:Play()
			end)
		end
	end

	self:applyLightingPreset(Constants.LightingPresets.LockdownAmbient)
end

function HorrorAtmosphereController.stop(self: any)
	self._started = false
	for _, s in ipairs({
		self._droneSound,
		self._fluorescentSound,
		self._heartbeatSound,
		self._radioStaticSound,
		self._breathSound,
	}) do
		if s then
			pcall(function()
				s:Stop()
			end)
		end
	end
end

function HorrorAtmosphereController.applyLightingPreset(
	self: any,
	presetName: Types.LightingPresetName
)
	local preset = AssetManifest.getLightingPreset(presetName)
	if not preset then
		return
	end
	self._currentPreset = presetName

	local isBlackout = presetName == Constants.LightingPresets.BlackoutHunt
	if isBlackout ~= self._blackoutActive then
		self._blackoutActive = isBlackout
		if self._callbacks.onBlackoutChanged then
			self._callbacks.onBlackoutChanged(isBlackout)
		end
	end

	local lightingAny = Lighting :: any
	for propName, propVal in pairs(preset.lighting) do
		pcall(function()
			lightingAny[propName] = propVal
		end)
	end

	local atmo = findOrCreatePostEffect("Atmosphere", Constants.LightingEffectNames.Atmosphere)
	if atmo and preset.atmosphere then
		applyEffectProperties(atmo, preset.atmosphere)
	end
	local cc = findOrCreatePostEffect(
		"ColorCorrectionEffect",
		Constants.LightingEffectNames.ColorCorrection
	)
	if cc and preset.colorCorrection then
		applyEffectProperties(cc, preset.colorCorrection)
	end
	local bloom = findOrCreatePostEffect("BloomEffect", Constants.LightingEffectNames.Bloom)
	if bloom and preset.bloom then
		applyEffectProperties(bloom, preset.bloom)
	end
	local dof =
		findOrCreatePostEffect("DepthOfFieldEffect", Constants.LightingEffectNames.DepthOfField)
	if dof and preset.depthOfField then
		applyEffectProperties(dof, preset.depthOfField)
	end
end

function HorrorAtmosphereController.playSoundKey(
	self: any,
	soundKey: string,
	volumeScale: number?,
	worldPosition: Vector3?
): Sound?
	local folder = self:_ensureAudioFolder()
	if worldPosition then
		local anchor = Instance.new("Part")
		anchor.Name = "FikomAudioEmitter_" .. soundKey
		anchor.Size = Vector3.new(0.2, 0.2, 0.2)
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.Position = worldPosition
		anchor.Parent = Workspace

		local sound = buildSoundFromRecipe(soundKey, anchor, volumeScale)
		if not sound then
			anchor:Destroy()
			return nil
		end
		pcall(function()
			sound:Play()
		end)
		Debris:AddItem(anchor, 8.0)
		return sound
	end

	local sound = buildSoundFromRecipe(soundKey, folder, volumeScale)
	if not sound then
		return nil
	end
	pcall(function()
		sound:Play()
	end)
	if not sound.Looped then
		Debris:AddItem(sound, 6.0)
	end
	return sound
end

function HorrorAtmosphereController.addTrauma(self: any, amount: number)
	if amount ~= amount then
		return
	end
	self._trauma = math.clamp(self._trauma + amount, 0, 1)
end

function HorrorAtmosphereController.triggerFlickerPulse(
	self: any,
	durationSec: number,
	intensity: number
)
	self._flickerTimer = math.max(self._flickerTimer, math.clamp(durationSec, 0.2, 8.0))
	self._flickerIntensity = math.clamp(intensity, 0.1, 1.0)
end

function HorrorAtmosphereController.setLocalContext(
	self: any,
	sanity: number,
	crowdNoise: number,
	threatIntensity: number,
	inCCTV: boolean
)
	self._sanity = math.clamp(sanity, 0, 100)
	self._crowdNoise = math.clamp(crowdNoise, 0, 100)
	self._threatIntensity = math.clamp(threatIntensity, 0, 1)
	self._inCCTV = inCCTV
end

function HorrorAtmosphereController.handleDirectorCue(self: any, payload: Types.DirectorCuePayload)
	if type(payload) ~= "table" then
		return
	end
	local cueType = payload.cueType
	local intensity = math.clamp(payload.intensity or 0.75, 0.1, 1.0)

	if cueType == Constants.DirectorCueTypes.LightingPreset then
		if payload.preset then
			self:applyLightingPreset(payload.preset)
		end
	elseif cueType == Constants.DirectorCueTypes.SoundStinger then
		local key = payload.soundKey or "JumpscareStinger"
		self:playSoundKey(key, intensity, payload.worldPosition)
		self:addTrauma(0.55 * intensity)
		if payload.message and self._callbacks.onSystemToast then
			self._callbacks.onSystemToast("PERINGATAN", payload.message, true)
		end
	elseif cueType == Constants.DirectorCueTypes.FlickerPulse then
		self:triggerFlickerPulse(payload.durationSec or 2.2, intensity)
		if payload.soundKey then
			self:playSoundKey(payload.soundKey, intensity * 0.7, payload.worldPosition)
		end
	elseif cueType == Constants.DirectorCueTypes.CrowdNoiseWarning then
		self:playSoundKey("UITensionPing", 0.75)
		if self._callbacks.onCrowdNoiseWarning then
			self._callbacks.onCrowdNoiseWarning(
				payload.message or "KEBISINGAN ROMBONGAN TERDETEKSI!",
				intensity
			)
		end
	elseif cueType == Constants.DirectorCueTypes.CCTVPingAlert then
		self:playSoundKey("UITensionPing", 0.9)
		if self._callbacks.onCCTVPingAlert then
			self._callbacks.onCCTVPingAlert(payload)
		end
	elseif cueType == Constants.DirectorCueTypes.LoreUnlocked then
		self:playSoundKey("ThesisTapePickup", 1.0)
		if payload.loreId and self._callbacks.onLoreUnlocked then
			self._callbacks.onLoreUnlocked(payload.loreId)
		end
	elseif cueType == Constants.DirectorCueTypes.SystemToast then
		if payload.soundKey then
			self:playSoundKey(payload.soundKey, 0.85, payload.worldPosition)
		end
		if payload.message and self._callbacks.onSystemToast then
			self._callbacks.onSystemToast("PENGUMUMAN GEDUNG", payload.message, intensity >= 0.75)
		end
	elseif cueType == Constants.DirectorCueTypes.Jumpscare then
		local key = payload.soundKey or "JumpscareScreech"
		local dur = math.clamp(payload.durationSec or 1.15, 0.45, 2.5)
		self:playSoundKey(key, 1.0, nil)
		self:addTrauma(1.0)
		self._jumpscareTimer = math.max(self._jumpscareTimer, dur)
		self:triggerFlickerPulse(payload.durationSec or 1.25, 1.0)
		if self._callbacks.onJumpscare then
			self._callbacks.onJumpscare(
				payload.message or "COMPILE ERROR // DIA DI BELAKANGMU!",
				dur
			)
		end
	elseif cueType == Constants.DirectorCueTypes.ExorcismPurge then
		local key = payload.soundKey or "ExorcismPurgeBoom"
		self:playSoundKey(key, 1.0, nil)
		self:addTrauma(0.85)
		self:applyLightingPreset(Constants.LightingPresets.RadioClimax)
		if self._callbacks.onExorcismPurge then
			self._callbacks.onExorcismPurge(
				payload.message or "EXORCISM BERHASIL! GERBANG EVAKUASI TERBUKA!",
				payload.durationSec or 4.0
			)
		end
	end
end

function HorrorAtmosphereController.getFrameState(self: any): AtmosphereFrameState
	return self._frameState
end

function HorrorAtmosphereController.step(self: any, dt: number): AtmosphereFrameState
	if dt <= 0 or dt ~= dt then
		return self._frameState
	end
	local clampedDt = math.min(dt, 0.1)
	self._pulseClock += clampedDt
	self._shakeClock += clampedDt

	-- Decay camera trauma quadratically, holding intense punch during active jumpscare
	if self._jumpscareTimer > 0 then
		self._jumpscareTimer = math.max(0, self._jumpscareTimer - clampedDt)
		self._trauma = math.max(self._trauma, 0.78)
	end
	self._trauma = math.max(0, self._trauma - clampedDt * 1.15)

	local huntTremor = 0
	if self._threatIntensity > 0.42 then
		huntTremor = ((self._threatIntensity - 0.42) / 0.58) * 0.24
	end
	local shakePower = math.clamp(self._trauma * self._trauma + huntTremor, 0, 1.15)
	local sClk = self._shakeClock
	local shakeOffset = Vector3.new(
		(math.sin(sClk * 46.0) * 0.7 + math.cos(sClk * 73.0) * 0.3) * shakePower * 0.46,
		(math.cos(sClk * 51.0) * 0.7 + math.sin(sClk * 67.0) * 0.3) * shakePower * 0.38,
		math.sin(sClk * 61.0) * shakePower * 0.18
	)

	-- Flicker pulse countdown
	local flickerActive = false
	if self._flickerTimer > 0 then
		self._flickerTimer = math.max(0, self._flickerTimer - clampedDt)
		flickerActive = true
		local pulse = math.sin(self._pulseClock * 31.0) * math.cos(self._pulseClock * 19.0)
		local lightingAny = Lighting :: any
		if pulse > 0.35 then
			pcall(function()
				lightingAny.ExposureCompensation = -1.25 * self._flickerIntensity
			end)
		else
			local preset = AssetManifest.getLightingPreset(self._currentPreset)
			if preset and preset.lighting.ExposureCompensation ~= nil then
				pcall(function()
					lightingAny.ExposureCompensation = preset.lighting.ExposureCompensation
				end)
			end
		end
		if self._flickerTimer <= 0 then
			self:applyLightingPreset(self._currentPreset)
		end
	end

	-- Tighter panic/threat blending (synergistic threat + low sanity)
	local lowSanity = math.clamp((100 - self._sanity) / 100, 0, 1)
	local noiseTension = math.clamp((self._crowdNoise - 45) / 55, 0, 1)
	local baseDanger = math.max(self._threatIntensity, lowSanity * 0.78, noiseTension * 0.48)
	local synergyBoost = math.min(self._threatIntensity, lowSanity) * 0.25
	local danger = math.clamp(baseDanger + synergyBoost, 0, 1)

	-- Tighter heartbeat tempo & pitch escalation
	if self._heartbeatSound then
		self._heartbeatSound.Volume = if danger > 0.06 then 0.10 + danger * 0.76 else 0
		self._heartbeatSound.PlaybackSpeed = 0.58 + danger * 0.92
	end
	if self._heartbeatTremolo then
		pcall(function()
			local tr = self._heartbeatTremolo :: any
			tr.Frequency = 1.35 + danger * 3.4
			tr.Depth = 0.78 + danger * 0.18
		end)
	end
	if self._heartbeatPitch then
		pcall(function()
			(self._heartbeatPitch :: any).Octave = 0.52 + danger * 0.20
		end)
	end

	-- Ragged panic-breathing tension layer
	if self._breathSound then
		local breathRaw = math.clamp((danger - 0.12) * 0.42 + lowSanity * 0.16, 0, 0.42)
		self._breathSound.Volume = if self._inCCTV then breathRaw * 0.55 else breathRaw
		self._breathSound.PlaybackSpeed = 0.55 + danger * 0.58
	end
	if self._breathTremolo then
		pcall(function()
			(self._breathTremolo :: any).Frequency = 0.75 + danger * 1.85
		end)
	end

	-- Electromagnetic static tension layering (CCTV + low sanity + entity proximity)
	if self._radioStaticSound then
		local threatStatic = math.max(0, (self._threatIntensity - 0.22) * 0.34)
		local staticLevel = if self._inCCTV
			then math.clamp(0.24 + threatStatic * 0.5, 0.24, 0.42)
			else math.clamp(lowSanity * 0.20 + threatStatic, 0, 0.38)
		self._radioStaticSound.Volume = staticLevel
		self._radioStaticSound.PlaybackSpeed = 1.75 + self._threatIntensity * 0.55
	end
	if self._staticTremolo then
		pcall(function()
			(self._staticTremolo :: any).Frequency = 8.0 + self._threatIntensity * 14.0
		end)
	end

	if self._droneSound then
		self._droneSound.Volume = 0.18 + danger * 0.10
	end
	if self._fluorescentSound then
		self._fluorescentSound.Volume = if self._blackoutActive then 0.0 else 0.14
	end

	-- Systolic double-thump danger pulse wave
	local tempo = 3.0 + danger * 9.5
	local beatA = ((math.sin(self._pulseClock * tempo) + 1) * 0.5) ^ 2
	local beatB = ((math.sin(self._pulseClock * tempo + 0.95) + 1) * 0.5) ^ 3
	local pulseWave = 0.65 * beatA + 0.35 * beatB

	local frame: AtmosphereFrameState = {
		sanityVignetteAlpha = math.clamp(lowSanity * 0.64 + danger * 0.24, 0, 0.82),
		vhsScanlineAlpha = if self._inCCTV
			then 0.28
			else math.clamp(
				0.06
					+ lowSanity * 0.22
					+ math.max(0, self._threatIntensity - 0.35) * 0.12
					+ (if flickerActive then 0.12 else 0),
				0.05,
				0.38
			),
		dangerPulseAlpha = danger * pulseWave * 0.44,
		cameraTraumaOffset = shakeOffset,
		flickerActive = flickerActive,
		blackoutActive = self._blackoutActive,
		threatIntensity = danger,
	}
	self._frameState = frame
	return frame
end

function HorrorAtmosphereController.destroy(self: any)
	self:stop()
	if self._audioFolder then
		self._audioFolder:Destroy()
		self._audioFolder = nil
	end
	self._droneSound = nil
	self._fluorescentSound = nil
	self._heartbeatSound = nil
	self._heartbeatTremolo = nil
	self._heartbeatPitch = nil
	self._radioStaticSound = nil
	self._staticTremolo = nil
	self._breathSound = nil
	self._breathTremolo = nil
end

return HorrorAtmosphereController
