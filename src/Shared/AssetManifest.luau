--!strict
-- AssetManifest.luau
-- Zero-403 self-contained asset manifest for "MALAM DI GEDUNG FIKOM" (20P Survival Horror).
-- Edition: v1.2.0-F1 — Fakultas Ilmu Komputer, Universitas Muslim Indonesia (FIKOM UMI Makassar).
-- Uses ONLY verified built-in Roblox client assets (`rbxasset://sounds/...`) layered with
-- procedural SoundEffect DSP chains, plus optional nil-by-default Marketplace placeholders.
-- Defines industrial-modern FIKOM UMI palettes (F1..F4), lighting presets, and UI tokens.

export type VerificationTier = "CoreBuiltin" | "LegacyBuiltin" | "OptionalMarketplace"

export type SoundEffectSpec = {
	className: string,
	properties: { [string]: any },
}

export type AudioRecipe = {
	id: string,
	soundId: string,
	fallbackSoundId: string,
	verificationTier: VerificationTier,
	marketplacePlaceholderId: string?,
	volume: number,
	playbackSpeed: number,
	looped: boolean,
	rollOffMode: Enum.RollOffMode,
	rollOffMinDistance: number,
	rollOffMaxDistance: number,
	effects: { SoundEffectSpec },
	description: string,
}

export type MaterialSwatch = {
	material: Enum.Material,
	color: Color3,
	reflectance: number,
	transparency: number,
	hex: string,
	label: string,
}

export type FloorPalette = {
	floorId: string,
	displayName: string,
	ambientAccent: Color3,
	surfaces: { [string]: MaterialSwatch },
}

export type LightingPreset = {
	id: string,
	description: string,
	lighting: { [string]: any },
	atmosphere: { [string]: any },
	colorCorrection: { [string]: any },
	bloom: { [string]: any },
	depthOfField: { [string]: any },
}

export type UITheme = {
	colors: { [string]: Color3 },
	hex: { [string]: string },
	fonts: { [string]: Enum.Font },
}

local AssetManifest = {}

-- Core verified built-in paths from RbxCharacterSounds and Roblox client content/sounds/.
-- No numeric Creator Store IDs are required at runtime, preventing HTTP 403/moderation failures.
AssetManifest.BuiltinSoundPaths = {
	FOOTSTEPS_PLASTIC = "rbxasset://sounds/action_footsteps_plastic.mp3",
	ACTION_FALLING = "rbxasset://sounds/action_falling.ogg",
	ACTION_GET_UP = "rbxasset://sounds/action_get_up.mp3",
	ACTION_JUMP = "rbxasset://sounds/action_jump.mp3",
	ACTION_JUMP_LAND = "rbxasset://sounds/action_jump_land.mp3",
	ACTION_SWIM = "rbxasset://sounds/action_swim.mp3",
	IMPACT_WATER = "rbxasset://sounds/impact_water.mp3",
	OUCH = "rbxasset://sounds/ouch.ogg",
	BUTTON = "rbxasset://sounds/button.wav",
	CLICK_FAST = "rbxasset://sounds/clickfast.wav",
	ELECTRONIC_PING = "rbxasset://sounds/electronicpingshort.wav",
	SWOOSH = "rbxasset://sounds/swoosh.wav",
	SNAP = "rbxasset://sounds/snap.mp3",
	BASS = "rbxasset://sounds/bass.mp3",
	COLLIDE = "rbxasset://sounds/collide.wav",
	HIT = "rbxasset://sounds/hit.wav",
	IMPACT_EXPLOSION = "rbxasset://sounds/impact_explosion_03.mp3",
}

-- Optional Marketplace ID slots. Keep nil unless team uploads owned/licensed audio assets
-- under the target Roblox experience universe to avoid 403 authorization errors.
AssetManifest.OptionalMarketplaceSlots = {
	CustomAmbientDrone = nil :: string?,
	CustomIndonesianRadioVO = nil :: string?,
	CustomGamelanHorrorStinger = nil :: string?,
	CustomHeartbeatLoop = nil :: string?,
	CustomFluorescentHum = nil :: string?,
	CustomExitShutterMotor = nil :: string?,
	CustomJumpscareImageId = nil :: string?,
}

