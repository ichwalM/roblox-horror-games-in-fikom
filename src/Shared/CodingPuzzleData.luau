--!strict
--[[
	CodingPuzzleData.luau
	v1.3.0 "COMPILE AGAINST DARKNESS" — 3-Tier Progressive Programming Exorcism Puzzles
	& Asymmetric Co-op Clue Boards for Gedung FIKOM UMI Makassar (Lantai 1).

	Tier 1 (Easy / Mudah): Basic Logic (true/false, ==, &&) — turns on sector lights immediately!
	Tier 2 (Medium / Menengah): C++ / Python + Clue from another room's whiteboard/mading!
	Tier 3 (Hard / Final Exorcism): Kill-Switch Script in ER2 Archive Server — banishes entities & opens exits!
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local CodingPuzzleData = {}

CodingPuzzleData.COMPILE_ERROR_COOLDOWN_SEC = 3.0
CodingPuzzleData.COMPILE_ERROR_SANITY_PENALTY = 10.0
CodingPuzzleData.COMPILE_ERROR_NOISE_HEAT = 95.0
CodingPuzzleData.JUMPSCARE_DURATION_SEC = 1.15
CodingPuzzleData.EXORCISM_BANISH_DURATION_SEC = 75.0

CodingPuzzleData.ClueBoards = table.freeze({
	{
		id = "CLUE-MR",
		title = "Papan Tulis Sidang (MR)",
		room = Constants.Rooms.F1_MR_Meeting,
		floor = Constants.Floors.F1,
		position = Vector3.new(6.0, 5.0, -50.0),
		clueKey = "PIN_PRODI",
		clueValue = "404",
		targetTerminalId = "TERM-L2-PRODI",
		displayText = "CLUE PRODI TI: int PIN_PRODI = 404;",
	},
	{
		id = "CLUE-LR",
		title = "Papan Jadwal Dosen (LR)",
		room = Constants.Rooms.F1_LR_Lecturer,
		floor = Constants.Floors.F1,
		position = Vector3.new(124.0, 5.0, 26.0),
		clueKey = "PORT_GENSET",
		clueValue = "8080",
		targetTerminalId = "TERM-L2-ER1",
		displayText = "CLUE LOGISTIK ER1: PORT_GENSET = 8080",
	},
	{
		id = "CLUE-PRODI",
		title = "Catatan Server Prodi SI",
		room = Constants.Rooms.F1_ProdiSI,
		floor = Constants.Floors.F1,
		position = Vector3.new(128.0, 5.0, -62.0),
		clueKey = "KEY_PURGE",
		clueValue = '"UMI_0xDEAD"',
		targetTerminalId = "TERM-L3-KILLSWITCH",
		displayText = 'CLUE KILL-SWITCH ER2: KEY_PURGE = "UMI_0xDEAD"',
	},
}) :: { Types.ClueBoardSpec }

CodingPuzzleData.Terminals = table.freeze({
	{
		id = "TERM-L1-WS",
		title = "Panel Lampu Working Space",
		subtitle = "LEVEL 1 (MUDAH) • LOGIKA DASAR — Nyalakan Lampu Lobi & Koridor",
		language = "C++",
		difficulty = "Easy",
		tierNumber = 1,
		room = Constants.Rooms.F1_WS_WorkingSpace,
		floor = Constants.Floors.F1,
		position = Vector3.new(22.0, 3.0, -54.0),
		codeLines = {
			"// Panel Lampu Working Space (WS)",
			"#include <iostream>",
			"using namespace std;",
			"",
			"int main() {",
			"    bool listrikAktif = [1];",
			"    if (listrikAktif [2] true) {",
			'        cout << "LAMPU WS: ON" << endl;',
			"    }",
			"    return 0;",
			"}",
		},
		slots = {
			{
				slotIndex = 1,
				placeholder = "[1]",
				options = { "true", "false", "null" },
				correctOption = "true",
			},
			{
				slotIndex = 2,
				placeholder = "[2]",
				options = { "==", "!=", "<" },
				correctOption = "==",
			},
		},
		rewardRooms = {
			Constants.Rooms.F1_WS_WorkingSpace,
			Constants.Rooms.F1_DeanCorridor,
			Constants.Rooms.F1_AR_Admin,
		},
		clueId = nil,
		isKillSwitch = false,
		minPredecessors = 0,
		hintText = "Aktifkan variabel listrik menjadi benar (true) dan bandingkan dengan sama dengan (==).",
	},
	{
		id = "TERM-L1-DEAN",
		title = "Relay Listrik Dekanat",
		subtitle = "LEVEL 1 (MUDAH) • GERBANG LOGIKA AND — Pulihkan Sayap Dekanat",
		language = "C++",
		difficulty = "Easy",
		tierNumber = 1,
		room = Constants.Rooms.F1_DeanCorridor,
		floor = Constants.Floors.F1,
		position = Vector3.new(-42.0, 3.0, -34.0),
		codeLines = {
			"// Relay Listrik Dekanat & Ruang Rapat",
			"#include <iostream>",
			"#include <string>",
			"using namespace std;",
			"",
			"int main() {",
			"    bool saklarA = true;",
			"    bool saklarB = true;",
			"    if (saklarA [1] saklarB) {",
			'        string status = [2]; // isi "ON"',
			'        cout << "RELAY DEKANAT: " << status << endl;',
			"    }",
			"    return 0;",
			"}",
		},
		slots = {
			{
				slotIndex = 1,
				placeholder = "[1]",
				options = { "&&", "||", "!" },
				correctOption = "&&",
			},
			{
				slotIndex = 2,
				placeholder = "[2]",
				options = { '"ON"', '"OFF"', "0" },
				correctOption = '"ON"',
			},
		},
		rewardRooms = {
			Constants.Rooms.F1_DS_Dean,
			Constants.Rooms.F1_MR_Meeting,
			Constants.Rooms.F1_VD1_Office,
			Constants.Rooms.F1_VD2_Office,
			Constants.Rooms.F1_VD3_Office,
			Constants.Rooms.F1_SS_Shop,
			Constants.Rooms.F1_AR_ArchiveMid,
		},
		clueId = nil,
		isKillSwitch = false,
		minPredecessors = 0,
		hintText = "Kedua saklar harus menyala bersamaan (&&) agar relay menjadi ON.",
	},
	{
		id = "TERM-L2-PRODI",
		title = "Firewall Prodi TI & SI",
		subtitle = "LEVEL 2 (MENENGAH) • C++ LOOP + CLUE RUANG RAPAT (MR)",
		language = "C++",
		difficulty = "Medium",
		tierNumber = 2,
		room = Constants.Rooms.F1_ProdiTI,
		floor = Constants.Floors.F1,
		position = Vector3.new(108.0, 3.0, -48.0),
		codeLines = {
			"// Firewall Prodi TI/SI (Cek PIN_PRODI di Ruang Rapat MR!)",
			"#include <iostream>",
			"using namespace std;",
			"",
			"int main() {",
			"    int pin = [1];",
			"    for (int i = 0; i < 3; [2]) {",
			"        if (pin == 404) {",
			'            cout << "PORT_OPEN_" << i << endl;',
			"        }",
			"    }",
			"    return 0;",
			"}",
		},
		slots = {
			{
				slotIndex = 1,
				placeholder = "[1]",
				options = { "200", "404", "500", "808" },
				correctOption = "404",
			},
			{
				slotIndex = 2,
				placeholder = "[2]",
				options = { "i++", "i--", "i == 0" },
				correctOption = "i++",
			},
		},
		rewardRooms = {
			Constants.Rooms.F1_ProdiTI,
			Constants.Rooms.F1_ProdiSI,
			Constants.Rooms.F1_GR_Guest,
			Constants.Rooms.F1_AR_ArchiveEast,
			Constants.Rooms.F1_WH_North,
			Constants.Rooms.F1_VD4_Office,
		},
		clueId = "CLUE-MR",
		isKillSwitch = false,
		minPredecessors = 0,
		hintText = "Cek papan tulis di Ruang Rapat (MR) untuk nilai PIN_PRODI dan naikkan counter loop (i++).",
	},
	{
		id = "TERM-L2-ER1",
		title = "Server Genset Logistik ER1",
		subtitle = "LEVEL 2 (MENENGAH) • PYTHON + CLUE RUANG DOSEN (LR)",
		language = "Python",
		difficulty = "Medium",
		tierNumber = 2,
		room = Constants.Rooms.F1_ER1_Logistics,
		floor = Constants.Floors.F1,
		position = Vector3.new(60.0, 3.0, -6.0),
		codeLines = {
			"# Genset Logistik ER1 (Cek PORT_GENSET di Ruang Dosen LR!)",
			"port = [1]",
			"",
			"def boot_genset(p: int) -> bool:",
			"    [2] p == 8080",
			"",
			"if boot_genset(port):",
			'    print("GENSET ER1: AKTIF")',
		},
		slots = {
			{
				slotIndex = 1,
				placeholder = "[1]",
				options = { "3000", "8080", "22", "443" },
				correctOption = "8080",
			},
			{
				slotIndex = 2,
				placeholder = "[2]",
				options = { "return", "break", "pass" },
				correctOption = "return",
			},
		},
		rewardRooms = {
			Constants.Rooms.F1_ER1_Logistics,
			Constants.Rooms.F1_EL_StudentExec,
			Constants.Rooms.F1_LR_Lecturer,
			Constants.Rooms.F1_PR_Musholla,
			Constants.Rooms.F1_KT_Kitchen,
		},
		clueId = "CLUE-LR",
		isKillSwitch = false,
		minPredecessors = 0,
		hintText = "Cari PORT_GENSET di Ruang Dosen (LR), lalu kembalikan hasil kondisi dengan return.",
	},
	{
		id = "TERM-L3-KILLSWITCH",
		title = "TERMINAL KILL-SWITCH EXORCISM",
		subtitle = "LEVEL 3 (FINAL) • MUSNAHKAN SANG PENGUJI MALAM & BUKA GERBANG",
		language = "C++",
		difficulty = "Hard",
		tierNumber = 3,
		room = Constants.Rooms.F1_ER2_Archive,
		floor = Constants.Floors.F1,
		position = Vector3.new(88.0, 3.0, -4.0),
		codeLines = {
			"// FINAL KILL-SWITCH ER2 (Butuh >=2 terminal + KEY_PURGE Prodi SI!)",
			"#include <iostream>",
			"#include <string>",
			"using namespace std;",
			"",
			"void purgeEntity(string target);",
			"",
			"int main() {",
			"    string key = [1];",
			"    int fragmen = 2;",
			'    if (key == "UMI_0xDEAD" && fragmen >= 2) {',
			'        [2]("SANG_PENGUJI_MALAM");',
			"        bool bukaGerbang = [3];",
			'        cout << "EVAKUASI: " << bukaGerbang << endl;',
			"    }",
			"    return 0;",
			"}",
		},
		slots = {
			{
				slotIndex = 1,
				placeholder = "[1]",
				options = { '"NULL_PTR"', '"UMI_0xDEAD"', '"FIKOM_404"', '"SEGFAULT"' },
				correctOption = '"UMI_0xDEAD"',
			},
			{
				slotIndex = 2,
				placeholder = "[2]",
				options = { "purgeEntity", "spawnEntity", "sleep" },
				correctOption = "purgeEntity",
			},
			{
				slotIndex = 3,
				placeholder = "[3]",
				options = { "true", "false", "0" },
				correctOption = "true",
			},
		},
		rewardRooms = {
			Constants.Rooms.F1_ER2_Archive,
			Constants.Rooms.F1_OS_Front,
			Constants.Rooms.F1_OS_West,
		},
		clueId = "CLUE-PRODI",
		isKillSwitch = true,
		minPredecessors = 2,
		hintText = "Selesaikan min. 2 terminal lain dulu, lalu masukkan KEY_PURGE dari Prodi SI & panggil purgeEntity.",
	},
}) :: { Types.CodingTerminalSpec }

local TERMINALS_BY_ID: { [string]: Types.CodingTerminalSpec } = {}
for _, t in ipairs(CodingPuzzleData.Terminals) do
	TERMINALS_BY_ID[t.id] = t
end

local CLUES_BY_ID: { [string]: Types.ClueBoardSpec } = {}
for _, c in ipairs(CodingPuzzleData.ClueBoards) do
	CLUES_BY_ID[c.id] = c
end

function CodingPuzzleData.getTerminal(terminalId: string): Types.CodingTerminalSpec?
	return TERMINALS_BY_ID[terminalId]
end

function CodingPuzzleData.getClue(clueId: string): Types.ClueBoardSpec?
	return CLUES_BY_ID[clueId]
end

local function normalizeToken(raw: string): string
	local trimmed = string.match(raw, "^%s*(.-)%s*$") or ""
	-- Strip optional outer matching quotes so both "UMI_0xDEAD" and UMI_0xDEAD (or "ON" and ON) match cleanly
	local unquoted = string.match(trimmed, '^"(.*)"$')
		or string.match(trimmed, "^'(.*)'$")
		or trimmed
	return string.lower(unquoted)
end

function CodingPuzzleData.validateAnswers(terminalId: string, answers: { string }): boolean
	local spec = TERMINALS_BY_ID[terminalId]
	if not spec then
		return false
	end
	if #answers ~= #spec.slots then
		return false
	end
	for i, slot in ipairs(spec.slots) do
		local raw = answers[i]
		if typeof(raw) ~= "string" then
			return false
		end
		if normalizeToken(raw) ~= normalizeToken(slot.correctOption) then
			return false
		end
	end
	return true
end

return table.freeze(CodingPuzzleData)
