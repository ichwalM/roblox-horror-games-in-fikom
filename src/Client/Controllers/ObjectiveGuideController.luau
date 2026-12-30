--!strict
--[[
	ObjectiveGuideController.luau
	v1.4.0 Lantai 1 Navigation & Mission Hint Guide for "MALAM DI GEDUNG FIKOM".
	Creates subtle 3D world BillboardGui waypoints (label + live distance in meters)
	pointing to active Coding Terminals, needed Clue Boards, and Exit Shutters once unlocked,
	so players never get lost in pitch-black 29-room Lantai 1!
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChapterData = require(Shared:WaitForChild("ChapterData"))
local CodingPuzzleData = require(Shared:WaitForChild("CodingPuzzleData"))
local Types = require(Shared:WaitForChild("Types"))

type WaypointEntry = {
	id: string,
	kind: "Terminal" | "Clue" | "Exit",
	title: string,
	color: Color3,
	position: Vector3,
	holder: BasePart,
	gui: BillboardGui,
	label: TextLabel,
}

export type Controller = {
	start: (self: Controller) -> (),
	updateCodingState: (self: Controller, payload: Types.CodingPuzzleSyncPayload) -> (),
	getNextMissionHint: (self: Controller) -> string,
	step: (self: Controller, dt: number) -> (),
	destroy: (self: Controller) -> (),
}

local ObjectiveGuideController = {}
ObjectiveGuideController.__index = ObjectiveGuideController

function ObjectiveGuideController.new(): Controller
	local self = setmetatable({
		_folder = nil :: Folder?,
		_entries = {} :: { [string]: WaypointEntry },
		_solvedSet = {} :: { [string]: boolean },
		_clueSet = {} :: { [string]: boolean },
		_exorcismDone = false,
		_accum = 0,
	}, ObjectiveGuideController)
	return (self :: any) :: Controller
end

function ObjectiveGuideController._ensureFolder(self: any): Folder
	if self._folder and self._folder.Parent ~= nil then
		return self._folder
	end
	local existing = Workspace:FindFirstChild("FikomClientWaypoints")
	if existing and existing:IsA("Folder") then
		self._folder = existing
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "FikomClientWaypoints"
	folder.Parent = Workspace
	self._folder = folder
	return folder
end

function ObjectiveGuideController._addMarker(
	self: any,
	id: string,
	kind: "Terminal" | "Clue" | "Exit",
	title: string,
	color: Color3,
	position: Vector3
)
	local folder = self:_ensureFolder()
	local holder = Instance.new("Part")
	holder.Name = "WP_" .. id
	holder.Size = Vector3.new(0.4, 0.4, 0.4)
	holder.Position = position + Vector3.new(0, 4.8, 0)
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanTouch = false
	holder.CanQuery = false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Parent = folder

	local bb = Instance.new("BillboardGui")
	bb.Name = "WaypointBillboard"
	bb.Size = UDim2.fromOffset(190, 42)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 240
	bb.Parent = holder

	local lbl = Instance.new("TextLabel")
	lbl.Name = "WaypointLabel"
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(8, 12, 14)
	lbl.BackgroundTransparency = 0.35
	lbl.BorderSizePixel = 0
	lbl.Font = Enum.Font.RobotoMono
	lbl.TextSize = 12
	lbl.TextColor3 = color
	lbl.Text = title
	lbl.TextWrapped = true
	lbl.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = lbl

	self._entries[id] = {
		id = id,
		kind = kind,
		title = title,
		color = color,
		position = position,
		holder = holder,
		gui = bb,
		label = lbl,
	}
end

function ObjectiveGuideController.start(self: any)
	for _, t in ipairs(CodingPuzzleData.Terminals) do
		local col = if t.tierNumber == 1
			then Color3.fromRGB(64, 240, 140)
			elseif t.tierNumber == 2 then Color3.fromRGB(255, 200, 74)
			else Color3.fromRGB(255, 78, 78)
		local tag = if t.isKillSwitch
			then "[FINAL] KILL-SWITCH ER2"
			else string.format("[LV.%d] %s", t.tierNumber, t.title)
		self:_addMarker(t.id, "Terminal", tag, col, t.position)
	end

	for _, c in ipairs(CodingPuzzleData.ClueBoards) do
		self:_addMarker(
			c.id,
			"Clue",
			string.format("[CLUE] %s", c.title),
			Color3.fromRGB(110, 215, 255),
			c.position
		)
	end

	self:_addMarker(
		"EXIT-01",
		"Exit",
		"[EVAKUASI!] GERBANG UTAMA OS",
		Color3.fromRGB(64, 255, 132),
		Vector3.new(-32, 4, 82)
	)

	self:_refreshVisibility()
end

function ObjectiveGuideController._refreshVisibility(self: any)
	local solvedNonKill = 0
	for _, t in ipairs(CodingPuzzleData.Terminals) do
		if not t.isKillSwitch and self._solvedSet[t.id] then
			solvedNonKill += 1
		end
	end

	local wsDone = self._solvedSet["TERM-L1-WS"] == true
	local deanDone = self._solvedSet["TERM-L1-DEAN"] == true

	for id, entry in pairs(self._entries) do
		if entry.kind == "Exit" then
			entry.gui.Enabled = self._exorcismDone
		elseif entry.kind == "Clue" then
			-- Reveal Clue Boards only once Chapters 1-2 (WS + Dekanat) are completed
			entry.gui.Enabled = not self._exorcismDone
				and not self._clueSet[id]
				and wsDone
				and deanDone
		else
			local spec = CodingPuzzleData.getTerminal(id)
			if not spec or self._solvedSet[id] then
				entry.gui.Enabled = false
			elseif spec.isKillSwitch then
				entry.gui.Enabled = (solvedNonKill >= spec.minPredecessors)
			elseif spec.id == "TERM-L1-WS" then
				entry.gui.Enabled = true
			elseif spec.id == "TERM-L1-DEAN" then
				-- Chapter 2: guide directly to Dekanat once Working Space is lit
				entry.gui.Enabled = wsDone
			else
				-- Chapter 3+: reveal upper wing terminals after Chapters 1-2 are complete
				entry.gui.Enabled = wsDone and deanDone
			end
		end
	end
end

function ObjectiveGuideController.updateCodingState(
	self: any,
	payload: Types.CodingPuzzleSyncPayload
)
	if type(payload) ~= "table" then
		return
	end
	table.clear(self._solvedSet)
	if type(payload.solvedTerminalIds) == "table" then
		for _, id in ipairs(payload.solvedTerminalIds) do
			self._solvedSet[id] = true
		end
	end
	table.clear(self._clueSet)
	if type(payload.discoveredClueIds) == "table" then
		for _, cid in ipairs(payload.discoveredClueIds) do
			self._clueSet[cid] = true
		end
	end
	self._exorcismDone = payload.exorcismCompleted == true
	self:_refreshVisibility()
end

function ObjectiveGuideController.getNextMissionHint(self: any): string
	local solvedList: { string } = {}
	for id, on in pairs(self._solvedSet) do
		if on then
			table.insert(solvedList, id)
		end
	end
	local clueList: { string } = {}
	for cid, on in pairs(self._clueSet) do
		if on then
			table.insert(clueList, cid)
		end
	end
	local ch = ChapterData.resolveActiveChapter({
		solvedTerminalIds = solvedList,
		discoveredClueIds = clueList,
		killSwitchProgress = 0,
		exorcismCompleted = self._exorcismDone,
		totalTerminals = #CodingPuzzleData.Terminals,
	}, nil)
	return ch.hint
end

function ObjectiveGuideController.step(self: any, dt: number)
	self._accum += dt
	if self._accum < 0.2 then
		return
	end
	self._accum = 0

	local lp = Players.LocalPlayer
	local char = if lp then lp.Character else nil
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not hrp or not hrp:IsA("BasePart") then
		return
	end
	local origin = hrp.Position
	for _, entry in pairs(self._entries) do
		if entry.gui.Enabled then
			local distStuds = (entry.position - origin).Magnitude
			local meters = math.max(1, math.floor(distStuds / 3.5 + 0.5))
			entry.label.Text = string.format("%s\n[%dm]", entry.title, meters)
		end
	end
end

function ObjectiveGuideController.destroy(self: any)
	table.clear(self._entries)
	if self._folder then
		self._folder:Destroy()
		self._folder = nil
	end
end

return ObjectiveGuideController
