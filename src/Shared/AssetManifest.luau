--!strict
-- AssetManifest.luau
-- Zero-403 self-contained asset manifest for "MALAM DI GEDUNG FIKOM" (20P Survival Horror).
-- Uses ONLY verified built-in Roblox client assets (`rbxasset://sounds/...`) layered with
-- procedural SoundEffect DSP chains, plus optional nil-by-default Marketplace placeholders.
-- Also defines authentic Indonesian university architectural palettes, lighting presets, and UI tokens.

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
		description = "Langkah sepatu standar di lantai teraso/beton koridor FIKOM.",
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
		volume = 0.85,
		playbackSpeed = 0.48,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 12,
		rollOffMaxDistance = 110,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.58 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 10.0, MidGain = 1.5, HighGain = -8.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 3.2,
					Density = 0.9,
					Diffusion = 0.9,
					DryLevel = -2,
					WetLevel = -4,
				},
			},
		},
		description = "Hentakan langkah berat Sang Penguji Malam yang menggema di tangga gedung.",
	},
	FootstepMannequinScrape = {
		id = "FootstepMannequinScrape",
		soundId = "rbxasset://sounds/snap.mp3",
		fallbackSoundId = "rbxasset://sounds/action_footsteps_plastic.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = nil,
		volume = 0.55,
		playbackSpeed = 0.65,
		looped = false,
		rollOffMode = Enum.RollOffMode.InverseTapered,
		rollOffMinDistance = 8,
		rollOffMaxDistance = 75,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 1.35 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.25 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 1.8,
					Density = 0.6,
					Diffusion = 0.8,
					DryLevel = 0,
					WetLevel = -8,
				},
			},
		},
		description = "Derak sendi plastik/keramik Manekin Penyiaran ketika tidak diawasi pemain.",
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
		description = "Dengung ballast lampu neon tua yang berkedip di koridor FIKOM.",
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
		description = "Bantingan pintu loker besi saat bersembunyi terburu-buru.",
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
		description = "Derit engsel pintu kayu jati ruang kelas atau Tata Usaha.",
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
		volume = 0.65,
		playbackSpeed = 0.55,
		looped = true,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 10,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.52 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 10.0, MidGain = -4.0, HighGain = -10.0 },
			},
			{
				className = "TremoloSoundEffect",
				properties = { Depth = 0.85, Duty = 0.35, Frequency = 1.35 },
			},
		},
		description = "Detak jantung lokal pemain; naikkan PlaybackSpeed & Tremolo Frequency saat bahaya dekat.",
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
		description = "Desis statis frekuensi kosong FIKOM FM dan monitor CCTV tua.",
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
		description = "Sirine uji coba darurat gedung saat blackout total atau siaran 100%.",
	},
	JumpscareStinger = {
		id = "JumpscareStinger",
		soundId = "rbxasset://sounds/hit.wav",
		fallbackSoundId = "rbxasset://sounds/action_jump_land.mp3",
		verificationTier = "LegacyBuiltin",
		marketplacePlaceholderId = "CustomGamelanHorrorStinger",
		volume = 0.92,
		playbackSpeed = 0.38,
		looped = false,
		rollOffMode = Enum.RollOffMode.Linear,
		rollOffMinDistance = 1,
		rollOffMaxDistance = 12,
		effects = {
			{
				className = "PitchShiftSoundEffect",
				properties = { Octave = 0.6 },
			},
			{
				className = "DistortionSoundEffect",
				properties = { Level = 0.85 },
			},
			{
				className = "EqualizerSoundEffect",
				properties = { LowGain = 9.0, MidGain = 6.0, HighGain = 5.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 2.8,
					Density = 1.0,
					Diffusion = 0.9,
					DryLevel = 0,
					WetLevel = -2,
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
		volume = 0.22,
		playbackSpeed = 0.2,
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
				className = "EqualizerSoundEffect",
				properties = { LowGain = 8.0, MidGain = -4.0, HighGain = -10.0 },
			},
			{
				className = "ReverbSoundEffect",
				properties = {
					DecayTime = 6.5,
					Density = 1.0,
					Diffusion = 1.0,
					DryLevel = -6,
					WetLevel = 0,
				},
			},
		},
		description = "Dengung atmosferik ruang beton bawah tanah selama malam lockdown di FIKOM.",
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
		description = "Bunyi klik keras sekring listrik dipasang ke soket panel genset B1.",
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
		description = "Tuas MCB listrik utama ditarik kembali; terdengar hingga koridor terdekat.",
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
		description = "Isyarat menemukan kaset rekaman atau berkas skripsi terlarang.",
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
		description = "Pergantian kanal antar kamera CAM-01 sampai CAM-08 di ruang satpam.",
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
		description = "Ping penanda bahaya dari pemain yang memantau CCTV.",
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
		description = "Derum rolling door parkir basement B1 yang terbuka di Phase 3.",
	},
} :: { [string]: AudioRecipe }

