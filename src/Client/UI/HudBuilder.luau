--!strict
--[[
	HudBuilder.luau
	Responsive PC + Mobile Indonesian Campus Horror HUD for "MALAM DI GEDUNG FIKOM" (20P).
	Styled strictly with AssetManifest.UITheme.
	Includes:
	  - Phase Timer & Objective Checklist (Arsip & Flashdisk, Sekring, Panel Listrik F1, Sinyal Darurat Admin, Gerbang Utama OS)
	  - Stamina / Sanity / Crowd-Noise-Heat (Quiet/Elevated/Loud/ZergBeacon) / Battery bars
	  - 20-Player Squad Status Roster (Mahasiswa Bertahan: X/20) with compact 4x5 grid & Downed SOS
	  - Mobile Touch Action Buttons (Sprint, Crouch, Senter, Interaksi, CCTV)
	  - Sanity Vignette, VHS Scanlines, Danger Pulse & Revive Progress Ring (3.5s)
	  - Lore Tape Reader Modal (LoreData.ThesisTapes)
	  - CCTV / Spectator Night-Vision HUD with Entity Warning Ping cooldown
	  - Lockdown Intro Title Card & Post-Round Awards Screen (MatchSummarySync)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetManifest = require(Shared:WaitForChild("AssetManifest"))
local BalanceConfig = require(Shared:WaitForChild("BalanceConfig"))
local Constants = require(Shared:WaitForChild("Constants"))
local LoreData = require(Shared:WaitForChild("LoreData"))
local Types = require(Shared:WaitForChild("Types"))

export type AwardEntry = {
	userId: number,
	name: string,
	label: string,
	value: number,
}

export type MatchSummaryAwards = {
	MostEvidence: AwardEntry?,
	TeamMedic: AwardEntry?,
	ChaseSurvivor: AwardEntry?,
	CCTVSpotter: AwardEntry?,
}

export type ExtendedMatchSummary = Types.MatchSummaryPayload & {
	awards: MatchSummaryAwards?,
}

export type Callbacks = {
	onSprintTouch: ((active: boolean) -> ())?,
	onCrouchToggle: (() -> ())?,
	onFlashlightToggle: (() -> ())?,
	onInteractPress: (() -> ())?,
	onCCTVToggle: (() -> ())?,
	onCCTVPrev: (() -> ())?,
	onCCTVNext: (() -> ())?,
	onCCTVSelect: ((cameraId: string) -> ())?,
	onCCTVPing: (() -> ())?,
	onCCTVClose: (() -> ())?,
	onSpectatorPrev: (() -> ())?,
	onSpectatorNext: (() -> ())?,
	onSpectatorOverwatch: (() -> ())?,
	onUIClick: (() -> ())?,
	onCloseSummary: (() -> ())?,
	onArchiveToggle: ((isOpen: boolean) -> ())?,
}

export type HudHandle = {
	screenGui: ScreenGui,
	updateRoundState: (self: HudHandle, payload: Types.RoundStatePayload) -> (),
	updateObjectives: (self: HudHandle, payload: Types.ObjectiveSyncPayload) -> (),
	updateVitalsBatch: (
		self: HudHandle,
		records: { Types.PlayerVitalRecord },
		localUserId: number
	) -> (),
	updateProfile: (self: HudHandle, payload: Types.ProfileSyncPayload) -> (),
	updateAtmosphere: (
		self: HudHandle,
		vignetteAlpha: number,
		scanlineAlpha: number,
		dangerPulseAlpha: number
	) -> (),
	updateCCTVState: (
		self: HudHandle,
		mode: "Gameplay" | "CCTV" | "Spectator",
		cameraId: string,
		cameraLabel: string,
		statusHint: string,
		pingCooldownSec: number,
		spectatingName: string?,
		cameraIndex: number?,
		cameraCount: number?
	) -> (),
	showReviveProgress: (self: HudHandle, progress01: number, targetName: string?) -> (),
	showToast: (self: HudHandle, title: string, message: string, urgent: boolean?) -> (),
	openLoreModal: (self: HudHandle, loreId: string) -> (),
	closeLoreModal: (self: HudHandle) -> (),
	openArchiveModal: (self: HudHandle) -> (),
	closeArchiveModal: (self: HudHandle) -> (),
	isArchiveOpen: (self: HudHandle) -> boolean,
	showMatchSummary: (self: HudHandle, payload: ExtendedMatchSummary) -> (),
	hideMatchSummary: (self: HudHandle) -> (),
	updateCodingProgress: (self: HudHandle, payload: Types.CodingPuzzleSyncPayload) -> (),
	triggerJumpscare: (self: HudHandle, message: string?, durationSec: number?) -> (),
	triggerExorcismPurge: (self: HudHandle, message: string?, durationSec: number?) -> (),
	setMobileControlsVisible: (self: HudHandle, visible: boolean) -> (),
	step: (self: HudHandle, dt: number) -> (),
	destroy: (self: HudHandle) -> (),
}

local HudBuilder = {}

local THEME = AssetManifest.UITheme
local C = THEME.colors
local F = THEME.fonts

local NOISE_BAND_LABELS: { [Types.NoiseBand]: { text: string, color: Color3 } } = {
	Quiet = { text = "TENANG", color = C.AccentSafe },
	Elevated = { text = "MENINGKAT", color = C.AccentAmber },
	Loud = { text = "BERISIK!", color = Color3.fromRGB(232, 92, 34) },
	ZergBeacon = { text = "SUAR ZERG!", color = C.AccentDanger },
}

local STATUS_COLORS: { [Types.PlayerStatus]: Color3 } = {
	Alive = C.AccentSafe,
	Hidden = Color3.fromRGB(92, 168, 224),
	Downed = C.AccentDanger,
	Escaped = C.CCTVPhosphor,
	Dead = C.TextMuted,
	Spectating = C.TextMuted,
}

local STATUS_SHORT: { [Types.PlayerStatus]: string } = {
	Alive = "AMAN",
	Hidden = "SEMBUNYI",
	Downed = "SOS!",
	Escaped = "KELUAR",
	Dead = "GUGUR",
	Spectating = "PANTAU",
}

local function formatMMSS(seconds: number): string
	local clamped = math.max(0, math.floor(seconds + 0.5))
	local m = math.floor(clamped / 60)
	local s = clamped % 60
	return string.format("%02d:%02d", m, s)
end

local function makeCorner(parent: Instance, radiusPx: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radiusPx)
	corner.Parent = parent
end

local function makeStroke(
	parent: Instance,
	color: Color3,
	thickness: number?,
	transparency: number?
)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness or 1
	stroke.Transparency = transparency or 0.25
	stroke.Parent = parent
end

local function makePanel(
	name: string,
	parent: Instance,
	size: UDim2,
	position: UDim2,
	anchorPoint: Vector2?
): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.Position = position
	frame.AnchorPoint = anchorPoint or Vector2.zero
	frame.BackgroundColor3 = C.Panel
	frame.BackgroundTransparency = 0.16
	frame.BorderSizePixel = 0
	frame.Parent = parent
	makeCorner(frame, 6)
	makeStroke(frame, C.Border, 1, 0.2)
	return frame
end

local function makeLabel(
	name: string,
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	font: Enum.Font,
	textSize: number,
	color: Color3,
	xAlign: Enum.TextXAlignment?
): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Name = name
	lbl.Size = size
	lbl.Position = position
	lbl.BackgroundTransparency = 1
	lbl.Font = font
	lbl.Text = text
	lbl.TextSize = textSize
	lbl.TextColor3 = color
	lbl.TextXAlignment = xAlign or Enum.TextXAlignment.Left
	lbl.TextYAlignment = Enum.TextYAlignment.Center
	lbl.TextWrapped = true
	lbl.Parent = parent
	return lbl
end

local function makeButton(
	name: string,
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	accent: Color3?
): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = size
	btn.Position = position
	btn.BackgroundColor3 = C.Panel
	btn.BackgroundTransparency = 0.12
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = true
	btn.Font = F.Signage
	btn.Text = text
	btn.TextSize = 13
	btn.TextColor3 = C.TextPrimary
	btn.Parent = parent
	makeCorner(btn, 6)
	makeStroke(btn, accent or C.Border, 1.5, 0.15)
	return btn
end

local function makeStatBar(
	name: string,
	parent: Instance,
	labelText: string,
	yPos: number,
	fillColor: Color3
): (Frame, TextLabel)
	local row = Instance.new("Frame")
	row.Name = name .. "Row"
	row.Size = UDim2.new(1, -16, 0, 26)
	row.Position = UDim2.fromOffset(8, yPos)
	row.BackgroundTransparency = 1
	row.Parent = parent

	local valueLbl = makeLabel(
		name .. "Value",
		row,
		labelText .. " 100%",
		UDim2.new(1, 0, 0, 14),
		UDim2.fromOffset(0, 0),
		F.Mono,
		11,
		C.TextPrimary,
		Enum.TextXAlignment.Left
	)

	local track = Instance.new("Frame")
	track.Name = name .. "Track"
	track.Size = UDim2.new(1, 0, 0, 8)
	track.Position = UDim2.fromOffset(0, 16)
	track.BackgroundColor3 = C.Background
	track.BorderSizePixel = 0
	track.Parent = row
	makeCorner(track, 3)

	local fill = Instance.new("Frame")
	fill.Name = name .. "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = fillColor
	fill.BorderSizePixel = 0
	fill.Parent = track
	makeCorner(fill, 3)

	return fill, valueLbl
end

local function computeFallbackAwards(stats: { Types.PlayerMatchStat }): MatchSummaryAwards
	local mostEv: AwardEntry? = nil
	local medic: AwardEntry? = nil
	local survivor: AwardEntry? = nil
	local spotter: AwardEntry? = nil

	for _, s in ipairs(stats) do
		if s.tapesCollected > 0 and (not mostEv or s.tapesCollected > mostEv.value) then
			mostEv = {
				userId = s.userId,
				name = s.name,
				label = "PENELITI TERBAIK",
				value = s.tapesCollected,
			}
		end
		if s.revivesPerformed > 0 and (not medic or s.revivesPerformed > medic.value) then
			medic = {
				userId = s.userId,
				name = s.name,
				label = "MEDIS REGU",
				value = s.revivesPerformed,
			}
		end
		if
			s.finalStatus == Constants.PlayerStatuses.Escaped
			and (not survivor or s.peakCrowdNoise > survivor.value)
		then
			survivor = {
				userId = s.userId,
				name = s.name,
				label = "PENYINTAS KEJARAN",
				value = math.floor(s.peakCrowdNoise + 0.5),
			}
		end
		if s.cctvPingsSent > 0 and (not spotter or s.cctvPingsSent > spotter.value) then
			spotter = {
				userId = s.userId,
				name = s.name,
				label = "MATA CCTV",
				value = s.cctvPingsSent,
			}
		end
	end

	return {
		MostEvidence = mostEv,
		TeamMedic = medic,
		ChaseSurvivor = survivor,
		CCTVSpotter = spotter,
	}
end

function HudBuilder.build(callbacks: Callbacks?): HudHandle
	local cb: Callbacks = callbacks or {}
	local connections: { RBXScriptConnection } = {}

	local localPlayer = Players.LocalPlayer
	local guiParent: Instance = if localPlayer
		then (
			localPlayer:FindFirstChild("PlayerGui")
			or localPlayer:WaitForChild("PlayerGui", 5)
			or workspace
		)
		else workspace

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "FikomHorrorHUD"
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = guiParent

	-- ========================================================================
	-- 1. Atmospheric Overlays (Sanity Vignette, VHS Scanlines, Danger Pulse)
	-- ========================================================================
	local vignetteFrame = Instance.new("Frame")
	vignetteFrame.Name = "SanityVignette"
	vignetteFrame.Size = UDim2.fromScale(1, 1)
	vignetteFrame.BackgroundColor3 = Color3.fromRGB(4, 2, 6)
	vignetteFrame.BackgroundTransparency = 1
	vignetteFrame.BorderSizePixel = 0
	vignetteFrame.ZIndex = 1
	vignetteFrame.Parent = screenGui

	local dangerBorder = Instance.new("Frame")
	dangerBorder.Name = "DangerPulseOverlay"
	dangerBorder.Size = UDim2.fromScale(1, 1)
	dangerBorder.BackgroundColor3 = C.AccentDanger
	dangerBorder.BackgroundTransparency = 1
	dangerBorder.BorderSizePixel = 0
	dangerBorder.ZIndex = 2
	dangerBorder.Parent = screenGui

	local vhsFrame = Instance.new("Frame")
	vhsFrame.Name = "VHSScanlineOverlay"
	vhsFrame.Size = UDim2.fromScale(1, 1)
	vhsFrame.BackgroundColor3 = Color3.fromRGB(14, 24, 18)
	vhsFrame.BackgroundTransparency = 0.94
	vhsFrame.BorderSizePixel = 0
	vhsFrame.ZIndex = 3
	vhsFrame.Parent = screenGui

	for i = 0, 14 do
		local line = Instance.new("Frame")
		line.Name = "Scanline_" .. tostring(i)
		line.Size = UDim2.new(1, 0, 0, 2)
		line.Position = UDim2.fromScale(0, i / 15)
		line.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		line.BackgroundTransparency = 0.72
		line.BorderSizePixel = 0
		line.Parent = vhsFrame
	end

	-- ========================================================================
	-- 2. Top-Center: Phase Timer & Objective Checklist (clear of Roblox Topbar & Chat!)
	-- ========================================================================
	local objPanel = makePanel(
		"ObjectivePanel",
		screenGui,
		UDim2.fromOffset(320, 194),
		UDim2.new(0.5, 0, 0, 14),
		Vector2.new(0.5, 0)
	)
	objPanel.ZIndex = 10

	local phaseTitleLbl = makeLabel(
		"PhaseTitle",
		objPanel,
		"MENUNGGU MAHASISWA",
		UDim2.new(1, -86, 0, 22),
		UDim2.fromOffset(10, 6),
		F.Header,
		18,
		C.AccentAmber
	)

	local timerLbl = makeLabel(
		"PhaseTimer",
		objPanel,
		"00:00",
		UDim2.fromOffset(66, 22),
		UDim2.new(1, -76, 0, 6),
		F.Mono,
		16,
		C.TextPrimary,
		Enum.TextXAlignment.Right
	)

	local phaseObjLbl = makeLabel(
		"PhaseObjective",
		objPanel,
		"Bersiap di Working Space (WS) Gedung FIKOM UMI.",
		UDim2.new(1, -20, 0, 30),
		UDim2.fromOffset(10, 28),
		F.Body,
		13,
		C.TextMuted
	)

	local checkTapeLbl = makeLabel(
		"CheckTape",
		objPanel,
		"[ ] Rekaman Skripsi: 0/12",
		UDim2.new(1, -20, 0, 18),
		UDim2.fromOffset(10, 62),
		F.Mono,
		12,
		C.TextPrimary
	)
	local checkFuseLbl = makeLabel(
		"CheckFuse",
		objPanel,
		"[ ] Sekring Genset: 0/5",
		UDim2.new(1, -20, 0, 18),
		UDim2.fromOffset(10, 82),
		F.Mono,
		12,
		C.TextPrimary
	)
	local checkBreakerLbl = makeLabel(
		"CheckBreaker",
		objPanel,
		"[ ] Panel Listrik F1: 0/3",
		UDim2.new(1, -20, 0, 18),
		UDim2.fromOffset(10, 102),
		F.Mono,
		12,
		C.TextPrimary
	)
	local checkRadioLbl = makeLabel(
		"CheckRadio",
		objPanel,
		"[ ] Sinyal Darurat Admin: 0%",
		UDim2.new(1, -20, 0, 18),
		UDim2.fromOffset(10, 122),
		F.Mono,
		12,
		C.TextPrimary
	)
	local checkExitLbl = makeLabel(
		"CheckExit",
		objPanel,
		"[ ] Gerbang Utama OS: TERKUNCI",
		UDim2.new(1, -20, 0, 18),
		UDim2.fromOffset(10, 142),
		F.Mono,
		12,
		C.AccentDanger
	)

	local codingProgressLbl = makeLabel(
		"CodingProgress",
		objPanel,
		"[ ] Terminal Kode: 0/5 • Kill-Switch 0%",
		UDim2.new(1, -20, 0, 18),
		UDim2.fromOffset(10, 162),
		F.Mono,
		11,
		C.CCTVPhosphor
	)

	local modifierBadgeLbl = makeLabel(
		"ModifierBadge",
		objPanel,
		"MODIFIER: LOCKDOWN REGULER FIKOM UMI",
		UDim2.new(1, -20, 0, 18),
		UDim2.fromOffset(10, 180),
		F.Mono,
		10,
		C.AccentAmber
	)

	objPanel.Size = UDim2.fromOffset(332, 206)

	-- ========================================================================
	-- 2b. Full-Screen Procedural Horror Jumpscare & Exorcism Flash Overlays
	--     (Zero-403: 100% procedural high-contrast Roblox UI horror visage!)
	-- ========================================================================
	local jumpscareFrame = Instance.new("Frame")
	jumpscareFrame.Name = "JumpscareOverlay"
	jumpscareFrame.Size = UDim2.fromScale(1, 1)
	jumpscareFrame.BackgroundColor3 = Color3.fromRGB(6, 0, 0)
	jumpscareFrame.BackgroundTransparency = 0
	jumpscareFrame.BorderSizePixel = 0
	jumpscareFrame.Visible = false
	jumpscareFrame.ZIndex = 120
	jumpscareFrame.Parent = screenGui

	local scareFace = Instance.new("Frame")
	scareFace.Name = "HorrorVisage"
	scareFace.Size = UDim2.fromOffset(390, 560)
	scareFace.Position = UDim2.fromScale(0.5, 0.47)
	scareFace.AnchorPoint = Vector2.new(0.5, 0.5)
	scareFace.BackgroundColor3 = Color3.fromRGB(54, 48, 52)
	scareFace.BorderSizePixel = 0
	scareFace.ZIndex = 122
	scareFace.Parent = jumpscareFrame
	makeCorner(scareFace, 140)
	makeStroke(scareFace, Color3.fromRGB(168, 8, 12), 10, 0.05)

	-- Gritty horizontal VHS blood-static glitch bars across entire jumpscare
	for gi = 1, 9 do
		local bar = Instance.new("Frame")
		bar.Name = "GlitchBar_" .. tostring(gi)
		bar.Size = UDim2.new(1, 0, 0, if gi % 2 == 0 then 6 else 14)
		bar.Position = UDim2.fromScale(0, gi * 0.1)
		bar.BackgroundColor3 = if gi % 3 == 0
			then Color3.fromRGB(160, 10, 14)
			else Color3.fromRGB(0, 0, 0)
		bar.BackgroundTransparency = 0.52
		bar.BorderSizePixel = 0
		bar.ZIndex = 125
		bar.Parent = jumpscareFrame
	end

	-- Hollow Deep Shadow Eye Sockets + Bleeding Dark Tear Streaks + Piercing Crimson Slit Pupils
	for idx, ex in ipairs({ 0.27, 0.73 }) do
		local tear = Instance.new("Frame")
		tear.Name = "DarkTear_" .. tostring(idx)
		tear.Size = UDim2.fromOffset(34, 170)
		tear.Position = UDim2.fromScale(ex, 0.52)
		tear.AnchorPoint = Vector2.new(0.5, 0.5)
		tear.BackgroundColor3 = Color3.fromRGB(14, 2, 4)
		tear.BackgroundTransparency = 0.18
		tear.BorderSizePixel = 0
		tear.ZIndex = 122
		tear.Parent = scareFace
		makeCorner(tear, 16)

		local socket = Instance.new("Frame")
		socket.Name = "EyeSocket_" .. tostring(idx)
		socket.Size = UDim2.fromOffset(118, 146)
		socket.Position = UDim2.fromScale(ex, 0.34)
		socket.AnchorPoint = Vector2.new(0.5, 0.5)
		socket.BackgroundColor3 = Color3.fromRGB(2, 0, 2)
		socket.BorderSizePixel = 0
		socket.ZIndex = 123
		socket.Parent = scareFace
		makeCorner(socket, 56)

		local pupil = Instance.new("Frame")
		pupil.Name = "CrimsonPupil_" .. tostring(idx)
		pupil.Size = UDim2.fromOffset(14, 34)
		pupil.Position = UDim2.fromScale(0.5, 0.5)
		pupil.AnchorPoint = Vector2.new(0.5, 0.5)
		pupil.BackgroundColor3 = Color3.fromRGB(255, 18, 22)
		pupil.BorderSizePixel = 0
		pupil.ZIndex = 124
		pupil.Parent = socket
		makeCorner(pupil, 7)
	end

	-- Hollow Elongated Screaming Void Mouth
	local mouth = Instance.new("Frame")
	mouth.Name = "ScreamingMouth"
	mouth.Size = UDim2.fromOffset(178, 228)
	mouth.Position = UDim2.fromScale(0.5, 0.74)
	mouth.AnchorPoint = Vector2.new(0.5, 0.5)
	mouth.BackgroundColor3 = Color3.fromRGB(2, 0, 2)
	mouth.BorderSizePixel = 0
	mouth.ZIndex = 123
	mouth.Parent = scareFace
	makeCorner(mouth, 72)
	makeStroke(mouth, Color3.fromRGB(140, 6, 10), 6, 0.08)

	for ti = 1, 7 do
		local toothTop = Instance.new("Frame")
		toothTop.Name = "ToothTop_" .. tostring(ti)
		toothTop.Size = UDim2.fromOffset(10, 26 + (ti % 2) * 10)
		toothTop.Position = UDim2.new(0.11 + (ti - 1) * 0.125, 0, 0, 2)
		toothTop.BackgroundColor3 = Color3.fromRGB(168, 152, 146)
		toothTop.BorderSizePixel = 0
		toothTop.ZIndex = 124
		toothTop.Parent = mouth

		local toothBot = Instance.new("Frame")
		toothBot.Name = "ToothBot_" .. tostring(ti)
		toothBot.Size = UDim2.fromOffset(10, 22 + ((ti + 1) % 2) * 10)
		toothBot.Position = UDim2.new(0.12 + (ti - 1) * 0.125, 0, 1, -30)
		toothBot.BackgroundColor3 = Color3.fromRGB(152, 136, 132)
		toothBot.BorderSizePixel = 0
		toothBot.ZIndex = 124
		toothBot.Parent = mouth
	end

	local jumpscareMsgLbl = makeLabel(
		"JumpscareMessage",
		jumpscareFrame,
		"COMPILE ERROR // DIA DI BELAKANGMU!",
		UDim2.new(1, -40, 0, 56),
		UDim2.new(0, 20, 0.86, 0),
		F.Header,
		34,
		Color3.fromRGB(255, 48, 48),
		Enum.TextXAlignment.Center
	)
	jumpscareMsgLbl.ZIndex = 126

	local exorcismFlash = Instance.new("Frame")
	exorcismFlash.Name = "ExorcismPurgeFlash"
	exorcismFlash.Size = UDim2.fromScale(1, 1)
	exorcismFlash.BackgroundColor3 = Color3.fromRGB(36, 224, 128)
	exorcismFlash.BackgroundTransparency = 1
	exorcismFlash.BorderSizePixel = 0
	exorcismFlash.Visible = false
	exorcismFlash.ZIndex = 115
	exorcismFlash.Parent = screenGui

	local jumpscareTimer = 0.0
	local jumpscareClock = 0.0
	local exorcismTimer = 0.0

	local btnLoreArchive = makeButton(
		"BtnLoreArchive",
		screenGui,
		"ARSIP SKRIPSI 0/12",
		UDim2.fromOffset(176, 30),
		UDim2.new(0, 14, 1, -154),
		C.AccentAmber
	)
	btnLoreArchive.AnchorPoint = Vector2.new(0, 1)
	btnLoreArchive.ZIndex = 12

	-- ========================================================================
	-- 3. Bottom-Left: Vitals & Anti-Zerg Crowd-Noise Heat
	-- ========================================================================
	local vitalsPanel = makePanel(
		"VitalsPanel",
		screenGui,
		UDim2.fromOffset(276, 134),
		UDim2.new(0, 14, 1, -14),
		Vector2.new(0, 1)
	)
	vitalsPanel.ZIndex = 10

	local staminaFill, staminaLbl = makeStatBar("Stamina", vitalsPanel, "STAMINA", 8, C.AccentSafe)
	local sanityFill, sanityLbl =
		makeStatBar("Sanity", vitalsPanel, "KEWARASAN", 38, Color3.fromRGB(110, 168, 232))
	local heatFill, heatLbl = makeStatBar("CrowdNoise", vitalsPanel, "KEBISINGAN", 68, C.AccentSafe)
	local batteryFill, batteryLbl = makeStatBar("Battery", vitalsPanel, "SENTER", 98, C.AccentAmber)

	-- ========================================================================
	-- 4. Top-Right: 20-Player Squad Status Roster (Compact 4x5 Grid, clear of topbar)
	-- ========================================================================
	local rosterPanel = makePanel(
		"SquadRosterPanel",
		screenGui,
		UDim2.fromOffset(270, 196),
		UDim2.new(1, -14, 0, 56),
		Vector2.new(1, 0)
	)
	rosterPanel.ZIndex = 10

	local rosterHeaderLbl = makeLabel(
		"RosterHeader",
		rosterPanel,
		"Mahasiswa Bertahan: 0/20",
		UDim2.new(1, -16, 0, 22),
		UDim2.fromOffset(8, 4),
		F.Header,
		16,
		C.TextPrimary
	)

	local rosterScroll = Instance.new("ScrollingFrame")
	rosterScroll.Name = "RosterScroll"
	rosterScroll.Size = UDim2.new(1, -12, 1, -34)
	rosterScroll.Position = UDim2.fromOffset(6, 28)
	rosterScroll.BackgroundTransparency = 1
	rosterScroll.BorderSizePixel = 0
	rosterScroll.ScrollBarThickness = 4
	rosterScroll.CanvasSize = UDim2.fromOffset(0, 190)
	rosterScroll.Parent = rosterPanel

	local rosterGrid = Instance.new("UIGridLayout")
	rosterGrid.CellSize = UDim2.fromOffset(122, 28)
	rosterGrid.CellPadding = UDim2.fromOffset(4, 4)
	rosterGrid.SortOrder = Enum.SortOrder.LayoutOrder
	rosterGrid.Parent = rosterScroll

	local rosterCells: { [number]: { frame: Frame, nameLbl: TextLabel, stateLbl: TextLabel } } = {}

	-- ========================================================================
	-- 5. Mobile Touch Action Buttons (Right Edge)
	-- ========================================================================
	local mobileFrame = Instance.new("Frame")
	mobileFrame.Name = "MobileTouchControls"
	mobileFrame.Size = UDim2.fromOffset(156, 206)
	mobileFrame.Position = UDim2.new(1, -14, 1, -14)
	mobileFrame.AnchorPoint = Vector2.new(1, 1)
	mobileFrame.BackgroundTransparency = 1
	mobileFrame.Visible = UserInputService.TouchEnabled
	mobileFrame.ZIndex = 12
	mobileFrame.Parent = screenGui

	local btnSprint = makeButton(
		"BtnSprint",
		mobileFrame,
		"LARI",
		UDim2.fromOffset(74, 52),
		UDim2.fromOffset(0, 0),
		C.AccentSafe
	)
	local btnCrouch = makeButton(
		"BtnCrouch",
		mobileFrame,
		"JONGKOK",
		UDim2.fromOffset(74, 52),
		UDim2.fromOffset(80, 0),
		C.Border
	)
	local btnFlashlight = makeButton(
		"BtnFlashlight",
		mobileFrame,
		"SENTER",
		UDim2.fromOffset(74, 52),
		UDim2.fromOffset(0, 58),
		C.AccentAmber
	)
	local btnCCTV = makeButton(
		"BtnCCTV",
		mobileFrame,
		"CCTV",
		UDim2.fromOffset(74, 52),
		UDim2.fromOffset(80, 58),
		C.CCTVPhosphor
	)
	local btnInteract = makeButton(
		"BtnInteract",
		mobileFrame,
		"INTERAKSI [E]",
		UDim2.fromOffset(154, 62),
		UDim2.fromOffset(0, 118),
		C.AccentRadio
	)

	table.insert(
		connections,
		btnSprint.InputBegan:Connect(function()
			if cb.onSprintTouch then
				cb.onSprintTouch(true)
			end
		end)
	)
	table.insert(
		connections,
		btnSprint.InputEnded:Connect(function()
			if cb.onSprintTouch then
				cb.onSprintTouch(false)
			end
		end)
	)
	table.insert(
		connections,
		btnCrouch.MouseButton1Click:Connect(function()
			if cb.onUIClick then
				cb.onUIClick()
			end
			if cb.onCrouchToggle then
				cb.onCrouchToggle()
			end
		end)
	)
	table.insert(
		connections,
		btnFlashlight.MouseButton1Click:Connect(function()
			if cb.onFlashlightToggle then
				cb.onFlashlightToggle()
			end
		end)
	)
	table.insert(
		connections,
		btnCCTV.MouseButton1Click:Connect(function()
			if cb.onUIClick then
				cb.onUIClick()
			end
			if cb.onCCTVToggle then
				cb.onCCTVToggle()
			end
		end)
	)
	table.insert(
		connections,
		btnInteract.MouseButton1Click:Connect(function()
			if cb.onUIClick then
				cb.onUIClick()
			end
			if cb.onInteractPress then
				cb.onInteractPress()
			end
		end)
	)

	-- ========================================================================
	-- 6. Center Toast Banner & Revive Progress Ring (3.5s)
	-- ========================================================================
	local toastPanel = makePanel(
		"ToastBanner",
		screenGui,
		UDim2.fromOffset(420, 56),
		UDim2.new(0.5, 0, 0, 18),
		Vector2.new(0.5, 0)
	)
	toastPanel.Visible = false
	toastPanel.ZIndex = 20

	local toastTitleLbl = makeLabel(
		"ToastTitle",
		toastPanel,
		"PENGUMUMAN",
		UDim2.new(1, -20, 0, 18),
		UDim2.fromOffset(10, 6),
		F.Header,
		16,
		C.AccentAmber,
		Enum.TextXAlignment.Center
	)
	local toastBodyLbl = makeLabel(
		"ToastBody",
		toastPanel,
		"",
		UDim2.new(1, -20, 0, 26),
		UDim2.fromOffset(10, 24),
		F.Body,
		14,
		C.TextPrimary,
		Enum.TextXAlignment.Center
	)

	local revivePanel = makePanel(
		"ReviveProgressPanel",
		screenGui,
		UDim2.fromOffset(260, 54),
		UDim2.fromScale(0.5, 0.72),
		Vector2.new(0.5, 0.5)
	)
	revivePanel.Visible = false
	revivePanel.ZIndex = 18
	local reviveLbl = makeLabel(
		"ReviveLabel",
		revivePanel,
		"MENOLONG REKAN... 0.0 / 3.5s",
		UDim2.new(1, -16, 0, 20),
		UDim2.fromOffset(8, 6),
		F.Mono,
		12,
		C.AccentSafe,
		Enum.TextXAlignment.Center
	)
	local reviveTrack = Instance.new("Frame")
	reviveTrack.Size = UDim2.new(1, -20, 0, 12)
	reviveTrack.Position = UDim2.fromOffset(10, 32)
	reviveTrack.BackgroundColor3 = C.Background
	reviveTrack.BorderSizePixel = 0
	reviveTrack.Parent = revivePanel
	makeCorner(reviveTrack, 6)
	local reviveFill = Instance.new("Frame")
	reviveFill.Size = UDim2.fromScale(0, 1)
	reviveFill.BackgroundColor3 = C.AccentSafe
	reviveFill.BorderSizePixel = 0
	reviveFill.Parent = reviveTrack
	makeCorner(reviveFill, 6)

	-- ========================================================================
	-- 7. CCTV & Spectator Night-Vision HUD Bar
	-- ========================================================================
	local cctvOverlay = makePanel(
		"CCTVOverlay",
		screenGui,
		UDim2.fromOffset(560, 114),
		UDim2.new(0.5, 0, 1, -20),
		Vector2.new(0.5, 1)
	)
	cctvOverlay.Visible = false
	cctvOverlay.ZIndex = 22
	makeStroke(cctvOverlay, C.CCTVPhosphor, 2, 0.15)

	local cctvCamLbl = makeLabel(
		"CCTVCameraLabel",
		cctvOverlay,
		"CAM-01 // OS BARAT UTARA // 23:45 WITA",
		UDim2.new(1, -180, 0, 24),
		UDim2.fromOffset(12, 8),
		F.Mono,
		15,
		C.CCTVPhosphor
	)
	local cctvHintLbl = makeLabel(
		"CCTVHint",
		cctvOverlay,
		"",
		UDim2.new(1, -180, 0, 20),
		UDim2.fromOffset(12, 30),
		F.Body,
		13,
		C.TextMuted
	)

	local btnPrevCam = makeButton(
		"BtnPrevCam",
		cctvOverlay,
		"< PREV",
		UDim2.fromOffset(82, 34),
		UDim2.fromOffset(12, 64),
		C.CCTVPhosphor
	)
	local btnNextCam = makeButton(
		"BtnNextCam",
		cctvOverlay,
		"NEXT >",
		UDim2.fromOffset(82, 34),
		UDim2.fromOffset(102, 64),
		C.CCTVPhosphor
	)
	local btnPing = makeButton(
		"BtnCCTVPing",
		cctvOverlay,
		"PING ENTITAS [SIAP]",
		UDim2.fromOffset(180, 34),
		UDim2.fromOffset(192, 64),
		C.AccentAmber
	)
	local btnCloseCCTV = makeButton(
		"BtnCloseCCTV",
		cctvOverlay,
		"TUTUP CCTV",
		UDim2.fromOffset(120, 34),
		UDim2.fromOffset(428, 64),
		C.AccentDanger
	)

	table.insert(
		connections,
		btnPrevCam.MouseButton1Click:Connect(function()
			if cb.onCCTVPrev then
				cb.onCCTVPrev()
			end
		end)
	)
	table.insert(
		connections,
		btnNextCam.MouseButton1Click:Connect(function()
			if cb.onCCTVNext then
				cb.onCCTVNext()
			end
		end)
	)
	table.insert(
		connections,
		btnPing.MouseButton1Click:Connect(function()
			if cb.onCCTVPing then
				cb.onCCTVPing()
			end
		end)
	)
	table.insert(
		connections,
		btnCloseCCTV.MouseButton1Click:Connect(function()
			if cb.onCCTVClose then
				cb.onCCTVClose()
			end
		end)
	)

	local spectatorBar = makePanel(
		"SpectatorBar",
		screenGui,
		UDim2.fromOffset(430, 62),
		UDim2.new(0.5, 0, 1, -20),
		Vector2.new(0.5, 1)
	)
	spectatorBar.Visible = false
	spectatorBar.ZIndex = 21
	local specLbl = makeLabel(
		"SpectatorTargetLabel",
		spectatorBar,
		"MODE PANTAU: -",
		UDim2.new(1, -20, 0, 20),
		UDim2.fromOffset(10, 4),
		F.Mono,
		13,
		C.TextPrimary,
		Enum.TextXAlignment.Center
	)
	local btnSpecPrev = makeButton(
		"BtnSpecPrev",
		spectatorBar,
		"< PREV",
		UDim2.fromOffset(90, 28),
		UDim2.fromOffset(12, 28),
		C.Border
	)
	local btnSpecCCTV = makeButton(
		"BtnSpecCCTV",
		spectatorBar,
		"OVERWATCH CCTV",
		UDim2.fromOffset(180, 28),
		UDim2.fromOffset(125, 28),
		C.CCTVPhosphor
	)
	local btnSpecNext = makeButton(
		"BtnSpecNext",
		spectatorBar,
		"NEXT >",
		UDim2.fromOffset(90, 28),
		UDim2.fromOffset(328, 28),
		C.Border
	)
	table.insert(
		connections,
		btnSpecPrev.MouseButton1Click:Connect(function()
			if cb.onSpectatorPrev then
				cb.onSpectatorPrev()
			end
		end)
	)
	table.insert(
		connections,
		btnSpecNext.MouseButton1Click:Connect(function()
			if cb.onSpectatorNext then
				cb.onSpectatorNext()
			end
		end)
	)
	table.insert(
		connections,
		btnSpecCCTV.MouseButton1Click:Connect(function()
			if cb.onSpectatorOverwatch then
				cb.onSpectatorOverwatch()
			end
		end)
	)

	-- ========================================================================
	-- 8. Lore Tape Reader Modal (LoreData.ThesisTapes)
	-- ========================================================================
	local loreModal = makePanel(
		"LoreTapeModal",
		screenGui,
		UDim2.fromOffset(480, 280),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(0.5, 0.5)
	)
	loreModal.Visible = false
	loreModal.ZIndex = 30
	makeStroke(loreModal, C.AccentAmber, 2, 0.1)

	local loreHeaderLbl = makeLabel(
		"LoreTitle",
		loreModal,
		"REKAMAN SKRIPSI",
		UDim2.new(1, -24, 0, 28),
		UDim2.fromOffset(12, 12),
		F.Header,
		22,
		C.AccentAmber
	)
	local loreMetaLbl = makeLabel(
		"LoreMeta",
		loreModal,
		"",
		UDim2.new(1, -24, 0, 22),
		UDim2.fromOffset(12, 42),
		F.Mono,
		12,
		C.TextMuted
	)
	local loreBodyLbl = makeLabel(
		"LoreTranscript",
		loreModal,
		"",
		UDim2.new(1, -24, 0, 148),
		UDim2.fromOffset(12, 72),
		F.Body,
		16,
		C.TextPrimary
	)
	loreBodyLbl.TextYAlignment = Enum.TextYAlignment.Top
	local btnCloseLore = makeButton(
		"BtnCloseLore",
		loreModal,
		"TUTUP REKAMAN",
		UDim2.fromOffset(160, 34),
		UDim2.new(0.5, -80, 1, -46),
		C.AccentAmber
	)
	table.insert(
		connections,
		btnCloseLore.MouseButton1Click:Connect(function()
			loreModal.Visible = false
			if cb.onUIClick then
				cb.onUIClick()
			end
		end)
	)

	-- ========================================================================
	-- 9. Lockdown Intro Title Card
	-- ========================================================================
	local introCard = Instance.new("Frame")
	introCard.Name = "LockdownIntroCard"
	introCard.Size = UDim2.fromScale(1, 1)
	introCard.BackgroundColor3 = C.Background
	introCard.BackgroundTransparency = 0.2
	introCard.BorderSizePixel = 0
	introCard.Visible = false
	introCard.ZIndex = 35
	introCard.Parent = screenGui

	makeLabel(
		"IntroMainTitle",
		introCard,
		Constants.GAME_TITLE,
		UDim2.new(1, -40, 0, 64),
		UDim2.new(0, 20, 0.42, 0),
		F.Header,
		50,
		C.TextPrimary,
		Enum.TextXAlignment.Center
	)
	makeLabel(
		"IntroSubtitle",
		introCard,
		"LOCKDOWN PUKUL 23:45 WITA — GERBANG UTAMA OS TERKUNCI OTOMATIS",
		UDim2.new(1, -40, 0, 30),
		UDim2.new(0, 20, 0.52, 0),
		F.Mono,
		18,
		C.AccentDanger,
		Enum.TextXAlignment.Center
	)

	local introModifierLbl = makeLabel(
		"IntroModifierLabel",
		introCard,
		"JADWAL SIDANG: LOCKDOWN REGULER FIKOM UMI",
		UDim2.new(1, -40, 0, 26),
		UDim2.new(0, 20, 0.58, 0),
		F.Signage,
		16,
		C.AccentAmber,
		Enum.TextXAlignment.Center
	)

	-- ========================================================================
	-- 9b. Persistent 12-Tape Lore Archive Gallery Modal (ProfileSync)
	-- ========================================================================
	local archiveModal = makePanel(
		"LoreArchiveModal",
		screenGui,
		UDim2.fromOffset(560, 390),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(0.5, 0.5)
	)
	archiveModal.Visible = false
	archiveModal.ZIndex = 32
	makeStroke(archiveModal, C.AccentAmber, 2, 0.1)

	local archiveTitleLbl = makeLabel(
		"ArchiveTitle",
		archiveModal,
		"ARSIP REKAMAN SKRIPSI (0/12)",
		UDim2.new(1, -24, 0, 28),
		UDim2.fromOffset(12, 10),
		F.Header,
		22,
		C.AccentAmber
	)
	local archiveStatsLbl = makeLabel(
		"ArchiveStats",
		archiveModal,
		"Main: 0  •  Selamat: 0  •  Revive: 0  •  Ping CCTV: 0",
		UDim2.new(1, -24, 0, 18),
		UDim2.fromOffset(12, 38),
		F.Mono,
		12,
		C.TextMuted
	)

	local archiveScroll = Instance.new("ScrollingFrame")
	archiveScroll.Name = "ArchiveScroll"
	archiveScroll.Size = UDim2.new(1, -24, 1, -118)
	archiveScroll.Position = UDim2.fromOffset(12, 62)
	archiveScroll.BackgroundTransparency = 1
	archiveScroll.BorderSizePixel = 0
	archiveScroll.ScrollBarThickness = 5
	archiveScroll.CanvasSize = UDim2.fromOffset(0, 300)
	archiveScroll.Parent = archiveModal

	local archiveGrid = Instance.new("UIGridLayout")
	archiveGrid.CellSize = UDim2.fromOffset(168, 66)
	archiveGrid.CellPadding = UDim2.fromOffset(8, 8)
	archiveGrid.SortOrder = Enum.SortOrder.LayoutOrder
	archiveGrid.Parent = archiveScroll

	local unlockedTapeSet: { [string]: boolean } = {}
	local archiveTileRefs: {
		[string]: { btn: TextButton, titleLbl: TextLabel, metaLbl: TextLabel },
	} =
		{}

	for idx, tape in ipairs(LoreData.ThesisTapes) do
		local tile = Instance.new("TextButton")
		tile.Name = "TapeTile_" .. tape.id
		tile.BackgroundColor3 = C.Background
		tile.BackgroundTransparency = 0.2
		tile.BorderSizePixel = 0
		tile.Text = ""
		tile.AutoButtonColor = true
		tile.LayoutOrder = idx
		tile.Parent = archiveScroll
		makeCorner(tile, 5)
		makeStroke(tile, C.Border, 1, 0.25)

		local tLbl = makeLabel(
			"TileTitle",
			tile,
			string.format("#%02d TERKUNCI", tape.index),
			UDim2.new(1, -10, 0, 34),
			UDim2.fromOffset(5, 4),
			F.Signage,
			11,
			C.TextMuted
		)
		local mLbl = makeLabel(
			"TileMeta",
			tile,
			string.format("%s • %s", tape.floor, tape.clueTag),
			UDim2.new(1, -10, 0, 18),
			UDim2.fromOffset(5, 42),
			F.Mono,
			10,
			C.TextMuted
		)

		archiveTileRefs[tape.id] = { btn = tile, titleLbl = tLbl, metaLbl = mLbl }
		table.insert(
			connections,
			tile.MouseButton1Click:Connect(function()
				if unlockedTapeSet[tape.id] then
					if cb.onUIClick then
						cb.onUIClick()
					end
					loreHeaderLbl.Text = tape.title
					loreMetaLbl.Text = string.format(
						"%s • %s (%s) • %s • %s",
						tape.format,
						tape.author,
						tape.nimOrNip,
						tape.floor,
						tape.timestamp
					)
					loreBodyLbl.Text = tape.transcript
					loreModal.Visible = true
				end
			end)
		)
	end

	local btnCloseArchive = makeButton(
		"BtnCloseArchive",
		archiveModal,
		"TUTUP ARSIP",
		UDim2.fromOffset(160, 34),
		UDim2.new(0.5, -80, 1, -46),
		C.AccentAmber
	)
	table.insert(
		connections,
		btnCloseArchive.MouseButton1Click:Connect(function()
			archiveModal.Visible = false
			if cb.onUIClick then
				cb.onUIClick()
			end
			if cb.onArchiveToggle then
				cb.onArchiveToggle(false)
			end
		end)
	)
	table.insert(
		connections,
		btnLoreArchive.MouseButton1Click:Connect(function()
			local nextOpen = not archiveModal.Visible
			archiveModal.Visible = nextOpen
			if cb.onUIClick then
				cb.onUIClick()
			end
			if cb.onArchiveToggle then
				cb.onArchiveToggle(nextOpen)
			end
		end)
	)

	-- ========================================================================
	-- 10. Post-Round Awards Screen (MatchSummarySync)
	-- ========================================================================
	local summaryModal = makePanel(
		"MatchSummaryModal",
		screenGui,
		UDim2.fromOffset(560, 380),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(0.5, 0.5)
	)
	summaryModal.Visible = false
	summaryModal.ZIndex = 40
	makeStroke(summaryModal, C.AccentSafe, 2, 0.1)

	local summaryTitleLbl = makeLabel(
		"SummaryTitle",
		summaryModal,
		"SIDANG MALAM BERAKHIR",
		UDim2.new(1, -24, 0, 36),
		UDim2.fromOffset(12, 14),
		F.Header,
		28,
		C.AccentSafe,
		Enum.TextXAlignment.Center
	)
	local summaryReasonLbl = makeLabel(
		"SummaryReason",
		summaryModal,
		"",
		UDim2.new(1, -24, 0, 24),
		UDim2.fromOffset(12, 52),
		F.Body,
		15,
		C.TextPrimary,
		Enum.TextXAlignment.Center
	)
	local summaryStatsLbl = makeLabel(
		"SummaryStats",
		summaryModal,
		"",
		UDim2.new(1, -24, 0, 24),
		UDim2.fromOffset(12, 80),
		F.Mono,
		13,
		C.TextMuted,
		Enum.TextXAlignment.Center
	)

	local awardsContainer = Instance.new("Frame")
	awardsContainer.Name = "AwardsContainer"
	awardsContainer.Size = UDim2.new(1, -32, 0, 190)
	awardsContainer.Position = UDim2.fromOffset(16, 118)
	awardsContainer.BackgroundTransparency = 1
	awardsContainer.Parent = summaryModal

	local awardsGrid = Instance.new("UIGridLayout")
	awardsGrid.CellSize = UDim2.fromOffset(256, 86)
	awardsGrid.CellPadding = UDim2.fromOffset(12, 12)
	awardsGrid.Parent = awardsContainer

	local awardCardRefs: { { title: TextLabel, winner: TextLabel, value: TextLabel } } = {}
	local awardSlotMeta = {
		{ title = "PENELITI TERBAIK", color = C.AccentAmber },
		{ title = "MEDIS REGU", color = C.AccentSafe },
		{ title = "PENYINTAS KEJARAN", color = C.AccentDanger },
		{ title = "MATA CCTV", color = C.CCTVPhosphor },
	}
	for idx, meta in ipairs(awardSlotMeta) do
		local card = makePanel(
			"AwardCard_" .. tostring(idx),
			awardsContainer,
			UDim2.fromOffset(256, 86),
			UDim2.fromOffset(0, 0)
		)
		makeStroke(card, meta.color, 1.5, 0.25)
		local tLbl = makeLabel(
			"AwardTitle",
			card,
			meta.title,
			UDim2.new(1, -16, 0, 20),
			UDim2.fromOffset(8, 8),
			F.Header,
			15,
			meta.color
		)
		local wLbl = makeLabel(
			"AwardWinner",
			card,
			"-",
			UDim2.new(1, -16, 0, 24),
			UDim2.fromOffset(8, 30),
			F.Signage,
			16,
			C.TextPrimary
		)
		local vLbl = makeLabel(
			"AwardValue",
			card,
			"",
			UDim2.new(1, -16, 0, 18),
			UDim2.fromOffset(8, 58),
			F.Mono,
			12,
			C.TextMuted
		)
		table.insert(awardCardRefs, { title = tLbl, winner = wLbl, value = vLbl })
	end

	local btnCloseSummary = makeButton(
		"BtnCloseSummary",
		summaryModal,
		"TUTUP LAPORAN",
		UDim2.fromOffset(180, 36),
		UDim2.new(0.5, -90, 1, -50),
		C.AccentSafe
	)
	table.insert(
		connections,
		btnCloseSummary.MouseButton1Click:Connect(function()
			summaryModal.Visible = false
			if cb.onUIClick then
				cb.onUIClick()
			end
			if cb.onCloseSummary then
				cb.onCloseSummary()
			end
		end)
	)

	-- Runtime timers for transient banners
	local toastTimer = 0
	local reviveHideTimer = 0
	local introShownForPhase = ""

	local handle: any = {
		screenGui = screenGui,
	}

	function handle.updateRoundState(_self: any, payload: Types.RoundStatePayload)
		local prompt = LoreData.getPhasePrompt(payload.phase)
		phaseTitleLbl.Text = payload.promptTitle or (if prompt then prompt.title else payload.phase)
		phaseObjLbl.Text = payload.promptSubtitle or (if prompt then prompt.objective else "")
		timerLbl.Text = formatMMSS(payload.phaseTimeRemaining)
		phaseTitleLbl.TextColor3 = if prompt and prompt.urgent
			then C.AccentDanger
			else C.AccentAmber

		local modSpec = if payload.modifierId
			then Constants.NightModifierSpecs[payload.modifierId]
			else nil
		local modTitle = payload.modifierTitle
			or (
				if modSpec then modSpec.title else Constants.NightModifierSpecs.NormalLockdown.title
			)
		local modSub = payload.modifierSubtitle or (if modSpec then modSpec.subtitle else "")
		modifierBadgeLbl.Text = "MODIFIER: " .. modTitle
		introModifierLbl.Text = if #modSub > 0
			then string.format("JADWAL SIDANG: %s — %s", modTitle, modSub)
			else ("JADWAL SIDANG: " .. modTitle)

		if payload.phase == Constants.RoundPhases.LockdownIntro then
			if introShownForPhase ~= payload.phase then
				introShownForPhase = payload.phase
				introCard.Visible = true
			end
		else
			introCard.Visible = false
			if payload.phase == Constants.RoundPhases.LobbyWaiting then
				introShownForPhase = ""
				summaryModal.Visible = false
			end
		end
	end

	function handle.updateObjectives(_self: any, payload: Types.ObjectiveSyncPayload)
		local tapeDone = payload.tapesCollected >= payload.tapesRequired
		checkTapeLbl.Text = string.format(
			"[%s] Rekaman Skripsi: %d/%d",
			if tapeDone then "X" else " ",
			payload.tapesCollected,
			payload.tapesRequired
		)
		checkTapeLbl.TextColor3 = if tapeDone then C.AccentSafe else C.TextPrimary

		local fuseDone = payload.fusesInserted >= payload.fusesRequired
		checkFuseLbl.Text = string.format(
			"[%s] Sekring Genset: %d/%d",
			if fuseDone then "X" else " ",
			payload.fusesInserted,
			payload.fusesRequired
		)
		checkFuseLbl.TextColor3 = if fuseDone then C.AccentSafe else C.TextPrimary

		local breakerDone = payload.breakersFlipped >= payload.breakersRequired
			or payload.powerRestored
		checkBreakerLbl.Text = string.format(
			"[%s] Panel Listrik F1: %d/%d",
			if breakerDone then "X" else " ",
			payload.breakersFlipped,
			payload.breakersRequired
		)
		checkBreakerLbl.TextColor3 = if breakerDone then C.AccentSafe else C.TextPrimary

		local radioPct = if payload.radioRequiredSec > 0
			then math.clamp(
				math.floor((payload.radioProgressSec / payload.radioRequiredSec) * 100 + 0.5),
				0,
				100
			)
			else 0
		checkRadioLbl.Text = string.format(
			"[%s] Sinyal Darurat Admin: %d%%",
			if payload.radioBroadcastComplete then "X" else " ",
			radioPct
		)
		checkRadioLbl.TextColor3 = if payload.radioBroadcastComplete
			then C.AccentRadio
			else C.TextPrimary

		checkExitLbl.Text = string.format(
			"[%s] Gerbang Utama OS: %s",
			if payload.exitShutterOpen then "!" else " ",
			if payload.exitShutterOpen then "TERBUKA!" else "TERKUNCI"
		)
		checkExitLbl.TextColor3 = if payload.exitShutterOpen then C.CCTVPhosphor else C.AccentDanger
	end

	function handle.updateVitalsBatch(
		_self: any,
		records: { Types.PlayerVitalRecord },
		localUserId: number
	)
		local aliveCount = 0
		local seen: { [number]: boolean } = {}

		for idx, rec in ipairs(records) do
			seen[rec.userId] = true
			if
				rec.status == Constants.PlayerStatuses.Alive
				or rec.status == Constants.PlayerStatuses.Hidden
				or rec.status == Constants.PlayerStatuses.Downed
				or rec.status == Constants.PlayerStatuses.Escaped
			then
				aliveCount += 1
			end

			if rec.userId == localUserId then
				local stamFrac = math.clamp(rec.stamina / BalanceConfig.MAX_STAMINA, 0, 1)
				staminaFill.Size = UDim2.fromScale(stamFrac, 1)
				staminaLbl.Text = string.format("STAMINA %d%%", math.floor(rec.stamina + 0.5))

				local sanFrac = math.clamp(rec.sanity / BalanceConfig.MAX_SANITY, 0, 1)
				sanityFill.Size = UDim2.fromScale(sanFrac, 1)
				sanityLbl.Text = string.format("KEWARASAN %d%%", math.floor(rec.sanity + 0.5))

				local heatFrac = math.clamp(rec.crowdNoise / 100, 0, 1)
				local band = BalanceConfig.getNoiseBand(rec.crowdNoise)
				local bandInfo = NOISE_BAND_LABELS[band]
				heatFill.Size = UDim2.fromScale(heatFrac, 1)
				heatFill.BackgroundColor3 = bandInfo.color
				heatLbl.Text = string.format(
					"KEBISINGAN %d%% • %s",
					math.floor(rec.crowdNoise + 0.5),
					bandInfo.text
				)
				heatLbl.TextColor3 = bandInfo.color

				local batFrac = math.clamp(rec.battery / BalanceConfig.MAX_FLASHLIGHT_BATTERY, 0, 1)
				batteryFill.Size = UDim2.fromScale(batFrac, 1)
				batteryFill.BackgroundColor3 = if rec.battery
						<= BalanceConfig.FLASHLIGHT_LOW_BATTERY_PCT
					then C.AccentDanger
					else C.AccentAmber
				batteryLbl.Text = string.format(
					"SENTER %d%% %s",
					math.floor(rec.battery + 0.5),
					if rec.flashlightOn then "[ON]" else "[OFF]"
				)
			end

			-- Update 20-player compact roster cell
			local cell = rosterCells[rec.userId]
			if not cell then
				local frame = Instance.new("Frame")
				frame.Name = "RosterCell_" .. tostring(rec.userId)
				frame.BackgroundColor3 = C.Background
				frame.BackgroundTransparency = 0.25
				frame.BorderSizePixel = 0
				frame.LayoutOrder = idx
				frame.Parent = rosterScroll
				makeCorner(frame, 4)

				local nLbl = makeLabel(
					"Name",
					frame,
					rec.name,
					UDim2.new(1, -6, 0, 13),
					UDim2.fromOffset(4, 1),
					F.Signage,
					10,
					C.TextPrimary
				)
				local sLbl = makeLabel(
					"Status",
					frame,
					"",
					UDim2.new(1, -6, 0, 12),
					UDim2.fromOffset(4, 14),
					F.Mono,
					9,
					C.AccentSafe
				)
				cell = { frame = frame, nameLbl = nLbl, stateLbl = sLbl }
				rosterCells[rec.userId] = cell
			end

			cell.frame.LayoutOrder = idx
			cell.nameLbl.Text = rec.name
			local statusCol = STATUS_COLORS[rec.status] or C.TextMuted
			local statusText = STATUS_SHORT[rec.status] or rec.status
			if rec.status == Constants.PlayerStatuses.Downed then
				cell.stateLbl.Text = string.format(
					"SOS %ds • %s",
					math.max(0, math.floor(rec.bleedoutRemaining + 0.5)),
					rec.floor
				)
				cell.frame.BackgroundColor3 = Color3.fromRGB(64, 14, 16)
			else
				cell.stateLbl.Text = string.format("%s • %s", statusText, rec.floor)
				cell.frame.BackgroundColor3 = C.Background
			end
			cell.stateLbl.TextColor3 = statusCol
		end

		for uid, cell in pairs(rosterCells) do
			if not seen[uid] then
				cell.frame:Destroy()
				rosterCells[uid] = nil
			end
		end

		local total = math.min(#records, Constants.MAX_PLAYERS)
		rosterHeaderLbl.Text = string.format("Mahasiswa Bertahan: %d/%d", aliveCount, total)
		local rows = math.ceil(total / 2)
		rosterScroll.CanvasSize = UDim2.fromOffset(0, math.max(120, rows * 32))
	end

	function handle.updateAtmosphere(
		_self: any,
		vignetteAlpha: number,
		scanlineAlpha: number,
		dangerPulseAlpha: number
	)
		vignetteFrame.BackgroundTransparency = 1 - math.clamp(vignetteAlpha, 0, 0.85)
		vhsFrame.BackgroundTransparency = 1 - math.clamp(scanlineAlpha, 0, 0.45)
		dangerBorder.BackgroundTransparency = 1 - math.clamp(dangerPulseAlpha, 0, 0.55)
	end

	function handle.updateCCTVState(
		_self: any,
		mode: "Gameplay" | "CCTV" | "Spectator",
		_cameraId: string,
		cameraLabel: string,
		statusHint: string,
		pingCooldownSec: number,
		spectatingName: string?,
		cameraIndex: number?,
		cameraCount: number?
	)
		cctvOverlay.Visible = (mode == "CCTV")
		spectatorBar.Visible = (mode == "Spectator")
		if mode == "CCTV" then
			local totalCams = cameraCount or #LoreData.CCTVCameras
			local idxLabel = if cameraIndex
				then string.format("CAM %d/%d  •  %s", cameraIndex, totalCams, cameraLabel)
				else cameraLabel
			cctvCamLbl.Text = idxLabel
			cctvHintLbl.Text = statusHint
			if pingCooldownSec > 0 then
				btnPing.Text = string.format("COOLDOWN %.1fs", pingCooldownSec)
			else
				btnPing.Text = "PING ENTITAS [SIAP]"
			end
		elseif mode == "Spectator" then
			specLbl.Text = "MODE PANTAU: " .. (spectatingName or "Tidak Ada Target")
		end
	end

	function handle.showReviveProgress(_self: any, progress01: number, targetName: string?)
		local clamped = math.clamp(progress01, 0, 1)
		if clamped <= 0 then
			revivePanel.Visible = false
			return
		end
		revivePanel.Visible = true
		reviveFill.Size = UDim2.fromScale(clamped, 1)
		reviveLbl.Text = string.format(
			"MENOLONG %s %.1f/%.1fs",
			targetName or "REKAN",
			clamped * BalanceConfig.REVIVE_DURATION_SEC,
			BalanceConfig.REVIVE_DURATION_SEC
		)
		reviveHideTimer = 0.6
	end

	function handle.showToast(_self: any, title: string, message: string, urgent: boolean?)
		toastPanel.Visible = true
		toastTitleLbl.Text = title
		toastTitleLbl.TextColor3 = if urgent then C.AccentDanger else C.AccentAmber
		toastBodyLbl.Text = message
		toastTimer = if urgent then 5.0 else 3.8
	end

	function handle.openLoreModal(_self: any, loreId: string)
		local entry = LoreData.getTapeById(loreId)
		if not entry then
			return
		end
		loreHeaderLbl.Text = entry.title
		loreMetaLbl.Text = string.format(
			"%s • %s (%s) • %s • %s",
			entry.format,
			entry.author,
			entry.nimOrNip,
			entry.floor,
			entry.timestamp
		)
		loreBodyLbl.Text = entry.transcript
		loreModal.Visible = true
	end

	function handle.closeLoreModal(_self: any)
		loreModal.Visible = false
	end

	function handle.updateProfile(_self: any, payload: Types.ProfileSyncPayload)
		if type(payload) ~= "table" or type(payload.profile) ~= "table" then
			return
		end
		local profile = payload.profile
		table.clear(unlockedTapeSet)
		local unlockedCount = 0
		if type(profile.unlockedTapeIds) == "table" then
			for _, tapeId in ipairs(profile.unlockedTapeIds) do
				if type(tapeId) == "string" and not unlockedTapeSet[tapeId] then
					unlockedTapeSet[tapeId] = true
					unlockedCount += 1
				end
			end
		end

		local totalTapes = #LoreData.ThesisTapes
		btnLoreArchive.Text = string.format("ARSIP SKRIPSI %d/%d", unlockedCount, totalTapes)
		archiveTitleLbl.Text =
			string.format("ARSIP REKAMAN SKRIPSI (%d/%d)", unlockedCount, totalTapes)
		archiveStatsLbl.Text = string.format(
			"Main: %d  •  Selamat: %d  •  Revive: %d  •  Ping CCTV: %d",
			profile.matchesPlayed or 0,
			profile.matchesEscaped or 0,
			profile.totalRevives or 0,
			profile.totalCctvPings or 0
		)

		for _, tape in ipairs(LoreData.ThesisTapes) do
			local tileRef = archiveTileRefs[tape.id]
			if tileRef then
				local unlocked = unlockedTapeSet[tape.id] == true
				if unlocked then
					tileRef.titleLbl.Text = tape.title
					tileRef.titleLbl.TextColor3 = C.TextPrimary
					tileRef.metaLbl.Text = string.format("TERBUKA • %s", tape.floor)
					tileRef.metaLbl.TextColor3 = C.AccentSafe
					tileRef.btn.BackgroundColor3 = Color3.fromRGB(22, 34, 28)
				else
					tileRef.titleLbl.Text = string.format("#%02d TERKUNCI", tape.index)
					tileRef.titleLbl.TextColor3 = C.TextMuted
					tileRef.metaLbl.Text = string.format("%s • %s", tape.floor, tape.clueTag)
					tileRef.metaLbl.TextColor3 = C.TextMuted
					tileRef.btn.BackgroundColor3 = C.Background
				end
			end
		end
	end

	function handle.openArchiveModal(_self: any)
		archiveModal.Visible = true
	end

	function handle.closeArchiveModal(_self: any)
		archiveModal.Visible = false
	end

	function handle.isArchiveOpen(_self: any): boolean
		return archiveModal.Visible
	end

	function handle.showMatchSummary(_self: any, payload: ExtendedMatchSummary)
		summaryModal.Visible = true
		summaryTitleLbl.Text = if payload.victory
			then "BERHASIL EVAKUASI!"
			else "SIDANG MALAM GAGAL"
		summaryTitleLbl.TextColor3 = if payload.victory then C.AccentSafe else C.AccentDanger
		local modSpec = if payload.modifierId
			then Constants.NightModifierSpecs[payload.modifierId]
			else nil
		local modLabel = if modSpec then modSpec.title else nil
		summaryReasonLbl.Text = if modLabel
			then string.format("%s  [%s]", payload.outcomeReason, modLabel)
			else payload.outcomeReason
		summaryStatsLbl.Text = string.format(
			"Terselamatkan: %d/%d  •  Rekaman: %d/%d  •  Durasi: %s",
			payload.escapedCount,
			payload.totalPlayers,
			payload.tapesCollected,
			payload.tapesRequired,
			formatMMSS(payload.durationSec)
		)

		local awards: MatchSummaryAwards = payload.awards
			or computeFallbackAwards(payload.playerStats or {})
		local list: { AwardEntry? } = {
			awards.MostEvidence,
			awards.TeamMedic,
			awards.ChaseSurvivor,
			awards.CCTVSpotter,
		}
		for i, refs in ipairs(awardCardRefs) do
			local entry = list[i]
			if entry then
				refs.winner.Text = entry.name
				refs.value.Text = string.format("Skor: %s", tostring(entry.value))
			else
				refs.winner.Text = "—"
				refs.value.Text = "Belum ada catatan"
			end
		end
	end

	function handle.hideMatchSummary(_self: any)
		summaryModal.Visible = false
	end

	function handle.updateCodingProgress(_self: any, payload: Types.CodingPuzzleSyncPayload)
		if type(payload) ~= "table" then
			return
		end
		local solvedCount = if type(payload.solvedTerminalIds) == "table"
			then #payload.solvedTerminalIds
			else 0
		local total = payload.totalTerminals or 5
		local pct = payload.killSwitchProgress or 0
		if payload.exorcismCompleted then
			codingProgressLbl.Text = "[X] KILL-SWITCH 100% • ENTITAS DIMUSNAHKAN!"
			codingProgressLbl.TextColor3 = C.CCTVPhosphor
		else
			codingProgressLbl.Text = string.format(
				"[%s] Terminal Kode: %d/%d • Kill-Switch %d%%",
				if solvedCount >= 2 then "+" else " ",
				solvedCount,
				total,
				pct
			)
			codingProgressLbl.TextColor3 = if solvedCount > 0 then C.CCTVPhosphor else C.AccentAmber
		end
	end

	function handle.triggerJumpscare(_self: any, message: string?, durationSec: number?)
		jumpscareTimer = math.clamp(durationSec or 1.15, 0.4, 2.5)
		jumpscareClock = 0
		jumpscareMsgLbl.Text = message or "COMPILE ERROR // DIA DI BELAKANGMU!"
		jumpscareFrame.Visible = true
	end

	function handle.triggerExorcismPurge(_self: any, message: string?, durationSec: number?)
		exorcismTimer = math.clamp(durationSec or 2.8, 0.8, 5.0)
		exorcismFlash.Visible = true
		exorcismFlash.BackgroundTransparency = 0.15
		handle:showToast(
			"EXORCISM PURGE!",
			message or "KILL-SWITCH SUKSES! Gerbang Evakuasi terbuka!",
			true
		)
	end

	function handle.setMobileControlsVisible(_self: any, visible: boolean)
		mobileFrame.Visible = visible
	end

	function handle.step(_self: any, dt: number)
		if dt <= 0 or dt ~= dt then
			return
		end
		if jumpscareTimer > 0 then
			jumpscareTimer = math.max(0, jumpscareTimer - dt)
			jumpscareClock += dt
			local strobeRed = math.sin(jumpscareClock * 58.0) > 0
			jumpscareFrame.BackgroundColor3 = if strobeRed
				then Color3.fromRGB(112, 4, 8)
				else Color3.fromRGB(4, 0, 2)
			local jitterX = math.sin(jumpscareClock * 92.0) * 34
			local jitterY = math.cos(jumpscareClock * 84.0) * 26
			local pulseScale = 1.0 + math.abs(math.sin(jumpscareClock * 24.0)) * 0.22
			scareFace.Size =
				UDim2.fromOffset(math.floor(420 * pulseScale), math.floor(540 * pulseScale))
			scareFace.Position = UDim2.new(0.5, math.floor(jitterX), 0.48, math.floor(jitterY))
			if jumpscareTimer <= 0 then
				jumpscareFrame.Visible = false
			end
		end
		if exorcismTimer > 0 then
			exorcismTimer = math.max(0, exorcismTimer - dt)
			exorcismFlash.BackgroundTransparency =
				math.clamp(1.0 - (exorcismTimer / 2.8) * 0.85, 0.15, 1.0)
			if exorcismTimer <= 0 then
				exorcismFlash.Visible = false
			end
		end
		if toastTimer > 0 then
			toastTimer = math.max(0, toastTimer - dt)
			if toastTimer <= 0 then
				toastPanel.Visible = false
			end
		end
		if reviveHideTimer > 0 then
			reviveHideTimer = math.max(0, reviveHideTimer - dt)
			if reviveHideTimer <= 0 then
				revivePanel.Visible = false
			end
		end
	end

	function handle.destroy(_self: any)
		for _, conn in ipairs(connections) do
			conn:Disconnect()
		end
		table.clear(connections)
		screenGui:Destroy()
	end

	return handle :: HudHandle
end

return HudBuilder
