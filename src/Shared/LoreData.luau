--!strict
-- LoreData.luau
-- Authentic Indonesian university horror lore for "MALAM DI GEDUNG FIKOM" (20P Survival Horror).
-- Edition: v1.2.0-F1 — Fakultas Ilmu Komputer, Universitas Muslim Indonesia (FIKOM UMI Makassar).
-- Kampus II Jl. Urip Sumoharjo Km. 5, Makassar — WITA (UTC+8).
-- Contains 12 collectible Arsip & Flashdisk Investigasi FIKOM UMI on Floor 1, 29 room signs
-- matching reference/dena/lantai1.jpeg, 16 CCTV camera labels (dots 01..16), 8 mading posts,
-- 2 entity dossiers, 6 phase prompts, 10 survival tips, and 6 broadcast cues.

export type FloorId = "F1" | "F2" | "F3" | "F4"

export type TapeFormat =
	"Kaset Audio"
	| "Berkas Skripsi"
	| "Pita MiniDV"
	| "Log Siaran"
	| "Flashdisk USB"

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

LoreData.CampusIdentity = {
	faculty = "FAKULTAS ILMU KOMPUTER",
	university = "UNIVERSITAS MUSLIM INDONESIA",
	facadeTitle = "FAKULTAS ILMU KOMPUTER — UNIVERSITAS MUSLIM INDONESIA",
	shortName = "FIKOM UMI Makassar",
	address = "Kampus II UMI, Jl. Urip Sumoharjo Km. 5, Makassar",
	timezone = "WITA",
	utcOffset = "UTC+8",
}

