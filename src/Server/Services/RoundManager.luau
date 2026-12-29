--!strict
--[[
	RoundManager.luau
	Continuous multi-round 20-player lifecycle across all 6 Constants.RoundPhases:
	LobbyWaiting -> LockdownIntro -> Phase1_Investigation -> Phase2_PowerAndBroadcast
	-> Phase3_BlackoutEscape -> PostMatchSummary -> clean Round 2 reset!
	Also handles Living & Spectating CCTV Warning Pings (6s cooldown) and Post-Match Awards.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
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

export type MatchAwards = {
	MostEvidence: AwardEntry?,
	TeamMedic: AwardEntry?,
	ChaseSurvivor: AwardEntry?,
	CCTVSpotter: AwardEntry?,
}

export type ExtendedMatchSummaryPayload = Types.MatchSummaryPayload & {
	awards: MatchAwards,
}

export type ServiceDeps = {
	playerStateService: any,
	objectiveService: any,
	directorService: any,
	entityAIService: any,
	profileService: any?,
	codingPuzzleService: any?,
	mapControllers: any?,
	mapLayout: any?,
	onRoundStateChanged: ((payload: Types.RoundStatePayload) -> ())?,
	onMatchSummary: ((payload: ExtendedMatchSummaryPayload) -> ())?,
}

local RoundManager = {}

local DEPS: ServiceDeps = {} :: ServiceDeps

local PHASE: Types.RoundPhase = Constants.RoundPhases.LobbyWaiting
local PHASE_TIME_REMAINING = 5.0
local ELAPSED_MATCH_SEC = 0.0
local ROUND_NUMBER = 1
local LAST_MATCH_SUMMARY: ExtendedMatchSummaryPayload? = nil
local CCTV_PING_COOLDOWNS: { [number]: number } = {}
local LAST_CLOCK_SEC = 0.0
local CURRENT_MODIFIER: Types.NightModifierId = Constants.NightModifiers.NormalLockdown
local NEXT_MODIFIER_OVERRIDE: Types.NightModifierId? = nil

local LOBBY_COUNTDOWN_SEC = 5.0
local INTRO_DURATION_SEC = 6.0
local PHASE1_MAX_SEC = 420.0
local PHASE2_MAX_SEC = 420.0
local PHASE3_ESCAPE_SEC = 90.0
local SUMMARY_DURATION_SEC = 12.0

local function getSpawnPositions(): { Vector3 }?
	if DEPS.mapLayout then
		if typeof(DEPS.mapLayout.SpawnPoints) == "table" and #DEPS.mapLayout.SpawnPoints > 0 then
			return DEPS.mapLayout.SpawnPoints
		end
		if
			typeof(DEPS.mapLayout.SpawnPositions) == "table"
			and #DEPS.mapLayout.SpawnPositions > 0
		then
			return DEPS.mapLayout.SpawnPositions
		end
	end
	return nil
end

local function emitRoundState()
	if DEPS.onRoundStateChanged then
		DEPS.onRoundStateChanged(RoundManager.getState())
	end
end

local function selectRoundModifier(): Types.NightModifierId
	if NEXT_MODIFIER_OVERRIDE and Constants.NightModifiers[NEXT_MODIFIER_OVERRIDE] ~= nil then
		local chosen = NEXT_MODIFIER_OVERRIDE
		NEXT_MODIFIER_OVERRIDE = nil
		return chosen
	end
	local order = Constants.NightModifierOrder
	local idx = ((ROUND_NUMBER - 1) % #order) + 1
	return order[idx] :: Types.NightModifierId
end

local function getModifierSpec(): any
	return Constants.NightModifierSpecs[CURRENT_MODIFIER]
		or Constants.NightModifierSpecs.NormalLockdown
end

local function applyActiveModifier()
	local spec = getModifierSpec()
	if typeof(DEPS.playerStateService.setSanityDrainMultiplier) == "function" then
		DEPS.playerStateService.setSanityDrainMultiplier(spec.sanityDrainMultiplier or 1.0)
	end
	if typeof(DEPS.objectiveService.setRadioDurationMultiplier) == "function" then
		DEPS.objectiveService.setRadioDurationMultiplier(spec.radioDurationMultiplier or 1.0)
	end
	if typeof(DEPS.directorService.setModifierSpec) == "function" then
		DEPS.directorService.setModifierSpec(spec)
	end
	if typeof(DEPS.entityAIService.applyModifierSpec) == "function" then
		DEPS.entityAIService.applyModifierSpec(spec)
	end
end

local function enterPhase(newPhase: Types.RoundPhase, durationSec: number)
	PHASE = newPhase
	PHASE_TIME_REMAINING = durationSec
	DEPS.objectiveService.setPhase(newPhase)

	if newPhase == Constants.RoundPhases.LobbyWaiting then
		ELAPSED_MATCH_SEC = 0
		DEPS.entityAIService.stopAll()
		DEPS.directorService.resetForNewRound()
		local playerCount = math.max(1, DEPS.playerStateService.getActivePlayerCount())
		local scaling = BalanceConfig.getMatchScaling(playerCount)
		DEPS.objectiveService.resetForNewRound(scaling)
		if DEPS.mapControllers and typeof(DEPS.mapControllers.resetForNewRound) == "function" then
			DEPS.mapControllers.resetForNewRound()
		end
		if
			DEPS.codingPuzzleService
			and typeof(DEPS.codingPuzzleService.resetForNewRound) == "function"
		then
			DEPS.codingPuzzleService.resetForNewRound()
		end
	elseif newPhase == Constants.RoundPhases.LockdownIntro then
		ELAPSED_MATCH_SEC = 0
		CURRENT_MODIFIER = selectRoundModifier()
		local spec = getModifierSpec()
		local playerCount = math.max(1, DEPS.playerStateService.getActivePlayerCount())
		local scaling = BalanceConfig.getMatchScaling(playerCount)
		DEPS.playerStateService.resetAllForNewRound(getSpawnPositions())
		DEPS.objectiveService.configureForLobby(scaling)
		DEPS.directorService.resetForNewRound()
		applyActiveModifier()
		if
			DEPS.codingPuzzleService
			and typeof(DEPS.codingPuzzleService.resetForNewRound) == "function"
		then
			DEPS.codingPuzzleService.resetForNewRound()
		end
		DEPS.directorService.applyLightingPreset(Constants.LightingPresets.LockdownAmbient)
		DEPS.directorService.broadcastCue({
			cueType = Constants.DirectorCueTypes.SystemToast,
			soundKey = "DoorLockedRattle",
			message = string.format(
				"GEDUNG PADAM TOTAL! Selesaikan Terminal Kode Lv.1 di Working Space untuk menyalakan lampu! [%s]",
				spec.title
			),
			durationSec = 6.0,
		})
	elseif newPhase == Constants.RoundPhases.Phase1_Investigation then
		local playerCount = math.max(1, DEPS.playerStateService.getActivePlayerCount())
		local scaling = BalanceConfig.getMatchScaling(playerCount)
		applyActiveModifier()
		DEPS.entityAIService.spawnForRound(scaling)
	elseif newPhase == Constants.RoundPhases.Phase2_PowerAndBroadcast then
		DEPS.directorService.applyLightingPreset(Constants.LightingPresets.FlickerWarning)
		DEPS.directorService.broadcastCue({
			cueType = Constants.DirectorCueTypes.SystemToast,
			soundKey = "RadioStaticLoop",
			message = "FASE 2: Pulihkan Panel Listrik F1 & aktifkan Terminal Darurat Arsip (ER2)!",
			durationSec = 5.0,
		})
	elseif newPhase == Constants.RoundPhases.Phase3_BlackoutEscape then
		DEPS.objectiveService.openExitShutters()
		DEPS.directorService.triggerBlackout(LoreData.BroadcastDialogue.EscapeOpened)
		DEPS.entityAIService.setEnragedBlackout(true)
	elseif newPhase == Constants.RoundPhases.PostMatchSummary then
		DEPS.entityAIService.stopAll()
		local summary = RoundManager.buildMatchSummary()
		LAST_MATCH_SUMMARY = summary
		if DEPS.profileService and typeof(DEPS.profileService.recordMatchResult) == "function" then
			for _, st in ipairs(summary.playerStats) do
				DEPS.profileService.recordMatchResult(
					st.userId,
					st,
					st.finalStatus == Constants.PlayerStatuses.Escaped,
					CURRENT_MODIFIER
				)
			end
		end
		if DEPS.onMatchSummary then
			DEPS.onMatchSummary(summary)
		end
	end

	emitRoundState()
end

function RoundManager.setNextModifier(modifierId: Types.NightModifierId?)
	if modifierId == nil or Constants.NightModifiers[modifierId] ~= nil then
		NEXT_MODIFIER_OVERRIDE = modifierId
	end
end

function RoundManager.getCurrentModifier(): Types.NightModifierId
	return CURRENT_MODIFIER
end

function RoundManager.init(deps: ServiceDeps)
	DEPS = deps
end

function RoundManager.getRoundNumber(): number
	return ROUND_NUMBER
end

function RoundManager.getLastMatchSummary(): ExtendedMatchSummaryPayload?
	return LAST_MATCH_SUMMARY
end

function RoundManager.buildMatchSummary(): ExtendedMatchSummaryPayload
	local obj = DEPS.objectiveService.getSnapshot()
	local stats = DEPS.playerStateService.getMatchStats()
	local allStates = DEPS.playerStateService.getAllStates()
	local totalPlayers, _, _, escapedCount = DEPS.playerStateService.getCounts()

	local mostEvidence: AwardEntry? = nil
	local teamMedic: AwardEntry? = nil
	local chaseSurvivor: AwardEntry? = nil
	local cctvSpotter: AwardEntry? = nil

	for _, st in ipairs(stats) do
		local evidence = st.tapesCollected + st.fusesInstalled
		if evidence > 0 and (not mostEvidence or evidence > mostEvidence.value) then
			mostEvidence = {
				userId = st.userId,
				name = st.name,
				label = "MostEvidence",
				value = evidence,
			}
		end
		if st.revivesPerformed > 0 and (not teamMedic or st.revivesPerformed > teamMedic.value) then
			teamMedic = {
				userId = st.userId,
				name = st.name,
				label = "TeamMedic",
				value = st.revivesPerformed,
			}
		end
		if st.cctvPingsSent > 0 and (not cctvSpotter or st.cctvPingsSent > cctvSpotter.value) then
			cctvSpotter = {
				userId = st.userId,
				name = st.name,
				label = "CCTVSpotter",
				value = st.cctvPingsSent,
			}
		end
		local pRuntime = allStates[st.userId]
		local chaseVal = if pRuntime then math.floor(pRuntime.chaseSurvivalSec + 0.5) else 0
		if chaseVal > 0 and (not chaseSurvivor or chaseVal > chaseSurvivor.value) then
			chaseSurvivor = {
				userId = st.userId,
				name = st.name,
				label = "ChaseSurvivor",
				value = chaseVal,
			}
		end
	end

	local victory = escapedCount > 0
	local reason = if victory
		then string.format(
			"%d/%d mahasiswa berhasil melarikan diri dari Gedung FIKOM!",
			escapedCount,
			totalPlayers
		)
		else "Tidak ada mahasiswa yang berhasil lolos sebelum blackout berakhir."

	return {
		victory = victory,
		outcomeReason = reason,
		durationSec = math.floor(ELAPSED_MATCH_SEC + 0.5),
		totalPlayers = totalPlayers,
		escapedCount = escapedCount,
		tapesCollected = obj.tapesCollected,
		tapesRequired = obj.tapesRequired,
		unlockedTapeIds = obj.collectedTapeIds,
		playerStats = stats,
		awards = {
			MostEvidence = mostEvidence,
			TeamMedic = teamMedic,
			ChaseSurvivor = chaseSurvivor,
			CCTVSpotter = cctvSpotter,
		},
		modifierId = CURRENT_MODIFIER,
	}
end

function RoundManager.handleCCTVPing(
	player: Player,
	payload: Types.CCTVPingRequestPayload,
	nowSec: number?
): (boolean, string?)
	if typeof(payload) ~= "table" or typeof(payload.cameraId) ~= "string" then
		return false, "InvalidPayload"
	end
	local camSpec = LoreData.getCameraById(payload.cameraId)
	if not camSpec then
		return false, "UnknownCamera"
	end

	local pState = DEPS.playerStateService.getState(player.UserId)
	if not pState then
		return false, "UnknownPlayer"
	end
	-- Living and dead/spectating players may both send tactical CCTV pings
	if pState.status == Constants.PlayerStatuses.Downed then
		return false, "DownedCannotPing"
	end

	local clockNow = nowSec or LAST_CLOCK_SEC
	LAST_CLOCK_SEC = clockNow
	local lastPing = CCTV_PING_COOLDOWNS[player.UserId] or -100
	if (clockNow - lastPing) < BalanceConfig.CCTV_PING_COOLDOWN_SEC then
		return false, "OnCooldown"
	end

	local alertKind = payload.alertKind or "Entity"
	if alertKind ~= "Entity" and alertKind ~= "Objective" and alertKind ~= "Hazard" then
		alertKind = "Entity"
	end

	CCTV_PING_COOLDOWNS[player.UserId] = clockNow
	DEPS.playerStateService.incrementCCTVPings(player.UserId)

	local camPos: Vector3? = nil
	if DEPS.mapLayout and typeof(DEPS.mapLayout.CCTVCameras) == "table" then
		local layoutCam = DEPS.mapLayout.CCTVCameras[payload.cameraId]
		if layoutCam and layoutCam.position then
			camPos = layoutCam.position
		end
	end

	DEPS.directorService.broadcastCue({
		cueType = Constants.DirectorCueTypes.CCTVPingAlert,
		soundKey = "UITensionPing",
		cameraId = payload.cameraId,
		floor = camSpec.floor,
		room = camSpec.room,
		worldPosition = camPos,
		message = string.format(
			"[%s] %s: %s (%s)",
			alertKind,
			player.Name,
			camSpec.label,
			camSpec.floor
		),
		durationSec = 5.0,
	})
	return true, "PingSent"
end

function RoundManager.removePlayer(userId: number)
	CCTV_PING_COOLDOWNS[userId] = nil
end

function RoundManager.startMatchIfReady(): boolean
	if PHASE ~= Constants.RoundPhases.LobbyWaiting then
		return false
	end
	local total = DEPS.playerStateService.getActivePlayerCount()
	if total >= Constants.MIN_PLAYERS_TO_START then
		enterPhase(Constants.RoundPhases.LockdownIntro, INTRO_DURATION_SEC)
		return true
	end
	return false
end

function RoundManager.forcePhaseForTest(phase: Types.RoundPhase)
	local dur = PHASE1_MAX_SEC
	if phase == Constants.RoundPhases.LobbyWaiting then
		dur = LOBBY_COUNTDOWN_SEC
	elseif phase == Constants.RoundPhases.LockdownIntro then
		dur = INTRO_DURATION_SEC
	elseif phase == Constants.RoundPhases.Phase2_PowerAndBroadcast then
		dur = PHASE2_MAX_SEC
	elseif phase == Constants.RoundPhases.Phase3_BlackoutEscape then
		dur = PHASE3_ESCAPE_SEC
	elseif phase == Constants.RoundPhases.PostMatchSummary then
		dur = SUMMARY_DURATION_SEC
	end
	enterPhase(phase, dur)
end

function RoundManager.step(dt: number)
	if dt <= 0 then
		return
	end
	LAST_CLOCK_SEC += dt

	local total, aliveCount, downedCount, _ = DEPS.playerStateService.getCounts()
	local activeNonEliminated = aliveCount + downedCount

	if PHASE == Constants.RoundPhases.LobbyWaiting then
		if total >= Constants.MIN_PLAYERS_TO_START then
			PHASE_TIME_REMAINING -= dt
			if PHASE_TIME_REMAINING <= 0 then
				enterPhase(Constants.RoundPhases.LockdownIntro, INTRO_DURATION_SEC)
			end
		else
			PHASE_TIME_REMAINING = LOBBY_COUNTDOWN_SEC
		end
		return
	end

	if PHASE == Constants.RoundPhases.PostMatchSummary then
		PHASE_TIME_REMAINING -= dt
		if PHASE_TIME_REMAINING <= 0 then
			ROUND_NUMBER += 1
			table.clear(CCTV_PING_COOLDOWNS)
			enterPhase(Constants.RoundPhases.LobbyWaiting, LOBBY_COUNTDOWN_SEC)
		end
		return
	end

	ELAPSED_MATCH_SEC += dt
	PHASE_TIME_REMAINING = math.max(0, PHASE_TIME_REMAINING - dt)

	if PHASE == Constants.RoundPhases.LockdownIntro then
		if PHASE_TIME_REMAINING <= 0 then
			enterPhase(Constants.RoundPhases.Phase1_Investigation, PHASE1_MAX_SEC)
		end
	elseif PHASE == Constants.RoundPhases.Phase1_Investigation then
		if total > 0 and activeNonEliminated == 0 then
			enterPhase(Constants.RoundPhases.PostMatchSummary, SUMMARY_DURATION_SEC)
		elseif
			DEPS.objectiveService.arePhase1GoalsMet()
			or DEPS.objectiveService.isPowerRestored()
			or PHASE_TIME_REMAINING <= 0
		then
			enterPhase(Constants.RoundPhases.Phase2_PowerAndBroadcast, PHASE2_MAX_SEC)
		end
	elseif PHASE == Constants.RoundPhases.Phase2_PowerAndBroadcast then
		if total > 0 and activeNonEliminated == 0 then
			enterPhase(Constants.RoundPhases.PostMatchSummary, SUMMARY_DURATION_SEC)
		elseif DEPS.objectiveService.isRadioBroadcastComplete() or PHASE_TIME_REMAINING <= 0 then
			enterPhase(Constants.RoundPhases.Phase3_BlackoutEscape, PHASE3_ESCAPE_SEC)
		end
	elseif PHASE == Constants.RoundPhases.Phase3_BlackoutEscape then
		if (total > 0 and activeNonEliminated == 0) or PHASE_TIME_REMAINING <= 0 then
			-- Any player who did not escape in time is lost to the blackout
			for userId, pState in pairs(DEPS.playerStateService.getAllStates()) do
				if
					pState.status ~= Constants.PlayerStatuses.Escaped
					and pState.status ~= Constants.PlayerStatuses.Spectating
				then
					DEPS.playerStateService.markDeadOrSpectating(userId)
				end
			end
			enterPhase(Constants.RoundPhases.PostMatchSummary, SUMMARY_DURATION_SEC)
		end
	end
end

function RoundManager.getState(): Types.RoundStatePayload
	local total, aliveCount, downedCount, escapedCount = DEPS.playerStateService.getCounts()
	local prompt = LoreData.getPhasePrompt(PHASE)
	local spec = getModifierSpec()
	return {
		phase = PHASE,
		phaseTimeRemaining = math.floor(PHASE_TIME_REMAINING * 10 + 0.5) / 10,
		elapsedMatchSec = math.floor(ELAPSED_MATCH_SEC * 10 + 0.5) / 10,
		activePlayerCount = total,
		aliveCount = aliveCount + downedCount,
		escapedCount = escapedCount,
		promptTitle = if prompt then prompt.title else nil,
		promptSubtitle = if prompt then prompt.subtitle else nil,
		modifierId = CURRENT_MODIFIER,
		modifierTitle = if spec then spec.title else nil,
		modifierSubtitle = if spec then spec.subtitle else nil,
	}
end

return RoundManager
