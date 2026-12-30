--!strict
--[[
	StudioQAPanel.luau
	v1.4.0 Studio-Only Lantai 1 Full-Mission Playtest Helper Panel.
	Strictly gated by RunService:IsStudio() — NEVER renders or functions in published live games!
	Lets developers/testers teleport cleanly to every Lantai 1 Terminal, Clue Board, & Exit Gate,
	toggle Entity AI pause/resume, refill battery/sanity, and test the 3D Jumpscare on demand.
]]

local RunService = game:GetService("RunService")

export type Callbacks = {
	onTeleport: ((targetId: string) -> ())?,
	onToggleAI: (() -> ())?,
	onRefillVitals: (() -> ())?,
	onTestJumpscare: (() -> ())?,
}

export type Handle = {
	destroy: (self: Handle) -> (),
}

local StudioQAPanel = {}

local TELEPORT_TARGETS: { { id: string, label: string } } = {
	{ id = "TERM-L1-WS", label = "1. Lv.1 WS" },
	{ id = "TERM-L1-DEAN", label = "2. Lv.1 Dekanat" },
	{ id = "CLUE-MR", label = "3. Clue MR (404)" },
	{ id = "TERM-L2-PRODI", label = "4. Lv.2 Prodi TI" },
	{ id = "CLUE-LR", label = "5. Clue LR (8080)" },
	{ id = "TERM-L2-ER1", label = "6. Lv.2 ER1" },
	{ id = "CLUE-PRODI", label = "7. Clue SI (Key)" },
	{ id = "TERM-L3-KILLSWITCH", label = "8. Kill-Switch ER2" },
	{ id = "EXIT-01", label = "9. Gerbang Keluar" },
	{ id = "EXTERIOR_VIEW", label = "10. Eksterior FIKOM" },
	{ id = "INSPECT_GHOSTS", label = "11. Lihat Hantu 3D" },
}

function StudioQAPanel.build(parentGui: ScreenGui, callbacks: Callbacks?): Handle
	local connections: { RBXScriptConnection } = {}
	local cb: Callbacks = callbacks or {}

	-- Strictly Studio-only! No UI created outside Roblox Studio.
	if not RunService:IsStudio() then
		return {
			destroy = function() end,
		}
	end

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Name = "BtnStudioQA"
	toggleBtn.Size = UDim2.fromOffset(132, 30)
	toggleBtn.Position = UDim2.new(1, -14, 1, -14)
	toggleBtn.AnchorPoint = Vector2.new(1, 1)
	toggleBtn.BackgroundColor3 = Color3.fromRGB(22, 34, 48)
	toggleBtn.BorderSizePixel = 0
	toggleBtn.Font = Enum.Font.RobotoMono
	toggleBtn.TextSize = 12
	toggleBtn.TextColor3 = Color3.fromRGB(118, 255, 152)
	toggleBtn.Text = "[QA TESTER F1]"
	toggleBtn.ZIndex = 45
	toggleBtn.Parent = parentGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = toggleBtn

	local panel = Instance.new("Frame")
	panel.Name = "StudioQAPanelFrame"
	panel.Size = UDim2.fromOffset(276, 354)
	panel.Position = UDim2.new(1, -14, 1, -50)
	panel.AnchorPoint = Vector2.new(1, 1)
	panel.BackgroundColor3 = Color3.fromRGB(12, 18, 24)
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.ZIndex = 45
	panel.Parent = parentGui

	local pCorner = Instance.new("UICorner")
	pCorner.CornerRadius = UDim.new(0, 8)
	pCorner.Parent = panel

	local header = Instance.new("TextLabel")
	header.Name = "QAHeader"
	header.Size = UDim2.new(1, -16, 0, 24)
	header.Position = UDim2.fromOffset(8, 6)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.Oswald
	header.TextSize = 16
	header.TextColor3 = Color3.fromRGB(212, 175, 55)
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Text = "STUDIO QA • UJI FULL MISI LANTAI 1"
	header.ZIndex = 46
	header.Parent = panel

	for i, target in ipairs(TELEPORT_TARGETS) do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local btn = Instance.new("TextButton")
		btn.Name = "QATp_" .. target.id
		btn.Size = UDim2.fromOffset(126, 28)
		btn.Position = UDim2.fromOffset(8 + col * 134, 34 + row * 34)
		btn.BackgroundColor3 = Color3.fromRGB(20, 32, 30)
		btn.BorderSizePixel = 0
		btn.Font = Enum.Font.RobotoMono
		btn.TextSize = 11
		btn.TextColor3 = Color3.fromRGB(228, 240, 232)
		btn.Text = target.label
		btn.ZIndex = 46
		btn.Parent = panel
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 4)
		c.Parent = btn

		table.insert(
			connections,
			btn.MouseButton1Click:Connect(function()
				if cb.onTeleport then
					cb.onTeleport(target.id)
				end
			end)
		)
	end

	-- Utility QA buttons at bottom
	local function addUtilBtn(
		name: string,
		text: string,
		x: number,
		y: number,
		w: number,
		bg: Color3,
		fn: (() -> ())?
	)
		local b = Instance.new("TextButton")
		b.Name = name
		b.Size = UDim2.fromOffset(w, 30)
		b.Position = UDim2.fromOffset(x, y)
		b.BackgroundColor3 = bg
		b.BorderSizePixel = 0
		b.Font = Enum.Font.RobotoMono
		b.TextSize = 11
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.Text = text
		b.ZIndex = 46
		b.Parent = panel
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 5)
		c.Parent = b
		table.insert(
			connections,
			b.MouseButton1Click:Connect(function()
				if fn then
					fn()
				end
			end)
		)
	end

	addUtilBtn(
		"BtnQAToggleAI",
		"PAUSE/PLAY HANTU",
		8,
		246,
		126,
		Color3.fromRGB(68, 44, 18),
		cb.onToggleAI
	)
	addUtilBtn(
		"BtnQARefill",
		"ISI BATERAI/HP",
		142,
		246,
		126,
		Color3.fromRGB(16, 78, 48),
		cb.onRefillVitals
	)
	addUtilBtn(
		"BtnQAJumpscare",
		"TEST 3D JUMPSCARE!",
		8,
		284,
		260,
		Color3.fromRGB(132, 20, 24),
		cb.onTestJumpscare
	)

	local tip = Instance.new("TextLabel")
	tip.Size = UDim2.new(1, -16, 0, 26)
	tip.Position = UDim2.fromOffset(8, 320)
	tip.BackgroundTransparency = 1
	tip.Font = Enum.Font.RobotoMono
	tip.TextSize = 10
	tip.TextColor3 = Color3.fromRGB(150, 165, 175)
	tip.Text = "Hanya tampil di Roblox Studio (mati di publik)"
	tip.ZIndex = 46
	tip.Parent = panel

	table.insert(
		connections,
		toggleBtn.MouseButton1Click:Connect(function()
			panel.Visible = not panel.Visible
		end)
	)

	return {
		destroy = function()
			for _, c in ipairs(connections) do
				c:Disconnect()
			end
			table.clear(connections)
			toggleBtn:Destroy()
			panel:Destroy()
		end,
	}
end

return StudioQAPanel