-- 12 collectible Arsip & Flashdisk Investigasi FIKOM UMI distributed across Lantai 1.
LoreData.ThesisTapes = {
	{
		id = "TAPE_01_DEKANAT_DS",
		index = 1,
		title = "Map Hijau: Berita Acara Penutupan Malam 23:45",
		format = "Berkas Skripsi",
		floor = "F1",
		room = "F1_DS_Dean",
		author = "Sekretariat Senat FIKOM",
		nimOrNip = "SK-DEK-01/1998",
		timestamp = "14 Mei 1998 - 22:14 WITA",
		transcript = "Di lemari jati belakang meja Dekan (DS), tersimpan salinan perintah penutupan Kampus II. Tiga belas berkas proyek akhir diikat kawat berkarat dengan stempel emas pudar: 'BELUM SELESAI — TAHAN DI LANTAI 1 HINGGA SERVER DARURAT 100%'.",
		clueTag = "DEKANAT",
	},
	{
		id = "TAPE_02_RAPAT_MR",
		index = 2,
		title = "Kaset Audio: Notulensi Rapat Senat Tengah Malam",
		format = "Kaset Audio",
		floor = "F1",
		room = "F1_MR_Meeting",
		author = "Notulis Akademik",
		nimOrNip = "REG-MR-02",
		timestamp = "03 November 2024 - 23:51 WITA",
		transcript = "Rekaman mikrofon meja bundar Meeting Room (MR) terus menyala setelah semua lampu dimatikan. Pada menit ke-18 terdengar ketukan palu sidang tiga kali dan suara langkah pantofel berat keluar menuju koridor Working Space.",
		clueTag = "RAPAT",
	},
	{
		id = "TAPE_03_WD1_AKADEMIK",
		index = 3,
		title = "Flashdisk USB: Rekap Nilai & NIM Tanpa Pemilik",
		format = "Flashdisk USB",
		floor = "F1",
		room = "F1_VD1_Office",
		author = "Staf Wakil Dekan I",
		nimOrNip = "NIP 19780411-01",
		timestamp = "08 Oktober 2024 - 21:40 WITA",
		transcript = "Di folder backup akademik VD1 ada satu daftar presensi berjumlah dua puluh satu baris, padahal regu praktikum malam cuma dua puluh orang. Baris terakhir tertulis: 'Penguji Malam — Hadir di Sektor Barat'.",
		clueTag = "WD1",
	},
	{
		id = "TAPE_04_WD2_KEUANGAN",
		index = 4,
		title = "Log Sistem: Lonjakan Daya Listrik Dini Hari",
		format = "Log Siaran",
		floor = "F1",
		room = "F1_VD2_Office",
		author = "Operator Sarpras",
		nimOrNip = "LOG-WD2-04",
		timestamp = "19 Oktober 2024 - 00:12 WITA",
		transcript = "Catatan daya di ruang VD2 menunjukkan lonjakan beban besar setiap lewat pukul 23:45 WITA dari jalur gudang logistik ER1 menuju lantai dua IC-Labs. Kalau sekring dicabut, semua pintu otomatis OS_Front mengunci rapat.",
		clueTag = "WD2",
	},
	{
		id = "TAPE_05_AR_ADMIN",
		index = 5,
		title = "Lembar Revisi ke-47: Loket Administrasi FIKOM",
		format = "Berkas Skripsi",
		floor = "F1",
		room = "F1_AR_Admin",
		author = "Siti Rahma",
		nimOrNip = "NIM 13020210047",
		timestamp = "27 Juni 2024 - 22:08 WITA",
		transcript = "Laci loket Ruang Administrasi (AR) selalu terbuka pagi harinya. Di atas map hijauku tertulis tinta merah: 'Bab III terlalu bising. Pecah kelompok kalian jadi 3–4 orang sebelum masuk Working Space.'",
		clueTag = "ADMIN",
	},
	{
		id = "TAPE_06_WD4_KERJASAMA",
		index = 6,
		title = "Laporan Anomali: 16 Kanal CCTV Kampus II",
		format = "Log Siaran",
		floor = "F1",
		room = "F1_VD4_Office",
		author = "Tim IT FIKOM UMI",
		nimOrNip = "IT-SEC-06",
		timestamp = "02 November 2024 - 01:05 WITA",
		transcript = "Monitor dekat Working Space merekam anomali di CAM-07 hingga CAM-14. Manekin Sistem yang tadinya berdiri di dekat ruang server selalu bergeser dua meter tiap lampu neon berkedip. Sorot senter langsung untuk membekukannya.",
		clueTag = "CCTV",
	},
	{
		id = "TAPE_07_PRODI_TI",
		index = 7,
		title = "Flashdisk USB: Commit Terakhir Lab IC-Labs",
		format = "Flashdisk USB",
		floor = "F1",
		room = "F1_ProdiTI",
		author = "Asisten Lab TI",
		nimOrNip = "NIM 13020220118",
		timestamp = "05 November 2024 - 23:29 WITA",
		transcript = "Dari meja Sekretaris Prodi TI (SE/IE), kami menemukan skrip darurat untuk memutus kunci gerbang Pelataran Depan. Syaratnya: pasang sekring di ER1, aktifkan panel MCB, lalu tahan terminal darurat sampai 100 persen.",
		clueTag = "PRODI_TI",
	},
	{
		id = "TAPE_08_PRODI_SI",
		index = 8,
		title = "Berkas Skripsi: Topologi Kabel Bawah Lantai 1",
		format = "Berkas Skripsi",
		floor = "F1",
		room = "F1_ProdiSI",
		author = "Nadia Putri",
		nimOrNip = "NIM 13120210093",
		timestamp = "07 November 2024 - 22:47 WITA",
		transcript = "Peta jaringan di ruang Layanan Prodi SI (IS/HS/SS) memperlihatkan kabel serat optik tersembunyi menghubungkan Working Space, Ruang Dosen (LR), dan Gudang Arsip (ER2). Semua alarm mengarah ke satu titik: suara kerumunan besar.",
		clueTag = "PRODI_SI",
	},
	{
		id = "TAPE_09_ER1_LOGISTIK",
		index = 9,
		title = "Manifest Sekring & Kunci Panel Gudang ER1",
		format = "Log Siaran",
		floor = "F1",
		room = "F1_ER1_Logistics",
		author = "Hendra (Teknisi Malam)",
		nimOrNip = "NIP 19820714-09",
		timestamp = "09 November 2024 - 23:18 WITA",
		transcript = "Di rak baja Logistik ER1 tertulis catatan buru-buru: 'Tiga sekring utama disembunyikan di sayap barat dan tengah. Kalau kalian jalan bergerombol lebih dari lima orang di selasar WS, dia pasti keluar dari arah tangga selatan.'",
		clueTag = "LOGISTIK",
	},
	{
		id = "TAPE_10_ER2_ARSIP",
		index = 10,
		title = "Pita MiniDV: Rekaman Uji Coba Kampus II Makassar",
		format = "Pita MiniDV",
		floor = "F1",
		room = "F1_ER2_Archive",
		author = "UKM Multimedia UMI",
		nimOrNip = "DOC-ER2-10",
		timestamp = "10 November 2024 - 00:44 WITA",
		transcript = "Kotak arsip ER2 menyimpan kaset MiniDV berdebu. Di layar terlihat Working Space kosong dan dua Gazebo (GZ) di luar gelap gulita. Saat audio dinaikkan, terdengar dengung frekuensi server disusul teriakan dari arah Musholla.",
		clueTag = "ARSIP_ER2",
	},
	{
		id = "TAPE_11_BEM_BLM_EL",
		index = 11,
		title = "Kaset Audio: Pesan Terakhir Pengurus BEM & BLM",
		format = "Kaset Audio",
		floor = "F1",
		room = "F1_EL_StudentExec",
		author = "Raka Pratama",
		nimOrNip = "BEM-FIKOM-24",
		timestamp = "11 November 2024 - 01:36 WITA",
		transcript = "'Kalau ada yang lembur di sekretariat EL lewat jam 22:00 WITA, langsung matikan lampu dan jongkok! Jangan banting pintu loker. Pantau CAM-01 sampai CAM-16 dan beri ping untuk regu yang mencari sekring di koridor timur.'",
		clueTag = "BEM_BLM",
	},
	{
		id = "TAPE_12_RUANG_DOSEN_LR",
		index = 12,
		title = "Rekaman Terakhir: Evakuasi Gerbang Selatan",
		format = "Kaset Audio",
		floor = "F1",
		room = "F1_LR_Lecturer",
		author = "Dr. Arifin (Dekanat)",
		nimOrNip = "NIP 19730520-12",
		timestamp = "12 November 2024 - 02:55 WITA",
		transcript = "Begitu sinyal server darurat menembus 100%, blackout total akan menghantam Lantai 1. Lari lewat selasar timur melewati Ruang Dosen (LR) dan Tangga Selatan (ST) menuju gerbang Pelataran Depan (OS_Front). Jangan tinggalkan rekan tumbang!",
		clueTag = "EVAKUASI",
	},
} :: { ThesisTapeEntry }