AssetManifest.Sounds = {
	FootstepPlayerWalk = {
		id = "FootstepPlayerWalk",
		soundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
		fallbackSoundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
		verificationTier = "CoreBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.28,
		playbackSpeed = 0.92,
		looped = true,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 4,
		rollOffMaxDistance = 32,
		effects = {
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 2.0, MidGain = -1.5, HighGain = -4.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 1.4,
					Density = 0.7,
					Diffusion = 0.75,
					DryLevel = 0,
					WetLevel = -10,
				},
			},
		},
		description = "Langkah sepatu standar di lantai granit/teraso koridor Dekanat & Working Space FIKOM UMI.",
	},
	FootstepPlayerSprint = {
		id = "FootstepPlayerSprint",
		soundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
		fallbackSoundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
		verificationTier = "CoreBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.48,
		playbackSpeed = 1.45,
		looped = true,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 6,
		rollOffMaxDistance = 58,
		effects = {
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 4.5, MidGain = 1.0, HighGain = -1.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 2.1,
					Density = 0.85,
					Diffusion = 0.8,
					DryLevel = 0,
					WetLevel = -6,
				},
			},
		},
		description = "Langkah lari panik berdaya jangkau jauh; memicu Crowd-Noise Heat.",
	},
	FootstepPlayerCrouch = {
		id = "FootstepPlayerCrouch",
		soundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
		fallbackSoundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
		verificationTier = "CoreBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.1,
		playbackSpeed = 0.62,
		looped = true,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 2,
		rollOffMaxDistance = 12,
		effects = {
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = -2.0, MidGain = -4.0, HighGain = -8.0 },
			},
		},
		description = "Langkah jongkok senyap saat menghindar dari Sang Penguji Malam.",
	},
	FootstepEntityHeavy = {
		id = "FootstepEntityHeavy",
		soundId = "rbxasset://sounds/action_jump_land.mp3",
		fallbackSoundId = "rbxasset://sounds/action_jump_land.mp3",
		verificationTier = "CoreBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.95,
		playbackSpeed = 0.42,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 14,
		rollOffMaxDistance = 135,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.5 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.42 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 10.0, MidGain = 3.5, HighGain = -10.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 4.2,
					Density = 0.95,
					Diffusion = 0.95,
					DryLevel = -1,
					WetLevel = -2,
				},
			},
		},
		description = "Hentakan langkah berat Sang Penguji Malam yang menggema di koridor beton FIKOM UMI.",
	},
	FootstepMannequinScrape = {
		id = "FootstepMannequinScrape",
		soundId = "rbxasset://sounds/snap.mp3",
		fallbackSoundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.68,
		playbackSpeed = 0.54,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 8,
		rollOffMaxDistance = 85,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 1.48 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.52 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = -4.0, MidGain = 7.5, HighGain = 5.5 },
			},
			{
				className = "EchoSoundEffect",
				properties = { Delay = 0.08, DryLevel = 0, Feedback = 0.42, WetLevel = -5 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 2.6,
					Density = 0.8,
					Diffusion = 0.9,
					DryLevel = 0,
					WetLevel = -5,
				},
			},
		},
		description = "Derak sendi plastik/keramik Manekin Sistem ketika tidak diawasi pemain.",
	},
	FluorescentHum = {
		id = "FluorescentHum",
		soundId = "rbxasset://sounds/action_falling.ogg",
		fallbackSoundId = "rbxasset://sounds/action_falling.ogg",
		verificationTier = "CoreBuiltin",
		marketplacePlaceholderId = "CustomFluorescentHum",
		volume = 0.16,
		playbackSpeed = 0.32,
		looped = true,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 4,
		rollOffMaxDistance = 28,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.5 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = -6.0, MidGain = 6.0, HighGain = -10.0 },
			},
			{
				className = "TremoloSoundEffect",
				properties = { Depth = 0.45, Duty = 0.6, Frequency = 14.0 },
			},
		},
		description = "Dengung ballast lampu neon koridor & panel industri Lantai 1 FIKOM UMI.",
	},
	LockerSlam = {
		id = "LockerSlam",
		soundId = "rbxasset://sounds/collide.wav",
		fallbackSoundId = "rbxasset://sounds/action_jump_land.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.72,
		playbackSpeed = 0.72,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 6,
		rollOffMaxDistance = 65,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.75 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.35 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 2.0,
					Density = 0.9,
					Diffusion = 0.85,
					DryLevel = 0,
					WetLevel = -7,
				},
			},
		},
		description = "Bantingan pintu loker besi arsip saat bersembunyi terburu-buru.",
	},
	DoorCreakOpen = {
		id = "DoorCreakOpen",
		soundId = "rbxasset://sounds/swoosh.wav",
		fallbackSoundId = "rbxasset://sounds/action_get_up.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.42,
		playbackSpeed = 0.36,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 5,
		rollOffMaxDistance = 42,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.65 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = -3.0, MidGain = 5.0, HighGain = -2.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 1.6,
					Density = 0.7,
					Diffusion = 0.75,
					DryLevel = 0,
					WetLevel = -9,
				},
			},
		},
		description = "Derit engsel pintu kayu & kusen aluminium ruang Dekanat, Prodi, atau Dosen.",
	},
	DoorLockedRattle = {
		id = "DoorLockedRattle",
		soundId = "rbxasset://sounds/clickfast.wav",
		fallbackSoundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.48,
		playbackSpeed = 0.58,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 4,
		rollOffMaxDistance = 28,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.7 },
			},
			{
				className = "EchoSoundEffect",
				properties = { Delay = 0.11, DryLevel = 0, Feedback = 0.35, WetLevel = -6 },
			},
		},
		description = "Gagang pintu terkunci yang digoyang saat fase lockdown aktif.",
	},
	HeartbeatPulse = {
		id = "HeartbeatPulse",
		soundId = "rbxasset://sounds/bass.mp3",
		fallbackSoundId = "rbxasset://sounds/action_jump_land.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = "CustomHeartbeatLoop",
		volume = 0.78,
		playbackSpeed = 0.48,
		looped = true,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 10,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.5 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.24 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 10.0, MidGain = -6.0, HighGain = -14.0 },
			},
			{
				className = "TremoloSoundEffect",
				properties = { Depth = 0.92, Duty = 0.32, Frequency = 1.45 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 1.2,
					Density = 0.85,
					Diffusion = 0.7,
					DryLevel = 0,
					WetLevel = -8,
				},
			},
		},
		description = "Detak jantung lokal pemain; naikkan PlaybackSpeed & Tremolo Frequency saat bahaya dekat.",
	},
	HeartbeatLoop = {
		id = "HeartbeatLoop",
		soundId = "rbxasset://sounds/bass.mp3",
		fallbackSoundId = "rbxasset://sounds/action_jump_land.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = "CustomHeartbeatLoop",
		volume = 0.8,
		playbackSpeed = 0.48,
		looped = true,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 10,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.5 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.26 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 10.0, MidGain = -6.0, HighGain = -14.0 },
			},
			{
				className = "TremoloSoundEffect",
				properties = { Depth = 0.92, Duty = 0.32, Frequency = 1.45 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 1.35,
					Density = 0.88,
					Diffusion = 0.75,
					DryLevel = 0,
					WetLevel = -7,
				},
			},
		},
		description = "Loop detak jantung panik berlapis sub-bass saat ancaman berada dalam radius buru.",
	},
	RadioStaticLoop = {
		id = "RadioStaticLoop",
		soundId = "rbxasset://sounds/action_swim.mp3",
		fallbackSoundId = "rbxasset://sounds/action_falling.ogg",
		verificationTier = "CoreBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.24,
		playbackSpeed = 1.85,
		looped = true,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 4,
		rollOffMaxDistance = 40,
		effects = {
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.65 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = -10.0, MidGain = 5.0, HighGain = 3.0 },
			},
			{
				className = "TremoloSoundEffect",
				properties = { Depth = 0.4, Duty = 0.5, Frequency = 9.0 },
			},
		},
		description = "Desis statis terminal server darurat & 16 kanal monitor CCTV FIKOM UMI.",
	},
	EmergencyBroadcastSiren = {
		id = "EmergencyBroadcastSiren",
		soundId = "rbxasset://sounds/electronicpingshort.wav",
		fallbackSoundId = "rbxasset://sounds/action_falling.ogg",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = "CustomIndonesianRadioVO",
		volume = 0.62,
		playbackSpeed = 0.42,
		looped = true,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 15,
		rollOffMaxDistance = 240,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.72 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.3 },
			},
			{
				className = "EchoSoundEffect",
				properties = { Delay = 0.45, DryLevel = 0, Feedback = 0.48, WetLevel = -5 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 3.5,
					Density = 0.9,
					Diffusion = 0.95,
					DryLevel = -2,
					WetLevel = -2,
				},
			},
		},
		description = "Sirine uji coba darurat Kampus II UMI saat blackout total atau override server 100%.",
	},
	JumpscareStinger = {
		id = "JumpscareStinger",
		soundId = "rbxasset://sounds/hit.wav",
		fallbackSoundId = "rbxasset://sounds/action_jump_land.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = "CustomGamelanHorrorStinger",
		volume = 1.0,
		playbackSpeed = 0.32,
		looped = false,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 12,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.5 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.96 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 10.0, MidGain = 8.5, HighGain = 7.5 },
			},
			{
				className = "EchoSoundEffect",
				properties = { Delay = 0.09, DryLevel = 0, Feedback = 0.48, WetLevel = -4 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 3.8,
					Density = 1.0,
					Diffusion = 0.95,
					DryLevel = 0,
					WetLevel = -1,
				},
			},
		},
		description = "Stinger kejut terdistorsi saat pemain tertangkap atau tersergap entitas.",
	},
	AmbientCampusDrone = {
		id = "AmbientCampusDrone",
		soundId = "rbxasset://sounds/impact_explosion_03.mp3",
		fallbackSoundId = "rbxasset://sounds/action_falling.ogg",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = "CustomAmbientDrone",
		volume = 0.28,
		playbackSpeed = 0.16,
		looped = true,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 10,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.5 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.28 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 10.0, MidGain = -5.0, HighGain = -14.0 },
			},
			{
				className = "TremoloSoundEffect",
				properties = { Depth = 0.35, Duty = 0.55, Frequency = 0.25 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 8.5,
					Density = 1.0,
					Diffusion = 1.0,
					DryLevel = -8,
					WetLevel = 2,
				},
			},
		},
		description = "Dengung atmosferik beton malam Kampus II UMI Makassar (23:45 WITA).",
	},
	AmbientDrone = {
		id = "AmbientDrone",
		soundId = "rbxasset://sounds/impact_explosion_03.mp3",
		fallbackSoundId = "rbxasset://sounds/action_falling.ogg",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = "CustomAmbientDrone",
		volume = 0.28,
		playbackSpeed = 0.16,
		looped = true,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 10,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.5 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.3 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 10.0, MidGain = -5.0, HighGain = -14.0 },
			},
			{
				className = "TremoloSoundEffect",
				properties = { Depth = 0.38, Duty = 0.55, Frequency = 0.25 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 8.5,
					Density = 1.0,
					Diffusion = 1.0,
					DryLevel = -8,
					WetLevel = 2,
				},
			},
		},
		description = "Dengung sub-bas atmosferik berlapis untuk ketegangan malam di Gedung FIKOM UMI.",
	},
	FuseInsertSnap = {
		id = "FuseInsertSnap",
		soundId = "rbxasset://sounds/snap.mp3",
		fallbackSoundId = "rbxasset://sounds/action_get_up.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.65,
		playbackSpeed = 0.95,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 5,
		rollOffMaxDistance = 36,
		effects = {
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 2.0, MidGain = 4.0, HighGain = 2.0 },
			},
		},
		description = "Bunyi klik keras sekring listrik dipasang ke soket logistik ER1 / WH.",
	},
	BreakerToggleClunk = {
		id = "BreakerToggleClunk",
		soundId = "rbxasset://sounds/collide.wav",
		fallbackSoundId = "rbxasset://sounds/action_jump_land.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.78,
		playbackSpeed = 0.6,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 8,
		rollOffMaxDistance = 80,
		effects = {
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 6.0, MidGain = 2.0, HighGain = -2.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 1.8,
					Density = 0.85,
					Diffusion = 0.8,
					DryLevel = 0,
					WetLevel = -6,
				},
			},
		},
		description = "Tuas MCB panel utama Lantai 1 ditarik kembali; menggema hingga Working Space.",
	},
	FlashlightClick = {
		id = "FlashlightClick",
		soundId = "rbxasset://sounds/clickfast.wav",
		fallbackSoundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.35,
		playbackSpeed = 1.15,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 2,
		rollOffMaxDistance = 16,
		effects = {},
		description = "Klik saklar senter genggam pemain.",
	},
	ThesisTapePickup = {
		id = "ThesisTapePickup",
		soundId = "rbxasset://sounds/electronicpingshort.wav",
		fallbackSoundId = "rbxasset://sounds/action_get_up.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.44,
		playbackSpeed = 0.82,
		looped = false,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 10,
		effects = {
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 1.5,
					Density = 0.6,
					Diffusion = 0.7,
					DryLevel = 0,
					WetLevel = -8,
				},
			},
		},
		description = "Isyarat menemukan Arsip & Flashdisk Investigasi FIKOM UMI.",
	},
	UIClick = {
		id = "UIClick",
		soundId = "rbxasset://sounds/button.wav",
		fallbackSoundId = "rbxasset://sounds/action_get_up.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.28,
		playbackSpeed = 1.0,
		looped = false,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 10,
		effects = {},
		description = "Klik tombol antarmuka standar PC dan Mobile.",
	},
	UICCTVSwitch = {
		id = "UICCTVSwitch",
		soundId = "rbxasset://sounds/clickfast.wav",
		fallbackSoundId = "rbxasset://sounds/action_jump.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.34,
		playbackSpeed = 0.88,
		looped = false,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 10,
		effects = {
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.22 },
			},
		},
		description = "Pergantian kanal antar kamera CAM-01 sampai CAM-16 FIKOM UMI.",
	},
	UITensionPing = {
		id = "UITensionPing",
		soundId = "rbxasset://sounds/electronicpingshort.wav",
		fallbackSoundId = "rbxasset://sounds/action_jump.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.38,
		playbackSpeed = 1.28,
		looped = false,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 10,
		effects = {
			{
				className = "EchoSoundEffect",
				properties = { Delay = 0.22, DryLevel = 0, Feedback = 0.4, WetLevel = -7 },
			},
		},
		description = "Ping penanda bahaya dari pemain yang memantau 16 kanal CCTV.",
	},
	PlayerDownedGasp = {
		id = "PlayerDownedGasp",
		soundId = "rbxasset://sounds/ouch.ogg",
		fallbackSoundId = "rbxasset://sounds/action_jump_land.mp3",
		verificationTier = "CoreBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.65,
		playbackSpeed = 0.72,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 6,
		rollOffMaxDistance = 52,
		effects = {
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 1.8,
					Density = 0.75,
					Diffusion = 0.7,
					DryLevel = 0,
					WetLevel = -6,
				},
			},
		},
		description = "Suara pemain tumbang (downed 45 detik bleed-out) agar regu dapat menyelamatkan.",
	},
	ReviveCompleteChime = {
		id = "ReviveCompleteChime",
		soundId = "rbxasset://sounds/electronicpingshort.wav",
		fallbackSoundId = "rbxasset://sounds/action_get_up.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.42,
		playbackSpeed = 1.38,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 4,
		rollOffMaxDistance = 24,
		effects = {
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 1.2,
					Density = 0.5,
					Diffusion = 0.6,
					DryLevel = 0,
					WetLevel = -9,
				},
			},
		},
		description = "Konfirmasi rekan satu tim berhasil diselamatkan (revive 3.5 detik).",
	},
	ExitShutterRumble = {
		id = "ExitShutterRumble",
		soundId = "rbxasset://sounds/impact_explosion_03.mp3",
		fallbackSoundId = "rbxasset://sounds/action_falling.ogg",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = "CustomExitShutterMotor",
		volume = 0.75,
		playbackSpeed = 0.34,
		looped = true,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 12,
		rollOffMaxDistance = 160,
		effects = {
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.32 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 7.0, MidGain = 3.0, HighGain = -5.0 },
			},
		},
		description = "Derum gerbang rolling door keluar di Pelataran Depan (OS_Front) saat Phase 3.",
	},
	JumpscareScreech = {
		id = "JumpscareScreech",
		soundId = "rbxasset://sounds/ouch.ogg",
		fallbackSoundId = "rbxasset://sounds/impact_explosion_03.mp3",
		verificationTier = "CoreBuiltin",
		marketplacePlaceholderId = nil,
		volume = 1.0,
		playbackSpeed = 0.56,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 12,
		rollOffMaxDistance = 135,
		effects = {
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.98 },
			},
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.58 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 10.0, MidGain = 8.0, HighGain = 10.0 },
			},
			{
				className = "EchoSoundEffect",
				properties = { Delay = 0.07, DryLevel = 0, Feedback = 0.45, WetLevel = -5 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 3.4,
					Density = 1.0,
					Diffusion = 0.95,
					DryLevel = 0,
					WetLevel = -2,
				},
			},
		},
		description = "Jeritan distorsi tajam saat Compile Error Jumpscare atau tertangkap entitas.",
	},
	ShadowWhisperStinger = {
		id = "ShadowWhisperStinger",
		soundId = "rbxasset://sounds/swoosh.wav",
		fallbackSoundId = "rbxasset://sounds/action_falling.ogg",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.52,
		playbackSpeed = 0.22,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 6,
		rollOffMaxDistance = 55,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.52 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.45 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 2.0, MidGain = 6.0, HighGain = -4.0 },
			},
			{
				className = "EchoSoundEffect",
				properties = { Delay = 0.18, DryLevel = -2, Feedback = 0.52, WetLevel = -3 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 4.5,
					Density = 0.95,
					Diffusion = 0.95,
					DryLevel = -2,
					WetLevel = -1,
				},
			},
		},
		description = "Stinger bisikan bayangan melintas di koridor gelap FIKOM UMI.",
	},
	DistantMetalBangStinger = {
		id = "DistantMetalBangStinger",
		soundId = "rbxasset://sounds/collide.wav",
		fallbackSoundId = "rbxasset://sounds/impact_explosion_03.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.64,
		playbackSpeed = 0.35,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 14,
		rollOffMaxDistance = 160,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.5 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.38 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 9.0, MidGain = 2.0, HighGain = -6.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 5.2,
					Density = 1.0,
					Diffusion = 0.95,
					DryLevel = -3,
					WetLevel = 0,
				},
			},
		},
		description = "Benturan logam jauh dari tangga darurat atau pintu arsip lantai atas.",
	},
	BlackoutPowerDownStinger = {
		id = "BlackoutPowerDownStinger",
		soundId = "rbxasset://sounds/action_falling.ogg",
		fallbackSoundId = "rbxasset://sounds/impact_explosion_03.mp3",
		verificationTier = "CoreBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.78,
		playbackSpeed = 0.26,
		looped = false,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 12,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.5 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.58 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 10.0, MidGain = 3.0, HighGain = -8.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 3.8,
					Density = 0.9,
					Diffusion = 0.85,
					DryLevel = 0,
					WetLevel = -3,
				},
			},
		},
		description = "Stinger turunnya daya trafo utama saat pemadaman total dimulai.",
	},
	SanityTensionRiser = {
		id = "SanityTensionRiser",
		soundId = "rbxasset://sounds/action_swim.mp3",
		fallbackSoundId = "rbxasset://sounds/action_falling.ogg",
		verificationTier = "CoreBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.48,
		playbackSpeed = 0.38,
		looped = false,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 12,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.62 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.62 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 6.0, MidGain = 7.0, HighGain = -3.0 },
			},
			{
				className = "TremoloSoundEffect",
				properties = { Depth = 0.55, Duty = 0.5, Frequency = 5.5 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 4.0,
					Density = 0.95,
					Diffusion = 0.9,
					DryLevel = -2,
					WetLevel = -2,
				},
			},
		},
		description = "Gelombang tekanan psikologis saat kewarasan menipis atau entitas mengintai dekat.",
	},
	CompileErrorAlarm = {
		id = "CompileErrorAlarm",
		soundId = "rbxasset://sounds/electronicpingshort.wav",
		fallbackSoundId = "rbxasset://sounds/button.wav",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.9,
		playbackSpeed = 0.52,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 10,
		rollOffMaxDistance = 115,
		effects = {
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.72 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 6.0, MidGain = 8.0, HighGain = -2.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 2.4,
					Density = 0.85,
					Diffusion = 0.85,
					DryLevel = 0,
					WetLevel = -6,
				},
			},
		},
		description = "Alarm keras kegagalan compile terminal yang langsung memancing Sang Penguji Malam.",
	},
	CompileSuccessChime = {
		id = "CompileSuccessChime",
		soundId = "rbxasset://sounds/electronicpingshort.wav",
		fallbackSoundId = "rbxasset://sounds/button.wav",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.72,
		playbackSpeed = 1.38,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 8,
		rollOffMaxDistance = 85,
		effects = {
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 1.6,
					Density = 0.7,
					Diffusion = 0.75,
					DryLevel = 0,
					WetLevel = -8,
				},
			},
		},
		description = "Konfirmasi compile sukses — relay listrik sektor menyala & fragmen Kill-Switch terpasang.",
	},
	ExorcismPurgeBoom = {
		id = "ExorcismPurgeBoom",
		soundId = "rbxasset://sounds/impact_explosion_03.mp3",
		fallbackSoundId = "rbxasset://sounds/bass.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.95,
		playbackSpeed = 0.52,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 20,
		rollOffMaxDistance = 220,
		effects = {
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 10.0, MidGain = 4.0, HighGain = 2.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 4.2,
					Density = 0.95,
					Diffusion = 0.9,
					DryLevel = 0,
					WetLevel = -3,
				},
			},
		},
		description = "Gelombang purge eksekusi Kill-Switch yang memusnahkan Sang Penguji Malam.",
	},
} :: { [string]: AudioRecipe }