AssetManifest.ColorSwatches = {
	-- B1 Basement & Darkroom
	ConcreteAged = Color3.fromRGB(78, 82, 79), -- #4E524F
	ArchiveRust = Color3.fromRGB(110, 62, 44), -- #6E3E2C
	ElectricalSteel = Color3.fromRGB(58, 66, 70), -- #3A4246
	DarkroomCrimson = Color3.fromRGB(139, 0, 0), -- #8B0000
	DarkroomBrick = Color3.fromRGB(56, 20, 22), -- #381416
	ParkingAsphalt = Color3.fromRGB(40, 42, 46), -- #282A2E
	MushollaCarpet = Color3.fromRGB(26, 78, 62), -- #1A4E3E

	-- F1 Lobby, Tata Usaha, Auditorium
	TerrazzoCream = Color3.fromRGB(214, 202, 178), -- #D6CAB2
	TerrazzoGrout = Color3.fromRGB(150, 138, 118), -- #968A76
	DarkTeak = Color3.fromRGB(78, 48, 30), -- #4E301E
	AuditoriumVelvet = Color3.fromRGB(98, 24, 32), -- #621820
	RestroomTile = Color3.fromRGB(168, 182, 178), -- #A8B6B2
	SecuritySteel = Color3.fromRGB(52, 58, 64), -- #343A40

	-- F2 Classrooms, Labs, Defense Room
	AcademicPlaster = Color3.fromRGB(196, 188, 168), -- #C4BCA8
	AcademicPlasterAged = Color3.fromRGB(148, 144, 126), -- #94907E
	ChalkboardGreen = Color3.fromRGB(36, 68, 52), -- #244434
	LabSlate = Color3.fromRGB(64, 74, 86), -- #404A56
	DefenseMahogany = Color3.fromRGB(68, 34, 26), -- #44221A
	BalconyIron = Color3.fromRGB(38, 40, 44), -- #26282C

	-- F3 Broadcasting Wing
	ChromaKeyGreen = Color3.fromRGB(0, 177, 64), -- #00B140
	StudioRigBlack = Color3.fromRGB(24, 26, 30), -- #181A1E
	AcousticCharcoal = Color3.fromRGB(36, 38, 44), -- #24262C
	RadioWarmWood = Color3.fromRGB(108, 70, 42), -- #6C462A
	EmergencyRed = Color3.fromRGB(166, 28, 28), -- #A61C1C

	-- Practical Lighting Accents
	FluorescentCold = Color3.fromRGB(198, 224, 220), -- #C6E0DC
	EmergencyAmber = Color3.fromRGB(235, 142, 42), -- #EB8E2A
	VoidInk = Color3.fromRGB(10, 12, 16), -- #0A0C10
	CCTVPhosphor = Color3.fromRGB(118, 255, 152), -- #76FF98
}