-- Bilingual Indonesian/English room signage matching all 29 canonical F1 rooms in lantai1.jpeg
LoreData.RoomSigns = {
	F1_OS_West = {
		roomId = "F1_OS_West",
		floor = "F1",
		plateCode = "OS-W",
		titleId = "OUTDOOR SPACE BARAT",
		subtitle = "Halaman Parkir & Koridor Samping Barat",
		warningText = "PANTAUAN CAM-01 & CAM-02",
	},
	F1_OS_Front = {
		roomId = "F1_OS_Front",
		floor = "F1",
		plateCode = "OS-F",
		titleId = "PELATARAN DEPAN & GERBANG EVAKUASI",
		subtitle = "Front Plaza — Kampus II UMI Makassar",
		warningText = "TERKUNCI SELAMA LOCKDOWN 23:45 WITA",
	},
	F1_GZ_West = {
		roomId = "F1_GZ_West",
		floor = "F1",
		plateCode = "GZ-W",
		titleId = "GAZEBO BARAT",
		subtitle = "Area Diskusi Terbuka Mahasiswa",
		warningText = nil,
	},
	F1_GZ_East = {
		roomId = "F1_GZ_East",
		floor = "F1",
		plateCode = "GZ-E",
		titleId = "GAZEBO TIMUR",
		subtitle = "Area Diskusi Terbuka Mahasiswa",
		warningText = nil,
	},
	F1_DS_Dean = {
		roomId = "F1_DS_Dean",
		floor = "F1",
		plateCode = "DS",
		titleId = "DEAN OF THE SENATE",
		subtitle = "Ruang Dekan / Ketua Senat FIKOM UMI",
		warningText = "AKSES TERBATAS — PIMPINAN FAKULTAS",
	},
	F1_TL_Dean = {
		roomId = "F1_TL_Dean",
		floor = "F1",
		plateCode = "TL-D",
		titleId = "TOILET DEKANAT",
		subtitle = "Restroom — Sayap Utara",
		warningText = nil,
	},
	F1_SS_Shop = {
		roomId = "F1_SS_Shop",
		floor = "F1",
		plateCode = "SS",
		titleId = "SMALL SHOP / KOPERASI",
		subtitle = "Kantin Mini & Kebutuhan Mahasiswa",
		warningText = "TUTUP PUKUL 22:00 WITA",
	},
	F1_VD1_Office = {
		roomId = "F1_VD1_Office",
		floor = "F1",
		plateCode = "VD1",
		titleId = "VICE DEAN 1 OFFICE",
		subtitle = "Ruang Wakil Dekan I — Bidang Akademik",
		warningText = nil,
	},
	F1_VD3_Office = {
		roomId = "F1_VD3_Office",
		floor = "F1",
		plateCode = "VD3",
		titleId = "VICE DEAN 3 OFFICE",
		subtitle = "Ruang Wakil Dekan III — Kemahasiswaan",
		warningText = nil,
	},
	F1_DeanCorridor = {
		roomId = "F1_DeanCorridor",
		floor = "F1",
		plateCode = "KOR-DS",
		titleId = "KORIDOR DEKANAT",
		subtitle = "Akses Pimpinan, Rapat & Administrasi",
		warningText = "HARAP HENING — JAGA KETERTIBAN",
	},
	F1_MR_Meeting = {
		roomId = "F1_MR_Meeting",
		floor = "F1",
		plateCode = "MR",
		titleId = "MEETING ROOM",
		subtitle = "Ruang Rapat Senat & Pimpinan FIKOM",
		warningText = "RAPAT TERTUTUP — DILARANG BISING",
	},
	F1_AR_ArchiveMid = {
		roomId = "F1_AR_ArchiveMid",
		floor = "F1",
		plateCode = "AR-M",
		titleId = "ARCHIVE ROOM (TENGAH)",
		subtitle = "Ruang Arsip Berkas Dekanat",
		warningText = "DOKUMEN RAHASIA FAKULTAS",
	},
	F1_VD2_Office = {
		roomId = "F1_VD2_Office",
		floor = "F1",
		plateCode = "VD2",
		titleId = "VICE DEAN 2 OFFICE",
		subtitle = "Ruang Wakil Dekan II — Keuangan & SDM",
		warningText = nil,
	},
	F1_AR_Admin = {
		roomId = "F1_AR_Admin",
		floor = "F1",
		plateCode = "AR-ADM",
		titleId = "ADMINISTRATION ROOM",
		subtitle = "Ruang Administrasi & Tata Usaha FIKOM",
		warningText = "TUTUP — LAYANAN 08:00–16:00 WITA",
	},
	F1_WS_WorkingSpace = {
		roomId = "F1_WS_WorkingSpace",
		floor = "F1",
		plateCode = "WS",
		titleId = "WORKING SPACE",
		subtitle = "Co-Working & Area Kolaborasi Mahasiswa",
		warningText = "JANGAN BERKERUMUN >5 ORANG",
	},
	F1_KT_Kitchen = {
		roomId = "F1_KT_Kitchen",
		floor = "F1",
		plateCode = "KT",
		titleId = "KITCHEN / PANTRY",
		subtitle = "Dapur Utara & Jalur Servis Belakang",
		warningText = "AWAS LANTAI LICIN",
	},
	F1_WH_North = {
		roomId = "F1_WH_North",
		floor = "F1",
		plateCode = "WH-N",
		titleId = "WAREHOUSE UTARA",
		subtitle = "Gudang Perlengkapan Gedung",
		warningText = nil,
	},
	F1_TL_Mid = {
		roomId = "F1_TL_Mid",
		floor = "F1",
		plateCode = "TL-M",
		titleId = "TOILET TENGAH",
		subtitle = "Restroom — Dekat Working Space",
		warningText = nil,
	},
	F1_VD4_Office = {
		roomId = "F1_VD4_Office",
		floor = "F1",
		plateCode = "VD4",
		titleId = "VICE DEAN 4 OFFICE",
		subtitle = "Ruang Wakil Dekan IV — Kerja Sama & Dakwah",
		warningText = nil,
	},
	F1_GR_Guest = {
		roomId = "F1_GR_Guest",
		floor = "F1",
		plateCode = "GR",
		titleId = "GUEST ROOM",
		subtitle = "Ruang Tamu Fakultas Ilmu Komputer",
		warningText = nil,
	},
	F1_ProdiTI = {
		roomId = "F1_ProdiTI",
		floor = "F1",
		plateCode = "TI // HE-SE-IE",
		titleId = "PRODI TEKNIK INFORMATIKA",
		subtitle = "Informatics Engineering Study Program",
		warningText = "LAYANAN SKRIPSI & PRAKTIKUM IC-LABS",
	},
	F1_ProdiSI = {
		roomId = "F1_ProdiSI",
		floor = "F1",
		plateCode = "SI // HS-SS-IS",
		titleId = "PRODI SISTEM INFORMASI",
		subtitle = "Information Systems Study Program",
		warningText = "LAYANAN KRS & ARSIP MAHASISWA",
	},
	F1_AR_ArchiveEast = {
		roomId = "F1_AR_ArchiveEast",
		floor = "F1",
		plateCode = "AR-E",
		titleId = "ARCHIVE ROOM (TIMUR)",
		subtitle = "Gudang Arsip Prodi TI & SI",
		warningText = "PANTAUAN CAM-11 & CAM-12",
	},
	F1_ER1_Logistics = {
		roomId = "F1_ER1_Logistics",
		floor = "F1",
		plateCode = "ER1",
		titleId = "WAREHOUSE / LOGISTIK",
		subtitle = "Gudang Logistik, Kabel & Sekring Utama",
		warningText = "PANEL TEGANGAN TINGGI — HATI-HATI",
	},
	F1_ER2_Archive = {
		roomId = "F1_ER2_Archive",
		floor = "F1",
		plateCode = "ER2",
		titleId = "ARCHIVE ROOM (ER2)",
		subtitle = "Ruang Arsip Lama & Pita Dokumentasi",
		warningText = "DILARANG MASUK TANPA IZIN TEKNISI",
	},
	F1_EL_StudentExec = {
		roomId = "F1_EL_StudentExec",
		floor = "F1",
		plateCode = "EL",
		titleId = "BEM & BLM FIKOM UMI",
		subtitle = "Student Executive and Legislative Room",
		warningText = "BATAS LEMBUR KEGIATAN 22:00 WITA",
	},
	F1_PR_Musholla = {
		roomId = "F1_PR_Musholla",
		floor = "F1",
		plateCode = "PR // AA",
		titleId = "MUSHOLLA / PRAY ROOM",
		subtitle = "Area Ibadah & Wudhu Putra/Putri (AA)",
		warningText = "HARAP MENJAGA KEBERSIHAN & KETENANGAN",
	},
	F1_ST_StairsSouth = {
		roomId = "F1_ST_StairsSouth",
		floor = "F1",
		plateCode = "ST-S",
		titleId = "TANGGA UTAMA SELATAN",
		subtitle = "Akses Menuju Lantai 2 — IC-Labs",
		warningText = "LANTAI 2 DITUTUP SEMENTARA",
	},
	F1_LR_Lecturer = {
		roomId = "F1_LR_Lecturer",
		floor = "F1",
		plateCode = "LR",
		titleId = "LECTURER ROOM",
		subtitle = "Ruang Dosen Fakultas Ilmu Komputer",
		warningText = "PANTAUAN CAM-13 & CAM-14",
	},
} :: { [string]: SignageEntry }

