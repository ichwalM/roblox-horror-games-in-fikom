--!strict
--[[
	CodingTerminalUI.luau
	v1.3.0 "COMPILE AGAINST DARKNESS" — Full-Focus CRT IDE Terminal Modal.
	Asymmetric Co-op Tension: Covers ~82% of viewport while coding so the Coder is blind
	to their back and depends on teammates to guard the corridor & read Clue Boards!
	Supports progressive 3-Tier coding puzzles (Level 1 Logic -> Level 2 C++/Python + Clue -> Level 3 Kill-Switch).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetManifest = require(Shared:WaitForChild("AssetManifest"))
local CodingPuzzleData = require(Shared:WaitForChild("CodingPuzzleData"))
local Types = require(Shared:WaitForChild("Types"))

export type Callbacks = {
	onSubmit: ((terminalId: string, answers: { string }) -> ())?,
	onClose: (() -> ())?,
	onClickSound: (() -> ())?,
}

export type Handle = {
	open: (self: Handle, terminalId: string) -> (),
	close: (self: Handle) -> (),
	isOpen: (self: Handle) -> boolean,
	getActiveTerminalId: (self: Handle) -> string?,
	updateState: (self: Handle, payload: Types.CodingPuzzleSyncPayload) -> (),
	setThreatIntensity: (self: Handle, threat: number) -> (),
	setTemporarilyHidden: (self: Handle, hidden: boolean) -> (),
	step: (self: Handle, dt: number) -> (),
	destroy: (self: Handle) -> (),
}

local CodingTerminalUI = {}

local THEME = AssetManifest.UITheme
local C = THEME.colors
local F = THEME.fonts

local function makeCorner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function makeStroke(parent: Instance, color: Color3, thick: number?, trans: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick or 1.5
	s.Transparency = trans or 0.15
	s.Parent = parent
end

local function getTierBadge(tier: number): (string, Color3)
	if tier == 1 then
		return "LEVEL 1 • MUDAH (LOGIKA)", Color3.fromRGB(36, 198, 108)
	elseif tier == 2 then
		return "LEVEL 2 • MENENGAH (C++ / PYTHON)", Color3.fromRGB(235, 174, 48)
	end
	return "LEVEL 3 • FINAL EXORCISM", Color3.fromRGB(232, 48, 48)
end

function CodingTerminalUI.build(parentGui: ScreenGui, callbacks: Callbacks?): Handle
	local cb: Callbacks = callbacks or {}
	local connections: { RBXScriptConnection } = {}

	local activeTerminalId: string? = nil
	local selectedAnswers: { [number]: string } = {}
	local activeSlotIdx = 1
	local solvedSet: { [string]: boolean } = {}
	local discoveredClues: { [string]: boolean } = {}
	local threatIntensity = 0
	local glitchClock = 0

	-- Dimmed full-screen focus blocker (Coder cannot see behind!)
	local backdrop = Instance.new("Frame")
	backdrop.Name = "CodingTerminalBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(3, 6, 5)
	backdrop.BackgroundTransparency = 0.08
	backdrop.BorderSizePixel = 0
	backdrop.Visible = false
	backdrop.ZIndex = 70
	backdrop.Parent = parentGui

	-- CRT Monitor Frame
	local monitor = Instance.new("Frame")
	monitor.Name = "CRTMonitorFrame"
	monitor.Size = UDim2.fromOffset(760, 510)
	monitor.Position = UDim2.fromScale(0.5, 0.5)
	monitor.AnchorPoint = Vector2.new(0.5, 0.5)
	monitor.BackgroundColor3 = Color3.fromRGB(8, 15, 12)
	monitor.BorderSizePixel = 0
	monitor.ZIndex = 72
	monitor.Parent = backdrop
	makeCorner(monitor, 10)
	makeStroke(monitor, C.CCTVPhosphor, 2, 0.25)

	-- Top Header Bar
	local headerBar = Instance.new("Frame")
	headerBar.Name = "HeaderBar"
	headerBar.Size = UDim2.new(1, 0, 0, 48)
	headerBar.BackgroundColor3 = Color3.fromRGB(12, 26, 20)
	headerBar.BorderSizePixel = 0
	headerBar.ZIndex = 73
	headerBar.Parent = monitor
	makeCorner(headerBar, 8)

	local tierBadge = Instance.new("TextLabel")
	tierBadge.Name = "TierBadge"
	tierBadge.Size = UDim2.fromOffset(224, 24)
	tierBadge.Position = UDim2.fromOffset(12, 12)
	tierBadge.BackgroundColor3 = Color3.fromRGB(18, 44, 30)
	tierBadge.Font = F.Mono
	tierBadge.TextSize = 11
	tierBadge.TextColor3 = C.CCTVPhosphor
	tierBadge.Text = "LEVEL 1 • MUDAH"
	tierBadge.ZIndex = 74
	tierBadge.Parent = headerBar
	makeCorner(tierBadge, 4)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "TerminalTitle"
	titleLbl.Size = UDim2.new(1, -360, 0, 26)
	titleLbl.Position = UDim2.fromOffset(248, 4)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = F.Header
	titleLbl.TextSize = 20
	titleLbl.TextColor3 = C.TextPrimary
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Text = "FIKOM UMI // TERMINAL KODE"
	titleLbl.ZIndex = 74
	titleLbl.Parent = headerBar

	local subLbl = Instance.new("TextLabel")
	subLbl.Name = "TerminalSubtitle"
	subLbl.Size = UDim2.new(1, -360, 0, 16)
	subLbl.Position = UDim2.fromOffset(248, 28)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = F.Mono
	subLbl.TextSize = 11
	subLbl.TextColor3 = C.TextMuted
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.Text = "Lengkapi blok kode di bawah lalu klik COMPILE!"
	subLbl.ZIndex = 74
	subLbl.Parent = headerBar

	local btnEscape = Instance.new("TextButton")
	btnEscape.Name = "BtnEscape"
	btnEscape.Size = UDim2.fromOffset(100, 30)
	btnEscape.Position = UDim2.new(1, -110, 0, 9)
	btnEscape.BackgroundColor3 = Color3.fromRGB(92, 18, 18)
	btnEscape.Font = F.Signage
	btnEscape.TextSize = 12
	btnEscape.TextColor3 = Color3.fromRGB(255, 232, 232)
	btnEscape.Text = "KABUR [ESC]"
	btnEscape.ZIndex = 75
	btnEscape.Parent = headerBar
	makeCorner(btnEscape, 5)

	-- Horror Proximity Glitch Banner (flashes crimson when entity < 25 studs!)
	local glitchBanner = Instance.new("TextLabel")
	glitchBanner.Name = "ThreatGlitchBanner"
	glitchBanner.Size = UDim2.new(1, -24, 0, 26)
	glitchBanner.Position = UDim2.fromOffset(12, 54)
	glitchBanner.BackgroundColor3 = Color3.fromRGB(110, 10, 14)
	glitchBanner.Font = F.Mono
	glitchBanner.TextSize = 13
	glitchBanner.TextColor3 = Color3.fromRGB(255, 210, 210)
	glitchBanner.Text = "// WARNING: ADA SESUATU DI BELAKANGMU! TEKAN ESC UNTUK KABUR!"
	glitchBanner.Visible = false
	glitchBanner.ZIndex = 76
	glitchBanner.Parent = monitor
	makeCorner(glitchBanner, 4)

	-- Left Column: Code Editor Box
	local codePanel = Instance.new("Frame")
	codePanel.Name = "CodeEditorPanel"
	codePanel.Size = UDim2.fromOffset(486, 206)
	codePanel.Position = UDim2.fromOffset(14, 86)
	codePanel.BackgroundColor3 = Color3.fromRGB(5, 11, 9)
	codePanel.BorderSizePixel = 0
	codePanel.ZIndex = 73
	codePanel.Parent = monitor
	makeCorner(codePanel, 6)
	makeStroke(codePanel, Color3.fromRGB(40, 86, 62), 1, 0.25)

	local codeTextLbl = Instance.new("TextLabel")
	codeTextLbl.Name = "CodeDisplay"
	codeTextLbl.Size = UDim2.new(1, -20, 1, -16)
	codeTextLbl.Position = UDim2.fromOffset(10, 8)
	codeTextLbl.BackgroundTransparency = 1
	codeTextLbl.Font = F.Mono
	codeTextLbl.TextSize = 15
	codeTextLbl.TextColor3 = C.CCTVPhosphor
	codeTextLbl.TextXAlignment = Enum.TextXAlignment.Left
	codeTextLbl.TextYAlignment = Enum.TextYAlignment.Top
	codeTextLbl.TextWrapped = true
	codeTextLbl.Text = ""
	codeTextLbl.ZIndex = 74
	codeTextLbl.Parent = codePanel

	-- Right Column: Asymmetric Co-op Clue Notebook
	local cluePanel = Instance.new("Frame")
	cluePanel.Name = "ClueNotebookPanel"
	cluePanel.Size = UDim2.fromOffset(234, 206)
	cluePanel.Position = UDim2.fromOffset(512, 86)
	cluePanel.BackgroundColor3 = Color3.fromRGB(12, 18, 22)
	cluePanel.BorderSizePixel = 0
	cluePanel.ZIndex = 73
	cluePanel.Parent = monitor
	makeCorner(cluePanel, 6)
	makeStroke(cluePanel, C.AccentAmber, 1, 0.35)

	local clueHeader = Instance.new("TextLabel")
	clueHeader.Name = "ClueHeader"
	clueHeader.Size = UDim2.new(1, -14, 0, 22)
	clueHeader.Position = UDim2.fromOffset(7, 6)
	clueHeader.BackgroundTransparency = 1
	clueHeader.Font = F.Header
	clueHeader.TextSize = 15
	clueHeader.TextColor3 = C.AccentAmber
	clueHeader.TextXAlignment = Enum.TextXAlignment.Left
	clueHeader.Text = "CATATAN CLUE TIM"
	clueHeader.ZIndex = 74
	clueHeader.Parent = cluePanel

	local clueBody = Instance.new("TextLabel")
	clueBody.Name = "ClueBody"
	clueBody.Size = UDim2.new(1, -14, 1, -34)
	clueBody.Position = UDim2.fromOffset(7, 30)
	clueBody.BackgroundTransparency = 1
	clueBody.Font = F.Mono
	clueBody.TextSize = 12
	clueBody.TextColor3 = C.TextPrimary
	clueBody.TextXAlignment = Enum.TextXAlignment.Left
	clueBody.TextYAlignment = Enum.TextYAlignment.Top
	clueBody.TextWrapped = true
	clueBody.Text = "Belum ada clue tercatat.\nMinta rekan baca papan tulis ruangan lain!"
	clueBody.ZIndex = 74
	clueBody.Parent = cluePanel

	-- Interactive Slot Selector + Token Bank Area
	local slotSelectorBar = Instance.new("Frame")
	slotSelectorBar.Name = "SlotSelectorBar"
	slotSelectorBar.Size = UDim2.new(1, -28, 0, 34)
	slotSelectorBar.Position = UDim2.fromOffset(14, 300)
	slotSelectorBar.BackgroundTransparency = 1
	slotSelectorBar.ZIndex = 73
	slotSelectorBar.Parent = monitor

	local tokenBankFrame = Instance.new("Frame")
	tokenBankFrame.Name = "TokenBankFrame"
	tokenBankFrame.Size = UDim2.new(1, -28, 0, 56)
	tokenBankFrame.Position = UDim2.fromOffset(14, 340)
	tokenBankFrame.BackgroundColor3 = Color3.fromRGB(11, 18, 16)
	tokenBankFrame.BorderSizePixel = 0
	tokenBankFrame.ZIndex = 73
	tokenBankFrame.Parent = monitor
	makeCorner(tokenBankFrame, 6)
	makeStroke(tokenBankFrame, C.Border, 1, 0.35)

	-- Status / Hint / Compile Error Output Console
	local consoleLbl = Instance.new("TextLabel")
	consoleLbl.Name = "ConsoleOutput"
	consoleLbl.Size = UDim2.new(1, -240, 0, 48)
	consoleLbl.Position = UDim2.fromOffset(14, 404)
	consoleLbl.BackgroundColor3 = Color3.fromRGB(8, 10, 12)
	consoleLbl.Font = F.Mono
	consoleLbl.TextSize = 12
	consoleLbl.TextColor3 = C.TextMuted
	consoleLbl.TextXAlignment = Enum.TextXAlignment.Left
	consoleLbl.TextYAlignment = Enum.TextYAlignment.Center
	consoleLbl.TextWrapped = true
	consoleLbl.Text = " > Pilih slot [1], [2] lalu klik blok kode yang tepat."
	consoleLbl.ZIndex = 74
	consoleLbl.Parent = monitor
	makeCorner(consoleLbl, 5)

	-- Big Compile & Execute Button
	local btnCompile = Instance.new("TextButton")
	btnCompile.Name = "BtnCompile"
	btnCompile.Size = UDim2.fromOffset(206, 48)
	btnCompile.Position = UDim2.new(1, -220, 0, 404)
	btnCompile.BackgroundColor3 = Color3.fromRGB(14, 107, 62)
	btnCompile.Font = F.Header
	btnCompile.TextSize = 18
	btnCompile.TextColor3 = Color3.fromRGB(246, 255, 248)
	btnCompile.Text = "▶ COMPILE & JALANKAN"
	btnCompile.ZIndex = 75
	btnCompile.Parent = monitor
	makeCorner(btnCompile, 6)
	makeStroke(btnCompile, C.CCTVPhosphor, 1.5, 0.15)

	-- Warning Footer
	local footerLbl = Instance.new("TextLabel")
	footerLbl.Name = "WarningFooter"
	footerLbl.Size = UDim2.new(1, -28, 0, 26)
	footerLbl.Position = UDim2.fromOffset(14, 466)
	footerLbl.BackgroundTransparency = 1
	footerLbl.Font = F.Mono
	footerLbl.TextSize = 11
	footerLbl.TextColor3 = Color3.fromRGB(224, 118, 96)
	footerLbl.TextXAlignment = Enum.TextXAlignment.Left
	footerLbl.Text =
		"PERINGATAN: Salah compile memicu JUMPSCARE + ALARM & memancing Sang Penguji Malam!"
	footerLbl.ZIndex = 74
	footerLbl.Parent = monitor

	local dynamicConns: { RBXScriptConnection } = {}

	local function clearDynamic()
		for _, c in ipairs(dynamicConns) do
			c:Disconnect()
		end
		table.clear(dynamicConns)
		for _, child in ipairs(slotSelectorBar:GetChildren()) do
			child:Destroy()
		end
		for _, child in ipairs(tokenBankFrame:GetChildren()) do
			child:Destroy()
		end
	end

	local function refreshClueNotebook()
		local lines: { string } = {}
		for _, clue in ipairs(CodingPuzzleData.ClueBoards) do
			if discoveredClues[clue.id] then
				table.insert(
					lines,
					string.format(
						"[OK] %s = %s\n     (%s)",
						clue.clueKey,
						clue.clueValue,
						clue.title
					)
				)
			else
				table.insert(
					lines,
					string.format("[??] %s = ???\n     Cek %s", clue.clueKey, clue.title)
				)
			end
		end
		clueBody.Text = table.concat(lines, "\n\n")
	end

	local renderPuzzle: () -> ()

	local function renderCodeText(spec: Types.CodingTerminalSpec)
		local rendered: { string } = {}
		for _, line in ipairs(spec.codeLines) do
			local out = line
			for _, slot in ipairs(spec.slots) do
				local chosen = selectedAnswers[slot.slotIndex]
				local display = if chosen and #chosen > 0
					then string.format("[%s]", chosen)
					elseif slot.slotIndex == activeSlotIdx then string.format(
						">>> __%d__ <<<",
						slot.slotIndex
					)
					else string.format("[ __%d__ ]", slot.slotIndex)
				out = string.gsub(out, "%[" .. tostring(slot.slotIndex) .. "%]", display)
			end
			table.insert(rendered, out)
		end
		codeTextLbl.Text = table.concat(rendered, "\n")
	end

	renderPuzzle = function()
		clearDynamic()
		refreshClueNotebook()
		if not activeTerminalId then
			return
		end
		local spec = CodingPuzzleData.getTerminal(activeTerminalId)
		if not spec then
			return
		end

		local badgeText, badgeCol = getTierBadge(spec.tierNumber)
		tierBadge.Text = badgeText
		tierBadge.TextColor3 = badgeCol
		titleLbl.Text = spec.title
		subLbl.Text = spec.subtitle
		renderCodeText(spec)

		if solvedSet[spec.id] then
			consoleLbl.Text = " > [AKTIF] Terminal ini sudah berhasil di-compile!"
			consoleLbl.TextColor3 = C.CCTVPhosphor
			btnCompile.Text = "SUDAH AKTIF ✓"
			btnCompile.BackgroundColor3 = Color3.fromRGB(28, 72, 48)
		else
			btnCompile.Text = if spec.isKillSwitch
				then "▶ EKSEKUSI KILL-SWITCH!"
				else "▶ COMPILE & JALANKAN"
			btnCompile.BackgroundColor3 = if spec.isKillSwitch
				then Color3.fromRGB(148, 24, 24)
				else Color3.fromRGB(14, 107, 62)
		end

		-- Slot selector tabs
		local slotW = math.floor(720 / math.max(1, #spec.slots))
		for idx, slot in ipairs(spec.slots) do
			local chosen = selectedAnswers[slot.slotIndex]
			local isSelected = slot.slotIndex == activeSlotIdx
			local sBtn = Instance.new("TextButton")
			sBtn.Name = "SlotBtn_" .. tostring(slot.slotIndex)
			sBtn.Size = UDim2.fromOffset(slotW - 8, 30)
			sBtn.Position = UDim2.fromOffset((idx - 1) * slotW, 2)
			sBtn.BackgroundColor3 = if isSelected
				then Color3.fromRGB(22, 68, 44)
				else Color3.fromRGB(16, 22, 24)
			sBtn.Font = F.Mono
			sBtn.TextSize = 13
			sBtn.TextColor3 = if isSelected then C.CCTVPhosphor else C.TextPrimary
			sBtn.Text = string.format(
				"SLOT [%d]: %s",
				slot.slotIndex,
				if chosen and #chosen > 0 then chosen else "(pilih)"
			)
			sBtn.ZIndex = 75
			sBtn.Parent = slotSelectorBar
			makeCorner(sBtn, 5)
			makeStroke(sBtn, if isSelected then C.CCTVPhosphor else C.Border, 1.5, 0.2)
			table.insert(
				dynamicConns,
				sBtn.MouseButton1Click:Connect(function()
					activeSlotIdx = slot.slotIndex
					if cb.onClickSound then
						cb.onClickSound()
					end
					renderPuzzle()
				end)
			)
		end

		-- Token options for active slot
		local activeSlot: Types.CodingSlotSpec? = nil
		for _, slot in ipairs(spec.slots) do
			if slot.slotIndex == activeSlotIdx then
				activeSlot = slot
				break
			end
		end
		if activeSlot then
			local optCount = #activeSlot.options
			local btnW = math.floor((716 - (optCount + 1) * 10) / math.max(1, optCount))
			for oi, optText in ipairs(activeSlot.options) do
				local isPicked = selectedAnswers[activeSlot.slotIndex] == optText
				local oBtn = Instance.new("TextButton")
				oBtn.Name = "Token_" .. tostring(oi)
				oBtn.Size = UDim2.fromOffset(btnW, 40)
				oBtn.Position = UDim2.fromOffset(10 + (oi - 1) * (btnW + 10), 8)
				oBtn.BackgroundColor3 = if isPicked
					then Color3.fromRGB(20, 88, 52)
					else Color3.fromRGB(24, 34, 32)
				oBtn.Font = F.Mono
				oBtn.TextSize = 15
				oBtn.TextColor3 = if isPicked then Color3.fromRGB(255, 255, 255) else C.CCTVPhosphor
				oBtn.Text = optText
				oBtn.ZIndex = 75
				oBtn.Parent = tokenBankFrame
				makeCorner(oBtn, 5)
				makeStroke(
					oBtn,
					if isPicked then C.AccentAmber else Color3.fromRGB(58, 108, 82),
					1.5,
					0.2
				)
				table.insert(
					dynamicConns,
					oBtn.MouseButton1Click:Connect(function()
						selectedAnswers[activeSlot.slotIndex] = optText
						-- Auto-advance to next unfilled slot for super snappy UX!
						for _, nxt in ipairs(spec.slots) do
							if not selectedAnswers[nxt.slotIndex] then
								activeSlotIdx = nxt.slotIndex
								break
							end
						end
						if cb.onClickSound then
							cb.onClickSound()
						end
						renderPuzzle()
					end)
				)
			end
		end
	end

	table.insert(
		connections,
		btnEscape.MouseButton1Click:Connect(function()
			activeTerminalId = nil
			backdrop.Visible = false
			if cb.onClose then
				cb.onClose()
			end
		end)
	)

	table.insert(
		connections,
		btnCompile.MouseButton1Click:Connect(function()
			if not activeTerminalId then
				return
			end
			local spec = CodingPuzzleData.getTerminal(activeTerminalId)
			if not spec then
				return
			end
			local ansList: { string } = {}
			for i, slot in ipairs(spec.slots) do
				ansList[i] = selectedAnswers[slot.slotIndex] or ""
			end
			consoleLbl.Text = " > Meng-compile kode..."
			consoleLbl.TextColor3 = C.AccentAmber
			if cb.onSubmit then
				cb.onSubmit(activeTerminalId, ansList)
			end
		end)
	)

	local handle = {}

	function handle.open(_self: any, terminalId: string)
		local spec = CodingPuzzleData.getTerminal(terminalId)
		if not spec then
			return
		end
		activeTerminalId = terminalId
		table.clear(selectedAnswers)
		activeSlotIdx = 1
		consoleLbl.Text = " > HINT: " .. spec.hintText
		consoleLbl.TextColor3 = C.TextMuted
		backdrop.Visible = true
		renderPuzzle()
	end

	function handle.close(_self: any)
		activeTerminalId = nil
		backdrop.Visible = false
		if cb.onClose then
			cb.onClose()
		end
	end

	function handle.isOpen(_self: any): boolean
		return backdrop.Visible and activeTerminalId ~= nil
	end

	function handle.getActiveTerminalId(_self: any): string?
		return activeTerminalId
	end

	function handle.updateState(_self: any, payload: Types.CodingPuzzleSyncPayload)
		if type(payload) ~= "table" then
			return
		end
		table.clear(solvedSet)
		if type(payload.solvedTerminalIds) == "table" then
			for _, id in ipairs(payload.solvedTerminalIds) do
				solvedSet[id] = true
			end
		end
		table.clear(discoveredClues)
		if type(payload.discoveredClueIds) == "table" then
			for _, cid in ipairs(payload.discoveredClueIds) do
				discoveredClues[cid] = true
			end
		end

		if type(payload.openTerminalId) == "string" then
			handle:open(payload.openTerminalId)
			return
		end

		if backdrop.Visible and activeTerminalId ~= nil then
			renderPuzzle()
			if payload.feedbackTerminalId == activeTerminalId and payload.feedbackMessage then
				consoleLbl.Text = " > " .. payload.feedbackMessage
				consoleLbl.TextColor3 = if payload.feedbackOk
					then C.CCTVPhosphor
					else C.AccentDanger
				if payload.feedbackOk then
					-- Auto-close smoothly after success so player immediately sees room lights turn ON!
					task.delay(0.85, function()
						if activeTerminalId == payload.feedbackTerminalId then
							handle:close()
						end
					end)
				end
			end
		end
	end

	function handle.setThreatIntensity(_self: any, threat: number)
		threatIntensity = math.clamp(threat, 0, 1)
	end

	function handle.setTemporarilyHidden(_self: any, hidden: boolean)
		if activeTerminalId ~= nil then
			backdrop.Visible = not hidden
		end
	end

	function handle.step(_self: any, dt: number)
		if not backdrop.Visible then
			return
		end
		glitchClock += dt
		if threatIntensity >= 0.35 then
			glitchBanner.Visible = true
			local flash = math.sin(glitchClock * 24.0) > 0
			glitchBanner.BackgroundColor3 = if flash
				then Color3.fromRGB(165, 14, 18)
				else Color3.fromRGB(65, 6, 8)
		else
			glitchBanner.Visible = false
		end
	end

	function handle.destroy(_self: any)
		clearDynamic()
		for _, c in ipairs(connections) do
			c:Disconnect()
		end
		table.clear(connections)
		backdrop:Destroy()
	end

	return (handle :: any) :: Handle
end

return CodingTerminalUI