-- Industrial-Modern FIKOM UMI Makassar Color Swatches (Kampus II Jl. Urip Sumoharjo Km. 5)
AssetManifest.ColorSwatches = {
	-- Brand & Signage Identity
	UmiEmerald = Color3.fromRGB(14, 107, 62), -- #0E6B3E
	UmiEmeraldDeep = Color3.fromRGB(15, 81, 50), -- #0F5132
	UmiGold = Color3.fromRGB(212, 175, 55), -- #D4AF37

	-- Industrial Concrete & Metal Structure
	ConcreteDark = Color3.fromRGB(46, 50, 54), -- #2E3236
	ConcreteCeiling = Color3.fromRGB(56, 61, 66), -- #383D42
	ConcreteRaw = Color3.fromRGB(82, 86, 90), -- #52565A
	AluminumDark = Color3.fromRGB(35, 39, 43), -- #23272B
	GlassTintCool = Color3.fromRGB(155, 178, 184), -- #9BB2B8
	ArchiveRust = Color3.fromRGB(110, 62, 44), -- #6E3E2C
	LogisticsSteel = Color3.fromRGB(58, 66, 72), -- #3A4248

	-- Polished Granite / Terrazzo & Warm Cafe Wood
	GranitePolished = Color3.fromRGB(203, 198, 188), -- #CBC6BC
	GraniteGrout = Color3.fromRGB(141, 137, 128), -- #8D8980
	CafeWoodWarm = Color3.fromRGB(140, 94, 59), -- #8C5E3B
	CafeWoodDark = Color3.fromRGB(92, 59, 36), -- #5C3B24
	ExecutiveTeak = Color3.fromRGB(68, 42, 28), -- #442A1C

	-- Musholla (PR) & Ablution (AA) / Toilets (TL)
	MushollaCarpet = Color3.fromRGB(15, 81, 50), -- #0F5132
	AblutionTileWhite = Color3.fromRGB(221, 235, 240), -- #DDEBF0
	AblutionAccentBlue = Color3.fromRGB(46, 125, 155), -- #2E7D9B
	RestroomSlateTile = Color3.fromRGB(148, 162, 164), -- #94A2A4

	-- Night Makassar Outdoors (OS_West, OS_Front, GZ_West, GZ_East)
	MakassarAsphalt = Color3.fromRGB(34, 38, 42), -- #22262A
	MakassarGrassNight = Color3.fromRGB(28, 50, 34), -- #1C3222
	CourtyardPaver = Color3.fromRGB(82, 86, 91), -- #52565B
	GazeboRoof = Color3.fromRGB(62, 46, 36), -- #3E2E24

	-- Future Upper Floors (F2 IC-Labs, F3 Aula/Library, F4 Classrooms)
	LabEpoxySlate = Color3.fromRGB(54, 62, 72), -- #363E48
	ServerRackBlack = Color3.fromRGB(22, 25, 29), -- #16191D
	AcademicPlaster = Color3.fromRGB(194, 188, 174), -- #C2BC AE

	-- Practical Lighting Accents
	TungstenCafeWarm = Color3.fromRGB(255, 184, 108), -- #FFB86C
	FluorescentCold = Color3.fromRGB(200, 226, 224), -- #C8E2E0
	EmergencyAmber = Color3.fromRGB(235, 142, 42), -- #EB8E2A
	EmergencyCrimson = Color3.fromRGB(156, 24, 28), -- #9C181C
	ServerCyanLED = Color3.fromRGB(72, 214, 224), -- #48D6E0
	VoidInk = Color3.fromRGB(10, 12, 16), -- #0A0C10
	CCTVPhosphor = Color3.fromRGB(118, 255, 152), -- #76FF98
}

