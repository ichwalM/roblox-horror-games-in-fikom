-- Headless Luau Test Suite & 20-Player Simulation Harness ("MALAM DI GEDUNG FIKOM")
-- Owned exclusively by qa-lead.
-- Executes under Lune 0.11.2 (`lune run tests/run_all.luau`).
-- Wave 1: Verifies MockRoblox runtime + locked Wave 1 Shared Contracts.
-- Wave 2/3: Expands automatically to verify 4-floor Gedung FIKOM map, anti-exploit Remotes,
--           Entity AI, and full 20-player cooperative round lifecycle & <28 KB/s egress budget.

local fs = require("@lune/fs")
local process = require("@lune/process")
local MockRoblox = require("./mock_roblox")

local totalPassed = 0
local totalFailed = 0
local failureDetails: { string } = {}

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

		-- Have all 20 players fire InteractRequest & FlashlightAimUnreliable to Server
		for i, plr in ipairs(players) do
			runtime:FireServerAs(plr, reliable, "ToggleDoor_" .. tostring(i))
			runtime:FireServerAs(plr, unreliable, { pitchDeg = -5, yawDeg = i * 15 })
		end

		local countReceived = 0
		for _ in pairs(serverReceivedFrom) do
			countReceived += 1
		end
		assert(countReceived == 20, "Server should receive distinct events from all 20 players")

		-- Targeted FireClient should ONLY wake player 7
		syncEvent:FireClient(players[7], { step = 10 })
		assert(perClientInbox[players[7].UserId] == 10, "Targeted FireClient failed for player 7")
		assert(perClientInbox[players[1].UserId] == nil, "Targeted FireClient leaked to player 1")

		-- FireAllClients should deliver to all 20 players and account bandwidth per client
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
	"Constants.luau matches 20P capacity, 4 floors, 21 rooms, 14 tags, 11 remotes, 6 phases",
	function()
		assert(Constants.MAX_PLAYERS == 20, "MAX_PLAYERS must be 20")
		assert(Constants.MIN_PLAYERS_TO_START == 1, "MIN_PLAYERS_TO_START must be 1")
		assert(Constants.NETWORK_HZ == 10, "NETWORK_HZ must be 10")
		assert(Constants.MAX_EGRESS_KBPS_PER_CLIENT == 28, "MAX_EGRESS_KBPS_PER_CLIENT must be 28")

		local expectedFolders = {
			B1 = "Basement_B1",
			F1 = "Floor1_LobbyTUAuditorium",
			F2 = "Floor2_ClassesAndLabs",
			F3 = "Floor3_BroadcastingWing",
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
			roomCount == 21,
			"Expected 21 canonical Gedung FIKOM rooms, got " .. tostring(roomCount)
		)

		local tagCount = 0
		for _ in pairs(Constants.Tags) do
			tagCount += 1
		end
		assert(
			tagCount == 14,
			"Expected 14 canonical CollectionService tags, got " .. tostring(tagCount)
		)

		local remoteCount = 0
		for _ in pairs(Constants.Remotes) do
			remoteCount += 1
		end
		assert(remoteCount == 11, "Expected 11 canonical Remotes, got " .. tostring(remoteCount))
		assert(
			Constants.UnreliableRemotes.FlashlightAimUnreliable == true,
			"FlashlightAimUnreliable must be marked as UnreliableRemoteEvent"
		)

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

		-- Anti-zerg quadratic noise penalty above 5 players
		local noise4 = BalanceConfig.calculateCrowdNoise(4, 0)
		local noise5 = BalanceConfig.calculateCrowdNoise(5, 0)
		local noise6 = BalanceConfig.calculateCrowdNoise(6, 0)
		local noise8 = BalanceConfig.calculateCrowdNoise(8, 2)
		assert(
			noise6 - noise5 > (noise5 - noise4) * 2,
			"Expected steep anti-zerg spike above 5 nearby players"
		)
		assert(
			BalanceConfig.getNoiseBand(noise8) == "ZergBeacon",
			"8 clustered players must trigger ZergBeacon band"
		)

		-- SquadSanityAura reduces dark sanity drain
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
		assert(
			#soundIds >= 20,
			"Expected >= 20 procedural sound recipes, got " .. tostring(#soundIds)
		)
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
	"LoreData.luau 12 Skripsi Tapes, 21 RoomSigns, 8 CCTV cameras & Entity dossiers",
	function()
		assert(
			#LoreData.ThesisTapes == 12,
			"Expected 12 ThesisTapes, got " .. tostring(#LoreData.ThesisTapes)
		)
		local perFloorCounts = { B1 = 0, F1 = 0, F2 = 0, F3 = 0 }
		for _, tape in ipairs(LoreData.ThesisTapes) do
			assert(type(tape.id) == "string" and #tape.id > 0, "Invalid tape.id")
			assert(
				Constants.Floors[tape.floor] ~= nil,
				"Tape has invalid floor: " .. tostring(tape.floor)
			)
			assert(
				Constants.Rooms[tape.room] ~= nil,
				"Tape has invalid room: " .. tostring(tape.room)
			)
			assert(
				type(tape.transcript) == "string" and #tape.transcript > 20,
				"Tape transcript too short: " .. tape.id
			)
			perFloorCounts[tape.floor] += 1
		end
		for floorId, c in pairs(perFloorCounts) do
			assert(c == 3, string.format("Expected 3 ThesisTapes on floor %s, got %d", floorId, c))
		end

		for roomId in pairs(Constants.Rooms) do
			local sign = LoreData.getSignage(roomId)
			assert(sign ~= nil, "Missing Indonesian RoomSign for " .. roomId)
		end

		assert(
			#LoreData.CCTVCameras == 8,
			"Expected 8 CCTV cameras, got " .. tostring(#LoreData.CCTVCameras)
		)
		for _, camId in ipairs(Constants.CameraIds) do
			assert(LoreData.getCameraById(camId) ~= nil, "Missing CCTV camera spec for " .. camId)
		end

		assert(
			LoreData.getEntityDossier("SangPengujiMalam") ~= nil,
			"Missing SangPengujiMalam dossier"
		)
		assert(
			LoreData.getEntityDossier("ManekinPenyiaran") ~= nil,
			"Missing ManekinPenyiaran dossier"
		)

		for phaseName in pairs(Constants.RoundPhases) do
			assert(
				LoreData.getPhasePrompt(phaseName) ~= nil,
				"Missing Indonesian PhasePrompt for " .. phaseName
			)
		end
	end
)

-- ============================================================================
-- SUITE 3: Wave 2/3 Production Integration & 20-Player Match Simulation Gate
-- ============================================================================
local hasWave2Server = fs.isDir("src/Server")
local hasWave2Client = fs.isDir("src/Client")

if hasWave2Server and hasWave2Client then
	print("\n--- Suite 3: Wave 2/3 Full Server/Client Boot & 20P Simulation Smoke ---")
	runTest(
		"Wave2Integration",
		"Boot full Rojo project with 20 concurrent simulated players",
		function()
			local sim = MockRoblox.new({ quiet = true })
			sim:LoadRojoProject("default.project.json")
			local serverCount = sim:BootServer()
			assert(serverCount >= 1, "Expected >= 1 Server entry script in ServerScriptService")
			local lobby = sim:SpawnLobby(20, true)
			assert(#lobby == 20, "Expected 20 spawned players")
			sim:AdvanceTime(5.0, 0.1)
			assert(
				#sim.errors == 0,
				"Runtime errors during 20P boot: " .. table.concat(sim.errors, "\n")
			)
		end
	)
else
	print(
		"\n[INFO] Wave 2 directories (src/Server, src/Client) not merged yet — Wave 2/3 20P full match suite armed for Checkpoint 2."
	)
end

-- ============================================================================
-- Final Summary
-- ============================================================================
print("\n======================================================================")
print(string.format(" QA RESULTS: %d PASSED | %d FAILED", totalPassed, totalFailed))
print("======================================================================")

if totalFailed > 0 then
	process.exit(1)
end