LoreData.MadingPosts = {
	{
		id = "MADING_01_LEMBUR_WITA",
		floor = "F1",
		room = "F1_WS_WorkingSpace",
		date = "12 Nov 2024",
		sender = "Dekanat FIKOM UMI",
		headline = "PERINGATAN LEMBUR > 22:00 WITA",
		body = "Seluruh mahasiswa di Working Space (WS) dan Gazebo wajib meninggalkan Kampus II sebelum 22:00 WITA. Pintu Pelataran Depan (OS_Front) terkunci otomatis pukul 23:45 WITA.",
		strikethroughNote = "Jika lampu neon berkedip, jangan bertahan dalam rombongan >5 orang.",
	},
	{
		id = "MADING_02_IC_LABS_LT2",
		floor = "F1",
		room = "F1_ST_StairsSouth",
		date = "11 Nov 2024",
		sender = "Kepala Lab IC-Labs",
		headline = "JADWAL PRAKTIKUM IC-LABS LANTAI 2",
		body = "Akses Tangga Selatan (ST) menuju Laboratorium IC-Labs Lantai 2 ditutup malam ini untuk pemeliharaan jaringan dan kalibrasi server praktikum.",
		strikethroughNote = "Suara kipas server masih menyala padahal listrik lantai dua diputus.",
	},
	{
		id = "MADING_03_PRODI_TI_SI",
		floor = "F1",
		room = "F1_ProdiTI",
		date = "10 Nov 2024",
		sender = "Prodi TI & Prodi SI",
		headline = "PENGUMPULAN BERKAS SKRIPSI & REVISI",
		body = "Mahasiswa TI (HE/SE/IE) dan SI (HS/SS/IS) harap menyerahkan flashdisk dokumentasi ke loket Administrasi (AR) pada jam kerja 08:00–16:00 WITA.",
		strikethroughNote = "Jangan mengambil map hijau bernomor 13 dari rak ER2.",
	},
	{
		id = "MADING_04_BEM_BLM",
		floor = "F1",
		room = "F1_EL_StudentExec",
		date = "09 Nov 2024",
		sender = "BEM & BLM FIKOM UMI",
		headline = "TATA TERTIB SEKRETARIAT (EL)",
		body = "Pengurus lembaga wajib mematikan lampu, mengunci lemari arsip, dan tidak meninggalkan barang berharga di ruang sekretariat setelah rapat malam.",
		strikethroughNote = "Kalau pintu EL terbuka sendiri, sembunyi di dalam loker — jangan dibanting.",
	},
	{
		id = "MADING_05_MUSHOLLA_AA",
		floor = "F1",
		room = "F1_PR_Musholla",
		date = "08 Nov 2024",
		sender = "Takmir Musholla FIKOM",
		headline = "TATA TERTIB MUSHOLLA & WUDHU (AA)",
		body = "Harap menjaga ketenangan, menutup keran area wudhu putra/putri (AA), dan merapikan sajadah sebelum meninggalkan gedung.",
		strikethroughNote = "Lampu area wudhu sering menyala sendiri pukul 00:00 WITA.",
	},
	{
		id = "MADING_06_LOGISTIK_ER1",
		floor = "F1",
		room = "F1_ER1_Logistics",
		date = "07 Nov 2024",
		sender = "Sarpras Kampus II",
		headline = "INVENTARIS LOGISTIK ER1 & ARSIP ER2",
		body = "Tiga sekring cadangan panel utama berada di sekitar koridor Lantai 1 dan gudang utara (WH). Segera lapor bila menemukan kotak sekring rusak.",
		strikethroughNote = "Kabel darurat ER1 terhubung langsung ke gerbang OS_Front.",
	},
	{
		id = "MADING_07_KOPERASI_SS",
		floor = "F1",
		room = "F1_SS_Shop",
		date = "06 Nov 2024",
		sender = "Pengelola Small Shop (SS)",
		headline = "JAM OPERASIONAL KOPERASI & GAZEBO",
		body = "Koperasi Small Shop (SS) tutup pukul 22:00 WITA. Mohon tidak meninggalkan gelas kopi atau berkas tugas di area Gazebo Barat dan Timur.",
		strikethroughNote = "Cahaya hangat WS tidak selalu berarti tempat itu aman.",
	},
	{
		id = "MADING_08_CCTV_16",
		floor = "F1",
		room = "F1_AR_Admin",
		date = "12 Nov 2024",
		sender = "Danru Keamanan UMI",
		headline = "PANDUAN 16 KANAL CCTV FIKOM UMI",
		body = "CAM-01 s/d CAM-16 memantau halaman barat, koridor Dekanat, Working Space, Prodi TI/SI, ER1/ER2, Ruang Dosen (LR), hingga gerbang OS_Front (WITA).",
		strikethroughNote = "Gunakan PING agar tim lapangan tidak perlu berteriak.",
	},
} :: { MadingAnnouncement }

