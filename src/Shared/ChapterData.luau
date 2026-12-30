--!strict
--[[
	ChapterData.luau
	v2.1.0 Incremental 10-Chapter Story Progression Framework for "MALAM DI GEDUNG FIKOM" (Lantai 1).
	Keeps early chapters calm, focused, and easy to follow (1 clear objective at a time),
	unlocking advanced campus systems progressively from Chapter 3 onward.
]]

local Types = require(script.Parent:WaitForChild("Types"))

export type ChapterSpec = {
	chapterNumber: number,
	id: string,
	title: string,
	shortGoal: string,
	hint: string,
	targetId: string?,
	showExtendedChecklist: boolean,
}

export type ChapterResolution = {
	chapterNumber: number,
	totalChapters: number,
	title: string,
	shortGoal: string,
	hint: string,
	targetId: string?,
	showExtendedChecklist: boolean,
}

local ChapterData = {}

ChapterData.TotalChapters = 10

ChapterData.Chapters = table.freeze({
	{
		chapterNumber = 1,
		id = "CH-01-WS",
		title = "Cahaya Working Space",
		shortGoal = "Nyalakan lampu ruangan lewat Terminal Kode Hijau (tekan E).",
		hint = "CHAPTER 1: Dekati Terminal Kode Hijau di Working Space, tekan E lalu lengkapi kode.",
		targetId = "TERM-L1-WS",
		showExtendedChecklist = false,
	},
	{
		chapterNumber = 2,
		id = "CH-02-DEAN",
		title = "Pesan dari Dekanat",
		shortGoal = "Keluar ke lorong barat dan pulihkan Terminal Relay Dekanat.",
		hint = "CHAPTER 2: Ikuti penanda koridor ke Terminal Dekanat (Dekanat / Ruang Rapat).",
		targetId = "TERM-L1-DEAN",
		showExtendedChecklist = false,
	},
	{
		chapterNumber = 3,
		id = "CH-03-CLUE-MR",
		title = "Jejak Rapat Senat",
		shortGoal = "Periksa papan petunjuk PIN_PRODI di Ruang Rapat (MR).",
		hint = "CHAPTER 3: Cek papan Clue PIN_PRODI di Ruang Rapat (MR) sebelum ke utara.",
		targetId = "CLUE-MR",
		showExtendedChecklist = true,
	},
	{
		chapterNumber = 4,
		id = "CH-04-PRODI-TI",
		title = "Koridor Prodi TI",
		shortGoal = "Perbaiki loop C++ di Terminal Prodi TI untuk menerangi sayap Utara.",
		hint = "CHAPTER 4: Gunakan PIN_PRODI di Terminal Prodi TI untuk nyalakan sayap Utara.",
		targetId = "TERM-L2-PRODI",
		showExtendedChecklist = true,
	},
	{
		chapterNumber = 5,
		id = "CH-05-CLUE-LR",
		title = "Jadwal Ruang Dosen",
		shortGoal = "Ambil port genset pada papan catatan Ruang Dosen (LR).",
		hint = "CHAPTER 5: Baca Clue PORT_GENSET di Ruang Dosen (LR) sayap Timur.",
		targetId = "CLUE-LR",
		showExtendedChecklist = true,
	},
	{
		chapterNumber = 6,
		id = "CH-06-ER1",
		title = "Gudang Logistik ER1",
		shortGoal = "Lengkapi fungsi return Python di Terminal Logistik (ER1).",
		hint = "CHAPTER 6: Pulihkan listrik Logistik & Musholla lewat Terminal ER1.",
		targetId = "TERM-L2-ER1",
		showExtendedChecklist = true,
	},
	{
		chapterNumber = 7,
		id = "CH-07-CLUE-SI",
		title = "Arsip Prodi SI",
		shortGoal = "Temukan kunci pembersihan KEY_PURGE di Prodi SI.",
		hint = "CHAPTER 7: Baca papan Clue KEY_PURGE di Prodi SI untuk ritual terakhir.",
		targetId = "CLUE-PRODI",
		showExtendedChecklist = true,
	},
	{
		chapterNumber = 8,
		id = "CH-08-INFRA",
		title = "Panel & Sinyal Darurat",
		shortGoal = "Pulihkan panel listrik atau siapkan sinyal darurat menuju Arsip ER2.",
		hint = "CHAPTER 8: Nyalakan panel / sekring di F1 atau langsung menuju Server Arsip ER2.",
		targetId = "TERM-L3-KILLSWITCH",
		showExtendedChecklist = true,
	},
	{
		chapterNumber = 9,
		id = "CH-09-KILLSWITCH",
		title = "Ritual Kill-Switch ER2",
		shortGoal = "Jalankan Kill-Switch C++ di Server Arsip ER2 untuk memusnahkan entitas!",
		hint = "CHAPTER 9: Masukkan KEY_PURGE di Server Arsip ER2 lalu jalankan purgeEntity!",
		targetId = "TERM-L3-KILLSWITCH",
		showExtendedChecklist = true,
	},
	{
		chapterNumber = 10,
		id = "CH-10-EVAC",
		title = "Evakuasi Gerbang Utama",
		shortGoal = "Gerbang Selatan terbuka! Lari keluar Gedung FIKOM UMI!",
		hint = "CHAPTER 10: Ikuti lampu hijau KELUAR menuju Gerbang Utama OS di Selatan!",
		targetId = "EXIT-01",
		showExtendedChecklist = true,
	},
}) :: { ChapterSpec }

