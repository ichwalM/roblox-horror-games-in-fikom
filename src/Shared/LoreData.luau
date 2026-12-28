--!strict
-- LoreData.luau
-- Authentic Indonesian university horror lore for "MALAM DI GEDUNG FIKOM" (20P Survival Horror).
-- Contains 12 collectible Rekaman & Berkas Skripsi Terlarang across B1-F3, room signage,
-- campus mading announcements, 8 CCTV camera labels, entity dossiers, phase prompts, and tips.

export type FloorId = "B1" | "F1" | "F2" | "F3"

export type TapeFormat =
	"Kaset Audio"
	| "Berkas Skripsi"
	| "Pita MiniDV"
	| "Log Siaran"
	| "Negatif Foto"

export type ThesisTapeEntry = {
	id: string,
	index: number,
	title: string,
	format: TapeFormat,
	floor: FloorId,
	room: string,
	author: string,
	nimOrNip: string,
	timestamp: string,
	transcript: string,
	clueTag: string,
}

export type SignageEntry = {
	roomId: string,
	floor: FloorId,
	plateCode: string,
	titleId: string,
	subtitle: string,
	warningText: string?,
}

export type MadingAnnouncement = {
	id: string,
	floor: FloorId,
	room: string,
	date: string,
	sender: string,
	headline: string,
	body: string,
	strikethroughNote: string?,
}

export type CCTVCameraLabel = {
	id: string,
	index: number,
	label: string,
	floor: FloorId,
	room: string,
	statusHint: string,
}

export type EntityDossier = {
	id: string,
	codename: string,
	displayName: string,
	subtitle: string,
	threatClass: string,
	detectionMode: string,
	counterplay: { string },
	loreSummary: string,
	radioWarning: string,
}

export type PhasePrompt = {
	phase: string,
	title: string,
	objective: string,
	subtitle: string,
	urgent: boolean,
}

local LoreData = {}