-- 16 CCTV camera labels mapped 1:1 to orange dots 01..16 on reference/dena/lantai1.jpeg
LoreData.CCTVCameras = {
	{
		id = "CAM-01",
		index = 1,
		label = "CAM-01 // OUTDOOR SPACE BARAT (UTARA)",
		floor = "F1",
		room = "F1_OS_West",
		statusHint = "Sudut timur-utara OS_West menghadap halaman parkir barat.",
	},
	{
		id = "CAM-02",
		index = 2,
		label = "CAM-02 // SAMPING BARAT DEKANAT",
		floor = "F1",
		room = "F1_OS_West",
		statusHint = "Jalur luar barat tepat di samping ruang Dekan (DS).",
	},
	{
		id = "CAM-03",
		index = 3,
		label = "CAM-03 // SMALL SHOP & WD1 (SS/VD1)",
		floor = "F1",
		room = "F1_SS_Shop",
		statusHint = "Sudut pertemuan Koperasi (SS) dan Ruang Wakil Dekan I.",
	},
	{
		id = "CAM-04",
		index = 4,
		label = "CAM-04 // KORIDOR DEKANAT & TL UTARA",
		floor = "F1",
		room = "F1_DeanCorridor",
		statusHint = "Koridor utara dekat Toilet Dekanat (catatan: denah PDF juga menandai titik selasar depan GZ Barat sebagai 04).",
	},
	{
		id = "CAM-05",
		index = 5,
		label = "CAM-05 // MEETING ROOM (MR)",
		floor = "F1",
		room = "F1_MR_Meeting",
		statusHint = "Sudut timur-utara dalam Ruang Rapat Pimpinan.",
	},
	{
		id = "CAM-06",
		index = 6,
		label = "CAM-06 // ADMINISTRATION ROOM (AR)",
		floor = "F1",
		room = "F1_AR_Admin",
		statusHint = "Akses utama loket Administrasi & arsip tengah.",
	},
	{
		id = "CAM-07",
		index = 7,
		label = "CAM-07 // WORKING SPACE (WS)",
		floor = "F1",
		room = "F1_WS_WorkingSpace",
		statusHint = "Titik rawan Crowd-Noise Heat di tepi utara area co-working.",
	},
	{
		id = "CAM-08",
		index = 8,
		label = "CAM-08 // KITCHEN / DAPUR UTARA (KT)",
		floor = "F1",
		room = "F1_KT_Kitchen",
		statusHint = "Ujung timur-utara koridor dapur & servis belakang.",
	},
	{
		id = "CAM-09",
		index = 9,
		label = "CAM-09 // AKSES LOGISTIK (WS-ER1)",
		floor = "F1",
		room = "F1_ER1_Logistics",
		statusHint = "Batas timur Working Space tepat menuju gudang logistik ER1.",
	},
	{
		id = "CAM-10",
		index = 10,
		label = "CAM-10 // SELASAR PRODI & PINTU DOSEN",
		floor = "F1",
		room = "F1_LR_Lecturer",
		statusHint = "Selasar utara pintu ganda Ruang Dosen (LR) tepat di selatan Prodi TI/SI.",
	},
	{
		id = "CAM-11",
		index = 11,
		label = "CAM-11 // ARSIP TIMUR (SELATAN)",
		floor = "F1",
		room = "F1_AR_ArchiveEast",
		statusHint = "Sudut tenggara ruang arsip timur dekat akses koridor LR.",
	},
	{
		id = "CAM-12",
		index = 12,
		label = "CAM-12 // ARSIP TIMUR (UTARA)",
		floor = "F1",
		room = "F1_AR_ArchiveEast",
		statusHint = "Sudut timur-laut ruang arsip timur berbatasan dengan dapur KT.",
	},
	{
		id = "CAM-13",
		index = 13,
		label = "CAM-13 // LECTURER ROOM (LR BARAT)",
		floor = "F1",
		room = "F1_LR_Lecturer",
		statusHint = "Sudut barat-daya Ruang Dosen bersebelahan dengan Toilet Selatan.",
	},
	{
		id = "CAM-14",
		index = 14,
		label = "CAM-14 // LECTURER ROOM (LR TIMUR)",
		floor = "F1",
		room = "F1_LR_Lecturer",
		statusHint = "Sudut tenggara Ruang Dosen — pantau jalur evakuasi timur.",
	},
	{
		id = "CAM-15",
		index = 15,
		label = "CAM-15 // SELASAR TANGGA SELATAN (ST)",
		floor = "F1",
		room = "F1_OS_Front",
		statusHint = "Sudut tenggara Pelataran Depan di luar Tangga Selatan (ST) menuju Lt.2.",
	},
	{
		id = "CAM-16",
		index = 16,
		label = "CAM-16 // GERBANG PELATARAN DEPAN (OS)",
		floor = "F1",
		room = "F1_OS_Front",
		statusHint = "Ujung tenggara OS_Front — pantau evakuasi akhir Phase 3 (WITA).",
	},
} :: { CCTVCameraLabel }

