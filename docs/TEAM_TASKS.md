# Papan Tugas & Instruksi Tim Kontributor GitHub (`v2.1.0` → Lantai 1 Matang)

Dokumen ini berisi **daftar instruksi tugas siap bagi** untuk developer yang berkolaborasi lewat **GitHub** pada repositori `MALAM DI GEDUNG FIKOM`, sekaligus **panduan lengkap pengoperasian & playtest Level 1 (Lantai 1)** sebelum ekspansi ke Lantai 2 (`Floor2_ICLabs`).

> **Prasyarat Wajib Sebelum Mulai:** baca terlebih dahulu [`../CONTRIBUTING.md`](../CONTRIBUTING.md) dan [`SHARED_CONTRACTS.md`](SHARED_CONTRACTS.md) agar seluruh branch bebas konflik dan lolos `bash scripts/ci_verify.sh`.

---

## 1. Alur Cepat Mengambil Tugas di GitHub

1. Pilih **1 kartu tugas** di Bagian 2 (usahakan tiap kontributor memegang branch dengan kepemilikan file berbeda).
2. Buat Issue di GitHub menggunakan template [`.github/ISSUE_TEMPLATE/feature_chapter.md`](../.github/ISSUE_TEMPLATE/feature_chapter.md) atau langsung klaim issue terkait.
3. Buat branch baru dari `main` terbaru:
   ```bash
   git checkout main && git pull origin main
   git checkout -b <nama-branch-task>
   ```
4. Kerjakan **hanya** file yang tercantum di kartu tugas Anda (bila perlu kontrak baru di `Constants.luau` / `Types.luau`, koordinasikan terlebih dahulu sebelum diubah).
5. Sebelum commit & Pull Request, wajib lolos verifikasi lokal:
   ```bash
   make format
   bash scripts/ci_verify.sh
   ```
6. Push branch dan buka Pull Request menuju `main` memakai template [`.github/PULL_REQUEST_TEMPLATE.md`](../.github/PULL_REQUEST_TEMPLATE.md).

---

## 2. Daftar Tugas Siap Bagikan ke Tim (5 Track Paralel)

### Task 1 — Gerbang Urutan Chapter 1–10, Bank Soal Acak & 2 Ending
- **Judul Issue:** `[FEAT] Level 1 Chapter Gates (1..10), Bank Soal Coding Acak & 2 Ending`
- **Branch:** `feat/chapter-progression-gates`
- **Cocok untuk:** Gameplay / Server Developer
- **File Kepemilikan:**
  - `src/Shared/ChapterData.luau`
  - `src/Shared/CodingPuzzleData.luau`
  - `src/Server/Services/CodingPuzzleService.luau`
  - `src/Server/Services/RoundManager.luau`
- **Instruksi Detail:**
  1. Tambahkan **bank soal acak** (minimal 3 variasi C++/Python per terminal/tier) di `CodingPuzzleData.luau` agar puzzle tidak statis di setiap ronde, sambil menjaga ID slot `[1]`, `[2]`, `[3]` tetap kompatibel dengan `CodingTerminalUI`.
  2. Terapkan **validasi urutan Chapter** di `CodingPuzzleService.luau` sehingga pemain menyelesaikan alur Chapter 1 → Chapter 10 secara runtut (atau beri pesan jelas jika terminal tahap lanjut belum terbuka).
  3. Tambahkan sistem **2 Ending** pada `RoundManager.luau`:
     - *Normal Escape:* berhasil keluar lewat gerbang selatan saat Kill-Switch selesai (`< 6/12` arsip skripsi).
     - *True Ending 1998:* berhasil menyelesaikan Kill-Switch sekaligus mengumpulkan `>= 6/12` arsip skripsi (pesan & status akhir khusus).
- **Kriteria Selesai (`Acceptance Criteria`):**
  - Mode soal acak dapat diselesaikan di server & klien tanpa error.
  - Seluruh test existing di `tests/run_all.luau` tetap lulus (`0 FAILED`).

---

### Task 2 — Penyederhanaan & Poles HUD Chapter 3–10 + Tampilan Clue
- **Judul Issue:** `[FEAT] Poles HUD Bertahap Chapter 3–10 & Tampilan Catatan Clue`
- **Branch:** `feat/ui-chapter-3-to-10`
- **Cocok untuk:** UI / Client Developer
- **File Kepemilikan:**
  - `src/Client/UI/HudBuilder.luau`
  - `src/Client/UI/CodingTerminalUI.luau`
  - `src/Client/Controllers/ObjectiveGuideController.luau`