AssetManifest.Palettes = {
	F1 = {
		floorId = "F1",
		displayName = "Floor1_DekanatWS",
		ambientAccent = Color3.fromRGB(14, 107, 62),
		surfaces = {
			Floor = {
				material = Enum.Material.Marble,
				color = Color3.fromRGB(203, 198, 188),
				reflectance = 0.14,
				transparency = 0,
				hex = "#CBC6BC",
				label = "Lantai Granit/Teraso Poles Lantai 1 FIKOM UMI",
			},
			Wall = {
				material = Enum.Material.Concrete,
				color = Color3.fromRGB(64, 68, 72),
				reflectance = 0,
				transparency = 0,
				hex = "#404448",
				label = "Dinding Beton Ekspos Industrial",
			},
			Ceiling = {
				material = Enum.Material.Concrete,
				color = Color3.fromRGB(46, 50, 54),
				reflectance = 0,
				transparency = 0,
				hex = "#2E3236",
				label = "Plafon Beton Gelap Ekspos",
			},
			GlassPartition = {
				material = Enum.Material.Glass,
				color = Color3.fromRGB(155, 178, 184),
				reflectance = 0.28,
				transparency = 0.56,
				hex = "#9BB2B8",
				label = "Partisi Kaca Tempered Dekanat/Prodi",
			},
			AluminumFrame = {
				material = Enum.Material.Metal,
				color = Color3.fromRGB(35, 39, 43),
				reflectance = 0.22,
				transparency = 0,
				hex = "#23272B",
				label = "Kusen Aluminium Hitam Anodized",
			},
			CafeWood = {
				material = Enum.Material.Wood,
				color = Color3.fromRGB(140, 94, 59),
				reflectance = 0.06,
				transparency = 0,
				hex = "#8C5E3B",
				label = "Kayu Hangat Working Space & Gazebo",
			},
			ExecutiveWood = {
				material = Enum.Material.WoodPlanks,
				color = Color3.fromRGB(68, 42, 28),
				reflectance = 0.1,
				transparency = 0,
				hex = "#442A1C",
				label = "Panel Jati Dekan, Rapat & Dosen",
			},
			SignageEmerald = {
				material = Enum.Material.SmoothPlastic,
				color = Color3.fromRGB(14, 107, 62),
				reflectance = 0.08,
				transparency = 0,
				hex = "#0E6B3E",
				label = "Aksen Hijau Zamrud UMI (#0E6B3E)",
			},
			SignageGold = {
				material = Enum.Material.Metal,
				color = Color3.fromRGB(212, 175, 55),
				reflectance = 0.32,
				transparency = 0,
				hex = "#D4AF37",
				label = "List Emas Akademik UMI (#D4AF37)",
			},
			MushollaCarpet = {
				material = Enum.Material.Carpet,
				color = Color3.fromRGB(15, 81, 50),
				reflectance = 0,
				transparency = 0,
				hex = "#0F5132",
				label = "Karpet Hijau Tua Musholla (PR)",
			},
			AblutionTile = {
				material = Enum.Material.CeramicTiles,
				color = Color3.fromRGB(221, 235, 240),
				reflectance = 0.18,
				transparency = 0,
				hex = "#DDEBF0",
				label = "Keramik Biru-Putih Area Wudhu (AA)",
			},
			LogisticsRack = {
				material = Enum.Material.CorrodedMetal,
				color = Color3.fromRGB(110, 62, 44),
				reflectance = 0.06,
				transparency = 0,
				hex = "#6E3E2C",
				label = "Rak Besi Logistik ER1 & Arsip ER2",
			},
			OutdoorAsphalt = {
				material = Enum.Material.Asphalt,
				color = Color3.fromRGB(34, 38, 42),
				reflectance = 0.02,
				transparency = 0,
				hex = "#22262A",
				label = "Aspal Malam Kampus II Makassar",
			},
			OutdoorGrass = {
				material = Enum.Material.Concrete,
				color = Color3.fromRGB(28, 50, 34),
				reflectance = 0,
				transparency = 0,
				hex = "#1C3222",
				label = "Taman Rumput Malam OS_West / OS_Front",
			},
			WarmPendant = {
				material = Enum.Material.Neon,
				color = Color3.fromRGB(255, 184, 108),
				reflectance = 0,
				transparency = 0,
				hex = "#FFB86C",
				label = "Lampu Gantung Tungsten Hangat WS",
			},
		},
	},
	F2 = {
		floorId = "F2",
		displayName = "Floor2_ICLabs",
		ambientAccent = Color3.fromRGB(72, 168, 182),
		surfaces = {
			Floor = {
				material = Enum.Material.SmoothPlastic,
				color = Color3.fromRGB(54, 62, 72),
				reflectance = 0.12,
				transparency = 0,
				hex = "#363E48",
				label = "Epoxy Anti-Statis Laboratorium IC-Labs",
			},
			Wall = {
				material = Enum.Material.Concrete,
				color = Color3.fromRGB(68, 74, 82),
				reflectance = 0,
				transparency = 0,
				hex = "#444A52",
				label = "Dinding Beton Koridor IC-Labs Lt.2",
			},
			ServerRack = {
				material = Enum.Material.Metal,
				color = Color3.fromRGB(22, 25, 29),
				reflectance = 0.18,
				transparency = 0,
				hex = "#16191D",
				label = "Rak Server & Workstation IC-Labs",
			},
			StatusLED = {
				material = Enum.Material.Neon,
				color = Color3.fromRGB(72, 214, 224),
				reflectance = 0,
				transparency = 0,
				hex = "#48D6E0",
				label = "Indikator LED Jaringan Cyan",
			},
			GlassPartition = {
				material = Enum.Material.Glass,
				color = Color3.fromRGB(148, 178, 190),
				reflectance = 0.25,
				transparency = 0.55,
				hex = "#94B2BE",
				label = "Kaca Pengawas Laboratorium",
			},
		},
	},
	F3 = {
		floorId = "F3",
		displayName = "Floor3_AulaKelasLibrary",
		ambientAccent = Color3.fromRGB(158, 126, 84),
		surfaces = {
			Floor = {
				material = Enum.Material.CeramicTiles,
				color = Color3.fromRGB(182, 176, 164),
				reflectance = 0.1,
				transparency = 0,
				hex = "#B6B0A4",
				label = "Keramik Lantai Aula & Perpustakaan Lt.3",
			},
			Wall = {
				material = Enum.Material.Plaster,
				color = Color3.fromRGB(194, 188, 174),
				reflectance = 0,
				transparency = 0,
				hex = "#C2BCAE",
				label = "Dinding Plester Akademik Lt.3",
			},
			AcousticWood = {
				material = Enum.Material.Wood,
				color = Color3.fromRGB(108, 72, 44),
				reflectance = 0.05,
				transparency = 0,
				hex = "#6C482C",
				label = "Panel Akustik Kayu Aula & Rak Buku",
			},
			AulaCarpet = {
				material = Enum.Material.Carpet,
				color = Color3.fromRGB(92, 28, 34),
				reflectance = 0,
				transparency = 0,
				hex = "#5C1C22",
				label = "Karpet Panggung Aula FIKOM UMI",
			},
		},
	},
	F4 = {
		floorId = "F4",
		displayName = "Floor4_Classrooms",
		ambientAccent = Color3.fromRGB(122, 134, 140),
		surfaces = {
			Floor = {
				material = Enum.Material.CeramicTiles,
				color = Color3.fromRGB(174, 172, 164),
				reflectance = 0.08,
				transparency = 0,
				hex = "#AEACA4",
				label = "Keramik Koridor Kelas Lt.4",
			},
			Wall = {
				material = Enum.Material.Plaster,
				color = Color3.fromRGB(188, 184, 172),
				reflectance = 0,
				transparency = 0,
				hex = "#BCB8AC",
				label = "Dinding Plester Ruang Kuliah Lt.4",
			},
			BoardSlate = {
				material = Enum.Material.Slate,
				color = Color3.fromRGB(36, 66, 54),
				reflectance = 0.02,
				transparency = 0,
				hex = "#244236",
				label = "Papan Tulis Ruang Kuliah Lt.4",
			},
			RooftopConcrete = {
				material = Enum.Material.Concrete,
				color = Color3.fromRGB(58, 62, 66),
				reflectance = 0,
				transparency = 0,
				hex = "#3A3E42",
				label = "Beton Tangga Atas Lt.4",
			},
		},
	},
} :: { [string]: FloorPalette }