-- Keeps exact ID keys ("SangPengujiMalam", "ManekinPenyiaran") for full v1.1.0 compatibility
LoreData.EntityDossiers = {
	SangPengujiMalam = {
		id = "SangPengujiMalam",
		codename = "SUBJEK-98",
		displayName = "Sang Penguji Malam",
		subtitle = "Penjaga Sidang Tertutup FIKOM UMI Makassar",
		threatClass = "EKSTREM — PEMBURU AKUSTIK",
		detectionMode = "Peka terhadap Crowd-Noise Heat (>5 pemain berdekatan), lari sprint, bantingan pintu/loker, dan suara MCB.",
		counterplay = {
			"Pecah rombongan menjadi regu kecil (3-4 orang) di Working Space (WS) dan koridor Dekanat.",
			"Jongkok dan matikan senter saat lampu neon mulai berkedip cepat.",
			"Sembunyi di dalam loker atau kolong meja sebelum garis pandangnya terkunci.",
			"Gunakan operator 16 CCTV (CAM-01..CAM-16) untuk memberi ping rute patroli.",
		},
		loreSummary = "Sosok tinggi berjas almamater gelap dengan langkah pantofel berat yang selalu kembali pukul 23:45 WITA di Kampus II UMI untuk menguji siapa pun yang tersisa di Lantai 1.",
		radioWarning = "PERINGATAN: Langkah berat mendekat di koridor Lantai 1! Pecah formasi dan tahan suara kalian!",
	},
	ManekinPenyiaran = {
		id = "ManekinPenyiaran",
		codename = "PROP-SYS07",
		displayName = "Manekin Sistem",
		subtitle = "Properti Uji Sistem & Laboratorium FIKOM UMI",
		threatClass = "TINGGI — PENGINTAI VISUAL",
		detectionMode = "Bergerak cepat setiap kali tidak berada dalam pandangan pemain atau sorotan senter/kamera CCTV.",
		counterplay = {
			"Jaga kontak mata bergantian saat melintasi sayap Prodi TI/SI, ER1/ER2, dan Ruang Dosen (LR).",
			"Sorot senter langsung ke arahnya untuk membekukan pergerakannya sementara.",
			"Minta operator CAM-09 s/d CAM-14 memantau pergerakannya sebelum regu masuk.",
			"Mundur perlahan menuju Working Space atau Pelataran Depan; jangan berbalik arah bersamaan.",
		},
		loreSummary = "Manekin uji ergonomi dan sensor visual kampus yang mulai menggeser posisinya sendiri di lorong Dekanat setiap kali pemadaman server melanda pukul 23:45 WITA.",
		radioWarning = "PERINGATAN: Anomali visual terdeteksi di CCTV Lantai 1! Jangan putus pandangan dari Manekin Sistem!",
	},
} :: { [string]: EntityDossier }

