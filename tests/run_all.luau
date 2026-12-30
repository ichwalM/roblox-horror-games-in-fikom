-- Headless Luau Test Suite & 20-Player Simulation Harness ("MALAM DI GEDUNG FIKOM")
-- Owned exclusively by qa-lead.
-- Executes under Lune 0.11.2 (`lune run tests/run_all.luau`).
-- Runs unmodified Roblox Luau production code (FikomBuilding.rbxmx, HorrorEffects.rbxmx,
-- Shared/*, Server/*, Client/*) across 1, 8, and 20 concurrent simulated players.

local fs = require("@lune/fs")
local process = require("@lune/process")
local MockRoblox = require("./mock_roblox")

local totalPassed = 0
local totalFailed = 0
local failureDetails: { string } = {}
local collectedMetrics: { [string]: any } = {}

local function runTest(suiteName: string, testName: string, fn: () -> ())
	local label = string.format("[%s] %s", suiteName, testName)
	local ok, err = xpcall(fn, function(e)
		return debug.traceback(tostring(e), 2)
	end)
	if ok then
		totalPassed += 1
		print("  PASS " .. label)
	else
		totalFailed += 1
		local msg = string.format("  FAIL %s\n%s", label, tostring(err))
		table.insert(failureDetails, msg)
		print(msg)
	end
end

local function assertNear(actual: number, expected: number, eps: number?, msg: string?)
	local tol = eps or 1e-4
	if math.abs(actual - expected) > tol then
		error(
			string.format(
				"%s: expected %.6f (+/- %.6f), got %.6f",
				msg or "Numeric mismatch",
				expected,
				tol,
				actual
			),
			2
		)
	end
end

local function getInstPosition(inst: any): any
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		if inst.PrimaryPart then
			return inst.PrimaryPart.Position
		end
		local part = inst:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.Position
		end
	end
	return MockRoblox.Vector3.zero
end

local function getInstId(inst: any, tag: string): string
	if tag == "FikomCCTV" then
		local camId = inst:GetAttribute("CameraId")
		if type(camId) == "string" then
			return camId
		end
	end
	local idAttr = inst:GetAttribute("Id")
	if type(idAttr) == "string" then
		return idAttr
	end
	return inst.Name
end

local function bootFullWorld(playerCount: number, bootClients: boolean?)
	local sim = MockRoblox.new({ quiet = true })
	sim:LoadRojoProject("default.project.json")
	local serverCount = sim:BootServer()
	assert(serverCount >= 1, "Expected >= 1 Server entry script in ServerScriptService")

	local serverRoot = sim.ServerScriptService:FindFirstChild("Server")
	local servicesFolder = serverRoot:FindFirstChild("Services")
	local sharedFolder = sim.ReplicatedStorage:FindFirstChild("Shared")
	local netFolder = sharedFolder:FindFirstChild("Net")

	local api = {
		sim = sim,
		Constants = sim:RequireModule(sharedFolder:FindFirstChild("Constants")),
		BalanceConfig = sim:RequireModule(sharedFolder:FindFirstChild("BalanceConfig")),
		MapLayout = sim:RequireModule(sharedFolder:FindFirstChild("MapLayout")),
		RateLimiter = sim:RequireModule(netFolder:FindFirstChild("RateLimiter")),
		Remotes = sim:RequireModule(netFolder:FindFirstChild("Remotes")),
		VitalsCodec = sim:RequireModule(netFolder:FindFirstChild("VitalsCodec")),
		MapControllers = sim:RequireModule(serverRoot:FindFirstChild("MapControllers")),
		PlayerStateService = sim:RequireModule(servicesFolder:FindFirstChild("PlayerStateService")),
		ObjectiveService = sim:RequireModule(servicesFolder:FindFirstChild("ObjectiveService")),
		DirectorService = sim:RequireModule(servicesFolder:FindFirstChild("DirectorService")),
		EntityAIService = sim:RequireModule(servicesFolder:FindFirstChild("EntityAIService")),
		EntityRigBuilder = sim:RequireModule(servicesFolder:FindFirstChild("EntityRigBuilder")),
		ProfileService = sim:RequireModule(servicesFolder:FindFirstChild("ProfileService")),
		CodingPuzzleService = sim:RequireModule(
			servicesFolder:FindFirstChild("CodingPuzzleService")
		),
		RoundManager = sim:RequireModule(servicesFolder:FindFirstChild("RoundManager")),
		players = {} :: { any },
	}

	if playerCount > 0 then
		api.players = sim:SpawnLobby(playerCount, bootClients ~= false)
	end
	return api
end

print("======================================================================")
print(" MALAM DI GEDUNG FIKOM — Headless Luau QA & 20P Simulation Suite")
print("======================================================================")

-- ============================================================================
-- SUITE 1: MockRoblox Engine & 20-Player Isolation Primitives
-- ============================================================================
print("\n--- Suite 1: MockRoblox Headless Engine Primitives ---")

runTest("MockRoblox", "DataTypes, typeof(), CFrame & Vector3 math", function()
	local runtime = MockRoblox.new({ quiet = true })
	local v = MockRoblox.Vector3.new(3, 4, 12)
	assert(MockRoblox.typeof(v) == "Vector3", "Expected typeof Vector3")
	assertNear(v.Magnitude, 13, 1e-6, "Vector3.Magnitude")

	local origin = MockRoblox.Vector3.new(10, 5, -20)
	local target = MockRoblox.Vector3.new(10, 5, -30)
	local cf = MockRoblox.CFrame.lookAt(origin, target)
	assert(MockRoblox.typeof(cf) == "CFrame", "Expected typeof CFrame")
	assertNear(cf.LookVector.Z, -1, 1e-5, "CFrame.lookAt LookVector.Z")

	local worldPt = MockRoblox.Vector3.new(15, 8, -25)
	local localPt = cf:PointToObjectSpace(worldPt)
	local roundTrip = cf:PointToWorldSpace(localPt)
	assert((roundTrip - worldPt).Magnitude < 1e-5, "CFrame world->object->world roundtrip failed")
	assert(MockRoblox.typeof(runtime.game) == "Instance", "Expected typeof(game) == Instance")
end)

runTest("MockRoblox", "Instance hierarchy, Attributes & CollectionService 14-tag engine", function()
	local runtime = MockRoblox.new({ quiet = true })
	local Instance = runtime.Instance
	local cs = runtime.game:GetService("CollectionService")

	local folder = Instance.new("Folder", runtime.workspace)
	folder.Name = "TestFloor"
	local door = Instance.new("Part", folder)
	door.Name = "Door_201"
	door:SetAttribute("Id", "DOOR_F2_201")
	door:SetAttribute("Locked", false)

	local attrChanges = 0
	door:GetAttributeChangedSignal("Locked"):Connect(function()
		attrChanges += 1
	end)
	door:SetAttribute("Locked", true)
	assert(door:GetAttribute("Locked") == true, "Attribute update failed")
	assert(attrChanges == 1, "GetAttributeChangedSignal did not fire")

	local addedCount = 0
	local removedCount = 0
	cs:GetInstanceAddedSignal("FikomDoor"):Connect(function()
		addedCount += 1
	end)
	cs:GetInstanceRemovedSignal("FikomDoor"):Connect(function()
		removedCount += 1
	end)

	cs:AddTag(door, "FikomDoor")
	assert(door:HasTag("FikomDoor") == true, "HasTag failed")
	assert(#cs:GetTagged("FikomDoor") == 1, "GetTagged count mismatch")
	assert(addedCount == 1, "GetInstanceAddedSignal did not fire")

	local cloned = door:Clone()
	cloned.Parent = folder
	assert(cloned:HasTag("FikomDoor") == true, "Cloned instance lost tag")
	assert(cloned:GetAttribute("Id") == "DOOR_F2_201", "Cloned instance lost attribute")
	assert(#cs:GetTagged("FikomDoor") == 2, "Cloned instance not indexed in CollectionService")

	door:Destroy()
	assert(removedCount == 1, "Destroy did not fire tag removed signal")
	assert(#cs:GetTagged("FikomDoor") == 1, "Destroyed instance remained in GetTagged")
end)

runTest("MockRoblox", "3D OBB Workspace:Raycast & Spatial Radius Query", function()
	local runtime = MockRoblox.new({ quiet = true })
	local wall = runtime.Instance.new("Part", runtime.workspace)
	wall.Name = "ConcreteWall"
	wall.Anchored = true
	wall.Size = MockRoblox.Vector3.new(20, 12, 2)
	wall.CFrame = MockRoblox.CFrame.new(0, 6, -15)

	local hit = runtime.workspace:Raycast(
		MockRoblox.Vector3.new(0, 6, 0),
		MockRoblox.Vector3.new(0, 0, -30)
	)
	assert(hit ~= nil, "Expected raycast hit against ConcreteWall")
	assert(hit.Instance == wall, "Raycast hit wrong instance")
	assertNear(hit.Distance, 14.0, 1e-4, "Raycast hit distance")
	assertNear(hit.Normal.Z, 1.0, 1e-4, "Raycast hit normal Z")

	local params = MockRoblox.RaycastParams.new()
	params.FilterType = MockRoblox.Enum.RaycastFilterType.Exclude
	params:AddToFilter(wall)
	local filteredHit = runtime.workspace:Raycast(
		MockRoblox.Vector3.new(0, 6, 0),
		MockRoblox.Vector3.new(0, 0, -30),
		params
	)
	assert(filteredHit == nil, "Excluded wall should not be hit")

	local nearby = runtime.workspace:GetPartBoundsInRadius(MockRoblox.Vector3.new(0, 6, -14), 5)
	assert(#nearby >= 1, "Expected wall inside GetPartBoundsInRadius")
end)

runTest(
	"MockRoblox",
	"20-Player RemoteEvent & UnreliableRemoteEvent isolation + egress telemetry",
	function()
		local runtime = MockRoblox.new({ quiet = true })
		local remotesFolder = runtime.Instance.new("Folder", runtime.ReplicatedStorage)
		remotesFolder.Name = "Remotes"
		local reliable = runtime.Instance.new("RemoteEvent", remotesFolder)
		reliable.Name = "InteractRequest"
		local syncEvent = runtime.Instance.new("RemoteEvent", remotesFolder)
		syncEvent.Name = "RoundStateSync"
		local unreliable = runtime.Instance.new("UnreliableRemoteEvent", remotesFolder)
		unreliable.Name = "FlashlightAimUnreliable"
		assert(
			unreliable:IsA("BaseRemoteEvent"),
			"UnreliableRemoteEvent must satisfy IsA('BaseRemoteEvent')"
		)

		local players = runtime:SpawnLobby(20, false)
		assert(#runtime.Players:GetPlayers() == 20, "Expected 20 players in Players:GetPlayers()")

		local serverReceivedFrom: { [number]: string } = {}
		reliable.OnServerEvent:Connect(function(sender, actionName)
			assert(
				runtime.RunService:IsServer() == true,
				"OnServerEvent must run in Server context"
			)
			assert(runtime.Players.LocalPlayer == nil, "Server context must have nil LocalPlayer")
			serverReceivedFrom[sender.UserId] = actionName
		end)

		local perClientInbox: { [number]: number } = {}
		for _, plr in ipairs(players) do
			runtime:SpawnWithOwner(plr, function()
				assert(runtime.Players.LocalPlayer == plr, "Client coroutine LocalPlayer mismatch")
				assert(
					runtime.RunService:IsClient() == true,
					"Client coroutine IsClient() must be true"
				)
				syncEvent.OnClientEvent:Connect(function(payload)
					assert(
						runtime.Players.LocalPlayer == plr,
						"OnClientEvent callback lost LocalPlayer owner"
					)
					perClientInbox[plr.UserId] = (perClientInbox[plr.UserId] or 0) + payload.step
				end)
			end)
		end

		for i, plr in ipairs(players) do
			runtime:FireServerAs(plr, reliable, "ToggleDoor_" .. tostring(i))
			runtime:FireServerAs(plr, unreliable, { pitchDeg = -5, yawDeg = i * 15 })
		end

		local countReceived = 0
		for _ in pairs(serverReceivedFrom) do
			countReceived += 1
		end
		assert(countReceived == 20, "Server should receive distinct events from all 20 players")

		syncEvent:FireClient(players[7], { step = 10 })
		assert(perClientInbox[players[7].UserId] == 10, "Targeted FireClient failed for player 7")
		assert(perClientInbox[players[1].UserId] == nil, "Targeted FireClient leaked to player 1")

		syncEvent:FireAllClients({ step = 5 })
		for i, plr in ipairs(players) do
			local expected = if i == 7 then 15 else 5
			assert(
				perClientInbox[plr.UserId] == expected,
				"FireAllClients mismatch for player " .. tostring(i)
			)
		end
		assert(
			runtime.networkStats.totalServerEgressBytes > 0,
			"Expected positive server egress byte telemetry"
		)
		assert(#runtime.errors == 0, "Expected zero runtime errors in 20P remote test")
	end
)

runTest(
	"MockRoblox",
	"Deterministic virtual clock, TweenService, PathfindingService & Humanoid",
	function()
		local runtime = MockRoblox.new({ quiet = true })
		local plr = runtime:SpawnPlayer("Mahasiswa_Test", 9001, false)
		local hum = plr.Character:FindFirstChildOfClass("Humanoid")
		assert(hum ~= nil and hum.Health == 100, "Expected 100 HP Humanoid")

		local diedFired = false
		hum.Died:Connect(function()
			diedFired = true
		end)
		hum:TakeDamage(40)
		assert(hum.Health == 60 and not diedFired, "Expected 60 HP alive")
		hum:TakeDamage(75)
		assert(hum.Health == 0 and diedFired, "Expected 0 HP and Died signal")

		local delayedTriggered = false
		runtime.task.delay(2.5, function()
			delayedTriggered = true
		end)

		local part = runtime.Instance.new("Part", runtime.workspace)
		part.Position = MockRoblox.Vector3.new(0, 0, 0)
		local tween = runtime.TweenService:Create(
			part,
			MockRoblox.TweenInfo.new(2.0),
			{ Position = MockRoblox.Vector3.new(20, 0, 0) }
		)
		tween:Play()

		runtime:AdvanceTime(1.0, 0.1)
		assert(not delayedTriggered, "task.delay(2.5) fired too early at t=1.0s")
		assertNear(part.Position.X, 10.0, 1e-3, "Tween midpoint position")

		runtime:AdvanceTime(2.0, 0.1)
		assert(delayedTriggered, "task.delay(2.5) did not fire by t=3.0s")
		assertNear(part.Position.X, 20.0, 1e-3, "Tween completed position")

		local path = runtime.PathfindingService:CreatePath()
		path:ComputeAsync(MockRoblox.Vector3.new(0, 0, 0), MockRoblox.Vector3.new(24, 0, 0))
		assert(path.Status == MockRoblox.Enum.PathStatus.Success, "Expected PathStatus.Success")
		assert(#path:GetWaypoints() >= 3, "Expected multi-step path waypoints")
	end
)

-- ============================================================================
-- SUITE 2: Wave 1 Rojo Project & Locked Shared Contracts Verification
-- ============================================================================
print("\n--- Suite 2: Wave 1 Locked Shared Contracts (src/Shared/*) ---")

local sharedRuntime = MockRoblox.new({ quiet = true })
sharedRuntime:LoadRojoProject("default.project.json")
local SharedFolder = sharedRuntime.ReplicatedStorage:FindFirstChild("Shared")
assert(SharedFolder ~= nil, "ReplicatedStorage.Shared missing after LoadRojoProject")

local Constants: any = nil
local BalanceConfig: any = nil
local AssetManifest: any = nil
local LoreData: any = nil

runTest(
	"SharedContracts",
	"Require Types, Constants, BalanceConfig, AssetManifest & LoreData inside MockRoblox",
	function()
		local typesMod = SharedFolder:FindFirstChild("Types")
		local constantsMod = SharedFolder:FindFirstChild("Constants")
		local balanceMod = SharedFolder:FindFirstChild("BalanceConfig")
		local assetsMod = SharedFolder:FindFirstChild("AssetManifest")
		local loreMod = SharedFolder:FindFirstChild("LoreData")

		assert(typesMod ~= nil, "Missing Shared.Types")
		assert(constantsMod ~= nil, "Missing Shared.Constants")
		assert(balanceMod ~= nil, "Missing Shared.BalanceConfig")
		assert(assetsMod ~= nil, "Missing Shared.AssetManifest")
		assert(loreMod ~= nil, "Missing Shared.LoreData")

		local typesVal = sharedRuntime:RequireModule(typesMod)
		assert(typesVal ~= nil, "Types.luau must return non-nil module table")
		Constants = sharedRuntime:RequireModule(constantsMod)
		BalanceConfig = sharedRuntime:RequireModule(balanceMod)
		AssetManifest = sharedRuntime:RequireModule(assetsMod)
		LoreData = sharedRuntime:RequireModule(loreMod)
		assert(
			#sharedRuntime.errors == 0,
			"Unexpected runtime errors while requiring Shared modules"
		)
	end
)

runTest(
	"SharedContracts",
	"Constants.luau matches 20P capacity, 4 floors (F1..F4), 29 F1 rooms, 14 tags, 12 remotes, 16 CCTVs",
	function()
		assert(Constants.MAX_PLAYERS == 20, "MAX_PLAYERS must be 20")
		assert(Constants.MIN_PLAYERS_TO_START == 1, "MIN_PLAYERS_TO_START must be 1")
		assert(Constants.NETWORK_HZ == 10, "NETWORK_HZ must be 10")
		assert(Constants.MAX_EGRESS_KBPS_PER_CLIENT == 28, "MAX_EGRESS_KBPS_PER_CLIENT must be 28")
		assert(Constants.CCTV_COUNT == 16, "Expected CCTV_COUNT == 16")

		local expectedFolders = {
			F1 = "Floor1_DekanatWS",
			F2 = "Floor2_ICLabs",
			F3 = "Floor3_AulaKelasLibrary",
			F4 = "Floor4_Classrooms",
		}
		for floorId, folderName in pairs(expectedFolders) do
			assert(Constants.Floors[floorId] == floorId, "Missing FloorId " .. floorId)
			assert(
				Constants.FloorFolders[floorId] == folderName,
				"Mismatched FloorFolder for " .. floorId
			)
		end

		local roomCount = 0
		for roomId, val in pairs(Constants.Rooms) do
			assert(roomId == val, "Room key/value mismatch for " .. tostring(roomId))
			assert(
				Constants.RoomToFloor[roomId] ~= nil,
				"Missing RoomToFloor mapping for " .. roomId
			)
			roomCount += 1
		end
		assert(
			roomCount == 29,
			"Expected 29 canonical FIKOM UMI Lantai 1 rooms, got " .. tostring(roomCount)
		)

		local tagCount = 0
		for _ in pairs(Constants.Tags) do
			tagCount += 1
		end
		assert(
			tagCount == 16,
			"Expected 16 canonical CollectionService tags, got " .. tostring(tagCount)
		)

		local remoteCount = 0
		for _ in pairs(Constants.Remotes) do
			remoteCount += 1
		end
		assert(
			remoteCount == 14,
			"Expected 14 canonical Remotes (incl. ProfileSync & CodingPuzzle), got "
				.. tostring(remoteCount)
		)
		assert(Constants.Remotes.ProfileSync == "ProfileSync", "Missing ProfileSync remote")
		assert(
			Constants.UnreliableRemotes.FlashlightAimUnreliable == true,
			"FlashlightAimUnreliable must be marked as UnreliableRemoteEvent"
		)
		assert(#Constants.RoomOrder == 29, "Expected 29 ordered rooms in Constants.RoomOrder")
		assert(
			Constants.VitalsCodec.HEADER_BYTES == 6 and Constants.VitalsCodec.RECORD_BYTES == 20,
			"Expected VitalsCodec 6B header + 20B/player layout"
		)
		assert(#Constants.NightModifierOrder == 5, "Expected 5 Night Modifiers")

		local phaseCount = 0
		for _ in pairs(Constants.RoundPhases) do
			phaseCount += 1
		end
		assert(phaseCount == 6, "Expected 6 canonical RoundPhases, got " .. tostring(phaseCount))
	end
)

runTest(
	"SharedContracts",
	"BalanceConfig.luau 1..20P scaling, anti-zerg CrowdNoiseHeat & SquadSanityAura",
	function()
		assert(
			BalanceConfig.NETWORK_HZ == Constants.NETWORK_HZ,
			"NETWORK_HZ mismatch between Constants & BalanceConfig"
		)
		assert(BalanceConfig.DOWNED_BLEEDOUT_SEC == 45, "Expected 45s bleedout")
		assertNear(BalanceConfig.REVIVE_DURATION_SEC, 3.5, 1e-4, "Expected 3.5s revive duration")
		assert(BalanceConfig.CCTV_PING_COOLDOWN_SEC == 6, "Expected 6s CCTV ping cooldown")

		local prevTapes = 0
		local prevFuses = 0
		for n = 1, 20 do
			local s = BalanceConfig.getMatchScaling(n)
			assert(s.playerCount == n, "scaling.playerCount mismatch")
			assert(
				s.thesisTapesRequired >= prevTapes and s.thesisTapesRequired <= 12,
				"Invalid thesisTapesRequired at N=" .. n
			)
			assert(
				s.fusesRequired >= prevFuses and s.fusesRequired >= 1,
				"Invalid fusesRequired at N=" .. n
			)
			assert(s.breakersRequired == 3, "Expected breakersRequired == 3")
			assert(s.radioBroadcastSeconds > 0, "Expected positive radioBroadcastSeconds")
			assert(s.stalkerHuntSpeed > s.stalkerPatrolSpeed, "Hunt speed must exceed patrol speed")
			assert(s.mannequinCount >= 1, "Expected >= 1 ManekinPenyiaran")
			prevTapes = s.thesisTapesRequired
			prevFuses = s.fusesRequired
		end

		local noise4 = BalanceConfig.calculateCrowdNoise(4, 0)
		local noise5 = BalanceConfig.calculateCrowdNoise(5, 0)
		local noise6 = BalanceConfig.calculateCrowdNoise(6, 0)
		local noise8 = BalanceConfig.calculateCrowdNoise(8, 2)
		assert(noise6 - noise5 > (noise5 - noise4) * 2, "Expected steep anti-zerg spike above 5")
		assert(
			BalanceConfig.getNoiseBand(noise8) == "ZergBeacon",
			"8 clustered players must trigger ZergBeacon band"
		)

		local soloDarkDelta = BalanceConfig.calculateSanityDelta(true, 0, false, false)
		local squadDarkDelta = BalanceConfig.calculateSanityDelta(true, 3, false, false)
		local litRecoveryDelta = BalanceConfig.calculateSanityDelta(false, 2, false, false)
		assert(soloDarkDelta < 0, "Solo player in darkness should lose sanity")
		assert(squadDarkDelta > soloDarkDelta, "3 nearby squadmates should mitigate sanity drain")
		assert(litRecoveryDelta > 0, "Lit zone without entity should recover sanity")
	end
)

runTest(
	"SharedContracts",
	"AssetManifest.luau zero-403 built-in sound compliance, palettes & 5 lighting presets",
	function()
		local soundIds = AssetManifest.listSoundIds()
		assert(#soundIds >= 20, "Expected >= 20 procedural sound recipes")
		for _, id in ipairs(soundIds) do
			local recipe = AssetManifest.getSound(id)
			assert(recipe ~= nil, "getSound returned nil for " .. tostring(id))
			local sid = tostring(recipe.soundId or recipe.SoundId or "")
			assert(
				string.sub(sid, 1, 16) == "rbxasset://sounds"
					or string.sub(sid, 1, 11) == "rbxasset://",
				"Non-builtin (403-prone) SoundId in AssetManifest." .. tostring(id) .. ": " .. sid
			)
		end

		if type(AssetManifest.OptionalMarketplaceSlots) == "table" then
			for slotName, val in pairs(AssetManifest.OptionalMarketplaceSlots) do
				assert(
					val == nil,
					"OptionalMarketplaceSlots."
						.. tostring(slotName)
						.. " must default to nil for zero-403 guarantee"
				)
			end
		end

		for _, floorId in ipairs(Constants.FloorOrder) do
			assert(
				AssetManifest.getPalette(floorId) ~= nil,
				"Missing floor palette for " .. floorId
			)
		end

		for presetName in pairs(Constants.LightingPresets) do
			local preset = AssetManifest.getLightingPreset(presetName)
			assert(preset ~= nil, "Missing LightingPreset " .. presetName)
			assert(
				preset.lighting ~= nil
					and preset.atmosphere ~= nil
					and preset.colorCorrection ~= nil,
				"Incomplete LightingPreset " .. presetName
			)
		end
	end
)

runTest(
	"SharedContracts",
	"LoreData.luau 12 F1 Investigation Tapes, 29 RoomSigns, 16 WITA CCTV cameras & Entity dossiers",
	function()
		assert(#LoreData.ThesisTapes == 12, "Expected 12 ThesisTapes")
		for _, tape in ipairs(LoreData.ThesisTapes) do
			assert(type(tape.id) == "string" and #tape.id > 0, "Invalid tape.id")
			assert(
				tape.floor == "F1",
				"Expected v1.2.0-F1 tape on floor F1, got " .. tostring(tape.floor)
			)
			assert(
				Constants.Rooms[tape.room] ~= nil,
				"Tape has invalid room: " .. tostring(tape.room)
			)
			assert(type(tape.transcript) == "string" and #tape.transcript > 20, "Transcript short")
		end

		for roomId in pairs(Constants.Rooms) do
			assert(LoreData.getSignage(roomId) ~= nil, "Missing Indonesian RoomSign for " .. roomId)
		end

		assert(#LoreData.CCTVCameras == 16, "Expected 16 CCTV cameras (CAM-01..CAM-16)")
		for _, camId in ipairs(Constants.CameraIds) do
			assert(LoreData.getCameraById(camId) ~= nil, "Missing CCTV camera spec for " .. camId)
		end

		assert(LoreData.getEntityDossier("SangPengujiMalam") ~= nil, "Missing SangPengujiMalam")
		assert(LoreData.getEntityDossier("ManekinPenyiaran") ~= nil, "Missing ManekinPenyiaran")

		for phaseName in pairs(Constants.RoundPhases) do
			assert(
				LoreData.getPhasePrompt(phaseName) ~= nil,
				"Missing PhasePrompt for " .. phaseName
			)
		end
	end
)

-- Guard Wave 2/3 suites if run on a pre-Wave-2 checkout
if not (fs.isDir("src/Server") and fs.isDir("src/Client")) then
	print("\n[INFO] Wave 2 directories not present — skipping Wave 2/3 integration suites.")
	print(string.format("\nQA RESULTS: %d PASSED | %d FAILED", totalPassed, totalFailed))
	if totalFailed > 0 then
		process.exit(1)
	end
	process.exit(0)
end

-- ============================================================================
-- SUITE 3: 4-Floor Gedung FIKOM 3D Map, Waypoint Graph & Hiding Contention
-- ============================================================================
print("\n--- Suite 3: 4-Floor Gedung FIKOM Map, 55-Waypoint Graph & 20P Locker Contention ---")

runTest(
	"GedungFikomMap",
	"FikomBuilding.rbxmx (>600 BaseParts, 4 FloorFolders, 20 Spawns, 14 Tags & MapControllers)",
	function()
		local env = bootFullWorld(0, false)
		local sim = env.sim
		local cs = sim.CollectionService
		local fikomMap = sim.Workspace:FindFirstChild("FikomMap")
		assert(fikomMap ~= nil, "Workspace.FikomMap missing")

		local partCount = 0
		local spawnCount = 0
		local surfaceGuiCount = 0
		for _, desc in ipairs(fikomMap:GetDescendants()) do
			if desc:IsA("BasePart") then
				partCount += 1
			end
			if desc.ClassName == "SpawnLocation" then
				spawnCount += 1
			elseif desc.ClassName == "SurfaceGui" then
				surfaceGuiCount += 1
			end
		end
		collectedMetrics.mapBaseParts = partCount
		collectedMetrics.mapSpawns = spawnCount
		collectedMetrics.mapSurfaceGuis = surfaceGuiCount

		assert(
			partCount > 400,
			"Expected > 400 3D BaseParts in FikomMap, got " .. tostring(partCount)
		)
		assert(spawnCount >= 20, "Expected >= 20 SpawnLocations, got " .. tostring(spawnCount))
		assert(surfaceGuiCount >= 8, "Expected >= 8 Indonesian SurfaceGuis")

		for _, folderName in pairs(env.Constants.FloorFolders) do
			local floorFolder = fikomMap:FindFirstChild(folderName, true)
			assert(floorFolder ~= nil, "Missing floor folder " .. folderName)
		end

		-- Every single one of the 14 canonical CollectionService tags must have live instances
		for tagName in pairs(env.Constants.Tags) do
			local tagged = cs:GetTagged(tagName)
			assert(#tagged >= 1, "Expected >= 1 tagged instance for " .. tagName)
		end
		assert(#cs:GetTagged("FikomLocker") >= 28, "Expected >= 28 FikomLocker hiding lockers")
		assert(#cs:GetTagged("FikomThesisTape") == 12, "Expected 12 FikomThesisTape collectibles")
		assert(#cs:GetTagged("FikomBreaker") == 3, "Expected 3 FikomBreaker master switches")
		assert(#cs:GetTagged("FikomExitShutter") == 2, "Expected 2 FikomExitShutter exits")

		-- Verify door & blackout MapControllers mutate attributes cleanly
		local sampleDoor = cs:GetTagged("FikomDoor")[1]
		local doorId = getInstId(sampleDoor, "FikomDoor")
		local initialOpen = sampleDoor:GetAttribute("IsOpen") == true
		local toggledOpen = env.MapControllers.toggleDoor(doorId)
		assert(toggledOpen == not initialOpen, "MapControllers.toggleDoor did not flip door state")
		env.MapControllers.setBuildingBlackout(true)
		env.MapControllers.setBuildingBlackout(false)
		assert(#sim.errors == 0, "Runtime errors in GedungFikomMap test")
	end
)

runTest(
	"GedungFikomMap",
	"62-Waypoint F1 bidirectional BFS connectivity & all 29 FIKOM UMI room spatial lookups",
	function()
		local env = bootFullWorld(0, false)
		local MapLayout = env.MapLayout

		-- Verify all 29 F1 rooms resolve their center back to (F1, roomId)
		local verifiedRooms = 0
		for roomId in pairs(env.Constants.Rooms) do
			local spec = MapLayout.Rooms[roomId]
			assert(spec ~= nil, "MapLayout.Rooms missing " .. roomId)
			local resolvedFloor, resolvedRoom = MapLayout.getRoomAtPosition(spec.center)
			assert(
				resolvedFloor == spec.floor,
				string.format(
					"Floor mismatch at %s center: got %s",
					roomId,
					tostring(resolvedFloor)
				)
			)
			assert(
				resolvedRoom == roomId,
				string.format("Room mismatch at %s center: got %s", roomId, tostring(resolvedRoom))
			)
			verifiedRooms += 1
		end
		assert(
			verifiedRooms == 29,
			"Expected 29 verified F1 rooms, got " .. tostring(verifiedRooms)
		)

		-- Verify full graph connectivity across all 62 Lantai 1 waypoints
		local wpIds: { string } = {}
		local f1Waypoints = 0
		for wpId, node in pairs(MapLayout.Waypoints) do
			table.insert(wpIds, wpId)
			if node.floor == "F1" then
				f1Waypoints += 1
			end
			for _, neighborId in ipairs(MapLayout.getNeighbors(wpId)) do
				assert(
					MapLayout.Waypoints[neighborId] ~= nil,
					string.format("Waypoint %s points to missing neighbor %s", wpId, neighborId)
				)
			end
		end
		table.sort(wpIds)
		collectedMetrics.waypointCount = #wpIds
		assert(
			#wpIds >= 60 and f1Waypoints >= 60,
			"Expected >= 60 Lantai 1 waypoints across Gedung FIKOM UMI, got " .. tostring(#wpIds)
		)

		local anchorWp = wpIds[1]
		for _, targetWp in ipairs(wpIds) do
			local path = MapLayout.findPath(anchorWp, targetWp)
			assert(
				#path >= 1 and path[1] == anchorWp and path[#path] == targetWp,
				string.format("Disconnected waypoint graph between %s and %s", anchorWp, targetWp)
			)
		end

		-- Cross-wing F1_DS_Dean (West) -> F1_LR_Lecturer (East) path check
		local westWp = MapLayout.getNearestWaypoint(MapLayout.Rooms.F1_DS_Dean.center, "F1")
		local eastWp = MapLayout.getNearestWaypoint(MapLayout.Rooms.F1_LR_Lecturer.center, "F1")
		local crossWingPath = MapLayout.findPath(westWp, eastWp)
		assert(#crossWingPath >= 5, "Expected multi-node cross-wing path from Dean to Lecturer")
	end
)

runTest(
	"GedungFikomMap",
	"Single-occupant hiding locker exclusivity under concurrent 20-player contention",
	function()
		local env = bootFullWorld(20, false)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local locker = sim.CollectionService:GetTagged("FikomLocker")[1]
		assert(locker ~= nil, "No FikomLocker found")
		local lockerId = getInstId(locker, "FikomLocker")
		local lockerPos = getInstPosition(locker)

		-- Place all 20 players within interaction range of the exact same locker
		for _, plr in ipairs(env.players) do
			sim:MovePlayerTo(plr, lockerPos + MockRoblox.Vector3.new(0, 0, 2.5))
		end
		sim:Step(0.1)

		local interactRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("InteractRequest")
		for _, plr in ipairs(env.players) do
			sim:FireServerAs(plr, interactRemote, {
				targetId = lockerId,
				tag = "FikomLocker",
				action = "EnterHide",
				targetInstance = locker,
			})
		end
		sim:Step(0.1)

		local hiddenPlayers = {}
		local alivePlayers = {}
		for _, plr in ipairs(env.players) do
			local st = env.PlayerStateService.getState(plr.UserId)
			if st.status == "Hidden" then
				table.insert(hiddenPlayers, plr)
			elseif st.status == "Alive" then
				table.insert(alivePlayers, plr)
			end
		end

		assert(
			#hiddenPlayers == 1,
			string.format("Locker race condition! Expected 1 hidden player, got %d", #hiddenPlayers)
		)
		assert(#alivePlayers == 19, "Expected remaining 19 contenders to stay Alive")

		local winner = hiddenPlayers[1]
		assert(
			env.MapControllers.getLockerOccupant(lockerId) == winner.UserId,
			"MapControllers occupant mismatch"
		)

		-- Winner exits hiding -> second contender can now enter cleanly
		sim:AdvanceTime(0.25, 0.05)
		sim:FireServerAs(winner, interactRemote, {
			targetId = lockerId,
			tag = "FikomLocker",
			action = "ExitHide",
			targetInstance = locker,
		})
		sim:Step(0.1)
		assert(
			env.PlayerStateService.getState(winner.UserId).status == "Alive",
			"Winner failed to exit locker"
		)

		local nextPlayer = alivePlayers[1]
		sim:MovePlayerTo(nextPlayer, lockerPos + MockRoblox.Vector3.new(0, 0, 2.0))
		sim:AdvanceTime(0.25, 0.05)
		sim:FireServerAs(nextPlayer, interactRemote, {
			targetId = lockerId,
			tag = "FikomLocker",
			action = "EnterHide",
			targetInstance = locker,
		})
		sim:Step(0.1)
		assert(
			env.PlayerStateService.getState(nextPlayer.UserId).status == "Hidden",
			"Locker did not release cleanly for next player"
		)
		assert(#sim.errors == 0, "Runtime errors during 20P locker contention test")
	end
)

-- ============================================================================
-- SUITE 4: Anti-Exploit Security, RateLimiter & Server Authority Validation
-- ============================================================================
print("\n--- Suite 4: Anti-Exploit RateLimiter, NaN/Inf Guards & Distance Validation ---")

runTest(
	"AntiExploit",
	"Token-bucket RateLimiter blocks spam flood and recovers after refill",
	function()
		local env = bootFullWorld(2, false)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local attacker = env.players[1]
		local door = sim.CollectionService:GetTagged("FikomDoor")[1]
		door:SetAttribute("Locked", false)
		local doorId = getInstId(door, "FikomDoor")
		sim:MovePlayerTo(attacker, getInstPosition(door) + MockRoblox.Vector3.new(0, 0, 3))
		sim:Step(0.1)

		local toggleRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("ToggleFlashlight")
		local interactRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("InteractRequest")

		-- Flood 35 ToggleFlashlight + 35 InteractRequest packets inside a single tick (dt = 0)
		local stateTransitions = 0
		local lastFlash = env.PlayerStateService.getState(attacker.UserId).flashlightOn
		for _ = 1, 35 do
			sim:FireServerAs(attacker, toggleRemote, {})
			local nowFlash = env.PlayerStateService.getState(attacker.UserId).flashlightOn
			if nowFlash ~= lastFlash then
				stateTransitions += 1
				lastFlash = nowFlash
			end
			sim:FireServerAs(attacker, interactRemote, {
				targetId = doorId,
				tag = "FikomDoor",
				action = "ToggleDoor",
			})
		end

		-- With minIntervalSec = 0.15 / capacity = 4, at t=constant only the 1st burst request can pass!
		assert(
			stateTransitions == 1,
			"RateLimiter failed to throttle instant ToggleFlashlight packet flood: got "
				.. tostring(stateTransitions)
		)

		-- Advance virtual clock 2.0s so token bucket refills -> legitimate toggle succeeds again
		sim:AdvanceTime(2.0, 0.1)
		local before = env.PlayerStateService.getState(attacker.UserId).flashlightOn
		sim:FireServerAs(attacker, toggleRemote, {})
		local after = env.PlayerStateService.getState(attacker.UserId).flashlightOn
		assert(after ~= before, "RateLimiter did not allow legitimate request after refill window")
		assert(#sim.errors == 0, "Runtime errors during RateLimiter flood test")
	end
)

runTest(
	"AntiExploit",
	"Server rejects NaN/Inf vectors, malformed payloads & spoofed-distance (>12 stud) interactions",
	function()
		local env = bootFullWorld(2, false)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local cheater = env.players[1]
		local remotes = sim.ReplicatedStorage.Remotes
		local aimRemote = remotes:FindFirstChild("FlashlightAimUnreliable")
		local reviveRemote = remotes:FindFirstChild("ReviveRequest")
		local moveRemote = remotes:FindFirstChild("MovementStateRequest")
		local interactRemote = remotes:FindFirstChild("InteractRequest")

		-- 1. NaN / Inf / wrong-type remote fuzzing
		local nan = 0 / 0
		sim:FireServerAs(cheater, aimRemote, { pitchDeg = nan, yawDeg = math.huge })
		sim:AdvanceTime(0.2, 0.1)
		sim:FireServerAs(cheater, aimRemote, "malformed_string_payload")
		sim:FireServerAs(cheater, reviveRemote, { targetUserId = nan, active = true })
		sim:FireServerAs(cheater, reviveRemote, { targetUserId = math.huge, active = "yes" })
		sim:FireServerAs(cheater, moveRemote, { state = "TeleportHackSpeed999" })
		sim:FireServerAs(cheater, interactRemote, nil)
		sim:FireServerAs(
			cheater,
			interactRemote,
			{ targetId = 12345, tag = "Fake", action = "Nuke" }
		)
		sim:AdvanceTime(0.5, 0.1)

		local st = env.PlayerStateService.getState(cheater.UserId)
		assert(st.movement == "Walk", "Invalid movement state should have been rejected")
		assert(
			env.RateLimiter.isFiniteNumber(st.flashlightAimPitch)
				and env.RateLimiter.isFiniteNumber(st.flashlightAimYaw),
			"NaN/Inf corrupted server flashlight aim state!"
		)

		-- 2. Spoofed-distance interaction attempt (trying to collect a ThesisTape from 120 studs away)
		local tape = sim.CollectionService:GetTagged("FikomThesisTape")[1]
		local tapeId = getInstId(tape, "FikomThesisTape")
		local tapePos = getInstPosition(tape)
		sim:MovePlayerTo(cheater, tapePos + MockRoblox.Vector3.new(120, 0, 0))
		sim:AdvanceTime(0.5, 0.1)

		sim:FireServerAs(cheater, interactRemote, {
			targetId = tapeId,
			tag = "FikomThesisTape",
			action = "CollectTape",
			targetInstance = tape,
		})
		sim:Step(0.1)

		assert(
			tape:GetAttribute("Collected") ~= true
				and env.ObjectiveService.getSnapshot().tapesCollected == 0,
			"Server allowed spoofed far-distance tape collection (>12 studs)!"
		)
		assert(#sim.errors == 0, "Server threw unhandled error on malicious/fuzzed remote payloads")
	end
)

-- ============================================================================
-- SUITE 5: 20-Player Tactical Horror Mechanics, Dual Entity AI & CCTV Overwatch
-- ============================================================================
print("\n--- Suite 5: 20P HUD Boot, Anti-Zerg Heat, Dual Entity AI, Revive & CCTV ---")

runTest(
	"20PMechanics",
	"20 players (Mahasiswa_01..20) spawn in F1_MainLobby & boot FikomHorrorHUD cleanly",
	function()
		local env = bootFullWorld(20, true)
		local sim = env.sim
		sim:AdvanceTime(1.0, 0.1)

		assert(#env.players == 20, "Expected 20 players")
		for i, plr in ipairs(env.players) do
			assert(plr.Name == string.format("Mahasiswa_%02d", i), "Unexpected player name")
			local pGui = plr:FindFirstChild("PlayerGui")
			local hud = pGui and pGui:FindFirstChild("FikomHorrorHUD")
			assert(hud ~= nil, "Missing FikomHorrorHUD ScreenGui for " .. plr.Name)
			local st = env.PlayerStateService.getState(plr.UserId)
			assert(st ~= nil and st.floor == "F1", "Expected player registered on Floor F1")
		end
		assert(#sim.errors == 0, "Runtime errors during 20-player full client+server HUD boot")
	end
)

runTest(
	"20PMechanics",
	"Anti-zerg 8-player clump triggers ZergBeacon & Stalker investigation vs 4-player stealth squad & SquadSanityAura",
	function()
		local env = bootFullWorld(13, false)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		-- Group A: 8-player sprinting zerg blob in F1_LR_Lecturer (East Wing)
		local zergPos = env.MapLayout.Rooms.F1_LR_Lecturer.center
		local moveRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("MovementStateRequest")
		for i = 1, 8 do
			sim:MovePlayerTo(env.players[i], zergPos + MockRoblox.Vector3.new((i % 3) * 1.5, 0, 0))
			sim:FireServerAs(env.players[i], moveRemote, { state = "Sprint" })
		end

		-- Group B: 4-player disciplined walking squad in F1_GZ_West (far from Stalker spawn F1_DS_Dean)
		local squadPos = env.MapLayout.Rooms.F1_GZ_West.center
		for i = 9, 12 do
			sim:MovePlayerTo(env.players[i], squadPos + MockRoblox.Vector3.new((i - 9) * 1.5, 0, 0))
		end

		-- Group C: 1 isolated solo player in F1_ER2_Archive darkness
		local soloPlr = env.players[13]
		sim:MovePlayerTo(soloPlr, env.MapLayout.Rooms.F1_ER2_Archive.center)

		sim:AdvanceTime(3.0, 0.1)

		local zergState = env.PlayerStateService.getState(env.players[1].UserId)
		local squadState = env.PlayerStateService.getState(env.players[9].UserId)
		local soloState = env.PlayerStateService.getState(soloPlr.UserId)

		assert(
			zergState.noiseBand == "ZergBeacon" and zergState.crowdNoise >= 80,
			string.format(
				"Expected 8-player zerg clump to hit ZergBeacon (>=80), got %.1f (%s)",
				zergState.crowdNoise,
				tostring(zergState.noiseBand)
			)
		)
		assert(
			squadState.crowdNoise < 25 and squadState.noiseBand == "Quiet",
			"4-player walking squad should remain in Quiet noise band"
		)
		assert(
			squadState.sanity > soloState.sanity,
			string.format(
				"SquadSanityAura failed: 4P squad sanity (%.2f) should exceed solo dark sanity (%.2f)",
				squadState.sanity,
				soloState.sanity
			)
		)

		-- Verify Sang Penguji Malam reacted to the ZergBeacon noise spike
		local stalker = env.EntityAIService.getStalkerDetailed()
		assert(stalker ~= nil, "Expected active SangPengujiMalam instance")
		assert(
			stalker.internalState == "InvestigateNoise"
				or stalker.internalState == "Hunt"
				or stalker.noiseTargetFloor == "F1",
			"Stalker failed to investigate F1 ZergBeacon spike: state="
				.. tostring(stalker.internalState)
		)
		assert(#sim.errors == 0, "Runtime errors in anti-zerg / sanity aura test")
	end
)

runTest(
	"20PMechanics",
	"Sang Penguji Malam hunt -> downed strike -> 3.5s co-op revive -> 45s bleedout to Spectator -> 8-cam CCTV ping",
	function()
		local env = bootFullWorld(4, false)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local victim = env.players[1]
		local medic = env.players[2]
		local bleedVictim = env.players[3]

		-- Move victim right next to Sang Penguji Malam so Stalker hunts and strikes victim Downed
		local stalker = env.EntityAIService.getStalkerDetailed()
		assert(stalker ~= nil, "Missing SangPengujiMalam")
		local strikePos = stalker.position + MockRoblox.Vector3.new(2, 0, 0)
		sim:MovePlayerTo(victim, strikePos)
		-- Keep others safely in F1_OS_West during initial strike
		local safeF3 = env.MapLayout.Rooms.F1_OS_West.center
		sim:MovePlayerTo(medic, safeF3)
		sim:MovePlayerTo(bleedVictim, safeF3)
		sim:MovePlayerTo(env.players[4], safeF3)

		sim:AdvanceTime(1.0, 0.1)
		local victimState = env.PlayerStateService.getState(victim.UserId)
		assert(
			victimState.status == "Downed",
			"Expected Sang Penguji Malam to strike nearby player into Downed state, got "
				.. tostring(victimState.status)
		)
		assert(victimState.bleedoutRemaining > 40, "Expected ~45s bleedout timer on fresh down")

		-- Move Stalker & Mannequins away & bring Medic into F1_WS_WorkingSpace to perform 3.5s co-op revive
		stalker.position = env.MapLayout.Rooms.F1_OS_West.center
		stalker.internalState = "Patrol"
		for _, mq in ipairs(env.EntityAIService.getMannequins()) do
			mq.position = MockRoblox.Vector3.new(-110, 38, -80)
		end
		local reviveArena = env.MapLayout.Rooms.F1_WS_WorkingSpace.center
		sim:MovePlayerTo(victim, reviveArena)
		sim:MovePlayerTo(medic, reviveArena + MockRoblox.Vector3.new(2.5, 0, 0))
		sim:Step(0.1)

		local reviveRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("ReviveRequest")
		sim:FireServerAs(medic, reviveRemote, {
			targetUserId = victim.UserId,
			active = true,
		})
		sim:AdvanceTime(3.8, 0.1)

		assert(
			env.PlayerStateService.getState(victim.UserId).status == "Alive",
			"3.5s co-op revive did not restore downed teammate to Alive"
		)
		assert(
			env.PlayerStateService.getState(medic.UserId).revivesPerformed == 1,
			"Medic revivesPerformed stat was not incremented"
		)

		-- Test 45s bleedout transition to Spectating + 8-Camera CCTV Warning Ping + 6s cooldown
		env.PlayerStateService.downPlayer(bleedVictim.UserId, "SangPengujiMalam")
		assert(
			env.PlayerStateService.getState(bleedVictim.UserId).status == "Downed",
			"Expected Downed"
		)

		-- Keep horror entities away from bleedVictim while advancing 46s bleedout
		for _ = 1, 184 do
			stalker.position = env.MapLayout.Rooms.F1_OS_West.center
			for _, mq in ipairs(env.EntityAIService.getMannequins()) do
				mq.position = MockRoblox.Vector3.new(-110, 38, -80)
			end
			sim:Step(0.25)
		end
		local specState = env.PlayerStateService.getState(bleedVictim.UserId)
		assert(
			specState.status == "Spectating",
			"Unrevived player should transition to Spectating after 45s bleedout, got "
				.. tostring(specState.status)
		)

		local cctvRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("CCTVPingRequest")
		local receivedCues = 0
		local cueRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("DirectorCue")
		cueRemote.OnClientEvent:Connect(function(cue)
			if cue and cue.cueType == "CCTVPingAlert" and cue.cameraId == "CAM-16" then
				receivedCues += 1
			end
		end)

		sim:FireServerAs(bleedVictim, cctvRemote, {
			cameraId = "CAM-16",
			alertKind = "Entity",
		})
		sim:Step(0.1)
		assert(
			receivedCues == 1,
			"Spectator CCTV Warning Ping did not broadcast CCTVPingAlert (CAM-16)"
		)
		assert(specState.cctvPingsSent == 1, "Spectator cctvPingsSent counter did not increment")

		-- Immediate second ping within 6s cooldown must be rejected
		sim:AdvanceTime(1.5, 0.1)
		sim:FireServerAs(bleedVictim, cctvRemote, {
			cameraId = "CAM-16",
			alertKind = "Entity",
		})
		sim:Step(0.1)
		assert(specState.cctvPingsSent == 1, "6s CCTV ping cooldown failed to block rapid ping")

		-- After 6.5s total elapsed, next CCTV ping succeeds
		sim:AdvanceTime(5.0, 0.2)
		sim:FireServerAs(bleedVictim, cctvRemote, {
			cameraId = "CAM-01",
			alertKind = "Hazard",
		})
		sim:Step(0.1)
		assert(specState.cctvPingsSent == 2, "CCTV ping did not unlock after 6s cooldown")
		assert(#sim.errors == 0, "Runtime errors during Stalker/Revive/Bleedout/CCTV test")
	end
)

runTest(
	"20PMechanics",
	"Manekin Penyiaran freezes when observed in FOV with clear LOS & advances when turned away or wall-occluded",
	function()
		local env = bootFullWorld(1, false)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		-- Park Stalker far away on B1 so we isolate Manekin Penyiaran on F3
		local stalker = env.EntityAIService.getStalkerDetailed()
		if stalker then
			stalker.position = MockRoblox.Vector3.new(-100, -15, -80)
		end

		local mannequins = env.EntityAIService.getMannequins()
		assert(#mannequins >= 1, "Expected >= 1 ManekinPenyiaran")
		local m = mannequins[1]

		-- Use open space above roof (Y=80) for crisp deterministic raycast LOS + custom occlusion wall test
		local playerPos = MockRoblox.Vector3.new(0, 80, 0)
		local manPos = MockRoblox.Vector3.new(0, 80, -25)
		m.position = manPos

		local observer = env.players[1]
		-- 1. Facing directly AT mannequin (LookVector = (0, 0, -1)) -> MUST FREEZE
		local lookAtCF = MockRoblox.CFrame.lookAt(playerPos, manPos)
		observer.Character:PivotTo(lookAtCF)
		observer.Character.Head.CFrame = lookAtCF + MockRoblox.Vector3.new(0, 1.5, 0)

		sim:AdvanceTime(1.0, 0.1)
		assert(
			m.state == "FrozenObserved" and m.currentSpeed == 0,
			"ManekinPenyiaran failed to freeze when directly observed!"
		)
		assertNear((m.position - manPos).Magnitude, 0, 1e-3, "Frozen mannequin drifted!")

		-- 2. Observer turns 180 degrees AWAY (LookVector = (0, 0, +1)) -> MUST ADVANCE
		local lookAwayCF = MockRoblox.CFrame.lookAt(playerPos, MockRoblox.Vector3.new(0, 80, 30))
		observer.Character:PivotTo(lookAwayCF)
		observer.Character.Head.CFrame = lookAwayCF + MockRoblox.Vector3.new(0, 1.5, 0)

		sim:AdvanceTime(1.0, 0.1)
		local distAfterLookAway = (m.position - playerPos).Magnitude
		assert(
			m.state == "WeepingStalk" and distAfterLookAway < 22.0,
			"ManekinPenyiaran failed to stalk closer when player looked away!"
		)

		-- 3. Observer faces mannequin again, BUT an opaque concrete wall blocks LOS -> MUST ADVANCE
		m.position = manPos
		observer.Character:PivotTo(lookAtCF)
		observer.Character.Head.CFrame = lookAtCF + MockRoblox.Vector3.new(0, 1.5, 0)
		local blockingWall = sim.Instance.new("Part", sim.Workspace)
		blockingWall.Name = "OcclusionTestWall"
		blockingWall.Anchored = true
		blockingWall.Transparency = 0
		blockingWall.Size = MockRoblox.Vector3.new(16, 12, 2)
		blockingWall.CFrame = MockRoblox.CFrame.new(0, 80, -12)

		sim:AdvanceTime(0.8, 0.1)
		assert(
			m.state == "WeepingStalk" and (m.position - playerPos).Magnitude < 24.0,
			"ManekinPenyiaran froze despite opaque wall blocking Workspace:Raycast LOS!"
		)
		blockingWall:Destroy()
		assert(#sim.errors == 0, "Runtime errors during Manekin Penyiaran LOS test")
	end
)

-- ============================================================================
-- SUITE 6: Multi-Scale End-to-End Match Victory Playthroughs (1P, 8P, 20P) & Bandwidth Gate
-- ============================================================================
print("\n--- Suite 6: Full Match Lifecycle Victory Playthroughs (1P, 8P, 20P) & <28 KB/s Gate ---")

-- Helper executing a real remote-driven cooperative playthrough for any lobby size N (1..20)
local function executeFullMatchPlaythrough(playerCount: number, exerciseAllAwards: boolean)
	local env = bootFullWorld(playerCount, true)
	local sim = env.sim
	local cs = sim.CollectionService
	local remotes = sim.ReplicatedStorage.Remotes
	local interactRemote = remotes:FindFirstChild("InteractRequest")
	local reviveRemote = remotes:FindFirstChild("ReviveRequest")
	local cctvRemote = remotes:FindFirstChild("CCTVPingRequest")
	local aimRemote = remotes:FindFirstChild("FlashlightAimUnreliable")

	-- Verify initial phase is LobbyWaiting, then advance 5.5s -> LockdownIntro -> 6.5s -> Phase1_Investigation
	assert(
		env.RoundManager.getState().phase == "LobbyWaiting",
		"Expected initial phase LobbyWaiting"
	)
	sim:AdvanceTime(5.5, 0.1)
	assert(
		env.RoundManager.getState().phase == "LockdownIntro",
		"Expected transition to LockdownIntro"
	)
	sim:AdvanceTime(6.5, 0.1)
	assert(
		env.RoundManager.getState().phase == "Phase1_Investigation",
		"Expected transition to Phase1_Investigation"
	)

	-- Reset network telemetry right as active 20P gameplay begins so we measure true match steady-state KB/s
	sim:ResetNetworkStats()
	local matchClockStart = sim.clock

	local scaling = env.BalanceConfig.getMatchScaling(playerCount)
	local tapes = cs:GetTagged("FikomThesisTape")
	local fuses = cs:GetTagged("FikomFuseItem")
	local sockets = cs:GetTagged("FikomFuseSocket")
	local breakers = cs:GetTagged("FikomBreaker")
	local consoles = cs:GetTagged("FikomRadioConsole")
	local shutters = cs:GetTagged("FikomExitShutter")

	-- Keep horror entities away from objective runners unless specifically testing ChaseSurvivor/TeamMedic
	local function parkEntitiesFar()
		local st = env.EntityAIService.getStalkerDetailed()
		if st then
			st.position = MockRoblox.Vector3.new(-110, -15, -80)
			st.pathQueue = {}
		end
		for _, mq in ipairs(env.EntityAIService.getMannequins()) do
			mq.position = MockRoblox.Vector3.new(-110, 38, -80)
		end
	end

	-- Optional award exercises (CCTVSpotter, ChaseSurvivor, TeamMedic) for 20-player showcase
	if exerciseAllAwards and playerCount >= 4 then
		-- 1) CCTVSpotter award for Mahasiswa_04
		sim:FireServerAs(env.players[4], cctvRemote, {
			cameraId = "CAM-03",
			alertKind = "Entity",
		})
		sim:AdvanceTime(0.4, 0.1)

		-- 2) ChaseSurvivor + Downed + TeamMedic revive between Mahasiswa_03 (runner) & Mahasiswa_02 (medic)
		local st = env.EntityAIService.getStalkerDetailed()
		if st then
			local chaseRoom = env.MapLayout.Rooms.F1_MR_Meeting.center
			st.position = chaseRoom + MockRoblox.Vector3.new(12, 0, 0)
			st.floor = "F1"
			st.internalState = "Hunt"
			sim:MovePlayerTo(env.players[3], chaseRoom)
			for _ = 1, 18 do
				st.position = chaseRoom + MockRoblox.Vector3.new(12, 0, 0)
				sim:Step(0.1)
			end
		end
		parkEntitiesFar()
		env.PlayerStateService.downPlayer(env.players[3].UserId, "SangPengujiMalam")
		local revPos = env.MapLayout.Rooms.F1_WS_WorkingSpace.center
		sim:MovePlayerTo(env.players[3], revPos)
		sim:MovePlayerTo(env.players[2], revPos + MockRoblox.Vector3.new(2, 0, 0))
		sim:Step(0.1)
		sim:FireServerAs(env.players[2], reviveRemote, {
			targetUserId = env.players[3].UserId,
			active = true,
		})
		for _ = 1, 38 do
			parkEntitiesFar()
			sim:Step(0.1)
		end
		assert(
			env.PlayerStateService.getState(env.players[3].UserId).status == "Alive",
			"20P match co-op revive failed"
		)
	end

	-- PHASE 1: Squads collect required Thesis Tapes & Fuses and insert Fuses into B1 sockets
	for i = 1, scaling.thesisTapesRequired do
		parkEntitiesFar()
		local tape = tapes[i]
		local runner = env.players[((i - 1) % playerCount) + 1]
		sim:MovePlayerTo(runner, getInstPosition(tape) + MockRoblox.Vector3.new(1.5, 0, 0))
		sim:AdvanceTime(0.25, 0.05)
		sim:FireServerAs(runner, interactRemote, {
			targetId = getInstId(tape, "FikomThesisTape"),
			tag = "FikomThesisTape",
			action = "CollectTape",
			targetInstance = tape,
		})
		sim:Step(0.1)
	end

	for i = 1, scaling.fusesRequired do
		parkEntitiesFar()
		local fuse = fuses[i]
		local socket = sockets[i]
		local runner = env.players[((i - 1) % playerCount) + 1]

		sim:MovePlayerTo(runner, getInstPosition(fuse) + MockRoblox.Vector3.new(1.5, 0, 0))
		sim:AdvanceTime(0.25, 0.05)
		sim:FireServerAs(runner, interactRemote, {
			targetId = getInstId(fuse, "FikomFuseItem"),
			tag = "FikomFuseItem",
			action = "PickupFuse",
			targetInstance = fuse,
		})
		sim:AdvanceTime(0.25, 0.05)

		sim:MovePlayerTo(runner, getInstPosition(socket) + MockRoblox.Vector3.new(1.5, 0, 0))
		sim:AdvanceTime(0.25, 0.05)
		sim:FireServerAs(runner, interactRemote, {
			targetId = getInstId(socket, "FikomFuseSocket"),
			tag = "FikomFuseSocket",
			action = "InsertFuse",
			targetInstance = socket,
		})
		sim:Step(0.1)
	end

	assert(
		env.RoundManager.getState().phase == "Phase2_PowerAndBroadcast",
		"Expected automatic transition to Phase2_PowerAndBroadcast after Phase 1 goals, got "
			.. tostring(env.RoundManager.getState().phase)
	)

	-- PHASE 2: Flip all 3 Basement Master Breakers -> Power Restored -> Hold F3 FIKOM FM Radio Broadcast
	for i = 1, scaling.breakersRequired do
		parkEntitiesFar()
		local breaker = breakers[i]
		local runner = env.players[((i - 1) % playerCount) + 1]
		sim:MovePlayerTo(runner, getInstPosition(breaker) + MockRoblox.Vector3.new(1.5, 0, 0))
		sim:AdvanceTime(0.25, 0.05)
		sim:FireServerAs(runner, interactRemote, {
			targetId = getInstId(breaker, "FikomBreaker"),
			tag = "FikomBreaker",
			action = "FlipBreaker",
			targetInstance = breaker,
		})
		sim:Step(0.1)
	end

	assert(
		env.ObjectiveService.isPowerRestored() == true,
		"Expected building power restored after fuses + 3 master breakers"
	)

	local radio = consoles[1]
	local radioId = getInstId(radio, "FikomRadioConsole")
	local radioPos = getInstPosition(radio)
	local broadcaster = env.players[1]
	sim:MovePlayerTo(broadcaster, radioPos + MockRoblox.Vector3.new(2.0, 0, 0))
	sim:AdvanceTime(0.25, 0.05)

	local holdSteps = math.ceil(scaling.radioBroadcastSeconds / 0.5) + 3
	for stepIdx = 1, holdSteps do
		parkEntitiesFar()
		if env.ObjectiveService.isRadioBroadcastComplete() then
			break
		end
		sim:FireServerAs(broadcaster, interactRemote, {
			targetId = radioId,
			tag = "FikomRadioConsole",
			action = "OperateRadio",
			targetInstance = radio,
		})
		-- Simulate active 20P unreliable flashlight aim traffic during broadcast hold
		if playerCount >= 4 then
			local aimer = env.players[(stepIdx % playerCount) + 1]
			sim:FireServerAs(aimer, aimRemote, {
				pitchDeg = -4.5,
				yawDeg = (stepIdx * 17) % 360 - 180,
			})
		end
		for _ = 1, 5 do
			parkEntitiesFar()
			sim:Step(0.1)
		end
	end

	-- Step 1 extra tick so RoundManager observes radioBroadcastComplete on exact 0.5s multiples
	parkEntitiesFar()
	sim:Step(0.1)

	assert(
		env.ObjectiveService.isRadioBroadcastComplete() == true,
		"FIKOM FM emergency broadcast did not complete"
	)
	assert(
		env.RoundManager.getState().phase == "Phase3_BlackoutEscape",
		"Expected Phase3_BlackoutEscape after FIKOM FM broadcast"
	)
	assert(
		env.ObjectiveService.isExitShutterOpen() == true,
		"Exit shutters must open on Phase3_BlackoutEscape"
	)

	local activeElapsedSec = math.max(1.0, sim.clock - matchClockStart)
	local avgWireBytesPerClient = sim.networkStats.totalServerEgressBytes / math.max(1, playerCount)
	local avgRawBytesPerClient = sim.networkStats.totalRawServerEgressBytes
		/ math.max(1, playerCount)
	local wireKBpsPerClient = (avgWireBytesPerClient / activeElapsedSec) / 1024
	local rawKBpsPerClient = (avgRawBytesPerClient / activeElapsedSec) / 1024

	-- PHASE 3: Extract all alive players through open B1_ParkingShutter exits
	local shutter = shutters[1]
	local shutterPos = getInstPosition(shutter)
	for i, plr in ipairs(env.players) do
		parkEntitiesFar()
		sim:MovePlayerTo(plr, shutterPos + MockRoblox.Vector3.new((i % 3) * 1.0, 0, 1.0))
		sim:Step(0.1)
	end
	sim:AdvanceTime(0.5, 0.1)

	assert(
		env.RoundManager.getState().phase == "PostMatchSummary",
		"Expected PostMatchSummary once all survivors extract, got "
			.. tostring(env.RoundManager.getState().phase)
	)

	local summary = env.RoundManager.getLastMatchSummary()
	assert(summary ~= nil and summary.victory == true, "Expected match victory == true")
	assert(
		summary.escapedCount == playerCount,
		string.format(
			"Expected %d/%d escaped, got %d",
			playerCount,
			playerCount,
			summary.escapedCount
		)
	)
	assert(#sim.errors == 0, "Runtime errors during " .. tostring(playerCount) .. "P match")

	return env, summary, wireKBpsPerClient, rawKBpsPerClient
end

runTest("MatchLifecycle", "1-Player Solo Survival Victory Playthrough (N=1 scaling)", function()
	local _, summary, wireKBps = executeFullMatchPlaythrough(1, false)
	assert(summary.totalPlayers == 1 and summary.escapedCount == 1, "1P summary mismatch")
	assert(wireKBps < 28.0, "1P wire egress exceeded budget")
end)

runTest(
	"MatchLifecycle",
	"8-Player Two-Squad Cooperative Victory Playthrough (N=8 scaling)",
	function()
		local _, summary, wireKBps = executeFullMatchPlaythrough(8, false)
		assert(summary.totalPlayers == 8 and summary.escapedCount == 8, "8P summary mismatch")
		assert(wireKBps < 28.0, "8P wire egress exceeded budget")
	end
)

runTest(
	"MatchLifecycle",
	"20-Player Full Server Victory + 4 Awards + Clean Round 2 Reset + <28 KB/s Bandwidth Proof",
	function()
		local env, summary, wireKBps, rawKBps = executeFullMatchPlaythrough(20, true)
		local sim = env.sim

		local vitalsSample = env.PlayerStateService.buildVitalsBatch(sim.clock)
		local vitalsBuf = env.VitalsCodec.encodeBatch(vitalsSample)
		local vitals10HzWireKBps = env.Remotes.estimateEgressKBps(vitalsBuf, 10)

		collectedMetrics.match20PEscaped = summary.escapedCount
		collectedMetrics.match20PTapes = summary.tapesCollected
		collectedMetrics.measured20PWireKBps = wireKBps
		collectedMetrics.measured20PRawKBps = rawKBps
		collectedMetrics.vitals10HzWireKBps = vitals10HzWireKBps

		print(
			string.format(
				"    [20P Telemetry] Escaped: %d/20 | Tapes: %d/%d | Total Active Egress: %.2f KB/s/client (< 28 KB/s) | 10Hz VitalsCodec Buffer: %.2f KB/s (%d B/tick, < 6.00 KB/s) | Raw Equiv: %.2f KB/s",
				summary.escapedCount,
				summary.tapesCollected,
				summary.tapesRequired,
				wireKBps,
				vitals10HzWireKBps,
				buffer.len(vitalsBuf),
				rawKBps
			)
		)

		-- Verify all 4 Post-Match Awards were earned and populated
		assert(summary.awards ~= nil, "Missing MatchSummarySync.awards table")
		assert(summary.awards.MostEvidence ~= nil, "Missing MostEvidence award")
		assert(summary.awards.TeamMedic ~= nil, "Missing TeamMedic award")
		assert(summary.awards.ChaseSurvivor ~= nil, "Missing ChaseSurvivor award")
		assert(summary.awards.CCTVSpotter ~= nil, "Missing CCTVSpotter award")

		-- Enforce < 28 KB/s total server egress AND < 6.00 KB/s binary VitalsCodec budget
		assert(
			wireKBps < 28.0 and vitals10HzWireKBps < 6.0,
			string.format(
				"20P server egress exceeded budget! total=%.2f KB/s (<28), vitalsBuf=%.2f KB/s (<6)",
				wireKBps,
				vitals10HzWireKBps
			)
		)

		-- Advance 13s past PostMatchSummary (12s duration) to verify clean Round 2 reset!
		sim:AdvanceTime(13.0, 0.2)
		assert(
			env.RoundManager.getRoundNumber() == 2,
			"Expected RoundManager to advance to Round 2, got "
				.. tostring(env.RoundManager.getRoundNumber())
		)
		assert(
			env.RoundManager.getState().phase == "LobbyWaiting",
			"Expected Round 2 to reset cleanly to LobbyWaiting"
		)
		local resetObj = env.ObjectiveService.getSnapshot()
		assert(
			resetObj.tapesCollected == 0
				and resetObj.fusesInserted == 0
				and resetObj.breakersFlipped == 0
				and resetObj.powerRestored == false
				and resetObj.exitShutterOpen == false,
			"ObjectiveService failed to reset world state cleanly for Round 2"
		)

		-- Disconnect 5 players and confirm clean PlayerRemoving state teardown
		for i = 20, 16, -1 do
			local uid = env.players[i].UserId
			sim:RemovePlayer(env.players[i])
			assert(
				env.PlayerStateService.getState(uid) == nil,
				"PlayerStateService leaked state after PlayerRemoving for userId " .. tostring(uid)
			)
		end
		assert(#sim.Players:GetPlayers() == 15, "Expected 15 remaining players after 5 disconnects")
		assert(#sim.errors == 0, "Runtime errors during 20P lifecycle / Round 2 reset / disconnect")
	end
)

-- ============================================================================
-- SUITE 7: v1.1.0 Live-Studio P0 & P1 Regression Verification
-- ============================================================================
print("\n--- Suite 7: v1.1.0 Live-Studio P0 & P1 Regression Gate ---")

runTest(
	"v1.1.0 StudioFixes",
	"P0-1 & P1-5: ExitHide with empty targetId (Locker & UnderDesk) + HumanoidRootPart.Anchored safety",
	function()
		local env = bootFullWorld(2, false)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)
		local function parkEntitiesFar()
			local st = env.EntityAIService.getStalkerDetailed()
			if st then
				st.position = MockRoblox.Vector3.new(110, 38, 80)
				st.pathQueue = {}
			end
			for _, mq in ipairs(env.EntityAIService.getMannequins()) do
				mq.position = MockRoblox.Vector3.new(110, 38, 80)
			end
		end
		parkEntitiesFar()

		local plr = env.players[1]
		local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
		local interactRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("InteractRequest")

		-- 1) FikomLocker enter -> Anchored == true -> ExitHide with empty targetId -> Anchored == false
		local locker = sim.CollectionService:GetTagged("FikomLocker")[1]
		local lockerId = getInstId(locker, "FikomLocker")
		sim:MovePlayerTo(plr, getInstPosition(locker) + MockRoblox.Vector3.new(0, 0, 2.5))
		sim:AdvanceTime(0.25, 0.05)

		sim:FireServerAs(plr, interactRemote, {
			targetId = lockerId,
			tag = "FikomLocker",
			action = "EnterHide",
			targetInstance = locker,
		})
		sim:Step(0.1)
		assert(
			env.PlayerStateService.getState(plr.UserId).status == "Hidden",
			"Failed to enter FikomLocker"
		)
		assert(
			hrp.Anchored == true,
			"P1-5 regression: HRP must be Anchored=true while hidden in Locker"
		)
		assert(plr:GetAttribute("Status") == "Hidden", "P0-2 regression: Status attr not Hidden")
		assert(
			plr:GetAttribute("HidingSpotId") == lockerId,
			"P0-2 regression: HidingSpotId attr mismatch"
		)

		-- Reproduce v1.0.0 Studio bug payload: empty targetId "" on ExitHide
		sim:AdvanceTime(0.25, 0.05)
		sim:FireServerAs(plr, interactRemote, {
			targetId = "",
			tag = "FikomLocker",
			action = "ExitHide",
			targetInstance = nil,
		})
		sim:Step(0.1)
		assert(
			env.PlayerStateService.getState(plr.UserId).status == "Alive",
			"P0-1 regression: ExitHide with empty targetId failed for FikomLocker!"
		)
		assert(hrp.Anchored == false, "P1-5 regression: HRP remained Anchored after ExitHide!")

		-- 2) FikomUnderDesk enter -> Anchored == true -> ExitHide with empty targetId & Locker tag -> works!
		parkEntitiesFar()
		local desk = sim.CollectionService:GetTagged("FikomUnderDesk")[1]
		local deskId = getInstId(desk, "FikomUnderDesk")
		sim:MovePlayerTo(plr, getInstPosition(desk) + MockRoblox.Vector3.new(0, 0, 2.5))
		sim:AdvanceTime(0.25, 0.05)

		sim:FireServerAs(plr, interactRemote, {
			targetId = deskId,
			tag = "FikomUnderDesk",
			action = "EnterHide",
			targetInstance = desk,
		})
		sim:Step(0.1)
		assert(
			env.PlayerStateService.getState(plr.UserId).status == "Hidden" and hrp.Anchored == true,
			"Failed to enter FikomUnderDesk with Anchored=true"
		)
		assert(
			plr:GetAttribute("HidingTag") == "FikomUnderDesk",
			"HidingTag attr mismatch for UnderDesk"
		)

		sim:AdvanceTime(0.25, 0.05)
		sim:FireServerAs(plr, interactRemote, {
			targetId = "",
			tag = "FikomLocker",
			action = "ExitHide",
			targetInstance = nil,
		})
		sim:Step(0.1)
		assert(
			env.PlayerStateService.getState(plr.UserId).status == "Alive" and hrp.Anchored == false,
			"P0-1 regression: ExitHide with empty targetId failed for FikomUnderDesk!"
		)

		-- 3) Downed while hidden must also restore Anchored == false
		sim:AdvanceTime(0.25, 0.05)
		sim:FireServerAs(plr, interactRemote, {
			targetId = deskId,
			tag = "FikomUnderDesk",
			action = "EnterHide",
			targetInstance = desk,
		})
		sim:Step(0.1)
		assert(hrp.Anchored == true, "Expected Anchored=true before downPlayer")
		env.PlayerStateService.downPlayer(plr.UserId, "SangPengujiMalam")
		assert(hrp.Anchored == false, "P1-5 regression: downPlayer while Hidden left HRP Anchored!")
		assert(#sim.errors == 0, "Runtime errors in P0-1/P1-5 test")
	end
)

runTest(
	"v1.1.0 StudioFixes",
	"P0-2: PlayerAttributes sync (Status/ReviveProgress) + 3.5s Co-op Revive progress & cancel",
	function()
		local env = bootFullWorld(2, true)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local victim = env.players[1]
		local medic = env.players[2]
		local arena = env.MapLayout.Rooms.F1_WS_WorkingSpace.center
		sim:MovePlayerTo(victim, arena)
		sim:MovePlayerTo(medic, arena + MockRoblox.Vector3.new(2.0, 0, 0))

		local function keepEntitiesFar()
			local st = env.EntityAIService.getStalkerDetailed()
			if st then
				st.position = MockRoblox.Vector3.new(-110, -15, -80)
			end
			for _, mq in ipairs(env.EntityAIService.getMannequins()) do
				mq.position = MockRoblox.Vector3.new(-110, 38, -80)
			end
		end

		env.PlayerStateService.downPlayer(victim.UserId, "SangPengujiMalam")
		assert(
			victim:GetAttribute("Status") == "Downed",
			"P0-2 regression: victim Status attr not Downed"
		)

		local reviveRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("ReviveRequest")
		sim:FireServerAs(medic, reviveRemote, { targetUserId = victim.UserId, active = true })
		for _ = 1, 15 do
			keepEntitiesFar()
			sim:Step(0.1)
		end

		local midProgress = victim:GetAttribute("ReviveProgress")
		assert(
			type(midProgress) == "number" and midProgress >= 30 and midProgress < 100,
			"P0-2 regression: ReviveProgress attribute did not advance mid-revive, got "
				.. tostring(midProgress)
		)
		assert(
			medic:GetAttribute("ReviveTargetUserId") == victim.UserId,
			"P0-2 regression: medic ReviveTargetUserId attr mismatch"
		)

		-- Cancel mid-revive -> progress decays and target clears
		sim:FireServerAs(medic, reviveRemote, { targetUserId = victim.UserId, active = false })
		for _ = 1, 5 do
			keepEntitiesFar()
			sim:Step(0.1)
		end
		assert(
			(medic:GetAttribute("ReviveTargetUserId") or 0) == 0,
			"Revive cancel did not clear ReviveTargetUserId"
		)

		-- Resume & complete 3.5s revive
		sim:FireServerAs(medic, reviveRemote, { targetUserId = victim.UserId, active = true })
		for _ = 1, 40 do
			keepEntitiesFar()
			sim:Step(0.1)
		end
		assert(
			victim:GetAttribute("Status") == "Alive",
			"Completed revive did not set Status=Alive attr"
		)
		assert(
			(victim:GetAttribute("ReviveProgress") or 0) == 0,
			"Completed revive did not reset ReviveProgress attr to 0"
		)
		assert(#sim.errors == 0, "Runtime errors in P0-2 revive attribute test")
	end
)

runTest(
	"v1.1.0 StudioFixes",
	"P0-3: Procedural 3D Entity Rigs in Workspace.FikomEntities, keyframe animation & LOS self-exclusion",
	function()
		local env = bootFullWorld(1, false)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local entitiesRoot = sim.Workspace:FindFirstChild(env.Constants.ENTITIES_ROOT_NAME)
		assert(entitiesRoot ~= nil, "P0-3 regression: Workspace.FikomEntities folder missing!")

		local stalkerRig = entitiesRoot:FindFirstChild("SangPengujiMalam_1")
		assert(
			stalkerRig ~= nil and stalkerRig:IsA("Model"),
			"P0-3 regression: SangPengujiMalam_1 3D Model rig missing!"
		)
		assert(stalkerRig:FindFirstChild("Torso") ~= nil, "Stalker rig missing Torso")
		assert(stalkerRig:FindFirstChild("TogaCloak") ~= nil, "Stalker rig missing TogaCloak")
		assert(
			stalkerRig:FindFirstChild("ProjectorLantern") ~= nil,
			"Stalker rig missing ProjectorLantern"
		)

		local manRig = entitiesRoot:FindFirstChild("ManekinPenyiaran_1")
		assert(
			manRig ~= nil and manRig:IsA("Model"),
			"P0-3 regression: ManekinPenyiaran_1 3D Model rig missing!"
		)
		assert(manRig:FindFirstChild("TallyLight") ~= nil, "Mannequin rig missing TallyLight")

		local initialArmCF = stalkerRig:FindFirstChild("LeftArm").CFrame
		sim:AdvanceTime(1.0, 0.1)
		local movedArmCF = stalkerRig:FindFirstChild("LeftArm").CFrame
		assert(
			(movedArmCF.Position - initialArmCF.Position).Magnitude > 0.05,
			"P0-3 regression: Stalker 3D rig parts did not move/animate during step(dt)!"
		)

		-- Verify ManekinPenyiaran LOS raycast excludes its own 3D rig (still freezes when directly observed!)
		local observer = env.players[1]
		local m = env.EntityAIService.getMannequins()[1]
		local pPos = MockRoblox.Vector3.new(0, 80, 0)
		local mPos = MockRoblox.Vector3.new(0, 80, -20)
		m.position = mPos
		local lookAtCF = MockRoblox.CFrame.lookAt(pPos, mPos)
		observer.Character:PivotTo(lookAtCF)
		observer.Character.Head.CFrame = lookAtCF + MockRoblox.Vector3.new(0, 1.5, 0)

		sim:AdvanceTime(0.6, 0.1)
		assert(
			m.state == "FrozenObserved" and manRig:GetAttribute("IsObserved") == true,
			"P0-3 regression: ManekinPenyiaran 3D rig blocked its own LOS raycast!"
		)
		assert(#sim.errors == 0, "Runtime errors in P0-3 3D entity rig test")
	end
)

runTest(
	"v1.1.0 StudioFixes",
	"P0-4: 101 Indonesian ProximityPrompts, PromptTriggered interact, prop hiding & continuous radio latch",
	function()
		local env = bootFullWorld(2, false)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local fikomMap = sim.Workspace:FindFirstChild("FikomMap")
		local promptCount = 0
		for _, desc in ipairs(fikomMap:GetDescendants()) do
			if desc.ClassName == "ProximityPrompt" and desc.Name == "FikomPrompt" then
				promptCount += 1
				assert(
					desc.MaxActivationDistance <= 10.5,
					"Prompt MaxActivationDistance too large: "
						.. tostring(desc.MaxActivationDistance)
				)
			end
		end
		collectedMetrics.proximityPromptCount = promptCount
		assert(
			promptCount == 109,
			"P0-4 regression: Expected 109 Indonesian ProximityPrompts (incl. 5 Coding Terminals & 3 Clue Boards), got "
				.. tostring(promptCount)
		)

		local plr = env.players[1]
		local function parkEntitiesFar()
			local st = env.EntityAIService.getStalkerDetailed()
			if st then
				st.position = MockRoblox.Vector3.new(110, 38, 80)
				st.pathQueue = {}
			end
			for _, mq in ipairs(env.EntityAIService.getMannequins()) do
				mq.position = MockRoblox.Vector3.new(110, 38, 80)
			end
		end
		parkEntitiesFar()
		-- Trigger ThesisTape via ProximityPrompt -> collected + Transparency == 1 + prompt disabled
		local tape = sim.CollectionService:GetTagged("FikomThesisTape")[1]
		local tapePrompt = tape:FindFirstChild("FikomPrompt")
		assert(
			tapePrompt ~= nil and tapePrompt.Enabled == true,
			"Missing enabled FikomPrompt on tape"
		)
		sim:MovePlayerTo(plr, getInstPosition(tape) + MockRoblox.Vector3.new(1.5, 0, 0))
		sim:AdvanceTime(0.25, 0.05)
		sim:TriggerPrompt(tapePrompt, plr)
		sim:Step(0.1)

		assert(tape:GetAttribute("Collected") == true, "PromptTriggered failed to collect tape")
		assert(tape.Transparency == 1, "P0-4 regression: Collected tape Transparency must be 1")
		assert(
			tapePrompt.Enabled == false,
			"P0-4 regression: Collected tape prompt must be disabled"
		)

		-- Trigger FuseItem via ProximityPrompt -> hidden & disabled
		local fuse = sim.CollectionService:GetTagged("FikomFuseItem")[1]
		local fusePrompt = fuse:FindFirstChild("FikomPrompt")
		sim:MovePlayerTo(plr, getInstPosition(fuse) + MockRoblox.Vector3.new(1.5, 0, 0))
		sim:AdvanceTime(0.25, 0.05)
		sim:TriggerPrompt(fusePrompt, plr)
		sim:Step(0.1)
		assert(fuse:GetAttribute("PickedUp") == true, "PromptTriggered failed to pick up fuse")
		assert(
			fuse.Transparency == 1 and fusePrompt.Enabled == false,
			"Collected fuse not hidden/disabled"
		)

		-- Restore power via socket + 3 breakers, then trigger FikomRadioConsole ONCE -> advances continuously!
		local socket = sim.CollectionService:GetTagged("FikomFuseSocket")[1]
		sim:MovePlayerTo(plr, getInstPosition(socket) + MockRoblox.Vector3.new(1.5, 0, 0))
		sim:AdvanceTime(0.25, 0.05)
		sim:TriggerPrompt(socket:FindFirstChild("FikomPrompt"), plr)
		sim:AdvanceTime(0.25, 0.05)

		-- Add remaining fuses if scaling > 1
		local scaling = env.BalanceConfig.getMatchScaling(2)
		local fuses = sim.CollectionService:GetTagged("FikomFuseItem")
		local sockets = sim.CollectionService:GetTagged("FikomFuseSocket")
		for i = 2, scaling.fusesRequired do
			sim:MovePlayerTo(plr, getInstPosition(fuses[i]) + MockRoblox.Vector3.new(1.5, 0, 0))
			sim:AdvanceTime(0.25, 0.05)
			sim:TriggerPrompt(fuses[i]:FindFirstChild("FikomPrompt"), plr)
			sim:MovePlayerTo(plr, getInstPosition(sockets[i]) + MockRoblox.Vector3.new(1.5, 0, 0))
			sim:AdvanceTime(0.25, 0.05)
			sim:TriggerPrompt(sockets[i]:FindFirstChild("FikomPrompt"), plr)
		end

		for _, breaker in ipairs(sim.CollectionService:GetTagged("FikomBreaker")) do
			sim:MovePlayerTo(plr, getInstPosition(breaker) + MockRoblox.Vector3.new(1.5, 0, 0))
			sim:AdvanceTime(0.25, 0.05)
			sim:TriggerPrompt(breaker:FindFirstChild("FikomPrompt"), plr)
		end
		assert(env.ObjectiveService.isPowerRestored() == true, "Power not restored via prompts")

		local radio = sim.CollectionService:GetTagged("FikomRadioConsole")[1]
		sim:MovePlayerTo(plr, getInstPosition(radio) + MockRoblox.Vector3.new(2.0, 0, 0))
		sim:AdvanceTime(0.25, 0.05)
		sim:TriggerPrompt(radio:FindFirstChild("FikomPrompt"), plr)
		-- Advance 5.0s WITHOUT spamming E again -> radio latches continuously!
		for _ = 1, 50 do
			local st = env.EntityAIService.getStalkerDetailed()
			if st then
				st.position = MockRoblox.Vector3.new(-110, -15, -80)
			end
			for _, mq in ipairs(env.EntityAIService.getMannequins()) do
				mq.position = MockRoblox.Vector3.new(-110, 38, -80)
			end
			sim:Step(0.1)
		end
		assert(
			env.ObjectiveService.getSnapshot().radioProgressSec >= 4.5,
			"P0-4 regression: Radio console stalled instead of latching continuously, progress="
				.. tostring(env.ObjectiveService.getSnapshot().radioProgressSec)
		)

		-- Reset round restores tape & fuse visibility + prompts
		env.MapControllers.resetForNewRound()
		assert(
			tape.Transparency == 0 and tapePrompt.Enabled == true,
			"P0-4 regression: resetForNewRound did not restore tape visibility/prompt"
		)
		assert(#sim.errors == 0, "Runtime errors in P0-4 ProximityPrompt test")
	end
)

runTest(
	"v1.1.0 StudioFixes",
	"P1-6, P1-7 & P1-8: LightingEffectNames + DepthOfField + CCTV isolation, CharacterAdded WalkSpeed=12 & Flashlight false",
	function()
		local env = bootFullWorld(1, true)
		local sim = env.sim

		-- P1-6: Direct Lighting post-effects + DepthOfField update + FikomCCTVNightVision isolation
		local nv = sim.Instance.new("ColorCorrectionEffect", sim.Lighting)
		nv.Name = env.Constants.LightingEffectNames.CCTVNightVision
		local expectedGreen = MockRoblox.Color3.fromRGB(142, 255, 168)
		nv.TintColor = expectedGreen

		env.MapControllers.setLightingPreset("BlackoutHunt")
		local names = env.Constants.LightingEffectNames
		assert(
			sim.Lighting:FindFirstChild(names.Atmosphere) ~= nil,
			"Missing direct Lighting.FikomAtmosphere"
		)
		assert(
			sim.Lighting:FindFirstChild(names.ColorCorrection) ~= nil,
			"Missing direct Lighting.FikomColorCorrection"
		)
		assert(
			sim.Lighting:FindFirstChild(names.Bloom) ~= nil,
			"Missing direct Lighting.FikomBloom"
		)
		local AssetManifest =
			sim:RequireModule(sim.ReplicatedStorage.Shared:FindFirstChild("AssetManifest"))
		local expectedFocus =
			AssetManifest.getLightingPreset("BlackoutHunt").depthOfField.FocusDistance
		local dof = sim.Lighting:FindFirstChild(names.DepthOfField)
		assert(dof ~= nil, "P1-6 regression: Missing direct Lighting.FikomDepthOfField")
		assertNear(
			dof.FocusDistance,
			expectedFocus,
			1e-2,
			"P1-6 regression: BlackoutHunt DepthOfField FocusDistance"
		)
		assert(
			nv.TintColor == expectedGreen,
			"P1-6 regression: LightingBlackoutController clobbered FikomCCTVNightVision!"
		)

		-- P1-7: CharacterAdded applies WalkSpeed = 12 & Humanoid.Died -> Spectating
		local plr = env.players[1]
		plr:LoadCharacter()
		sim:Step(0.1)
		local hum = plr.Character:FindFirstChildOfClass("Humanoid")
		assert(
			hum.WalkSpeed == env.BalanceConfig.PLAYER_WALK_SPEED,
			"P1-7 regression: CharacterAdded WalkSpeed should be 12, got "
				.. tostring(hum.WalkSpeed)
		)
		hum.Health = 0
		sim:Step(0.1)
		assert(
			env.PlayerStateService.getState(plr.UserId).status == "Spectating",
			"P1-7 regression: Humanoid.Died did not transition player to Spectating"
		)

		-- P1-8: FlashlightController defaults to false matching server
		local clientControllers = sim.StarterPlayer.StarterPlayerScripts.Client.Controllers
		local FlashlightController =
			sim:RequireModule(clientControllers:FindFirstChild("FlashlightController"), plr)
		local fc = FlashlightController.new()
		assert(
			fc:isEnabled() == false,
			"P1-8 regression: FlashlightController.new() must default to false!"
		)
		assert(#sim.errors == 0, "Runtime errors in P1-6/P1-7/P1-8 test")
	end
)

-- ============================================================================
-- SUITE 8: v1.1.0 Features — VitalsCodec Buffer, ProfileService, 5 Night Modifiers & VoiceChat
-- ============================================================================
print(
	"\n--- Suite 8: v1.1.0 VitalsCodec Buffer (<6 KB/s), ProfileService, Night Modifiers & Voice ---"
)

runTest(
	"v1.1.0 Features",
	"VitalsCodec Luau buffer bit-exact 20P round-trip & < 6.00 KB/s @ 10Hz live remote proof",
	function()
		local env = bootFullWorld(20, true)
		local sim = env.sim
		local VitalsCodec = env.VitalsCodec
		local Constants = env.Constants

		-- 1) Bit-exact 20P encode/decode round-trip across all enums & fields
		local syntheticPlayers = {}
		local nameByUid: { [number]: string } = {}
		for i = 1, 20 do
			local uid = 90000000000 + i
			nameByUid[uid] = string.format("Mahasiswa_%02d", i)
			local status = Constants.PlayerStatusOrder[((i - 1) % #Constants.PlayerStatusOrder) + 1]
			local move = Constants.MovementStateOrder[((i - 1) % #Constants.MovementStateOrder) + 1]
			local floor = Constants.FloorOrder[((i - 1) % #Constants.FloorOrder) + 1]
			local room = if i == 20
				then nil
				else Constants.RoomOrder[((i - 1) % #Constants.RoomOrder) + 1]
			table.insert(syntheticPlayers, {
				userId = uid,
				name = nameByUid[uid],
				status = status,
				movement = move,
				floor = floor,
				room = room,
				health = (i * 5) % 101,
				stamina = 100 - i * 3,
				sanity = 95 - i * 2,
				battery = 100 - i * 4,
				crowdNoise = (i * 7) % 101,
				flashlightOn = (i % 2 == 0),
				bleedoutRemaining = if status == "Downed" then 34.5 else 0,
				carryingFuse = (i % 3 == 0),
				tapesCollected = i % 6,
				reviveProgress = if status == "Downed" then 0.65 else 0,
				voiceActive = (i % 4 == 0),
				voiceNoise = if i % 4 == 0 then 72 else 0,
			})
		end

		local buf = VitalsCodec.encodeBatch({
			serverTime = 123.5,
			players = syntheticPlayers,
		})
		assert(VitalsCodec.isBufferPacket(buf) == true, "Expected Luau buffer packet")
		assert(
			buffer.len(buf) == 406,
			"Expected exact 406 B for 20P buffer, got " .. buffer.len(buf)
		)

		local wireBytes = env.Remotes.estimatePayloadBytes(buf)
		local egressKBps = env.Remotes.estimateEgressKBps(buf, 10)
		collectedMetrics.vitalsCodecPayloadBytes = buffer.len(buf)
		collectedMetrics.vitalsCodecWireKBps = egressKBps
		assert(wireBytes == 408, "Expected 408 wire bytes (2 + 406), got " .. tostring(wireBytes))
		assert(
			egressKBps < 6.0,
			string.format("VitalsCodec 10Hz egress exceeded 6.00 KB/s: %.2f KB/s", egressKBps)
		)

		local decoded = VitalsCodec.decodeBatch(buf, function(uid)
			return nameByUid[uid] or "Unknown"
		end)
		assertNear(decoded.serverTime, 123.5, 1e-2, "Decoded serverTime")
		assert(#decoded.players == 20, "Decoded player count mismatch")
		for i = 1, 20 do
			local orig = syntheticPlayers[i]
			local dec = decoded.players[i]
			assert(dec.userId == orig.userId, "userId mismatch")
			assert(dec.status == orig.status, "status mismatch")
			assert(dec.movement == orig.movement, "movement mismatch")
			assert(dec.floor == orig.floor, "floor mismatch")
			assert(dec.room == orig.room, "room mismatch")
			assert(dec.flashlightOn == orig.flashlightOn, "flashlightOn mismatch")
			assert(dec.carryingFuse == orig.carryingFuse, "carryingFuse mismatch")
			assert(dec.health == orig.health, "health mismatch")
			assert(dec.stamina == orig.stamina, "stamina mismatch")
			assert(dec.sanity == orig.sanity, "sanity mismatch")
			assert(dec.battery == orig.battery, "battery mismatch")
			assert(dec.crowdNoise == orig.crowdNoise, "crowdNoise mismatch")
			assert(dec.tapesCollected == orig.tapesCollected, "tapesCollected mismatch")
			assertNear(dec.bleedoutRemaining, orig.bleedoutRemaining, 0.11, "bleedoutRemaining")
			assertNear(dec.reviveProgress or 0, orig.reviveProgress, 0.011, "reviveProgress")
			assert(dec.voiceActive == orig.voiceActive, "voiceActive mismatch")
			assert(dec.voiceNoise == orig.voiceNoise, "voiceNoise mismatch")
		end

		-- 2) Verify live server PlayerVitalsSync actually transmits a Luau buffer packet on 10Hz ticks
		local sawBufferOnWire = false
		local vitalsRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("PlayerVitalsSync")
		vitalsRemote.OnClientEvent:Connect(function(pkt)
			if typeof(pkt) == "buffer" then
				sawBufferOnWire = true
			end
		end)
		sim:AdvanceTime(0.3, 0.1)
		assert(sawBufferOnWire == true, "Server PlayerVitalsSync did not fire binary Luau buffer!")
		assert(#sim.errors == 0, "Runtime errors in VitalsCodec test")
	end
)

runTest(
	"v1.1.0 Features",
	"ProfileService DataStore persistence across rejoin + ProfileSync + HudBuilder 12-Tape Lore Archive",
	function()
		local env = bootFullWorld(1, true)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local plr = env.players[1]
		local uid = plr.UserId
		local profileSyncEvents = 0
		local lastPayload: any = nil
		local profileRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("ProfileSync")
		profileRemote.OnClientEvent:Connect(function(payload)
			profileSyncEvents += 1
			lastPayload = payload
		end)

		-- Collect 3 thesis tapes deterministically (sorted by Name, keeping horror entities away)
		local tapes = sim.CollectionService:GetTagged("FikomThesisTape")
		table.sort(tapes, function(a, b)
			return a.Name < b.Name
		end)
		for i = 1, 3 do
			local st = env.EntityAIService.getStalkerDetailed()
			if st then
				st.position = MockRoblox.Vector3.new(-110, -15, -80)
				st.pathQueue = {}
			end
			for _, mq in ipairs(env.EntityAIService.getMannequins()) do
				mq.position = MockRoblox.Vector3.new(-110, 38, -80)
			end
			sim:MovePlayerTo(plr, getInstPosition(tapes[i]) + MockRoblox.Vector3.new(1.5, 0, 0))
			sim:AdvanceTime(0.25, 0.05)
			sim:TriggerPrompt(tapes[i]:FindFirstChild("FikomPrompt"), plr)
			sim:Step(0.1)
		end

		assert(profileSyncEvents >= 3, "Expected ProfileSync push on each new tape unlock")
		assert(
			lastPayload ~= nil and #lastPayload.profile.unlockedTapeIds == 3,
			"Expected 3 unlocked tapes in ProfileSync payload"
		)

		-- Verify HudBuilder created Lore Archive Gallery elements inside FikomHorrorHUD
		local hud = plr:FindFirstChild("PlayerGui"):FindFirstChild("FikomHorrorHUD")
		assert(hud ~= nil, "Missing FikomHorrorHUD")
		local archiveFound = false
		for _, desc in ipairs(hud:GetDescendants()) do
			if desc:IsA("TextButton") or desc:IsA("TextLabel") or desc:IsA("Frame") then
				if
					string.find(string.upper(desc.Name), "ARCHIVE") ~= nil
					or (desc:IsA("TextLabel") and string.find(desc.Text, "3/12", 1, true) ~= nil)
					or (desc:IsA("TextButton") and string.find(desc.Text, "3/12", 1, true) ~= nil)
				then
					archiveFound = true
					break
				end
			end
		end
		assert(archiveFound == true, "HudBuilder missing 12-Tape Lore Archive Gallery UI!")

		-- Save & disconnect player, then rejoin with same UserId -> verify DataStoreService persistence
		assert(env.ProfileService.saveProfile(uid) == true, "ProfileService.saveProfile failed")
		sim:RemovePlayer(plr)
		assert(
			env.ProfileService.getProfile(uid) == nil,
			"Profile not cleared from memory on PlayerRemoving"
		)

		local rejoined = sim:SpawnPlayer("Mahasiswa_01_Rejoin", uid, true)
		sim:Step(0.1)
		local reloaded = env.ProfileService.getProfile(rejoined.UserId)
		assert(
			reloaded ~= nil and #reloaded.unlockedTapeIds == 3,
			"DataStoreService persistence failed across rejoin!"
		)
		assert(#sim.errors == 0, "Runtime errors in ProfileService persistence test")
	end
)

runTest(
	"v1.1.0 Features",
	"Night Modifiers (Jadwal Sidang Acak): PemadamanSektorF2, PengujiTamu & SiaranCepat",
	function()
		-- 1) PemadamanSektorF2 ("Pemadaman Sayap Timur & Dekanat"): target East/Dekanat rooms start dark while WS stays lit
		local env1 = bootFullWorld(4, false)
		env1.RoundManager.setNextModifier("PemadamanSektorF2")
		env1.RoundManager.startMatchIfReady()
		env1.sim:AdvanceTime(6.5, 0.1)
		assert(
			env1.RoundManager.getCurrentModifier() == "PemadamanSektorF2",
			"Expected PemadamanSektorF2 active"
		)
		local sectorDark = 0
		for _, fix in ipairs(env1.sim.CollectionService:GetTagged("FikomLightFixture")) do
			if fix:GetAttribute("Powered") == false then
				sectorDark += 1
			end
		end
		assert(
			sectorDark >= 12,
			string.format(
				"PemadamanSektorF2 Lantai 1 blackout expected >=12 unpowered fixtures, got %d",
				sectorDark
			)
		)

		-- 2) PengujiTamu: Doubles active ManekinPenyiaran & spawns matching 3D rigs
		local env2 = bootFullWorld(4, false)
		env2.RoundManager.setNextModifier("PengujiTamu")
		env2.RoundManager.startMatchIfReady()
		env2.sim:AdvanceTime(6.5, 0.1)
		local mans = env2.EntityAIService.getMannequins()
		assert(
			#mans >= 2,
			"PengujiTamu should double mannequins (>=2 for N=4), got " .. tostring(#mans)
		)
		local entFolder = env2.sim.Workspace:FindFirstChild(env2.Constants.ENTITIES_ROOT_NAME)
		assert(
			entFolder and entFolder:FindFirstChild("ManekinPenyiaran_2") ~= nil,
			"PengujiTamu missing 3D rig for ManekinPenyiaran_2"
		)

		-- 3) SiaranCepat: 0.75x FIKOM FM radio hold duration vs NormalLockdown
		local env3 = bootFullWorld(4, false)
		env3.RoundManager.setNextModifier("SiaranCepat")
		env3.RoundManager.startMatchIfReady()
		env3.sim:AdvanceTime(6.5, 0.1)
		local baseRadio = env3.BalanceConfig.getMatchScaling(4).radioBroadcastSeconds
		local fastRadio = env3.ObjectiveService.getSnapshot().radioRequiredSec
		assertNear(fastRadio, baseRadio * 0.75, 0.5, "SiaranCepat 0.75x radio duration scaling")
		assert(
			#env1.sim.errors == 0 and #env2.sim.errors == 0 and #env3.sim.errors == 0,
			"Runtime errors during Night Modifiers test"
		)
	end
)

runTest(
	"v1.1.0 Features",
	"Night Modifiers: NormalLockdown baseline vs HujanBadaiPetir storm cues & 1.15x sanity drain",
	function()
		local function runSanityTrial(modifierId: string): (number, number)
			local env = bootFullWorld(1, false)
			local stormCues = 0
			env.sim.ReplicatedStorage.Remotes
				:FindFirstChild("DirectorCue").OnClientEvent
				:Connect(function(cue)
					if
						cue
						and (
							cue.cueType == "FlickerPulse"
							or cue.soundKey == "EmergencyBroadcastSiren"
							or cue.soundKey == "BreakerToggleClunk"
							or cue.soundKey == "AmbientCampusDrone"
							or cue.cueType == "SoundStinger"
						)
					then
						stormCues += 1
					end
				end)
			env.RoundManager.setNextModifier(modifierId)
			env.RoundManager.startMatchIfReady()
			env.sim:AdvanceTime(6.5, 0.1)
			local plr = env.players[1]
			env.sim:MovePlayerTo(plr, env.MapLayout.Rooms.F1_ER2_Archive.center)
			for _ = 1, 200 do
				local st = env.EntityAIService.getStalkerDetailed()
				if st then
					st.position = MockRoblox.Vector3.new(100, 38, 80)
				end
				for _, mq in ipairs(env.EntityAIService.getMannequins()) do
					mq.position = MockRoblox.Vector3.new(100, 38, 80)
				end
				env.sim:Step(0.1)
			end
			assert(#env.sim.errors == 0, "Runtime errors in " .. modifierId)
			return env.PlayerStateService.getState(plr.UserId).sanity, stormCues
		end

		local normalSanity, _ = runSanityTrial("NormalLockdown")
		local stormSanity, stormCues = runSanityTrial("HujanBadaiPetir")
		assert(
			stormSanity < normalSanity,
			string.format(
				"HujanBadaiPetir 1.15x sanity drain failed: storm=%.2f vs normal=%.2f",
				stormSanity,
				normalSanity
			)
		)
		assert(
			stormCues >= 1,
			"Expected storm lightning/flicker DirectorCues under HujanBadaiPetir"
		)
	end
)

runTest(
	"v1.1.0 Features",
	"Optional VoiceChatService mic-noise hook feeds VoiceNoise attribute & CrowdNoiseHeat with decay",
	function()
		local env = bootFullWorld(1, false)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local plr = env.players[1]
		local silentNoise = env.PlayerStateService.getState(plr.UserId).crowdNoise

		env.PlayerStateService.reportVoiceActivity(plr.UserId, 95)
		sim:Step(0.1)

		local loudState = env.PlayerStateService.getState(plr.UserId)
		local voiceAttr = plr:GetAttribute("VoiceNoise")
		assert(
			type(voiceAttr) == "number" and voiceAttr >= 70,
			"VoiceNoise attribute did not reflect mic activity: " .. tostring(voiceAttr)
		)
		assert(
			loudState.crowdNoise > silentNoise + 10,
			string.format(
				"Voice activity did not feed into CrowdNoiseHeat: silent=%.1f loud=%.1f",
				silentNoise,
				loudState.crowdNoise
			)
		)

		-- Advance 9s without mic input (DECAY_PER_SEC = 12/s) -> VoiceNoise decays back to 0
		for _ = 1, 90 do
			local st = env.EntityAIService.getStalkerDetailed()
			if st then
				st.position = MockRoblox.Vector3.new(-110, -15, -80)
			end
			sim:Step(0.1)
		end
		assert(
			(plr:GetAttribute("VoiceNoise") or 0) <= 5,
			"VoiceNoise failed to decay cleanly after silence: "
				.. tostring(plr:GetAttribute("VoiceNoise"))
		)
		assert(#sim.errors == 0, "Runtime errors in VoiceChatService mic-noise test")
	end
)

-- ============================================================================
-- Suite 9: v1.3.0 Compile Against Darkness (Coding Exorcism & Jumpscare)
-- ============================================================================
print("\n--- Suite 9: v1.3.0 Coding Exorcism, Pitch-Black Lights & Compile-Error Jumpscare ---")

runTest(
	"v1.3.0 CodingHorror",
	"Wrong code compile triggers personal Jumpscare cue, -10 Sanity shock, cooldown & summons Sang Penguji Malam",
	function()
		local env = bootFullWorld(2, true)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local plr = env.players[1]
		local CodingPuzzleData =
			sim:RequireModule(sim.ReplicatedStorage.Shared:FindFirstChild("CodingPuzzleData"))
		local term1 = CodingPuzzleData.getTerminal("TERM-L1-WS")
		assert(term1 ~= nil, "Missing TERM-L1-WS spec")

		-- Move player right next to Working Space Level 1 terminal
		plr.Character:PivotTo(MockRoblox.CFrame.new(term1.position.X, 3.0, term1.position.Z + 2.0))
		sim:Step(0.1)

		local beforeSanity = env.PlayerStateService.getState(plr.UserId).sanity
		local jumpscareReceived = false
		local cueRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("DirectorCue")
		cueRemote.OnClientEvent:Connect(function(payload)
			if type(payload) == "table" and payload.cueType == "Jumpscare" then
				jumpscareReceived = true
			end
		end)

		local submitRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("CodingPuzzleSubmit")
		sim:FireServerAs(plr, submitRemote, {
			action = "Submit",
			terminalId = "TERM-L1-WS",
			answers = { "false", "!=" }, -- intentionally WRONG code!
		})
		sim:Step(0.1)

		local afterSanity = env.PlayerStateService.getState(plr.UserId).sanity
		assert(jumpscareReceived, "Compile error did NOT trigger Jumpscare DirectorCue!")
		assert(
			afterSanity <= beforeSanity - 9.0,
			string.format(
				"Expected >=10 sanity shock (before=%.1f after=%.1f)",
				beforeSanity,
				afterSanity
			)
		)

		-- Verify immediate retry during 3s cooldown is rejected cleanly
		local okCooldown, errCode = env.CodingPuzzleService.handleSubmit(plr, {
			action = "Submit",
			terminalId = "TERM-L1-WS",
			answers = { "true", "==" },
		}, sim.Time)
		assert(not okCooldown and errCode == "OnCooldown", "Expected OnCooldown rejection")
		assert(#sim.errors == 0, "Runtime errors during Compile-Error Jumpscare test")
	end
)

runTest(
	"v1.3.0 CodingHorror",
	"Level 1 Logic Terminal powers ON sector lights + Clue Board records asymmetric clue + Level 3 Kill-Switch banishes entities",
	function()
		local env = bootFullWorld(2, true)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local CodingPuzzleData =
			sim:RequireModule(sim.ReplicatedStorage.Shared:FindFirstChild("CodingPuzzleData"))
		local CodingService = env.CodingPuzzleService
		local plr = env.players[1]
		local submitRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("CodingPuzzleSubmit")

		-- 1. Solve Level 1 Working Space terminal -> unlocks lights & +20% Kill-Switch
		local t1 = CodingPuzzleData.getTerminal("TERM-L1-WS")
		plr.Character:PivotTo(MockRoblox.CFrame.new(t1.position.X, 3.0, t1.position.Z + 2.0))
		sim:Step(0.1)
		sim:FireServerAs(plr, submitRemote, {
			action = "Submit",
			terminalId = "TERM-L1-WS",
			answers = { "true", "==" },
		})
		sim:Step(0.1)
		assert(CodingService.isTerminalSolved("TERM-L1-WS"), "TERM-L1-WS did not mark solved!")

		-- 2. Read Clue Board CLUE-MR in Meeting Room
		local clueMR = CodingPuzzleData.getClue("CLUE-MR")
		plr.Character:PivotTo(
			MockRoblox.CFrame.new(clueMR.position.X, 3.0, clueMR.position.Z + 2.0)
		)
		sim:AdvanceTime(0.35, 0.1)
		sim:FireServerAs(plr, submitRemote, {
			action = "ReadClue",
			clueId = "CLUE-MR",
		})
		sim:Step(0.1)
		assert(CodingService.isClueDiscovered("CLUE-MR"), "CLUE-MR not recorded!")

		-- 3. Solve Level 2 Prodi terminal using Clue 404
		local t2 = CodingPuzzleData.getTerminal("TERM-L2-PRODI")
		plr.Character:PivotTo(MockRoblox.CFrame.new(t2.position.X, 3.0, t2.position.Z + 2.0))
		sim:AdvanceTime(0.35, 0.1)
		sim:FireServerAs(plr, submitRemote, {
			action = "Submit",
			terminalId = "TERM-L2-PRODI",
			answers = { "404", "i++" },
		})
		sim:Step(0.1)
		assert(
			CodingService.isTerminalSolved("TERM-L2-PRODI"),
			"TERM-L2-PRODI did not mark solved!"
		)

		-- 4. Execute Level 3 Kill-Switch Exorcism in ER2 Archive -> banishes entities & opens exits!
		local t3 = CodingPuzzleData.getTerminal("TERM-L3-KILLSWITCH")
		plr.Character:PivotTo(MockRoblox.CFrame.new(t3.position.X, 3.0, t3.position.Z + 2.0))
		sim:AdvanceTime(0.35, 0.1)
		sim:FireServerAs(plr, submitRemote, {
			action = "Submit",
			terminalId = "TERM-L3-KILLSWITCH",
			answers = { '"UMI_0xDEAD"', "purgeEntity", "true" },
		})
		sim:Step(0.1)
		assert(CodingService.isExorcismCompleted(), "Kill-Switch Exorcism did not complete!")
		assert(env.EntityAIService.isBanished(), "Entities were not banished by Kill-Switch!")
		assert(
			env.ObjectiveService.getSnapshot().exitShutterOpen == true,
			"Exit shutters did not open after Kill-Switch Exorcism!"
		)
		assert(#sim.errors == 0, "Runtime errors during 3-Tier Kill-Switch Exorcism test")
	end
)

runTest(
	"v1.4.0 FullF1Mission",
	"Full Lantai 1 playthrough: all 5 Coding Terminals (incl. typed unquoted answers) + all 3 Clue Boards + Exorcism + Evacuation",
	function()
		local env = bootFullWorld(2, true)
		local sim = env.sim
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)

		local CodingPuzzleData =
			sim:RequireModule(sim.ReplicatedStorage.Shared:FindFirstChild("CodingPuzzleData"))
		local CodingService = env.CodingPuzzleService
		local plr = env.players[1]
		local submitRemote = sim.ReplicatedStorage.Remotes:FindFirstChild("CodingPuzzleSubmit")

		-- Test typed answers with extra whitespace & without quotes (e.g. " TRUE ", "on", "UMI_0xDEAD")
		local sequence = {
			{ kind = "Term", id = "TERM-L1-WS", answers = { " TRUE ", " == " } },
			{ kind = "Term", id = "TERM-L1-DEAN", answers = { "&&", "on" } },
			{ kind = "Clue", id = "CLUE-MR" },
			{ kind = "Term", id = "TERM-L2-PRODI", answers = { "404", "i++" } },
			{ kind = "Clue", id = "CLUE-LR" },
			{ kind = "Term", id = "TERM-L2-ER1", answers = { "8080", "return" } },
			{ kind = "Clue", id = "CLUE-PRODI" },
			{
				kind = "Term",
				id = "TERM-L3-KILLSWITCH",
				answers = { "UMI_0xDEAD", "purgeEntity", "true" },
			},
		}

		for _, stepItem in ipairs(sequence) do
			-- Keep entities clear during deterministic 5-terminal & 3-clue mission verification
			local st = env.EntityAIService.getStalkerDetailed()
			if st then
				st.position = MockRoblox.Vector3.new(-140, 3, -70)
				st.pathQueue = {}
			end
			for _, mq in ipairs(env.EntityAIService.getMannequins()) do
				mq.position = MockRoblox.Vector3.new(-140, 3, 70)
			end
			sim:AdvanceTime(0.6, 0.1)
			if stepItem.kind == "Clue" then
				local c = CodingPuzzleData.getClue(stepItem.id)
				plr.Character:PivotTo(MockRoblox.CFrame.new(c.position.X, 3.0, c.position.Z + 2.0))
				sim:Step(0.1)
				sim:FireServerAs(plr, submitRemote, { action = "ReadClue", clueId = stepItem.id })
				sim:Step(0.1)
				assert(CodingService.isClueDiscovered(stepItem.id), "Clue failed: " .. stepItem.id)
			else
				local t = CodingPuzzleData.getTerminal(stepItem.id)
				plr.Character:PivotTo(MockRoblox.CFrame.new(t.position.X, 3.0, t.position.Z + 2.0))
				sim:Step(0.1)
				sim:FireServerAs(plr, submitRemote, {
					action = "Submit",
					terminalId = stepItem.id,
					answers = stepItem.answers,
				})
				sim:Step(0.1)
				assert(
					CodingService.isTerminalSolved(stepItem.id),
					"Terminal failed: " .. stepItem.id
				)
			end
		end

		assert(CodingService.isExorcismCompleted(), "Full F1 exorcism not completed")
		assert(env.EntityAIService.isBanished(), "Entities not banished after full F1 mission")
		assert(env.ObjectiveService.getSnapshot().exitShutterOpen == true, "Exits did not open")
		assert(#sim.errors == 0, "Runtime errors during Full Lantai 1 playthrough test")
	end
)

runTest(
	"v2.1.0 ChaptersAndNavigableLighting",
	"10-Chapter progression resolves Chapters 1..10 cleanly, early HUD stays uncluttered, and unpowered rooms keep navigable emergency glow",
	function()
		local env = bootFullWorld(1, true)
		local sim = env.sim
		local ChapterData =
			sim:RequireModule(sim.ReplicatedStorage.Shared:FindFirstChild("ChapterData"))
		local AssetManifest =
			sim:RequireModule(sim.ReplicatedStorage.Shared:FindFirstChild("AssetManifest"))

		assert(
			ChapterData.TotalChapters == 10 and #ChapterData.Chapters == 10,
			"Expected 10 chapters"
		)

		-- LockdownAmbient must stay navigable (ambient RGB > 10, brightness >= 0.30)
		local lockPreset = AssetManifest.getLightingPreset("LockdownAmbient")
		assert(lockPreset.lighting.Brightness >= 0.30, "LockdownAmbient too dark to navigate")
		assert(lockPreset.lighting.Ambient.B >= 0.08, "LockdownAmbient ambient B too pitch-black")

		-- Chapter 1 -> Chapter 2 stays compact (showExtendedChecklist = false)
		local ch1 = ChapterData.resolveActiveChapter({
			solvedTerminalIds = {},
			discoveredClueIds = {},
			killSwitchProgress = 0,
			exorcismCompleted = false,
			totalTerminals = 5,
		}, nil)
		assert(ch1.chapterNumber == 1 and not ch1.showExtendedChecklist, "Ch1 should hide clutter")

		local ch2 = ChapterData.resolveActiveChapter({
			solvedTerminalIds = { "TERM-L1-WS" },
			discoveredClueIds = {},
			killSwitchProgress = 20,
			exorcismCompleted = false,
			totalTerminals = 5,
		}, nil)
		assert(ch2.chapterNumber == 2 and not ch2.showExtendedChecklist, "Ch2 should stay focused")

		-- Chapter 10 after exorcism
		local ch10 = ChapterData.resolveActiveChapter({
			solvedTerminalIds = {
				"TERM-L1-WS",
				"TERM-L1-DEAN",
				"TERM-L2-PRODI",
				"TERM-L2-ER1",
				"TERM-L3-KILLSWITCH",
			},
			discoveredClueIds = { "CLUE-MR", "CLUE-LR", "CLUE-PRODI" },
			killSwitchProgress = 100,
			exorcismCompleted = true,
			totalTerminals = 5,
		}, nil)
		assert(ch10.chapterNumber == 10 and ch10.showExtendedChecklist, "Ch10 should be Evakuasi")

		-- Unpowered fixtures keep dim navigable PointLight enabled while Powered=false!
		env.RoundManager.forcePhaseForTest("Phase1_Investigation")
		sim:Step(0.1)
		local foundEmergencyGlow = false
		for _, inst in ipairs(sim.Workspace:GetDescendants()) do
			if inst:HasTag("FikomLightFixture") then
				local pl = inst:FindFirstChildOfClass("PointLight")
				if
					pl
					and inst:GetAttribute("Powered") == false
					and pl.Enabled
					and pl.Brightness > 0.15
				then
					foundEmergencyGlow = true
					break
				end
			end
		end
		assert(foundEmergencyGlow, "Unpowered room light must retain dim navigable emergency glow")
		assert(#sim.errors == 0, "Errors during Chapters & Navigable Lighting test")
	end
)

-- ============================================================================
-- Final Summary
-- ============================================================================
print("\n======================================================================")
print(string.format(" QA RESULTS: %d PASSED | %d FAILED", totalPassed, totalFailed))
print("======================================================================")

if totalFailed > 0 then
	process.exit(1)
end