LoreData.ThesisTapes = {
	{
		id = "TAPE_01_ARSIP_1998",
		index = 1,
		title = "Map Merah: Berita Acara Hilangnya Mahasiswa 1998",
		format = "Berkas Skripsi",
		floor = "B1",
		room = "B1_Archive",
		author = "Siti Rahmawati",
		nimOrNip = "NIM 98014021",
		timestamp = "14 Mei 1998 - 22:14 WIB",
		transcript = "Di rak paling ujung gudang arsip, tiga belas berkas skripsi angkatan 98 diikat kawat berkarat. Semua berjudul sama: 'Frekuensi ke-13'. Nilai akhirnya bukan A atau E, melainkan stempel merah bertulis: 'BELUM SELESAI - TETAP DI GEDUNG'.",
		clueTag = "ARSIP",
	},
	{
		id = "TAPE_02_KAMAR_GELAP",
		index = 2,
		title = "Roll Film 35mm: Bayangan di Balik Tirai Merah",
		format = "Negatif Foto",
		floor = "B1",
		room = "B1_Darkroom",
		author = "Dimas Prakoso",
		nimOrNip = "NIM 202104088",
		timestamp = "03 November 2023 - 00:08 WIB",
		transcript = "Aku cuma mau cuci film tugas jurnalistik. Di cairan developer ketiga, muncul siluet jas almamater tinggi banget berdiri tepat di belakang kursiku. Padahal pintu kamar gelap kukunci dari dalam dan lampu merah nyala sendiri.",
		clueTag = "DARKROOM",
	},
	{
		id = "TAPE_03_MUSHOLLA_B1",
		index = 3,
		title = "Catatan Kaset: Suara Batuk dari Ruang Genset",
		format = "Kaset Audio",
		floor = "B1",
		room = "B1_CanteenMusholla",
		author = "Hendra Wijaya (OB Malam)",
		nimOrNip = "NIP 19740912-04",
		timestamp = "19 Agustus 2024 - 23:42 WIB",
		transcript = "Kalau kalian dengar panel MCB di sebelah bunyi klik tiga kali, jangan langsung nyalain lampu kantin. Sekringnya sering dicabut dari luar. Dia benci suara rombongan ramai—kalau jalan lebih dari lima orang barengan, dia pasti turun ke basement.",
		clueTag = "GENSET",
	},
	{
		id = "TAPE_04_TATA_USAHA",
		index = 4,
		title = "Lembar Revisi ke-47 yang Tidak Pernah Ditandatangani",
		format = "Berkas Skripsi",
		floor = "F1",
		room = "F1_TataUsaha",
		author = "Nadia Kusuma",
		nimOrNip = "NIM 202001112",
		timestamp = "27 Juni 2024 - 21:55 WIB",
		transcript = "Laci arsip Tata Usaha selalu terbuka pagi harinya. Di atas mapku ada coretan tinta merah berbau besi: 'Bab III masih bising. Ulangi sidang pukul 23:45.' Padahal dosen pembimbingku sudah pensiun enam tahun lalu.",
		clueTag = "REVISI",
	},
	{
		id = "TAPE_05_AUDITORIUM",
		index = 5,
		title = "Pita MiniDV: Gladi Resik Wisuda Tanpa Penonton",
		format = "Pita MiniDV",
		floor = "F1",
		room = "F1_Auditorium",
		author = "UKM Sinematografi FIKOM",
		nimOrNip = "DOC-AUD-05",
		timestamp = "11 September 2024 - 01:17 WIB",
		transcript = "Rekaman kamera panggung menunjukkan semua kursi beludru kosong. Tapi saat audio diperbesar 300%, terdengar tepuk tangan lambat dari baris paling belakang, diikuti langkah sepatu pantofel berat menaiki tangga menuju lantai dua.",
		clueTag = "AUDIO",
	},
	{
		id = "TAPE_06_POS_CCTV",
		index = 6,
		title = "Buku Jaga Satpam: Anomali CAM-07 dan CAM-08",
		format = "Log Siaran",
		floor = "F1",
		room = "F1_SecurityCCTV",
		author = "Pak Bambang (Danru Malam)",
		nimOrNip = "NIP 19800305-11",
		timestamp = "02 Oktober 2024 - 02:30 WIB",
		transcript = "Manekin di studio TV lantai tiga tidak pernah punya roda. Tapi di rekaman CAM-07 setiap lampu berkedip, posisinya pindah dua meter lebih dekat ke pintu keluar. Satu-satunya cara bikin dia berhenti cuma satu: jangan putus pandangan atau sorot pakai senter.",
		clueTag = "CCTV",
	},
	{
		id = "TAPE_07_KELAS_202",
		index = 7,
		title = "Absensi Malam: Nama yang Ditulis di Papan Hijau",
		format = "Berkas Skripsi",
		floor = "F2",
		room = "F2_Classroom202",
		author = "Raka Mahendra",
		nimOrNip = "NIM 202203047",
		timestamp = "16 Oktober 2024 - 22:03 WIB",
		transcript = "Di absensi praktikum Teori Komunikasi ada dua puluh satu tanda tangan, padahal kelompok kami cuma dua puluh orang. Baris terakhir ditulis kapur basah: 'Saya hadir untuk menguji kalian semua malam ini.'",
		clueTag = "KELAS",
	},
	{
		id = "TAPE_08_LAB_MULTIMEDIA",
		index = 8,
		title = "Audio Editing Timeline: Track Hantu -24dB",
		format = "Kaset Audio",
		floor = "F2",
		room = "F2_MultimediaLab",
		author = "Putri Wulandari",
		nimOrNip = "NIM 202107019",
		timestamp = "24 Oktober 2024 - 23:19 WIB",
		transcript = "Saat merender tugas podcast di PC nomor empat belas, muncul satu track audio tambahan yang tidak bisa kuhapus. Bentuk gelombangnya seperti detak jantung manusia, tapi temponya naik tiap kali pintu lab dibuka terlalu keras.",
		clueTag = "LAB",
	},
	{
		id = "TAPE_09_RUANG_SIDANG",
		index = 9,
		title = "Transkrip Sidang Tertutup 23:45",
		format = "Kaset Audio",
		floor = "F2",
		room = "F2_ThesisDefenseRoom",
		author = "Anonim (Meja Penguji)",
		nimOrNip = "REK-SD-1998",
		timestamp = "30 Mei 1998 - 23:45 WIB",
		transcript = "'Saudara mahasiswa, gedung ini dikunci sampai hipotesis Anda terbukti. Tidak ada pintu parkir yang boleh terangkat sebelum siaran darurat FIKOM FM menembus 100 persen. Matikan suara langkah kalian, atau sidang dianggap gugur.'",
		clueTag = "SIDANG",
	},
	{
		id = "TAPE_10_STUDIO_TV",
		index = 10,
		title = "Pita MiniDV: Siaran Uji Coba Layar Hijau",
		format = "Pita MiniDV",
		floor = "F3",
		room = "F3_TVGreenScreenStudio",
		author = "Bayu Nugroho",
		nimOrNip = "NIM 202008063",
		timestamp = "05 November 2024 - 00:41 WIB",
		transcript = "Begitu filter chroma-key hijau dinyalakan, latar studio bukan berubah jadi ruang berita. Di monitor preview, di belakang presenter muncul lorong basement tanpa akhir—dan sebuah manekin berdiri tanpa kepala menatap langsung ke lensa.",
		clueTag = "STUDIO",
	},
	{
		id = "TAPE_11_MASTER_CONTROL",
		index = 11,
		title = "Log Switcher: Lonjakan Daya dari Bawah Tanah",
		format = "Log Siaran",
		floor = "F3",
		room = "F3_MasterControlRoom",
		author = "Bagas Santoso",
		nimOrNip = "NIM 201909004",
		timestamp = "09 November 2024 - 01:52 WIB",
		transcript = "Setiap kali sekring B1 dipasang lengkap, lampu panel Master Control berkedip merah. Ada kabel ilegal yang ditarik langsung dari ruang genset menuju pemancar radio FM. Untuk membuka rolling door parkir, pemancar harus dipaksa menyiarkan sinyal darurat penuh.",
		clueTag = "KONTROL",
	},
	{
		id = "TAPE_12_FIKOM_FM",
		index = 12,
		title = "Rekaman Terakhir Penyiar FIKOM FM 107.7",
		format = "Kaset Audio",
		floor = "F3",
		room = "F3_FikomFMRadio",
		author = "Larasati Devi",
		nimOrNip = "NIM 202101099",
		timestamp = "12 November 2024 - 02:58 WIB",
		transcript = "Kalau kalian dengar pesan ini, siaran sudah hampir seratus persen. Tahan konsol sampai sinyal pecah! Saat blackout total dimulai, lari lewat tangga darurat ke rolling door B1. Jangan berkerumun, jangan teriak—dan jangan pernah menoleh ke mikrofon yang masih menyala!",
		clueTag = "FIKOM_FM",
	},
} :: { ThesisTapeEntry }