LoreData.PhasePrompts = {
	LobbyWaiting = {
		phase = "LobbyWaiting",
		title = "MENUNGGU MAHASISWA — FIKOM UMI",
		objective = "Bersiap di Working Space & Pelataran Depan sebelum pukul 23:45 WITA.",
		subtitle = "Maksimal 20 pemain — disarankan membagi tugas menjadi 4-5 regu.",
		urgent = false,
	},
	LockdownIntro = {
		phase = "LockdownIntro",
		title = "LOCKDOWN PUKUL 23:45 WITA",
		objective = "Gerbang Pelataran Depan (OS_Front) terkunci otomatis! Cari jalan keluar!",
		subtitle = "Kumpulkan arsip investigasi, pulihkan daya di ER1/WH, dan aktifkan terminal darurat.",
		urgent = true,
	},
	Phase1_Investigation = {
		phase = "Phase1_Investigation",
		title = "FASE 1 // INVESTIGASI LANTAI 1",
		objective = "Kumpulkan Arsip & Flashdisk Investigasi di sayap Dekanat, Prodi, ER1–ER2, dan LR.",
		subtitle = "Hindari kerumunan lebih dari 5 orang agar Sang Penguji Malam tidak terpancing.",
		urgent = false,
	},
	Phase2_PowerAndBroadcast = {
		phase = "Phase2_PowerAndBroadcast",
		title = "FASE 2 // DAYA & SERVER DARURAT",
		objective = "Pasang sekring di panel logistik, tarik tuas MCB, dan selesaikan sinyal darurat 100%.",
		subtitle = "Pantau CAM-01 s/d CAM-16 untuk mengamankan jalur tim lapangan.",
		urgent = true,
	},
	Phase3_BlackoutEscape = {
		phase = "Phase3_BlackoutEscape",
		title = "FASE 3 // BLACKOUT & EVAKUASI",
		objective = "Sinyal 100%! Lari menuju Gerbang Pelataran Depan (OS_Front) sekarang!",
		subtitle = "Listrik Lantai 1 padam total — hemat senter dan bantu rekan yang tumbang.",
		urgent = true,
	},
	PostMatchSummary = {
		phase = "PostMatchSummary",
		title = "SIDANG MALAM BERAKHIR",
		objective = "Meninjau hasil evakuasi Kampus II UMI dan laporan kontribusi regu.",
		subtitle = "Bersiap untuk putaran lockdown berikutnya.",
		urgent = false,
	},
} :: { [string]: PhasePrompt }

