--!strict
--[[
	CodingTerminalUI.luau
	v1.4.0 "COMPILE AGAINST DARKNESS" — Hybrid CRT IDE Terminal (Real Typing TextBox + Quick Click Blocks).
	Fixes all v1.3.x terminal issues:
	- Crash-proof string.gsub (handles % or special typed chars safely).
	- Does not wipe typed/selected answers if re-opened for the same terminal.
	- Unobstructed KABUR [ESC] button at bottom-left (clear of top-right Studio popups).
	- Real CRT TextBox lets PC players type code directly (press Enter to advance slots)
	  AND quick-click token buttons below keep Mobile/beginners super snappy!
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
	local suppressTextChange = false

	-- Dimmed full-screen focus blocker (Coder focuses on IDE)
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
	monitor.Size = UDim2.fromOffset(760, 548)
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
	titleLbl.Size = UDim2.new(1, -260, 0, 26)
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
	subLbl.Size = UDim2.new(1, -260, 0, 16)
	subLbl.Position = UDim2.fromOffset(248, 28)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = F.Mono
	subLbl.TextSize = 11
	subLbl.TextColor3 = C.TextMuted
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.Text = "Ketik langsung di kotak kode ATAU klik blok cepat di bawah!"
	subLbl.ZIndex = 74
	subLbl.Parent = headerBar

	-- Horror Proximity Glitch Banner
	local glitchBanner = Instance.new("TextLabel")
	glitchBanner.Name = "ThreatGlitchBanner"
	glitchBanner.Size = UDim2.new(1, -24, 0, 24)
	glitchBanner.Position = UDim2.fromOffset(12, 54)
	glitchBanner.BackgroundColor3 = Color3.fromRGB(110, 10, 14)
	glitchBanner.Font = F.Mono
	glitchBanner.TextSize = 12
	glitchBanner.TextColor3 = Color3.fromRGB(255, 210, 210)
	glitchBanner.Text = "// WARNING: ADA SESUATU DI BELAKANGMU! KLIK KABUR [ESC]!"
	glitchBanner.Visible = false
	glitchBanner.ZIndex = 76
	glitchBanner.Parent = monitor
	makeCorner(glitchBanner, 4)

	-- Left Column: Code Editor Box (scrollable so longer C++ programs never clip!)
	local codePanel = Instance.new("ScrollingFrame")
	codePanel.Name = "CodeEditorPanel"
	codePanel.Size = UDim2.fromOffset(486, 196)
	codePanel.Position = UDim2.fromOffset(14, 84)
	codePanel.BackgroundColor3 = Color3.fromRGB(5, 11, 9)
	codePanel.BorderSizePixel = 0
	codePanel.ScrollBarThickness = 4
	codePanel.CanvasSize = UDim2.fromOffset(0, 250)
	codePanel.ZIndex = 73
	codePanel.Parent = monitor
	makeCorner(codePanel, 6)
	makeStroke(codePanel, Color3.fromRGB(40, 86, 62), 1, 0.25)

	local codeTextLbl = Instance.new("TextLabel")
	codeTextLbl.Name = "CodeDisplay"
	codeTextLbl.Size = UDim2.new(1, -20, 0, 240)
	codeTextLbl.Position = UDim2.fromOffset(10, 6)
	codeTextLbl.BackgroundTransparency = 1
	codeTextLbl.Font = F.Mono
	codeTextLbl.TextSize = 12
	codeTextLbl.RichText = true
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
	cluePanel.Size = UDim2.fromOffset(234, 196)
	cluePanel.Position = UDim2.fromOffset(512, 84)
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
	clueBody.Text = "Belum ada clue tercatat.\nBaca papan tulis ruangan lain!"
	clueBody.ZIndex = 74
	clueBody.Parent = cluePanel

	-- Interactive Slot Selector Bar
	local slotSelectorBar = Instance.new("Frame")
	slotSelectorBar.Name = "SlotSelectorBar"
	slotSelectorBar.Size = UDim2.new(1, -28, 0, 32)
	slotSelectorBar.Position = UDim2.fromOffset(14, 288)
	slotSelectorBar.BackgroundTransparency = 1
	slotSelectorBar.ZIndex = 73
	slotSelectorBar.Parent = monitor

	-- Direct Code Typing TextBox Row (Hybrid Typing + Click Blocks!)
	local typeRow = Instance.new("Frame")
	typeRow.Name = "CodeTypingRow"
	typeRow.Size = UDim2.new(1, -28, 0, 36)
	typeRow.Position = UDim2.fromOffset(14, 326)
	typeRow.BackgroundColor3 = Color3.fromRGB(6, 14, 11)
	typeRow.BorderSizePixel = 0
	typeRow.ZIndex = 73
	typeRow.Parent = monitor
	makeCorner(typeRow, 6)
	makeStroke(typeRow, C.CCTVPhosphor, 1.5, 0.35)

	local typePromptLbl = Instance.new("TextLabel")
	typePromptLbl.Name = "TypePrompt"
	typePromptLbl.Size = UDim2.fromOffset(162, 36)
	typePromptLbl.Position = UDim2.fromOffset(10, 0)
	typePromptLbl.BackgroundTransparency = 1
	typePromptLbl.Font = F.Mono
	typePromptLbl.TextSize = 12
	typePromptLbl.TextColor3 = C.AccentAmber
	typePromptLbl.TextXAlignment = Enum.TextXAlignment.Left
	typePromptLbl.Text = "> KETIK SLOT [1]:"
	typePromptLbl.ZIndex = 74
	typePromptLbl.Parent = typeRow

	local codeInputBox = Instance.new("TextBox")
	codeInputBox.Name = "CodeInputBox"
	codeInputBox.Size = UDim2.new(1, -182, 0, 28)
	codeInputBox.Position = UDim2.fromOffset(172, 4)
	codeInputBox.BackgroundColor3 = Color3.fromRGB(10, 22, 17)
	codeInputBox.BorderSizePixel = 0
	codeInputBox.ClearTextOnFocus = false
	codeInputBox.Font = F.Mono
	codeInputBox.TextSize = 14
	codeInputBox.TextColor3 = Color3.fromRGB(240, 255, 244)
	codeInputBox.PlaceholderText = "Ketik kode lalu Enter (atau klik blok cepat di bawah)..."
	codeInputBox.PlaceholderColor3 = Color3.fromRGB(98, 134, 114)
	codeInputBox.Text = ""
	codeInputBox.TextXAlignment = Enum.TextXAlignment.Left
	codeInputBox.ZIndex = 75
	codeInputBox.Parent = typeRow
	makeCorner(codeInputBox, 4)

	-- Quick-Click Token Bank Area
	local tokenBankFrame = Instance.new("Frame")
	tokenBankFrame.Name = "TokenBankFrame"
	tokenBankFrame.Size = UDim2.new(1, -28, 0, 52)
	tokenBankFrame.Position = UDim2.fromOffset(14, 368)
	tokenBankFrame.BackgroundColor3 = Color3.fromRGB(11, 18, 16)
	tokenBankFrame.BorderSizePixel = 0
	tokenBankFrame.ZIndex = 73
	tokenBankFrame.Parent = monitor
	makeCorner(tokenBankFrame, 6)
	makeStroke(tokenBankFrame, C.Border, 1, 0.35)

	-- Status / Hint / Compile Error Output Console
	local consoleLbl = Instance.new("TextLabel")
	consoleLbl.Name = "ConsoleOutput"
	consoleLbl.Size = UDim2.new(1, -28, 0, 38)
	consoleLbl.Position = UDim2.fromOffset(14, 428)
	consoleLbl.BackgroundColor3 = Color3.fromRGB(8, 10, 12)
	consoleLbl.Font = F.Mono
	consoleLbl.TextSize = 12
	consoleLbl.TextColor3 = C.TextMuted
	consoleLbl.TextXAlignment = Enum.TextXAlignment.Left
	consoleLbl.TextYAlignment = Enum.TextYAlignment.Center
	consoleLbl.TextWrapped = true
	consoleLbl.Text = " > Ketik kode di kotak atas atau klik blok cepat, lalu klik COMPILE!"
	consoleLbl.ZIndex = 74
	consoleLbl.Parent = monitor
	makeCorner(consoleLbl, 5)

	-- Bottom Action Row: Unobstructed KABUR [ESC] (Left) + Big COMPILE & JALANKAN (Right)
	local btnEscape = Instance.new("TextButton")
	btnEscape.Name = "BtnEscape"
	btnEscape.Size = UDim2.fromOffset(142, 46)
	btnEscape.Position = UDim2.fromOffset(14, 474)
	btnEscape.BackgroundColor3 = Color3.fromRGB(112, 22, 22)
	btnEscape.Font = F.Header
	btnEscape.TextSize = 17
	btnEscape.TextColor3 = Color3.fromRGB(255, 232, 232)
	btnEscape.Text = "[ESC] KABUR"
	btnEscape.ZIndex = 75
	btnEscape.Parent = monitor
	makeCorner(btnEscape, 6)
	makeStroke(btnEscape, C.AccentDanger, 1.5, 0.2)

	local footerLbl = Instance.new("TextLabel")
	footerLbl.Name = "WarningFooter"
	footerLbl.Size = UDim2.new(1, -396, 0, 46)
	footerLbl.Position = UDim2.fromOffset(168, 474)
	footerLbl.BackgroundTransparency = 1
	footerLbl.Font = F.Mono
	footerLbl.TextSize = 11
	footerLbl.TextColor3 = Color3.fromRGB(224, 118, 96)
	footerLbl.TextXAlignment = Enum.TextXAlignment.Left
	footerLbl.TextWrapped = true
	footerLbl.Text =
		"AWAS: Salah compile memicu 3D JUMPSCARE + ALARM & memancing Sang Penguji Malam!"
	footerLbl.ZIndex = 74
	footerLbl.Parent = monitor

	local btnCompile = Instance.new("TextButton")
	btnCompile.Name = "BtnCompile"
	btnCompile.Size = UDim2.fromOffset(206, 46)
	btnCompile.Position = UDim2.new(1, -220, 0, 474)
	btnCompile.BackgroundColor3 = Color3.fromRGB(14, 107, 62)
	btnCompile.Font = F.Header
	btnCompile.TextSize = 18
	btnCompile.TextColor3 = Color3.fromRGB(246, 255, 248)
	btnCompile.Text = "[RUN] COMPILE & JALANKAN"
	btnCompile.ZIndex = 75
	btnCompile.Parent = monitor
	makeCorner(btnCompile, 6)
	makeStroke(btnCompile, C.CCTVPhosphor, 1.5, 0.15)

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

	local function escapeRichText(raw: string): string
		local s = string.gsub(raw, "&", "&amp;")
		s = string.gsub(s, "<", "&lt;")
		s = string.gsub(s, ">", "&gt;")
		return s
	end

	local function renderCodeText(spec: Types.CodingTerminalSpec)
		local rendered: { string } = {}
		for _, line in ipairs(spec.codeLines) do
			local out = escapeRichText(line)
			for _, slot in ipairs(spec.slots) do
				local chosen = selectedAnswers[slot.slotIndex]
				local display = if chosen and #chosen > 0
					then string.format(
						'<font color="#FFFFFF"><b>%s</b></font>',
						escapeRichText(chosen)
					)
					elseif slot.slotIndex == activeSlotIdx then string.format(
						'<font color="#FFD24D"><b>___[%d]___</b></font>',
						slot.slotIndex
					)
					else string.format(
						'<font color="#7B9B8E">___[%d]___</font>',
						slot.slotIndex
					)
				-- Use closure replacement so '%' in user-typed code never throws invalid capture error!
				out = string.gsub(out, "%[" .. tostring(slot.slotIndex) .. "%]", function()
					return display
				end)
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
		typePromptLbl.Text = string.format("> KETIK SLOT [%d]:", activeSlotIdx)
		suppressTextChange = true
		codeInputBox.Text = selectedAnswers[activeSlotIdx] or ""
		suppressTextChange = false
		renderCodeText(spec)

		if solvedSet[spec.id] then
			consoleLbl.Text = " > [AKTIF] Terminal ini sudah berhasil di-compile!"
			consoleLbl.TextColor3 = C.CCTVPhosphor
			btnCompile.Text = "SUDAH AKTIF [OK]"
			btnCompile.BackgroundColor3 = Color3.fromRGB(28, 72, 48)
		else
			btnCompile.Text = if spec.isKillSwitch
				then "[RUN] EKSEKUSI KILL-SWITCH!"
				else "[RUN] COMPILE & JALANKAN"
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
			sBtn.Size = UDim2.fromOffset(slotW - 8, 28)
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
				if chosen and #chosen > 0 then chosen else "(ketik/pilih)"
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

		-- Quick-click token options for active slot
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
				oBtn.Size = UDim2.fromOffset(btnW, 38)
				oBtn.Position = UDim2.fromOffset(10 + (oi - 1) * (btnW + 10), 7)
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
						for _, nxt in ipairs(spec.slots) do
							if
								not selectedAnswers[nxt.slotIndex]
								or #selectedAnswers[nxt.slotIndex] == 0
							then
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

	-- Live keyboard typing into TextBox updates the active slot immediately!
	pcall(function()
		table.insert(
			connections,
			codeInputBox:GetPropertyChangedSignal("Text"):Connect(function()
				if suppressTextChange or not activeTerminalId then
					return
				end
				selectedAnswers[activeSlotIdx] = string.sub(codeInputBox.Text, 1, 40)
				local spec = CodingPuzzleData.getTerminal(activeTerminalId)
				if spec then
					renderCodeText(spec)
				end
			end)
		)
	end)

	pcall(function()
		table.insert(
			connections,
			codeInputBox.FocusLost:Connect(function(enterPressed: boolean)
				if not activeTerminalId then
					return
				end
				selectedAnswers[activeSlotIdx] = string.sub(codeInputBox.Text, 1, 40)
				if enterPressed then
					local spec = CodingPuzzleData.getTerminal(activeTerminalId)
					if spec then
						-- Advance to next slot on Enter!
						local nextIdx = activeSlotIdx + 1
						if nextIdx <= #spec.slots then
							activeSlotIdx = nextIdx
						end
					end
				end
				renderPuzzle()
			end)
		)
	end)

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
		-- Do not reset typed/selected answers if server re-sends open for the SAME terminal!
		local sameOpen = backdrop.Visible and activeTerminalId == terminalId
		activeTerminalId = terminalId
		if not sameOpen then
			table.clear(selectedAnswers)
			activeSlotIdx = 1
			consoleLbl.Text = " > HINT: " .. spec.hintText
			consoleLbl.TextColor3 = C.TextMuted
		end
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