function ChapterData.getChapter(chapterNumber: number): ChapterSpec
	local idx = math.clamp(math.floor(chapterNumber), 1, ChapterData.TotalChapters)
	return ChapterData.Chapters[idx]
end

local function makeLookup(list: { string }?): { [string]: boolean }
	local set: { [string]: boolean } = {}
	if type(list) == "table" then
		for _, id in ipairs(list) do
			set[id] = true
		end
	end
	return set
end

function ChapterData.resolveActiveChapter(
	codingPayload: Types.CodingPuzzleSyncPayload?,
	objPayload: Types.ObjectiveSyncPayload?
): ChapterResolution
	local solved = makeLookup(if codingPayload then codingPayload.solvedTerminalIds else nil)
	local clues = makeLookup(if codingPayload then codingPayload.discoveredClueIds else nil)
	local exorcismDone = (codingPayload ~= nil and codingPayload.exorcismCompleted == true)
		or (objPayload ~= nil and objPayload.exitShutterOpen == true)

	local chNum = 1
	if exorcismDone then
		chNum = 10
	elseif not solved["TERM-L1-WS"] then
		chNum = 1
	elseif not solved["TERM-L1-DEAN"] then
		chNum = 2
	elseif not clues["CLUE-MR"] and not solved["TERM-L2-PRODI"] then
		chNum = 3
	elseif not solved["TERM-L2-PRODI"] then
		chNum = 4
	elseif not clues["CLUE-LR"] and not solved["TERM-L2-ER1"] then
		chNum = 5
	elseif not solved["TERM-L2-ER1"] then
		chNum = 6
	elseif not clues["CLUE-PRODI"] then
		chNum = 7
	elseif
		objPayload ~= nil
		and not objPayload.powerRestored
		and not objPayload.radioBroadcastComplete
		and (objPayload.fusesInserted > 0 or objPayload.breakersFlipped > 0)
	then
		chNum = 8
	else
		chNum = 9
	end

	local spec = ChapterData.getChapter(chNum)
	local hasSecondaryProgress = objPayload ~= nil
		and (
			objPayload.tapesCollected > 0
			or objPayload.fusesInserted > 0
			or objPayload.breakersFlipped > 0
			or objPayload.radioProgressSec > 0
			or objPayload.powerRestored
			or objPayload.exitShutterOpen
		)

	return {
		chapterNumber = spec.chapterNumber,
		totalChapters = ChapterData.TotalChapters,
		title = spec.title,
		shortGoal = spec.shortGoal,
		hint = spec.hint,
		targetId = spec.targetId,
		showExtendedChecklist = spec.showExtendedChecklist or hasSecondaryProgress,
	}
end

return table.freeze(ChapterData)