LoreData.RoomSigns = {
	B1_Archive = {
		roomId = "B1_Archive",
		floor = "B1",
		plateCode = "R.B1-01",
		titleId = "GUDANG ARSIP & SKRIPSI LAMA",
		subtitle = "Simpan Berkas dengan Tenang",
		warningText = "DILARANG MEMBAWA PULANG BERKAS 1998",
	},
	B1_Darkroom = {
		roomId = "B1_Darkroom",
		floor = "B1",
		plateCode = "R.B1-02",
		titleId = "KAMAR GELAP FOTOGRAFI",
		subtitle = "Laboratorium Cuci Cetak Analog",
		warningText = "LAMPU MERAH AKTIF — JANGAN BUKA PINTU",
	},
	B1_Electrical = {
		roomId = "B1_Electrical",
		floor = "B1",
		plateCode = "R.B1-03",
		titleId = "RUANG GENSET & PANEL LISTRIK",
		subtitle = "Tegangan Tinggi 380V",
		warningText = "BAHAYA SENGATAN LISTRIK & PEMADAMAN",
	},
	B1_CanteenMusholla = {
		roomId = "B1_CanteenMusholla",
		floor = "B1",
		plateCode = "R.B1-04",
		titleId = "KANTIN & MUSHOLLA BASEMENT",
		subtitle = "Area Istirahat Civitas Akademika",
		warningText = nil,
	},
	B1_ParkingShutter = {
		roomId = "B1_ParkingShutter",
		floor = "B1",
		plateCode = "EXT-B1",
		titleId = "PINTU KELUAR PARKIR (ROLLING DOOR)",
		subtitle = "Akses Darurat Evakuasi",
		warningText = "TERKUNCI SELAMA PROTOKOL LOCKDOWN",
	},
	F1_MainLobby = {
		roomId = "F1_MainLobby",
		floor = "F1",
		plateCode = "LOBI-01",
		titleId = "LOBI UTAMA GEDUNG FIKOM",
		subtitle = "Fakultas Ilmu Komunikasi",
		warningText = "JAM MALAM AKTIF PUKUL 22:00 WIB",
	},
	F1_TataUsaha = {
		roomId = "F1_TataUsaha",
		floor = "F1",
		plateCode = "R.101",
		titleId = "RUANG TATA USAHA & AKADEMIK",
		subtitle = "Pelayanan KRS, Skripsi & Surat Tugas",
		warningText = "TUTUP — HANYA PETUGAS RESMI",
	},
	F1_Auditorium = {
		roomId = "F1_Auditorium",
		floor = "F1",
		plateCode = "AUD-01",
		titleId = "AUDITORIUM FIKOM",
		subtitle = "Kapasitas 300 Kursi",
		warningText = "HARAP MATIKAN PONSEL & TENANG",
	},
	F1_SecurityCCTV = {
		roomId = "F1_SecurityCCTV",
		floor = "F1",
		plateCode = "SEC-01",
		titleId = "POS KEAMANAN & MONITOR CCTV",
		subtitle = "Pengawasan 8 Kanal Gedung",
		warningText = "DILARANG MENINGGALKAN POS TANPA PENGGANTI",
	},
	F1_Corridor = {
		roomId = "F1_Corridor",
		floor = "F1",
		plateCode = "KOR-F1",
		titleId = "KORIDOR UTAMA LANTAI 1",
		subtitle = "Akses Tangga Tengah & Lantai 2",
		warningText = nil,
	},
	F1_Restroom = {
		roomId = "F1_Restroom",
		floor = "F1",
		plateCode = "WC-F1",
		titleId = "TOILET UMUM LANTAI 1",
		subtitle = "Pria / Wanita",
		warningText = "AIR SERING MATI SETELAH TENGAH MALAM",
	},
	F2_Classroom201 = {
		roomId = "F2_Classroom201",
		floor = "F2",
		plateCode = "R.201",
		titleId = "RUANG KULIAH 201",
		subtitle = "Pengantar Ilmu Komunikasi",
		warningText = nil,
	},
	F2_Classroom202 = {
		roomId = "F2_Classroom202",
		floor = "F2",
		plateCode = "R.202",
		titleId = "RUANG KULIAH 202",
		subtitle = "Teori & Filsafat Komunikasi",
		warningText = nil,
	},
	F2_Classroom203 = {
		roomId = "F2_Classroom203",
		floor = "F2",
		plateCode = "R.203",
		titleId = "RUANG KULIAH 203",
		subtitle = "Jurnalistik & Media Baru",
		warningText = nil,
	},
	F2_MultimediaLab = {
		roomId = "F2_MultimediaLab",
		floor = "F2",
		plateCode = "LAB-MM",
		titleId = "LABORATORIUM MULTIMEDIA & EDITING",
		subtitle = "Audio, Video & Desain Grafis",
		warningText = "JANGAN CABUT KABEL RENDERING",
	},
	F2_ThesisDefenseRoom = {
		roomId = "F2_ThesisDefenseRoom",
		floor = "F2",
		plateCode = "R.SIDANG",
		titleId = "RUANG SIDANG SKRIPSI",
		subtitle = "Ujian Komprehensif Tertutup",
		warningText = "SEDANG BERLANGSUNG — DILARANG BISING",
	},
	F2_VoidBalcony = {
		roomId = "F2_VoidBalcony",
		floor = "F2",
		plateCode = "VOID-F2",
		titleId = "BALKON VOID LANTAI 2",
		subtitle = "Jalur Penghubung Sayap Barat-Timur",
		warningText = "HATI-HATI PAGAR RENDAH",
	},
	F3_TVGreenScreenStudio = {
		roomId = "F3_TVGreenScreenStudio",
		floor = "F3",
		plateCode = "STD-TV-01",
		titleId = "STUDIO TELEVISI & CHROMA KEY",
		subtitle = "Produksi Berita & Sinematografi",
		warningText = "HARAP HENING — REKAMAN BERLANGSUNG",
	},
	F3_MasterControlRoom = {
		roomId = "F3_MasterControlRoom",
		floor = "F3",
		plateCode = "MCR-03",
		titleId = "MASTER CONTROL ROOM (MCR)",
		subtitle = "Pusat Switcher & Sinyal Gedung",
		warningText = "KHUSUS TEKNISI PENYIARAN",
	},
	F3_FikomFMRadio = {
		roomId = "F3_FikomFMRadio",
		floor = "F3",
		plateCode = "FM-107.7",
		titleId = "STUDIO RADIO FIKOM FM",
		subtitle = "Suara Kampus — Frekuensi 107.7 MHz",
		warningText = "ON AIR — JAGA KEBISINGAN",
	},
	F3_EmergencyStair = {
		roomId = "F3_EmergencyStair",
		floor = "F3",
		plateCode = "TD-03",
		titleId = "TANGGA DARURAT TIMUR",
		subtitle = "Jalur Evakuasi Menuju B1",
		warningText = "PINTU HARUS SELALU TERTUTUP",
	},
} :: { [string]: SignageEntry }