- **Instruksi Detail:**
  1. Di `HudBuilder.luau`, saat pemain memasuki **Chapter 3 ke atas**, pertahankan tampilan ringkas **1 misi aktif + 1 panduan langkah per chapter** (saat ini `showExtendedChecklist = true` langsung memunculkan seluruh 6 baris checklist lama sekaligus). Kelompokkan progres lanjutan ke ringkasan singkat agar layar tetap lega.
  2. Tambahkan animasi/banner transisi halus setiap naik Chapter (`Chapter 2/10` → `Chapter 3/10`, dst.).
  3. Pastikan 3D waypoint `ObjectiveGuideController.luau` menyorot target Chapter aktif (Terminal atau Clue Board terkait) tanpa memunculkan terlalu banyak marker bersamaan.
- **Kriteria Selesai (`Acceptance Criteria`):**
  - Tested live di Roblox Studio dari Chapter 1 sampai Chapter 10 tanpa HUD saling bertumpukan di resolusi desktop (`1280x720+`) maupun mobile.

---

### Task 3 — Detail Ruangan Lantai 1, Pintu Berbasis Chapter & Persiapan Lantai 2
- **Judul Issue:** `[FEAT] Detail Ruangan Kunci Lantai 1, Pintu Terkunci Bertahap & Persiapan F2`
- **Branch:** `feat/map-f1-door-and-props`
- **Cocok untuk:** 3D Map / Environment Builder
- **File Kepemilikan:**
  - `tools/generate_fikom_world.py`
  - `src/Workspace/FikomBuilding.rbxmx` *(hasil generate otomatis)*
  - `src/Lighting/HorrorEffects.rbxmx` *(hasil generate otomatis)*
  - `src/Shared/MapLayout.luau`
  - `src/Server/MapControllers/DoorController.luau`
- **Instruksi Detail:**
  1. Tambah prop spesifik per ruangan ikonik Lantai 1 pada `tools/generate_fikom_world.py` (mis. papan sidang/kursi di `F1_MR_Meeting`, meja Dekan & lemari arsip di `F1_DS_Dean`, partisi & rak buku di `F1_LR_Lecturer`, mihrab/sejadah di `F1_PR_Musholla`, rak logistik tambahan di `F1_ER1_Logistics`), tetap menjaga `<= 10` shadow `PointLight`.
  2. Tambahkan dukungan atribut pintu terkunci (`Locked = true/false`) di `DoorController.luau` yang bisa dibuka otomatis saat Chapter tertentu selesai.
  3. *(Fase berikutnya setelah Level 1 matang)* Buka branch terpisah `feat/map-floor2-iclabs` untuk memetakan `Floor2_ICLabs` dari denah Lantai 2 dan menghubungkan `F1_ST_StairsSouth`.
- **Kriteria Selesai (`Acceptance Criteria`):**
  - Wajib regenerasi via `python3 tools/generate_fikom_world.py` dan lulus `python3 tests/verify_rbxlx.py`.

---

### Task 4 — Eskalasi AI Hantu per Chapter, Senter & Audio Horor
- **Judul Issue:** `[FEAT] Kalibrasi AI Hantu Bertahap per Chapter & Poles Audio/Senter`
- **Branch:** `feat/ai-horror-pacing`
- **Cocok untuk:** AI / Audio / Gameplay Balancing Developer
- **File Kepemilikan:**
  - `src/Server/Services/EntityAIService.luau`
  - `src/Shared/BalanceConfig.luau`
  - `src/Shared/AssetManifest.luau`
  - `src/Client/Controllers/HorrorAtmosphereController.luau`
  - `src/Client/Controllers/FlashlightController.luau`
- **Instruksi Detail:**
  1. Atur intensitas AI bertahap: **Chapter 1–2** aman untuk belajar (*Sang Penguji Malam* berpatroli di sayap luar `WorkingSpace`), **Chapter 3–6** mulai menyelidiki suara langkah & kesalahan compile, **Chapter 7–10** tekanan penuh (*Manekin Penyiaran* + kilat/flicker lampu koridor).
  2. Poles kedipan senter (`FlashlightController.luau`) ketika jarak entitas dekat (`< 35` stud) serta selaraskan audio detak jantung / suara langkah berat (`AssetManifest.luau`, tetap memakai asset internal `rbxasset://` bebas-403).
- **Kriteria Selesai (`Acceptance Criteria`):**
  - Seluruh uji AI & *Line-of-Sight* (`ManekinPenyiaran` + `SangPengujiMalam`) di `tests/run_all.luau` lulus tanpa regresi.

---