AssetManifest.RoomAccents = {
	F1_DS_Dean = {
		material = Enum.Material.WoodPlanks,
		color = Color3.fromRGB(68, 42, 28),
		reflectance = 0.12,
		transparency = 0,
		hex = "#442A1C",
		label = "Aksen Jati & Emas Ruang Dekan (DS)",
	},
	F1_MR_Meeting = {
		material = Enum.Material.Metal,
		color = Color3.fromRGB(212, 175, 55),
		reflectance = 0.28,
		transparency = 0,
		hex = "#D4AF37",
		label = "Trim Emas UMI Ruang Rapat Senat (MR)",
	},
	F1_WS_WorkingSpace = {
		material = Enum.Material.Wood,
		color = Color3.fromRGB(140, 94, 59),
		reflectance = 0.06,
		transparency = 0,
		hex = "#8C5E3B",
		label = "Kayu Hangat Cafe Working Space (WS)",
	},
	F1_PR_Musholla = {
		material = Enum.Material.Carpet,
		color = Color3.fromRGB(15, 81, 50),
		reflectance = 0,
		transparency = 0,
		hex = "#0F5132",
		label = "Karpet Zamrud Tua Musholla (PR)",
	},
	F1_SS_Shop = {
		material = Enum.Material.SmoothPlastic,
		color = Color3.fromRGB(14, 107, 62),
		reflectance = 0.1,
		transparency = 0,
		hex = "#0E6B3E",
		label = "Kanopi Koperasi / Small Shop (SS)",
	},
	F1_LR_Lecturer = {
		material = Enum.Material.WoodPlanks,
		color = Color3.fromRGB(92, 59, 36),
		reflectance = 0.08,
		transparency = 0,
		hex = "#5C3B24",
		label = "Kubikel Kayu Ruang Dosen (LR)",
	},
	F1_EL_StudentExec = {
		material = Enum.Material.SmoothPlastic,
		color = Color3.fromRGB(14, 107, 62),
		reflectance = 0.06,
		transparency = 0,
		hex = "#0E6B3E",
		label = "Identitas Hijau UMI Ruang BEM/BLM (EL)",
	},
	F1_GZ_West = {
		material = Enum.Material.Wood,
		color = Color3.fromRGB(140, 94, 59),
		reflectance = 0.04,
		transparency = 0,
		hex = "#8C5E3B",
		label = "Kayu Gazebo Barat (GZ)",
	},
	F1_GZ_East = {
		material = Enum.Material.Wood,
		color = Color3.fromRGB(140, 94, 59),
		reflectance = 0.04,
		transparency = 0,
		hex = "#8C5E3B",
		label = "Kayu Gazebo Timur (GZ)",
	},
	F1_ProdiTI = {
		material = Enum.Material.Slate,
		color = Color3.fromRGB(54, 62, 72),
		reflectance = 0.08,
		transparency = 0,
		hex = "#363E48",
		label = "Slate Industrial Prodi Teknik Informatika (IE/HE/SE)",
	},
	F1_ProdiSI = {
		material = Enum.Material.SmoothPlastic,
		color = Color3.fromRGB(46, 125, 155),
		reflectance = 0.1,
		transparency = 0,
		hex = "#2E7D9B",
		label = "Aksen Biru Informasi Prodi Sistem Informasi (IS/HS/SS)",
	},
	F1_AR_Admin = {
		material = Enum.Material.Marble,
		color = Color3.fromRGB(203, 198, 188),
		reflectance = 0.14,
		transparency = 0,
		hex = "#CBC6BC",
		label = "Granit Poles Loket Administrasi (AR)",
	},
	F1_ER1_Logistics = {
		material = Enum.Material.CorrodedMetal,
		color = Color3.fromRGB(110, 62, 44),
		reflectance = 0.06,
		transparency = 0,
		hex = "#6E3E2C",
		label = "Baja Rak Gudang Logistik (ER1)",
	},
	F1_ER2_Archive = {
		material = Enum.Material.DiamondPlate,
		color = Color3.fromRGB(58, 66, 72),
		reflectance = 0.12,
		transparency = 0,
		hex = "#3A4248",
		label = "Pintu Baja Ruang Arsip Tertutup (ER2)",
	},
	F1_OS_West = {
		material = Enum.Material.Asphalt,
		color = Color3.fromRGB(34, 38, 42),
		reflectance = 0.02,
		transparency = 0,
		hex = "#22262A",
		label = "Halaman Barat Malam Kampus II (OS)",
	},
	F1_OS_Front = {
		material = Enum.Material.Concrete,
		color = Color3.fromRGB(82, 86, 91),
		reflectance = 0.05,
		transparency = 0,
		hex = "#52565B",
		label = "Pelataran Depan & Gerbang Evakuasi (OS)",
	},
	F1_ST_StairsSouth = {
		material = Enum.Material.Concrete,
		color = Color3.fromRGB(46, 50, 54),
		reflectance = 0.02,
		transparency = 0,
		hex = "#2E3236",
		label = "Beton Tangga Utama Selatan ke Lt.2 IC-Labs (ST)",
	},
} :: { [string]: MaterialSwatch }