LoreData.MadingPosts = {
	{
		id = "MADING_01_JAM_MALAM",
		floor = "F1",
		room = "F1_MainLobby",
		date = "10 Nov 2024",
		sender = "Dekanat FIKOM",
		headline = "PEMBERLAKUAN JAM MALAM & LOCKDOWN",
		body = "Seluruh mahasiswa wajib meninggalkan gedung sebelum pukul 22:00 WIB. Pintu rolling door parkir B1 akan terkunci otomatis selama perawatan panel listrik.",
		strikethroughNote = "Jika sudah lewat 23:45, jangan coba memaksa pintu luar.",
	},
	{
		id = "MADING_02_LISTRIK_B1",
		floor = "B1",
		room = "B1_Electrical",
		date = "08 Nov 2024",
		sender = "Sarana & Prasarana",
		headline = "PEMADAMAN BERGILIR & KEHILANGAN SEKRING",
		body = "Beberapa sekring cadangan di ruang genset dilaporkan hilang. Segera lapor ke pos satpam apabila menemukan panel MCB terbuka.",
		strikethroughNote = "Ada yang sengaja memadamkan lantai 3 tiap malam.",
	},
	{
		id = "MADING_03_SIDANG",
		floor = "F1",
		room = "F1_TataUsaha",
		date = "12 Nov 2024",
		sender = "Bagian Akademik",
		headline = "JADWAL SIDANG SKRIPSI TERTUTUP",
		body = "Peserta sidang diwajibkan menyerahkan rekaman wawancara dan berkas revisi di Ruang Sidang Lantai 2. Harap tidak membuat keributan di koridor.",
		strikethroughNote = "Nama penguji malam tidak ada di daftar dosen.",
	},
	{
		id = "MADING_04_KAMAR_GELAP",
		floor = "B1",
		room = "B1_Darkroom",
		date = "04 Nov 2024",
		sender = "Lab Fotografi Analog",
		headline = "TATA TERTIB KAMAR GELAP",
		body = "Dilarang menyalakan senter putih selama proses cuci cetak film. Gunakan hanya lampu merah #8B0000 dan kunci pintu rapat.",
		strikethroughNote = "Jangan pernah mencuci roll film tanpa label pemilik.",
	},
	{
		id = "MADING_05_FIKOM_FM",
		floor = "F3",
		room = "F3_FikomFMRadio",
		date = "09 Nov 2024",
		sender = "Crew FIKOM FM 107.7",
		headline = "PENDAFTARAN PENYIAR SHIFT MALAM",
		body = "Dibutuhkan operator konsol dan penyiar siaran darurat kampus. Pastikan kabel pemancar terhubung ke daya utama sebelum menyalakan mikrofon.",
		strikethroughNote = "Kalau siaran mati sendiri, lari turun lewat tangga darurat.",
	},
	{
		id = "MADING_06_MANEKIN",
		floor = "F3",
		room = "F3_TVGreenScreenStudio",
		date = "06 Nov 2024",
		sender = "Teknisi Studio TV",
		headline = "PERINGATAN PROPERTI STUDIO",
		body = "Mohon kembalikan properti manekin uji pencahayaan ke sudut layar chroma-key hijau setelah praktikum selesai.",
		strikethroughNote = "Kami sudah membuangnya minggu lalu, kenapa balik lagi?",
	},
	{
		id = "MADING_07_CROWD_NOISE",
		floor = "F2",
		room = "F2_Classroom201",
		date = "11 Nov 2024",
		sender = "BEM FIKOM",
		headline = "IMBAUAN KETENANGAN KORIDOR",
		body = "Mohon tidak berkerumun lebih dari lima orang di satu koridor selama ujian berlangsung agar gema suara tidak mengganggu ruang sidang.",
		strikethroughNote = "Rombongan besar langsung memicu dia keluar dari arsip.",
	},
	{
		id = "MADING_08_CCTV_GUIDE",
		floor = "F1",
		room = "F1_SecurityCCTV",
		date = "12 Nov 2024",
		sender = "Danru Keamanan",
		headline = "PANDUAN 8 KANAL CCTV GEDUNG",
		body = "CAM-01 s/d CAM-08 dapat dipantau dari Pos Keamanan Lantai 1. Gunakan tombol PING untuk memberi tahu tim lapangan tanpa berteriak.",
		strikethroughNote = "Jangan tatap CAM-08 terlalu lama saat blackout.",
	},
} :: { MadingAnnouncement }