AssetManifest.Palettes = {
	B1 = {
		floorId = "B1",
		displayName = "Basement_B1",
		ambientAccent = Color3.fromRGB(92, 64, 48),
		surfaces = {
			Floor = {
				material = Enum.Material.Concrete,
				color = Color3.fromRGB(68, 70, 66),
				reflectance = 0.04,
				transparency = 0,
				hex = "#444642",
				label = "Lantai Beton Lembap B1",
			},
			Wall = {
				material = Enum.Material.Concrete,
				color = Color3.fromRGB(82, 84, 78),
				reflectance = 0,
				transparency = 0,
				hex = "#52544E",
				label = "Dinding Beton Kasar B1",
			},
			ArchiveShelf = {
				material = Enum.Material.CorrodedMetal,
				color = Color3.fromRGB(110, 62, 44),
				reflectance = 0.06,
				transparency = 0,
				hex = "#6E3E2C",
				label = "Rak Arsip Besi Berkarat",
			},
			ElectricalPanel = {
				material = Enum.Material.DiamondPlate,
				color = Color3.fromRGB(58, 66, 70),
				reflectance = 0.14,
				transparency = 0,
				hex = "#3A4246",
				label = "Panel Genset & MCB",
			},
			ParkingFloor = {
				material = Enum.Material.Asphalt,
				color = Color3.fromRGB(40, 42, 46),
				reflectance = 0.02,
				transparency = 0,
				hex = "#282A2E",
				label = "Aspal Parkir Basement",
			},
			MushollaCarpet = {
				material = Enum.Material.Carpet,
				color = Color3.fromRGB(26, 78, 62),
				reflectance = 0,
				transparency = 0,
				hex = "#1A4E3E",
				label = "Karpet Musholla B1",
			},
			DarkroomWall = {
				material = Enum.Material.Brick,
				color = Color3.fromRGB(56, 20, 22),
				reflectance = 0,
				transparency = 0,
				hex = "#381416",
				label = "Dinding Kamar Gelap Fotografi",
			},
			DarkroomSafelight = {
				material = Enum.Material.Neon,
				color = Color3.fromRGB(139, 0, 0),
				reflectance = 0,
				transparency = 0,
				hex = "#8B0000",
				label = "Lampu Merah Kamar Gelap (#8B0000)",
			},
		},
	},
	F1 = {
		floorId = "F1",
		displayName = "Floor1_LobbyTUAuditorium",
		ambientAccent = Color3.fromRGB(180, 158, 128),
		surfaces = {
			Floor = {
				material = Enum.Material.Marble,
				color = Color3.fromRGB(214, 202, 178),
				reflectance = 0.12,
				transparency = 0,
				hex = "#D6CAB2",
				label = "Lantai Teraso Krem Kampus",
			},
			Wall = {
				material = Enum.Material.Plaster,
				color = Color3.fromRGB(204, 194, 174),
				reflectance = 0,
				transparency = 0,
				hex = "#CCC2AE",
				label = "Dinding Plester Lobi FIKOM",
			},
			TeakTrim = {
				material = Enum.Material.Wood,
				color = Color3.fromRGB(78, 48, 30),
				reflectance = 0.05,
				transparency = 0,
				hex = "#4E301E",
				label = "Panel Kayu Jati Gelap",
			},
			TUGlass = {
				material = Enum.Material.Glass,
				color = Color3.fromRGB(168, 194, 196),
				reflectance = 0.25,
				transparency = 0.55,
				hex = "#A8C2C4",
				label = "Partisi Kaca Tata Usaha",
			},
			AuditoriumSeat = {
				material = Enum.Material.Fabric,
				color = Color3.fromRGB(98, 24, 32),
				reflectance = 0,
				transparency = 0,
				hex = "#621820",
				label = "Kursi Beludru Auditorium",
			},
			RestroomTile = {
				material = Enum.Material.CeramicTiles,
				color = Color3.fromRGB(168, 182, 178),
				reflectance = 0.15,
				transparency = 0,
				hex = "#A8B6B2",
				label = "Keramik Toilet Kampus",
			},
			SecurityDesk = {
				material = Enum.Material.Metal,
				color = Color3.fromRGB(52, 58, 64),
				reflectance = 0.18,
				transparency = 0,
				hex = "#343A40",
				label = "Meja Baja Pos CCTV",
			},
		},
	},
	F2 = {
		floorId = "F2",
		displayName = "Floor2_ClassesAndLabs",
		ambientAccent = Color3.fromRGB(132, 146, 152),
		surfaces = {
			Floor = {
				material = Enum.Material.CeramicTiles,
				color = Color3.fromRGB(178, 174, 162),
				reflectance = 0.08,
				transparency = 0,
				hex = "#B2AEA2",
				label = "Keramik Koridor Kelas 201-203",
			},
			Wall = {
				material = Enum.Material.Plaster,
				color = Color3.fromRGB(196, 188, 168),
				reflectance = 0,
				transparency = 0,
				hex = "#C4BCA8",
				label = "Dinding Plester Akademik Tua",
			},
			WallAged = {
				material = Enum.Material.Limestone,
				color = Color3.fromRGB(148, 144, 126),
				reflectance = 0,
				transparency = 0,
				hex = "#94907E",
				label = "Dinding Lembap Berjamur F2",
			},
			Chalkboard = {
				material = Enum.Material.Slate,
				color = Color3.fromRGB(36, 68, 52),
				reflectance = 0.02,
				transparency = 0,
				hex = "#244434",
				label = "Papan Tulis Hijau Kelas",
			},
			MultimediaLabWall = {
				material = Enum.Material.Slate,
				color = Color3.fromRGB(64, 74, 86),
				reflectance = 0.05,
				transparency = 0,
				hex = "#404A56",
				label = "Dinding Slate Lab Multimedia",
			},
			DefenseTable = {
				material = Enum.Material.WoodPlanks,
				color = Color3.fromRGB(68, 34, 26),
				reflectance = 0.1,
				transparency = 0,
				hex = "#44221A",
				label = "Meja Mahoni Ruang Sidang Skripsi",
			},
			BalconyRail = {
				material = Enum.Material.Metal,
				color = Color3.fromRGB(38, 40, 44),
				reflectance = 0.2,
				transparency = 0,
				hex = "#26282C",
				label = "Railing Besi Balkon Void F2",
			},
		},
	},
	F3 = {
		floorId = "F3",
		displayName = "Floor3_BroadcastingWing",
		ambientAccent = Color3.fromRGB(48, 112, 74),
		surfaces = {
			Floor = {
				material = Enum.Material.SmoothPlastic,
				color = Color3.fromRGB(42, 46, 52),
				reflectance = 0.08,
				transparency = 0,
				hex = "#2A2E34",
				label = "Lantai Epoksi Sayap Penyiaran",
			},
			Wall = {
				material = Enum.Material.Concrete,
				color = Color3.fromRGB(58, 62, 68),
				reflectance = 0,
				transparency = 0,
				hex = "#3A3E44",
				label = "Dinding Beton Studio F3",
			},
			ChromaKeyScreen = {
				material = Enum.Material.SmoothPlastic,
				color = Color3.fromRGB(0, 177, 64),
				reflectance = 0.02,
				transparency = 0,
				hex = "#00B140",
				label = "Layar Chroma-Key TV (#00B140)",
			},
			StudioRig = {
				material = Enum.Material.Metal,
				color = Color3.fromRGB(24, 26, 30),
				reflectance = 0.12,
				transparency = 0,
				hex = "#181A1E",
				label = "Rangka Lampu & Kamera Studio",
			},
			AcousticFoam = {
				material = Enum.Material.Fabric,
				color = Color3.fromRGB(36, 38, 44),
				reflectance = 0,
				transparency = 0,
				hex = "#24262C",
				label = "Busa Akustik Arang FIKOM FM",
			},
			RadioBoothWood = {
				material = Enum.Material.Wood,
				color = Color3.fromRGB(108, 70, 42),
				reflectance = 0.06,
				transparency = 0,
				hex = "#6C462A",
				label = "Meja Penyiar Kayu Hangat",
			},
			OnAirSign = {
				material = Enum.Material.Neon,
				color = Color3.fromRGB(166, 28, 28),
				reflectance = 0,
				transparency = 0,
				hex = "#A61C1C",
				label = "Lampu ON AIR FIKOM FM",
			},
		},
	},
} :: { [string]: FloorPalette }