AssetManifest.LightingPresets = {
	LockdownAmbient = {
		id = "LockdownAmbient",
		description = "Malam Makassar 23:45 WITA (v2.0.0): ruang gelap beludru, kontras cahaya bulan dingin vs tungsten hangat, dan fasad 4 lantai tetap terbaca.",
		lighting = {
			Ambient = Color3.fromRGB(1, 2, 4),
			OutdoorAmbient = Color3.fromRGB(18, 26, 44),
			Brightness = 0.16,
			ClockTime = 23.85,
			FogStart = 26,
			FogEnd = 165,
			FogColor = Color3.fromRGB(7, 11, 20),
			GlobalShadows = true,
			ExposureCompensation = -0.32,
		},
		atmosphere = {
			Density = 0.42,
			Offset = 0.14,
			Color = Color3.fromRGB(16, 24, 40),
			Decay = Color3.fromRGB(5, 8, 16),
			Glare = 0.0,
			Haze = 2.4,
		},
		colorCorrection = {
			Brightness = -0.04,
			Contrast = 0.34,
			Saturation = -0.22,
			TintColor = Color3.fromRGB(204, 216, 234),
		},
		bloom = {
			Intensity = 0.68,
			Size = 26,
			Threshold = 1.05,
		},
		depthOfField = {
			Enabled = true,
			FarIntensity = 0.14,
			FocusDistance = 48,
			InFocusRadius = 44,
			NearIntensity = 0.06,
		},
	},
	FlickerWarning = {
		id = "FlickerWarning",
		description = "Tegangan turun atau entitas memasuki koridor Dekanat/Working Space — cahaya tungsten menguning.",
		lighting = {
			Ambient = Color3.fromRGB(12, 7, 4),
			OutdoorAmbient = Color3.fromRGB(10, 15, 26),
			Brightness = 0.22,
			ClockTime = 0.5,
			FogStart = 12,
			FogEnd = 108,
			FogColor = Color3.fromRGB(16, 11, 8),
			GlobalShadows = true,
			ExposureCompensation = -0.52,
		},
		atmosphere = {
			Density = 0.56,
			Offset = 0.1,
			Color = Color3.fromRGB(62, 36, 18),
			Decay = Color3.fromRGB(14, 9, 10),
			Glare = 0.14,
			Haze = 3.4,
		},
		colorCorrection = {
			Brightness = -0.06,
			Contrast = 0.36,
			Saturation = -0.24,
			TintColor = Color3.fromRGB(246, 204, 166),
		},
		bloom = {
			Intensity = 0.78,
			Size = 28,
			Threshold = 1.02,
		},
		depthOfField = {
			Enabled = true,
			FarIntensity = 0.28,
			FocusDistance = 32,
			InFocusRadius = 26,
			NearIntensity = 0.12,
		},
	},
	BlackoutHunt = {
		id = "BlackoutHunt",
		description = "Pemadaman total FIKOM UMI: siluet beton tajam, navigasi sepenuhnya bergantung senter & neon darurat.",
		lighting = {
			Ambient = Color3.fromRGB(1, 1, 3),
			OutdoorAmbient = Color3.fromRGB(5, 8, 15),
			Brightness = 0.06,
			ClockTime = 2.0,
			FogStart = 4,
			FogEnd = 52,
			FogColor = Color3.fromRGB(2, 3, 6),
			GlobalShadows = true,
			ExposureCompensation = -1.18,
		},
		atmosphere = {
			Density = 0.72,
			Offset = 0.04,
			Color = Color3.fromRGB(8, 11, 18),
			Decay = Color3.fromRGB(3, 3, 6),
			Glare = 0.0,
			Haze = 4.6,
		},
		colorCorrection = {
			Brightness = -0.14,
			Contrast = 0.44,
			Saturation = -0.54,
			TintColor = Color3.fromRGB(182, 198, 220),
		},
		bloom = {
			Intensity = 0.72,
			Size = 32,
			Threshold = 0.9,
		},
		depthOfField = {
			Enabled = true,
			FarIntensity = 0.44,
			FocusDistance = 22,
			InFocusRadius = 16,
			NearIntensity = 0.2,
		},
	},
	DarkroomRed = {
		id = "DarkroomRed",
		description = "Zona merah darurat (Arsip Tertutup ER2 / Logistik ER1) bermandikan pendar safelight #8B0000.",
		lighting = {
			Ambient = Color3.fromRGB(28, 2, 4),
			OutdoorAmbient = Color3.fromRGB(14, 3, 7),
			Brightness = 0.18,
			ClockTime = 1.0,
			FogStart = 5,
			FogEnd = 58,
			FogColor = Color3.fromRGB(26, 2, 4),
			GlobalShadows = true,
			ExposureCompensation = -0.48,
		},
		atmosphere = {
			Density = 0.66,
			Offset = 0.06,
			Color = Color3.fromRGB(118, 6, 10),
			Decay = Color3.fromRGB(34, 0, 2),
			Glare = 0.16,
			Haze = 4.1,
		},
		colorCorrection = {
			Brightness = -0.07,
			Contrast = 0.38,
			Saturation = 0.18,
			TintColor = Color3.fromRGB(255, 112, 108),
		},
		bloom = {
			Intensity = 0.88,
			Size = 34,
			Threshold = 0.92,
		},
		depthOfField = {
			Enabled = true,
			FarIntensity = 0.34,
			FocusDistance = 22,
			InFocusRadius = 18,
			NearIntensity = 0.16,
		},
	},
	RadioClimax = {
		id = "RadioClimax",
		description = "Klimaks siaran/override server darurat FIKOM UMI & evakuasi ke Pelataran Depan (OS_Front).",
		lighting = {
			Ambient = Color3.fromRGB(18, 8, 10),
			OutdoorAmbient = Color3.fromRGB(16, 18, 30),
			Brightness = 0.36,
			ClockTime = 4.25,
			FogStart = 14,
			FogEnd = 124,
			FogColor = Color3.fromRGB(22, 9, 12),
			GlobalShadows = true,
			ExposureCompensation = -0.26,
		},
		atmosphere = {
			Density = 0.52,
			Offset = 0.18,
			Color = Color3.fromRGB(92, 24, 22),
			Decay = Color3.fromRGB(14, 8, 16),
			Glare = 0.22,
			Haze = 2.9,
		},
		colorCorrection = {
			Brightness = -0.02,
			Contrast = 0.38,
			Saturation = -0.06,
			TintColor = Color3.fromRGB(255, 180, 148),
		},
		bloom = {
			Intensity = 0.95,
			Size = 36,
			Threshold = 0.88,
		},
		depthOfField = {
			Enabled = true,
			FarIntensity = 0.18,
			FocusDistance = 38,
			InFocusRadius = 34,
			NearIntensity = 0.08,
		},
	},
} :: { [string]: LightingPreset }