LoreData.CCTVCameras = {
	{
		id = "CAM-01",
		index = 1,
		label = "CAM-01 // GUDANG ARSIP B1",
		floor = "B1",
		room = "B1_Archive",
		statusHint = "Rak besi berkarat, lokasi berkas 1998.",
	},
	{
		id = "CAM-02",
		index = 2,
		label = "CAM-02 // KAMAR GELAP & GENSET B1",
		floor = "B1",
		room = "B1_Electrical",
		statusHint = "Pantau soket sekring dan cahaya merah #8B0000.",
	},
	{
		id = "CAM-03",
		index = 3,
		label = "CAM-03 // LOBI UTAMA & TATA USAHA F1",
		floor = "F1",
		room = "F1_MainLobby",
		statusHint = "Simpang utama tangga dan loket akademik.",
	},
	{
		id = "CAM-04",
		index = 4,
		label = "CAM-04 // AUDITORIUM FIKOM F1",
		floor = "F1",
		room = "F1_Auditorium",
		statusHint = "Pantau lorong kursi beludru saat gema langkah terdengar.",
	},
	{
		id = "CAM-05",
		index = 5,
		label = "CAM-05 // KORIDOR KELAS 201-203 F2",
		floor = "F2",
		room = "F2_Classroom202",
		statusHint = "Titik rawan Crowd-Noise Heat di lantai tengah.",
	},
	{
		id = "CAM-06",
		index = 6,
		label = "CAM-06 // LAB MULTIMEDIA & SIDANG F2",
		floor = "F2",
		room = "F2_ThesisDefenseRoom",
		statusHint = "Akses langsung menuju ruang sidang skripsi.",
	},
	{
		id = "CAM-07",
		index = 7,
		label = "CAM-07 // STUDIO TV CHROMA KEY F3",
		floor = "F3",
		room = "F3_TVGreenScreenStudio",
		statusHint = "Awas pergerakan Manekin Penyiaran di layar hijau.",
	},
	{
		id = "CAM-08",
		index = 8,
		label = "CAM-08 // STUDIO FIKOM FM",
		floor = "F3",
		room = "F3_FikomFMRadio",
		statusHint = "Pantau progres siaran darurat 107.7 MHz.",
	},
} :: { CCTVCameraLabel }

