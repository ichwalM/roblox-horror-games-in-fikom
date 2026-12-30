--!strict
--[[
	CodingPuzzleService.luau
	v1.3.0 "COMPILE AGAINST DARKNESS" — Server-Authoritative 3-Tier Programming Exorcism Service.
	Responsibilities:
	- Tracks solved coding terminals (Tier 1 Logic -> Tier 2 C++/Python + Clue -> Tier 3 Kill-Switch)
	  and discovered Clue Boards across Gedung FIKOM UMI Lantai 1.
	- Powers ON sector room lights immediately upon successful compile.
	- On WRONG compile: triggers personal Jumpscare DirectorCue + CompileErrorAlarm + Sanity Shock (-10)
	  + 3s cooldown + Crowd-Noise Heat spike (95) summoning Sang Penguji Malam straight to the terminal!
	- On Tier 3 Kill-Switch compile: executes Exorcism Purge, banishes entities, unlocks exit shutters!
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CodingPuzzleData = require(Shared:WaitForChild("CodingPuzzleData"))
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

export type ServiceDeps = {
	playerStateService: any,
	objectiveService: any,
	entityAIService: any,
	mapControllers: any?,
	onCue: ((payload: Types.DirectorCuePayload, targetPlayer: Player?) -> ())?,
	onPuzzleSync: ((payload: Types.CodingPuzzleSyncPayload, targetPlayer: Player?) -> ())?,
}

local CodingPuzzleService = {}

local DEPS: ServiceDeps = {} :: ServiceDeps
local SOLVED_TERMINALS: { [string]: boolean } = {}
local DISCOVERED_CLUES: { [string]: boolean } = {}
local PLAYER_COOLDOWNS: { [number]: number } = {}
local EXORCISM_COMPLETED = false
local LAST_CLOCK_SEC = 0.0

local function emitCue(payload: Types.DirectorCuePayload, targetPlayer: Player?)
	if DEPS.onCue then
		DEPS.onCue(payload, targetPlayer)
	end
end

local function emitSync(payload: Types.CodingPuzzleSyncPayload, targetPlayer: Player?)
	if DEPS.onPuzzleSync then
		DEPS.onPuzzleSync(payload, targetPlayer)
	end
end

local function countSolvedNonKillSwitch(): number
	local n = 0
	for _, spec in ipairs(CodingPuzzleData.Terminals) do
		if not spec.isKillSwitch and SOLVED_TERMINALS[spec.id] then
			n += 1
		end
	end
	return n
end

local function getSolvedList(): { string }
	local list: { string } = {}
	for _, spec in ipairs(CodingPuzzleData.Terminals) do
		if SOLVED_TERMINALS[spec.id] then
			table.insert(list, spec.id)
		end
	end
	return list
end

local function getClueList(): { string }
	local list: { string } = {}
	for _, spec in ipairs(CodingPuzzleData.ClueBoards) do
		if DISCOVERED_CLUES[spec.id] then
			table.insert(list, spec.id)
		end
	end
	return list
end

local function computeKillSwitchProgress(): number
	if EXORCISM_COMPLETED then
		return 100
	end
	local nonKillTotal = 0
	for _, spec in ipairs(CodingPuzzleData.Terminals) do
		if not spec.isKillSwitch then
			nonKillTotal += 1
		end
	end
	local solved = countSolvedNonKillSwitch()
	if nonKillTotal <= 0 then
		return 0
	end
	return math.floor((solved / nonKillTotal) * 80 + 0.5)
end

function CodingPuzzleService.buildSnapshot(extras: {
	openTerminalId: string?,
	feedbackTerminalId: string?,
	feedbackOk: boolean?,
	feedbackMessage: string?,
	cooldownRemainingSec: number?,
}?): Types.CodingPuzzleSyncPayload
	return {
		solvedTerminalIds = getSolvedList(),
		discoveredClueIds = getClueList(),
		killSwitchProgress = computeKillSwitchProgress(),
		exorcismCompleted = EXORCISM_COMPLETED,
		totalTerminals = #CodingPuzzleData.Terminals,
		openTerminalId = if extras then extras.openTerminalId else nil,
		feedbackTerminalId = if extras then extras.feedbackTerminalId else nil,
		feedbackOk = if extras then extras.feedbackOk else nil,
		feedbackMessage = if extras then extras.feedbackMessage else nil,
		cooldownRemainingSec = if extras then extras.cooldownRemainingSec else nil,
	}
end

function CodingPuzzleService.init(deps: ServiceDeps)
	DEPS = deps
end

function CodingPuzzleService.resetForNewRound()
	table.clear(SOLVED_TERMINALS)
	table.clear(DISCOVERED_CLUES)
	table.clear(PLAYER_COOLDOWNS)
	EXORCISM_COMPLETED = false

	-- Pitch-black start! Interior room lights stay OFF until their sector coding terminal is solved.
	if
		DEPS.mapControllers
		and DEPS.mapControllers.Lighting
		and typeof(DEPS.mapControllers.Lighting.setAllInteriorRoomsDark) == "function"
	then
		DEPS.mapControllers.Lighting.setAllInteriorRoomsDark()
	end

	-- Re-enable all terminal & clue prompts
	if DEPS.mapControllers and typeof(DEPS.mapControllers.setPromptEnabled) == "function" then
		for _, spec in ipairs(CodingPuzzleData.Terminals) do
			DEPS.mapControllers.setPromptEnabled(spec.id, true)
		end
		for _, clue in ipairs(CodingPuzzleData.ClueBoards) do
			DEPS.mapControllers.setPromptEnabled(clue.id, true)
		end
	end

	emitSync(CodingPuzzleService.buildSnapshot(nil), nil)
end

function CodingPuzzleService.removePlayer(userId: number)
	PLAYER_COOLDOWNS[userId] = nil
end

local function resolveTargetPosition(targetId: string, fallbackPos: Vector3): Vector3
	if DEPS.mapControllers and typeof(DEPS.mapControllers.getInteractiveById) == "function" then
		local part = DEPS.mapControllers.getInteractiveById(targetId)
		if part then
			return part.Position
		end
	end
	return fallbackPos
end

local function checkPlayerNear(player: Player, targetPos: Vector3): boolean
	local pPos = DEPS.playerStateService.getPlayerPosition(player.UserId)
	if not pPos then
		return false
	end
	return (pPos - targetPos).Magnitude <= (Constants.MAX_INTERACT_DISTANCE + 2.0)
end

function CodingPuzzleService.openTerminal(player: Player, terminalId: string): (boolean, string?)
	local pState = DEPS.playerStateService.getState(player.UserId)
	if not pState or pState.status ~= Constants.PlayerStatuses.Alive then
		return false, "PlayerNotAlive"
	end
	local spec = CodingPuzzleData.getTerminal(terminalId)
	if not spec then
		return false, "UnknownTerminal"
	end
	local pos = resolveTargetPosition(spec.id, spec.position)
	if not checkPlayerNear(player, pos) then
		emitCue({
			cueType = Constants.DirectorCueTypes.SystemToast,
			message = "Dekati terminal kode lebih dekat dulu untuk membukanya!",
			durationSec = 2.5,
		}, player)
		return false, "OutOfRange"
	end

	emitSync(
		CodingPuzzleService.buildSnapshot({
			openTerminalId = spec.id,
		}),
		player
	)
	return true, nil
end

function CodingPuzzleService.readClueBoard(player: Player, clueId: string): (boolean, string?)
	local pState = DEPS.playerStateService.getState(player.UserId)
	if not pState or pState.status ~= Constants.PlayerStatuses.Alive then
		return false, "PlayerNotAlive"
	end
	local clue = CodingPuzzleData.getClue(clueId)
	if not clue then
		return false, "UnknownClue"
	end
	local pos = resolveTargetPosition(clue.id, clue.position)
	if not checkPlayerNear(player, pos) then
		return false, "OutOfRange"
	end

	DISCOVERED_CLUES[clue.id] = true
	emitCue({
		cueType = Constants.DirectorCueTypes.SystemToast,
		soundKey = "TapePickup",
		message = string.format("CLUE TERCATAT: %s (Bagikan ke tim!)", clue.displayText),
		durationSec = 5.5,
	}, nil)
	emitSync(CodingPuzzleService.buildSnapshot(nil), nil)
	return true, nil
end

function CodingPuzzleService.handleSubmit(
	player: Player,
	payload: any,
	nowSec: number?
): (boolean, string?)
	if typeof(payload) ~= "table" or typeof(payload.action) ~= "string" then
		return false, "InvalidPayload"
	end

	local clockNow = nowSec or LAST_CLOCK_SEC
	LAST_CLOCK_SEC = clockNow

	if payload.action == "Open" then
		if typeof(payload.terminalId) ~= "string" then
			return false, "InvalidTerminalId"
		end
		return CodingPuzzleService.openTerminal(player, payload.terminalId)
	elseif payload.action == "ReadClue" then
		if typeof(payload.clueId) ~= "string" then
			return false, "InvalidClueId"
		end
		return CodingPuzzleService.readClueBoard(player, payload.clueId)
	elseif payload.action == "Close" then
		return true, nil
	elseif payload.action == "QA_Teleport" and RunService:IsStudio() then
		if typeof(payload.terminalId) ~= "string" then
			return false, "InvalidTarget"
		end
		local targetPos: Vector3? = nil
		local tSpec = CodingPuzzleData.getTerminal(payload.terminalId)
		if tSpec then
			targetPos = resolveTargetPosition(tSpec.id, tSpec.position) + Vector3.new(0, 0.5, 4.5)
		else
			local cSpec = CodingPuzzleData.getClue(payload.terminalId)
			if cSpec then
				targetPos = resolveTargetPosition(cSpec.id, cSpec.position)
					+ Vector3.new(0, -1.5, 4.5)
			elseif payload.terminalId == "EXIT-01" then
				targetPos = Vector3.new(-32, 3.5, 76)
			elseif payload.terminalId == "EXTERIOR_VIEW" then
				targetPos = Vector3.new(-24, 6.0, 82)
			elseif payload.terminalId == "INSPECT_GHOSTS" then
				if
					DEPS.entityAIService
					and typeof(DEPS.entityAIService.banishAll) == "function"
				then
					DEPS.entityAIService.banishAll(600)
				end
				if
					DEPS.mapControllers
					and DEPS.mapControllers.Lighting
					and typeof(DEPS.mapControllers.Lighting.setRoomLight) == "function"
				then
					DEPS.mapControllers.Lighting.setRoomLight(
						Constants.Rooms.F1_WS_WorkingSpace,
						true
					)
				end
				local st = DEPS.playerStateService.getState(player.UserId)
				if st then
					st.status = Constants.PlayerStatuses.Alive
					st.battery = 100
					st.sanity = 100
				end
				local rigMod = script.Parent:FindFirstChild("EntityRigBuilder")
				if rigMod and rigMod:IsA("ModuleScript") then
					local okRig, rigBuilder: any = pcall(require, rigMod)
					if okRig and rigBuilder then
						local p1 = Vector3.new(23.5, 3.35, -36.0)
						local p2 = Vector3.new(31.5, 2.75, -36.0)
						local r1 = rigBuilder.createRig(
							"QA_Showcase_Stalker",
							Constants.Entities.SangPengujiMalam,
							p1
						)
						local r2 = rigBuilder.createRig(
							"QA_Showcase_Manekin",
							Constants.Entities.ManekinPenyiaran,
							p2
						)
						rigBuilder.updateRigPose(
							r1,
							Constants.Entities.SangPengujiMalam,
							p1,
							math.pi,
							"Hunt",
							0.35,
							false
						)
						rigBuilder.updateRigPose(
							r2,
							Constants.Entities.ManekinPenyiaran,
							p2,
							math.pi,
							"WeepingStalk",
							0.35,
							false
						)
					end
				end
				targetPos = Vector3.new(27.5, 3.5, -24.0)
			end
		end
		if targetPos and player.Character then
			local hrp = player.Character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				if payload.terminalId == "EXTERIOR_VIEW" then
					hrp.CFrame = CFrame.lookAt(targetPos, Vector3.new(-8, 22, 10))
				elseif payload.terminalId == "INSPECT_GHOSTS" then
					hrp.CFrame = CFrame.lookAt(targetPos, Vector3.new(27.5, 4.2, -36.0))
				else
					hrp.CFrame = CFrame.new(targetPos)
				end
			end
		end
		return true, nil
	elseif payload.action == "QA_ToggleAI" and RunService:IsStudio() then
		if DEPS.entityAIService then
			if
				typeof(DEPS.entityAIService.isBanished) == "function"
				and DEPS.entityAIService.isBanished()
			then
				DEPS.entityAIService.banishAll(0.01)
				emitCue({
					cueType = Constants.DirectorCueTypes.SystemToast,
					message = "[QA] AI Hantu DIAKTIFKAN kembali!",
					durationSec = 2.5,
				}, player)
			elseif typeof(DEPS.entityAIService.banishAll) == "function" then
				DEPS.entityAIService.banishAll(600)
				emitCue({
					cueType = Constants.DirectorCueTypes.SystemToast,
					message = "[QA] AI Hantu DIBEUKUKAN (Pause) untuk eksplorasi misi!",
					durationSec = 2.5,
				}, player)
			end
		end
		return true, nil
	elseif payload.action == "QA_RefillVitals" and RunService:IsStudio() then
		local st = DEPS.playerStateService.getState(player.UserId)
		if st then
			st.battery = 100
			st.sanity = 100
			st.stamina = 100
			st.status = Constants.PlayerStatuses.Alive
			emitCue({
				cueType = Constants.DirectorCueTypes.SystemToast,
				message = "[QA] Baterai Senter, Stamina & Kewarasan diisi 100%!",
				durationSec = 2.0,
			}, player)
		end
		return true, nil
	elseif payload.action == "QA_TestJumpscare" and RunService:IsStudio() then
		emitCue({
			cueType = Constants.DirectorCueTypes.Jumpscare,
			soundKey = "JumpscareScreech",
			message = "TEST 3D JUMPSCARE // DIA DI DEPANMU!",
			intensity = 1.0,
			durationSec = CodingPuzzleData.JUMPSCARE_DURATION_SEC,
		}, player)
		return true, nil
	elseif payload.action ~= "Submit" then
		return false, "UnknownAction"
	end

	-- Validate Submit
	local pState = DEPS.playerStateService.getState(player.UserId)
	if not pState or pState.status ~= Constants.PlayerStatuses.Alive then
		return false, "PlayerNotAlive"
	end
	if typeof(payload.terminalId) ~= "string" or typeof(payload.answers) ~= "table" then
		return false, "InvalidSubmitPayload"
	end

	local spec = CodingPuzzleData.getTerminal(payload.terminalId)
	if not spec then
		return false, "UnknownTerminal"
	end
	if SOLVED_TERMINALS[spec.id] then
		emitSync(
			CodingPuzzleService.buildSnapshot({
				feedbackTerminalId = spec.id,
				feedbackOk = true,
				feedbackMessage = "Terminal ini sudah aktif!",
			}),
			player
		)
		return true, "AlreadySolved"
	end

	local pos = resolveTargetPosition(spec.id, spec.position)
	if not checkPlayerNear(player, pos) then
		emitCue({
			cueType = Constants.DirectorCueTypes.SystemToast,
			message = "Dekati terminal kode lebih dekat dulu untuk membukanya!",
			durationSec = 2.5,
		}, player)
		return false, "OutOfRange"
	end

	-- Check cooldown after a recent compile error
	local cooldownUntil = PLAYER_COOLDOWNS[player.UserId] or 0
	if clockNow < cooldownUntil then
		local rem = math.ceil((cooldownUntil - clockNow) * 10) / 10
		emitSync(
			CodingPuzzleService.buildSnapshot({
				feedbackTerminalId = spec.id,
				feedbackOk = false,
				feedbackMessage = string.format(
					"SYSTEM LOCKED — tunggu %.1f detik sebelum compile ulang!",
					rem
				),
				cooldownRemainingSec = rem,
			}),
			player
		)
		return false, "OnCooldown"
	end

	-- Check Kill-Switch prerequisite
	if spec.isKillSwitch and countSolvedNonKillSwitch() < spec.minPredecessors then
		local msg = string.format(
			"FRAGMEN KURANG! Selesaikan minimal %d terminal sektor lain dulu (%d/%d).",
			spec.minPredecessors,
			countSolvedNonKillSwitch(),
			spec.minPredecessors
		)
		emitSync(
			CodingPuzzleService.buildSnapshot({
				feedbackTerminalId = spec.id,
				feedbackOk = false,
				feedbackMessage = msg,
			}),
			player
		)
		return false, "InsufficientFragments"
	end

	-- Sanitize answer array (strings only, bounded length)
	local answers: { string } = {}
	for i = 1, #spec.slots do
		local val = (payload.answers :: { any })[i]
		if typeof(val) ~= "string" or #val > 64 then
			answers[i] = ""
		else
			answers[i] = val
		end
	end

	local isCorrect = CodingPuzzleData.validateAnswers(spec.id, answers)

	if not isCorrect then
		-- COMPILE ERROR -> JUMPSCARE + ALARM + SANITY SHOCK + SUMMON ENTITY!
		PLAYER_COOLDOWNS[player.UserId] = clockNow + CodingPuzzleData.COMPILE_ERROR_COOLDOWN_SEC
		if typeof(DEPS.playerStateService.applySanityShock) == "function" then
			DEPS.playerStateService.applySanityShock(
				player.UserId,
				CodingPuzzleData.COMPILE_ERROR_SANITY_PENALTY
			)
		end

		if DEPS.mapControllers and typeof(DEPS.mapControllers.flickerRoomLights) == "function" then
			DEPS.mapControllers.flickerRoomLights(spec.room, 3.5)
		end

		-- Summon Sang Penguji Malam directly to this terminal!
		if DEPS.entityAIService and typeof(DEPS.entityAIService.notifyNoiseSpike) == "function" then
			DEPS.entityAIService.notifyNoiseSpike(
				pos,
				spec.floor,
				CodingPuzzleData.COMPILE_ERROR_NOISE_HEAT
			)
		end

		-- Personal JUMPSCARE for the player who compiled wrong code!
		emitCue({
			cueType = Constants.DirectorCueTypes.Jumpscare,
			soundKey = "JumpscareScreech",
			room = spec.room,
			floor = spec.floor,
			worldPosition = pos,
			message = "COMPILE ERROR // DIA MENDENGARMU!",
			intensity = 1.0,
			durationSec = CodingPuzzleData.JUMPSCARE_DURATION_SEC,
		}, player)

		-- Audible server fault alarm for teammates in the building
		emitCue({
			cueType = Constants.DirectorCueTypes.SoundStinger,
			soundKey = "CompileErrorAlarm",
			room = spec.room,
			floor = spec.floor,
			worldPosition = pos,
			message = string.format(
				"ALARM ERROR di %s! Sang Penguji Malam menuju terminal!",
				spec.title
			),
		}, nil)

		emitSync(
			CodingPuzzleService.buildSnapshot({
				feedbackTerminalId = spec.id,
				feedbackOk = false,
				feedbackMessage = "SYNTAX/LOGIC ERROR! Alarm aktif — entitas terpancing ke sini!",
				cooldownRemainingSec = CodingPuzzleData.COMPILE_ERROR_COOLDOWN_SEC,
			}),
			player
		)
		return false, "CompileError"
	end

	-- COMPILE SUCCESS!
	SOLVED_TERMINALS[spec.id] = true
	if DEPS.mapControllers then
		if typeof(DEPS.mapControllers.setRoomsPower) == "function" then
			DEPS.mapControllers.setRoomsPower(spec.rewardRooms, true)
		end
		if typeof(DEPS.mapControllers.flickerRoomLights) == "function" then
			DEPS.mapControllers.flickerRoomLights(spec.room, 1.2)
		end
		if typeof(DEPS.mapControllers.setPromptEnabled) == "function" then
			DEPS.mapControllers.setPromptEnabled(spec.id, false)
		end
	end

	if spec.isKillSwitch then
		EXORCISM_COMPLETED = true
		if DEPS.entityAIService and typeof(DEPS.entityAIService.banishAll) == "function" then
			DEPS.entityAIService.banishAll(CodingPuzzleData.EXORCISM_BANISH_DURATION_SEC)
		end
		if
			DEPS.objectiveService
			and typeof(DEPS.objectiveService.openExitShutters) == "function"
		then
			DEPS.objectiveService.openExitShutters()
		end
		if DEPS.mapControllers and typeof(DEPS.mapControllers.setFloorPower) == "function" then
			DEPS.mapControllers.setFloorPower(Constants.Floors.F1, true)
		end
		emitCue({
			cueType = Constants.DirectorCueTypes.ExorcismPurge,
			soundKey = "ExorcismPurgeBoom",
			room = spec.room,
			floor = spec.floor,
			worldPosition = pos,
			message = "KILL-SWITCH SUKSES! SANG PENGUJI MALAM DIMUSNAHKAN — GERBANG EVAKUASI TERBUKA!",
			intensity = 1.0,
			durationSec = 4.0,
		}, nil)
	else
		emitCue({
			cueType = Constants.DirectorCueTypes.SystemToast,
			soundKey = "CompileSuccessChime",
			room = spec.room,
			floor = spec.floor,
			worldPosition = pos,
			message = string.format(
				"COMPILE SUKSES [%s]! Lampu sektor menyala & Kill-Switch %d%%!",
				spec.title,
				computeKillSwitchProgress()
			),
			durationSec = 4.5,
		}, nil)
	end

	emitSync(
		CodingPuzzleService.buildSnapshot({
			feedbackTerminalId = spec.id,
			feedbackOk = true,
			feedbackMessage = if spec.isKillSwitch
				then "EXORCISM BERHASIL! Lari ke Gerbang Utama OS sekarang!"
				else "COMPILE SUKSES! Lampu sektor menyala!",
		}),
		nil
	)
	return true, nil
end

function CodingPuzzleService.isExorcismCompleted(): boolean
	return EXORCISM_COMPLETED
end

function CodingPuzzleService.isTerminalSolved(terminalId: string): boolean
	return SOLVED_TERMINALS[terminalId] == true
end

function CodingPuzzleService.isClueDiscovered(clueId: string): boolean
	return DISCOVERED_CLUES[clueId] == true
end

return CodingPuzzleService