LoreData.SurvivalTips = {
	"Pecah 20 pemain menjadi regu 3-4 orang di Working Space (WS). Kerumunan >5 menaikkan Crowd-Noise Heat!",
	"Berada dekat rekan regu memberi bonus pemulihan sanity (Squad Sanity Aura).",
	"Gunakan mode jongkok saat lampu neon koridor Dekanat berkedip agar tidak menarik Sang Penguji Malam.",
	"Pantau CAM-01 s/d CAM-16 di terminal CCTV dan gunakan Ping untuk memandu tim lapangan tanpa suara.",
	"Manekin Sistem berhenti bergerak saat disorot senter atau diawasi langsung.",
	"Hemat baterai senter di area tungsten hangat WS & Gazebo agar siap menghadapi Phase 3 Blackout.",
	"Rekan yang tumbang memiliki waktu 45 detik sebelum gugur; tahan interaksi 3.5 detik untuk revive.",
	"Loker besi dan kolong meja meredam deteksi visual, tetapi jangan membanting pintunya!",
	"Koordinasikan tim listrik di ER1/WH dengan tim pemantau Prodi TI/SI dan Ruang Dosen (LR).",
	"Saat gerbang OS_Front terbuka, gunakan selasar timur melewati LR & ST atau jalur tengah WS.",
} :: { string }

LoreData.BroadcastDialogue = {
	IntroPA = "[PA FIKOM UMI]: Perhatian seluruh civitas akademika Kampus II Makassar. Pukul 23:45 WITA, protokol penguncian otomatis Lantai 1 diaktifkan.",
	PowerRestored = "[SISTEM UMI]: Tegangan listrik utama Lantai 1 pulih! Segera aktifkan terminal darurat hingga 100 persen.",
	BroadcastHalfway = "[SISTEM UMI]: Transmisi darurat 50 persen! Perburuan meningkat — pecah formasi di Working Space!",
	BroadcastComplete = "[SISTEM UMI]: Sinyal darurat 100 persen! Peringatan, blackout total dimulai — gerbang Pelataran Depan (OS_Front) mulai terbuka!",
	BlackoutStart = "[DARURAT WITA]: BLACKOUT TOTAL! Seluruh regu segera evakuasi ke Pelataran Depan (OS_Front) melewati Gazebo!",
	EscapeOpened = "[SATPAM UMI]: Gerbang Pelataran Depan terbuka penuh! Selamatkan rekan tumbang dan keluar sekarang!",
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