LoreData.EntityDossiers = {
	SangPengujiMalam = {
		id = "SangPengujiMalam",
		codename = "SUBJEK-98",
		displayName = "Sang Penguji Malam",
		subtitle = "Penjaga Sidang Tertutup Gedung FIKOM",
		threatClass = "EKSTREM — PEMBURU AKUSTIK",
		detectionMode = "Peka terhadap Crowd-Noise Heat (>5 pemain berdekatan), lari sprint, bantingan pintu/loker, dan suara MCB.",
		counterplay = {
			"Pecah rombongan menjadi regu kecil (3-4 orang) agar tidak memicu Crowd-Noise Heat.",
			"Jongkok dan matikan senter saat lampu neon mulai berkedip cepat.",
			"Sembunyi di dalam loker atau kolong meja sebelum garis pandangnya terkunci.",
			"Gunakan tim Pos CCTV untuk melakukan ping rute patroli.",
		},
		loreSummary = "Sosok tinggi berjas almamater gelap dengan langkah pantofel berat yang selalu kembali pukul 23:45 untuk menguji siapa pun yang tersisa di dalam gedung.",
		radioWarning = "PERINGATAN: Deteksi langkah berat mendekat! Pecah formasi dan tahan suara kalian!",
	},
	ManekinPenyiaran = {
		id = "ManekinPenyiaran",
		codename = "PROP-TV07",
		displayName = "Manekin Penyiaran",
		subtitle = "Properti Studio TV Lantai 3",
		threatClass = "TINGGI — PENGINTAI VISUAL",
		detectionMode = "Bergerak cepat setiap kali tidak berada dalam pandangan pemain atau sorotan senter/kamera CCTV.",
		counterplay = {
			"Jaga kontak mata bergantian saat melintasi Studio TV, MCR, dan koridor F3.",
			"Sorot senter langsung ke arahnya untuk membekukan pergerakannya sementara.",
			"Minta operator CAM-07 dan CAM-08 memantau pergerakannya sebelum regu masuk.",
			"Mundur perlahan menuju tangga darurat; jangan berbalik arah bersamaan.",
		},
		loreSummary = "Manekin uji pencahayaan dari Studio Chroma-Key F3 yang mulai menggeser posisinya sendiri sejak siaran percobaan tahun 1998 diputus paksa.",
		radioWarning = "PERINGATAN: Anomali terdeteksi di kamera F3! Jangan putus pandangan dari Manekin Penyiaran!",
	},
} :: { [string]: EntityDossier }