AssetManifest.RoomAccents = {
	B1_Darkroom = {
		material = Enum.Material.Neon,
		color = Color3.fromRGB(139, 0, 0),
		reflectance = 0,
		transparency = 0,
		hex = "#8B0000",
		label = "Kamar Gelap Crimson Safelight",
	},
	F3_TVGreenScreenStudio = {
		material = Enum.Material.SmoothPlastic,
		color = Color3.fromRGB(0, 177, 64),
		reflectance = 0.02,
		transparency = 0,
		hex = "#00B140",
		label = "Chroma-Key Green Cyclorama",
	},
	F3_FikomFMRadio = {
		material = Enum.Material.Fabric,
		color = Color3.fromRGB(36, 38, 44),
		reflectance = 0,
		transparency = 0,
		hex = "#24262C",
		label = "Booth Akustik Arang FIKOM FM",
	},
	F2_MultimediaLab = {
		material = Enum.Material.Slate,
		color = Color3.fromRGB(64, 74, 86),
		reflectance = 0.05,
		transparency = 0,
		hex = "#404A56",
		label = "Slate Lab Multimedia",
	},
	F1_MainLobby = {
		material = Enum.Material.Marble,
		color = Color3.fromRGB(214, 202, 178),
		reflectance = 0.12,
		transparency = 0,
		hex = "#D6CAB2",
		label = "Teraso Krem Lobi Utama",
	},
} :: { [string]: MaterialSwatch }