### Task 5 — Pengujian End-to-End Level 1 (Lune + Roblox Studio Multi-Client)
- **Judul Issue:** `[TEST] QA End-to-End Chapter 1–10 & Simulasi Multi-Client Studio`
- **Branch:** `feat/qa-e2e-and-multiplayer`
- **Cocok untuk:** QA Lead / Tester
- **File Kepemilikan:**
  - `tests/run_all.luau`
  - `tests/verify_rbxlx.py`
  - `docs/QA_TEST_REPORT.md`
- **Instruksi Detail:**
  1. Tambahkan skenario pengujian di `tests/run_all.luau` yang memverifikasi alur Chapter 1 → 10 beserta bank soal acak dan gerbang pintu baru dari Task 1 & 3.
  2. Jalankan uji **Test Server Multi-Client (`2–4` Player)** di Roblox Studio (`Test -> Clients and Servers`), cek revive kooperatif `3,5 detik`, loker 1 penghuni, sinkronisasi lampu ruangan antar klien, serta Console (`F9`) bebas error.
- **Kriteria Selesai (`Acceptance Criteria`):**
  - `bash scripts/ci_verify.sh` lulus 100% dan laporan uji dicatat di `docs/QA_TEST_REPORT.md`.

---

## 3. Panduan Mengoperasikan & Playtest Level 1 (Saat Ini di Roblox Studio)

Developer dan QA bisa langsung menjalankan Level 1 sekarang:

1. Jalankan build terbaru:
   ```bash
   bash scripts/ci_verify.sh
   ```
2. Buka `build/FikomHorror20P.rbxl` di **Roblox Studio** dan tekan **Play (`F5`)**.
3. **Kontrol Pemain:**
   - `W A S D`: Berjalan • `Shift`: Lari (*Sprint*) • `C` / `Ctrl`: Jongkok (*Crouch*, lebih senyap)
   - `E`: Interaksi (buka Terminal Kode, baca Papan Clue, buka/tutup Pintu, masuk/keluar Loker & Kolong Meja, nyalakan Breaker/Radio, ambil Sekring/Kaset)
   - `F` (atau klik bar `SENTER [F]`): Nyalakan / matikan Senter
   - `Tab` / `V`: Akses mode CCTV (`CAM-01`..`CAM-16`)
4. **Alur Main Level 1 Lengkap (Chapter 1 → Chapter 10):**
   - **Chapter 1 — Working Space (`TERM-L1-WS`):** Buka terminal hijau, lengkapi `true` dan `==` → lampu ruangan menyala & HUD berpindah ke Chapter 2.
   - **Chapter 2 — Dekanat (`TERM-L1-DEAN`):** Keluar ke koridor barat mengikuti penanda pintu hijau, lengkapi `&&` dan `"ON"`.
   - **Chapter 3–4 — Clue MR (`404`) & Prodi TI (`TERM-L2-PRODI`):** Baca catatan di Ruang Rapat (`MR`), lalu isi `404` dan `i++` di Prodi TI.
   - **Chapter 5–6 — Clue LR (`8080`) & Logistik ER1 (`TERM-L2-ER1`):** Baca catatan di Ruang Dosen (`LR`), lalu isi `8080` dan `return` di Logistik ER1.
   - **Chapter 7–9 — Clue Prodi SI & Kill-Switch ER2 (`TERM-L3-KILLSWITCH`):** Ambil `KEY_PURGE` di Prodi SI (`"UMI_0xDEAD"`), lalu eksekusi `"UMI_0xDEAD"`, `purgeEntity`, `true` di Server Arsip ER2 untuk mengusir entitas & membuka gerbang keluar.
   - **Chapter 10 — Evakuasi (`EXIT-01`):** Ikuti lampu hijau `KELUAR` ke Gerbang Utama Selatan (`F1_OS_Front`).
5. **Mode Uji Cepat `[QA TESTER F1]` (Khusus Roblox Studio):**
   - Klik tombol `[QA TESTER F1]` di pojok kanan bawah layar untuk teleport ke titik `1..11` (termasuk `10. Eksterior FIKOM` & `11. Lihat Hantu 3D`), klik `PAUSE/PLAY HANTU`, isi baterai/HP, atau uji `TEST 3D JUMPSCARE!`.

---

## 4. Urutan Eksekusi Tim yang Disarankan

1. **Gelombang Paralel A:** **Task 1** (Gameplay/Chapter) + **Task 2** (UI Chapter 3–10) + **Task 3** (Detail Map F1) + **Task 4** (AI/Audio Pacing).
2. **Gelombang Verifikasi:** **Task 5** (QA E2E + Playtest Studio Multi-Client) memverifikasi gabungan seluruh PR di atas pada `main`.
3. **Setelah Level 1 Benar-Benar Matang:** Baru buka ekspansi **Lantai 2 (`Floor2_ICLabs`)** mengikuti pola yang sama.