LoreData.PhasePrompts = {
	LobbyWaiting = {
		phase = "LobbyWaiting",
		title = "MENUNGGU MAHASISWA",
		objective = "Bersiap di Lobi Utama Gedung FIKOM sebelum gerbang terkunci.",
		subtitle = "Maksimal 20 pemain — disarankan membagi tugas menjadi 4-5 regu.",
		urgent = false,
	},
	LockdownIntro = {
		phase = "LockdownIntro",
		title = "LOCKDOWN PUKUL 23:45 WIB",
		objective = "Rolling door parkir B1 terkunci otomatis. Cari petunjuk untuk keluar!",
		subtitle = "Kumpulkan rekaman skripsi, pulihkan daya listrik, dan aktifkan siaran darurat.",
		urgent = true,
	},
	Phase1_Investigation = {
		phase = "Phase1_Investigation",
		title = "FASE 1 // INVESTIGASI & ARSIP",
		objective = "Kumpulkan Rekaman & Berkas Skripsi Terlarang di B1 hingga F3.",
		subtitle = "Hindari kerumunan lebih dari 5 orang agar Sang Penguji Malam tidak terpancing.",
		urgent = false,
	},
	Phase2_PowerAndBroadcast = {
		phase = "Phase2_PowerAndBroadcast",
		title = "FASE 2 // DAYA & SIARAN FIKOM FM",
		objective = "Pasang sekring di B1, tarik tuas MCB, lalu nyalakan konsol FIKOM FM di F3.",
		subtitle = "Tugaskan regu pemantau di Pos CCTV Lantai 1 untuk mengamankan jalur.",
		urgent = true,
	},
	Phase3_BlackoutEscape = {
		phase = "Phase3_BlackoutEscape",
		title = "FASE 3 // BLACKOUT & EVAKUASI",
		objective = "Siaran 100%! Lari menuju Rolling Door Parkir B1 sekarang!",
		subtitle = "Listrik gedung padam total — nyalakan senter seperlunya dan selamatkan rekan tumbang.",
		urgent = true,
	},
	PostMatchSummary = {
		phase = "PostMatchSummary",
		title = "SIDANG MALAM BERAKHIR",
		objective = "Meninjau hasil evakuasi dan laporan kontribusi regu.",
		subtitle = "Bersiap untuk putaran lockdown berikutnya.",
		urgent = false,
	},
} :: { [string]: PhasePrompt }