AssetManifest.LightingPresets = {
	LockdownAmbient = {
		id = "LockdownAmbient",
		description = "Suasana malam kampus default: dingin, gelap, berkabut tipis.",
		lighting = {
			Ambient = Color3.fromRGB(12, 15, 22),
			OutdoorAmbient = Color3.fromRGB(18, 22, 32),
			Brightness = 0.42,
			ClockTime = 23.75,
			FogStart = 18,
			FogEnd = 148,
			FogColor = Color3.fromRGB(8, 10, 14),
			GlobalShadows = true,
			ExposureCompensation = -0.35,
		},
		atmosphere = {
			Density = 0.44,
			Offset = 0.15,
			Color = Color3.fromRGB(24, 30, 38),
			Decay = Color3.fromRGB(10, 12, 18),
			Glare = 0.05,
			Haze = 2.4,
		},
		colorCorrection = {
			Brightness = -0.05,
			Contrast = 0.14,
			Saturation = -0.28,
			TintColor = Color3.fromRGB(212, 224, 232),
		},
		bloom = {
			Intensity = 0.35,
			Size = 18,
			Threshold = 1.6,
		},
		depthOfField = {
			Enabled = true,
			FarIntensity = 0.18,
			FocusDistance = 42,
			InFocusRadius = 38,
			NearIntensity = 0.08,
		},
	},
	FlickerWarning = {
		id = "FlickerWarning",
		description = "Peringatan tegangan jatuh atau entitas memasuki lantai yang sama.",
		lighting = {
			Ambient = Color3.fromRGB(18, 14, 10),
			OutdoorAmbient = Color3.fromRGB(12, 10, 8),
			Brightness = 0.24,
			ClockTime = 0.5,
			FogStart = 10,
			FogEnd = 96,
			FogColor = Color3.fromRGB(16, 12, 10),
			GlobalShadows = true,
			ExposureCompensation = -0.65,
		},
		atmosphere = {
			Density = 0.56,
			Offset = 0.12,
			Color = Color3.fromRGB(48, 32, 22),
			Decay = Color3.fromRGB(18, 10, 8),
			Glare = 0.1,
			Haze = 3.2,
		},
		colorCorrection = {
			Brightness = -0.08,
			Contrast = 0.26,
			Saturation = -0.35,
			TintColor = Color3.fromRGB(238, 204, 178),
		},
		bloom = {
			Intensity = 0.55,
			Size = 24,
			Threshold = 1.25,
		},
		depthOfField = {
			Enabled = true,
			FarIntensity = 0.32,
			FocusDistance = 28,
			InFocusRadius = 24,
			NearIntensity = 0.15,
		},
	},
	BlackoutHunt = {
		id = "BlackoutHunt",
		description = "Pemadaman total dan perburuan aktif: jarak pandang bergantung senter.",
		lighting = {
			Ambient = Color3.fromRGB(4, 4, 6),
			OutdoorAmbient = Color3.fromRGB(4, 5, 8),
			Brightness = 0.08,
			ClockTime = 2.0,
			FogStart = 4,
			FogEnd = 52,
			FogColor = Color3.fromRGB(3, 3, 5),
			GlobalShadows = true,
			ExposureCompensation = -1.15,
		},
		atmosphere = {
			Density = 0.72,
			Offset = 0.05,
			Color = Color3.fromRGB(10, 10, 14),
			Decay = Color3.fromRGB(4, 2, 4),
			Glare = 0.0,
			Haze = 4.5,
		},
		colorCorrection = {
			Brightness = -0.14,
			Contrast = 0.36,
			Saturation = -0.58,
			TintColor = Color3.fromRGB(188, 194, 210),
		},
		bloom = {
			Intensity = 0.45,
			Size = 28,
			Threshold = 1.0,
		},
		depthOfField = {
			Enabled = true,
			FarIntensity = 0.48,
			FocusDistance = 18,
			InFocusRadius = 15,
			NearIntensity = 0.25,
		},
	},
	DarkroomRed = {
		id = "DarkroomRed",
		description = "Zona khusus Kamar Gelap B1 bermandikan lampu merah #8B0000.",
		lighting = {
			Ambient = Color3.fromRGB(42, 4, 6),
			OutdoorAmbient = Color3.fromRGB(24, 2, 4),
			Brightness = 0.22,
			ClockTime = 1.0,
			FogStart = 6,
			FogEnd = 58,
			FogColor = Color3.fromRGB(32, 2, 4),
			GlobalShadows = true,
			ExposureCompensation = -0.45,
		},
		atmosphere = {
			Density = 0.62,
			Offset = 0.08,
			Color = Color3.fromRGB(112, 8, 10),
			Decay = Color3.fromRGB(38, 0, 0),
			Glare = 0.14,
			Haze = 3.8,
		},
		colorCorrection = {
			Brightness = -0.06,
			Contrast = 0.34,
			Saturation = 0.15,
			TintColor = Color3.fromRGB(255, 118, 112),
		},
		bloom = {
			Intensity = 0.72,
			Size = 30,
			Threshold = 0.95,
		},
		depthOfField = {
			Enabled = true,
			FarIntensity = 0.36,
			FocusDistance = 20,
			InFocusRadius = 18,
			NearIntensity = 0.18,
		},
	},
	RadioClimax = {
		id = "RadioClimax",
		description = "Klimaks siaran darurat FIKOM FM dan pelarian menuju pintu parkir B1.",
		lighting = {
			Ambient = Color3.fromRGB(24, 10, 12),
			OutdoorAmbient = Color3.fromRGB(16, 12, 18),
			Brightness = 0.38,
			ClockTime = 4.25,
			FogStart = 12,
			FogEnd = 108,
			FogColor = Color3.fromRGB(24, 10, 10),
			GlobalShadows = true,
			ExposureCompensation = -0.25,
		},
		atmosphere = {
			Density = 0.5,
			Offset = 0.2,
			Color = Color3.fromRGB(84, 24, 24),
			Decay = Color3.fromRGB(18, 6, 10),
			Glare = 0.22,
			Haze = 2.8,
		},
		colorCorrection = {
			Brightness = -0.02,
			Contrast = 0.32,
			Saturation = -0.1,
			TintColor = Color3.fromRGB(255, 178, 152),
		},
		bloom = {
			Intensity = 0.85,
			Size = 34,
			Threshold = 0.9,
		},
		depthOfField = {
			Enabled = true,
			FarIntensity = 0.22,
			FocusDistance = 32,
			InFocusRadius = 30,
			NearIntensity = 0.1,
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
		AccentAmber = Color3.fromRGB(235, 142, 42),
		AccentSafe = Color3.fromRGB(48, 176, 98),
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
		AccentAmber = "#EB8E2A",
		AccentSafe = "#30B062",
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