AssetManifest.UITheme = {
	colors = {
		Background = Color3.fromRGB(10, 12, 16),
		Panel = Color3.fromRGB(18, 22, 26),
		Border = Color3.fromRGB(58, 66, 72),
		TextPrimary = Color3.fromRGB(234, 228, 214),
		TextMuted = Color3.fromRGB(148, 146, 138),
		AccentDanger = Color3.fromRGB(184, 34, 34),
		AccentAmber = Color3.fromRGB(212, 175, 55),
		AccentSafe = Color3.fromRGB(14, 107, 62),
		AccentRadio = Color3.fromRGB(0, 177, 64),
		CCTVPhosphor = Color3.fromRGB(118, 255, 152),
	},
	hex = {
		Background = "#0A0C10",
		Panel = "#12161A",
		Border = "#3A4248",
		TextPrimary = "#EAE4D6",
		TextMuted = "#94928A",
		AccentDanger = "#B82222",
		AccentAmber = "#D4AF37",
		AccentSafe = "#0E6B3E",
		AccentRadio = "#00B140",
		CCTVPhosphor = "#76FF98",
	},
	fonts = {
		Header = Enum.Font.Oswald,
		Body = Enum.Font.SourceSans,
		Mono = Enum.Font.RobotoMono,
		Signage = Enum.Font.GothamBold,
	},
} :: UITheme

function AssetManifest.getSound(recipeId: string): AudioRecipe?
	return AssetManifest.Sounds[recipeId]
end

function AssetManifest.getPalette(floorId: string): FloorPalette?
	return AssetManifest.Palettes[floorId]
end

function AssetManifest.getLightingPreset(presetId: string): LightingPreset?
	return AssetManifest.LightingPresets[presetId]
end

function AssetManifest.getRoomAccent(roomId: string): MaterialSwatch?
	return AssetManifest.RoomAccents[roomId]
end

function AssetManifest.listSoundIds(): { string }
	local ids: { string } = {}
	for key in pairs(AssetManifest.Sounds) do
		table.insert(ids, key)
	end
	table.sort(ids)
	return ids
end

return AssetManifest