LoreData.SurvivalTips = {
	"Pecah 20 pemain menjadi regu 3-4 orang. Kerumunan besar menaikkan Crowd-Noise Heat dengan cepat!",
	"Berada dekat rekan regu memberi bonus pemulihan sanity (Squad Sanity Aura).",
	"Gunakan mode jongkok saat lampu neon berkedip agar langkah tidak menarik Sang Penguji Malam.",
	"Pantau CAM-01 s/d CAM-08 di Pos Keamanan F1 dan gunakan Ping untuk memandu tim lapangan.",
	"Manekin Penyiaran berhenti bergerak saat disorot senter atau diawasi langsung.",
	"Hemat baterai senter saat berada di area yang masih terang agar siap menghadapi Phase 3 Blackout.",
	"Rekan yang tumbang memiliki waktu 45 detik sebelum gugur; tahan interaksi 3.5 detik untuk revive.",
	"Loker besi dan kolong meja ruang kelas meredam deteksi visual, tetapi jangan membanting pintunya!",
	"Jangan abaikan suara klik sekring dari B1 — tim listrik dan tim radio F3 harus bergerak paralel.",
	"Saat rolling door parkir B1 terbuka, gunakan Tangga Darurat Timur dari F3 untuk turun lebih cepat.",
} :: { string }

LoreData.BroadcastDialogue = {
	IntroPA = "[PA GEDUNG]: Perhatian seluruh civitas akademika. Pukul 23:45 WIB, sistem penguncian otomatis Gedung FIKOM diaktifkan.",
	PowerRestored = "[FIKOM FM]: Tegangan listrik utama pulih! Teknisi segera menuju Studio FIKOM FM Lantai 3.",
	BroadcastHalfway = "[FIKOM FM]: Sinyal darurat 50 persen! Pertahankan konsol, perburuan meningkat!",
	BroadcastComplete = "[FIKOM FM]: Sinyal menembus 100 persen! Peringatan, listrik akan padam — gerbang parkir B1 mulai terbuka!",
	BlackoutStart = "[DARURAT]: BLACKOUT TOTAL! Semua regu segera evakuasi melalui Rolling Door Basement B1!",
	EscapeOpened = "[SATPAM]: Rolling door B1 terbuka penuh! Bantu rekan yang tumbang dan keluar sekarang!",
}

function LoreData.getTapeById(id: string): ThesisTapeEntry?
	for _, entry in ipairs(LoreData.ThesisTapes) do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

function LoreData.getTapesByFloor(floor: FloorId): { ThesisTapeEntry }
	local results: { ThesisTapeEntry } = {}
	for _, entry in ipairs(LoreData.ThesisTapes) do
		if entry.floor == floor then
			table.insert(results, entry)
		end
	end
	return results
end

function LoreData.getSignage(roomId: string): SignageEntry?
	return LoreData.RoomSigns[roomId]
end

function LoreData.getCameraById(camId: string): CCTVCameraLabel?
	for _, cam in ipairs(LoreData.CCTVCameras) do
		if cam.id == camId then
			return cam
		end
	end
	return nil
end

function LoreData.getEntityDossier(entityId: string): EntityDossier?
	return LoreData.EntityDossiers[entityId]
end

function LoreData.getPhasePrompt(phase: string): PhasePrompt?
	return LoreData.PhasePrompts[phase]
end

return LoreData
