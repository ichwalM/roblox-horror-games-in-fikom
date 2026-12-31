# MALAM DI GEDUNG FIKOM (`v2.1.0`) — 20-Player Cooperative Roblox Survival Horror

**MALAM DI GEDUNG FIKOM** adalah game **cooperative survival horror 1–20 pemain** berlatar **Gedung Fakultas Ilmu Komputer — Universitas Muslim Indonesia (FIKOM UMI Makassar, `23:45 WITA`)**, dibangun dengan **Rojo 7.8.1**, **Strict Luau (`--!strict`)**, **Luau `buffer` binary networking**, **Selene**, **StyLua**, dan **Lune headless 20-player simulation (`36/36` test PASS)**.

Terjebak di Gedung FIKOM UMI saat *lockdown* malam hari, hingga **20 mahasiswa** harus bekerja sama menyelesaikan **10 Chapter bertahap** (*Coding Exorcism* C++/Python + investigasi *Rekaman Skripsi*), memulihkan listrik koridor dari kegelapan yang tetap terarah, menghindari **Sang Penguji Malam** dan **Manekin Penyiaran**, dan melarikan diri lewat Gerbang Utama.

---

## Fitur Utama (`v2.1.0`)

- **Arsitektur Autentik FIKOM UMI Makassar (`Floor1_DekanatWS`):**
  - Dibangun langsung mengikuti denah asli [reference/dena/lantai1.jpeg](reference/dena/lantai1.jpeg) dengan **`2,091` BaseParts**, **`29` ruangan kanonis** (`Working Space`, `Dekanat`, `Ruang Rapat MR`, `Administrasi`, `Prodi TI`, `Prodi SI`, `Logistik ER1`, `Arsip ER2`, `Sekretariat BEM/BLM EL`, `Musholla`, `Ruang Dosen`, `Small Shop`, `Outdoor Space` + `2 Gazebo`), serta fasad 4 lantai (*bay window*, tugu papan nama FIKOM UMI, kanopi & taman).
  - Hook struktur Lantai 2–4 sudah tersedia di `Constants` dan `FikomBuilding.rbxmx`: `Floor2_ICLabs`, `Floor3_AulaKelasLibrary`, `Floor4_Classrooms`.
- **Sistem Progres 10 Chapter Bertahap (`src/Shared/ChapterData.luau`):**
  - Alur awal permainan dibuat bersih dan tidak membingungkan: **Chapter 1** (*Cahaya Working Space*) & **Chapter 2** (*Pesan dari Dekanat*) hanya menampilkan 1 target aktif di HUD + penanda 3D sebelum membuka papan clue, terminal Prodi, Logistik, Kill-Switch ER2, dan sistem lanjutan di **Chapter 3–10**.
- **Coding Exorcism 3-Tier & 3D Jumpscare (`CodingPuzzleService.luau` + `CodingTerminalUI.luau`):**
  - Mode *hybrid* ketik kode langsung atau klik blok cepat (`C++` / `Python`) dengan *highlight* `RichText`, menyalakan lampu sektor saat *compile* sukses, serta memicu **3D Camera-Space Jumpscare (`Jumpscare3DController.luau`)** + alarm penarik *Sang Penguji Malam* jika salah *compile*.
- **Pencahayaan Horor Navigable & Detail Arsitektur:**
  - Ruangan padam tetap memiliki pendar cahaya darurat redup (`Brightness` `0.22–0.34`), garis neon tipis di kusen atas `24` pintu, strip penanda koridor, dan lampu `KELUAR` agar pemain tidak tersesat di ruang gelap buta, dengan tetap menjaga anggaran bayangan (`<= 10` shadow `PointLight`).
- **2 Entitas 3D Prosedural (`EntityRigBuilder.luau` + `EntityAIService.luau`):**
  - **Sang Penguji Malam (`104` BaseParts):** AI *stalker* multi-ruangan dengan graf BFS `62` waypoint, 6-state FSM (`Patrol -> InvestigateNoise -> Stalk -> Hunt -> SearchLocker -> EnragedBlackout`), dan masa tenggang awal di Working Space.
  - **Manekin Penyiaran (`84` BaseParts):** Entitas *Weeping-Angel* yang membeku saat dilihat langsung (`Workspace:Raycast` FOV check) dan mendekat saat terhalang dinding atau ditinggal menoleh.
- **Mekanik Kooperatif 20 Pemain & Budget Jaringan `< 28 KB/s`:**
  - **Anti-Zerg Crowd-Noise Heat + Optional `VoiceChatService`:** Kerumunan `> 5` pemain memicu penalti kebisingan kuadratik, sementara skuad `3–5` pemain mendapat *Squad Sanity Aura*.
  - **Revive `3.5s` & 16-Kamera CCTV (`CAM-01`..`CAM-16`):** Pemain yang *Downed* bisa ditolong dalam `45s`, sedangkan pengamat memantau CCTV dengan cooldown ping `6s`.
  - **Binary `VitalsCodec` (`buffer`):** Mengemas vital 20 pemain ke **`406 B/tick`** (**`3.98 KB/s @ 10 Hz`**), menjaga total egress aktif 20P di **`10.14 KB/s`** per klien (`< 28 KB/s`).
- **Audio DSP `rbxasset://` Bebas-403 & Studio QA Panel:**
  - 24 resep audio prosedural internal Roblox + **`StudioQAPanel.luau` (`[QA TESTER F1]`)** yang aktif khusus di Roblox Studio (`RunService:IsStudio()`) untuk teleport ke tiap terminal/clue/eksterior/showcase hantu 3D.

---

## Quickstart Kontributor GitHub

Panduan lengkap kolaborasi, aturan PR, dan alur kerja branch tersedia di **[CONTRIBUTING.md](CONTRIBUTING.md)**.

### 1. Prasyarat Toolchain (`rokit.toml`)
Install tool yang ter-pin (`rojo 7.8.1`, `luau` & `luau-analyze 0.751`, `selene 0.33.0`, `stylua 2.7.0`, `lune 0.11.2`) plus Python `3.12+`:

```bash
rokit install
```
*(Alternatif Linux x86_64: lihat skrip instalasi otomatis di [`.github/workflows/ci.yml`](.github/workflows/ci.yml).)*

### 2. Verifikasi Lokal Penuh (6 Tahap CI)
Jalankan sebelum membuat commit atau Pull Request:

```bash
bash scripts/ci_verify.sh
```
Tahap yang dijalankan: `stylua --check src tests` → `selene src` → `rojo sourcemap` & `luau-analyze --mode=strict` → `lune run tests/run_all.luau` (**36/36 test**) → `rojo build` (`.rbxl` & `.rbxlx`) → `python3 tests/verify_rbxlx.py`.

### 3. Uji di Roblox Studio
- **Mode file build:** buka `build/FikomHorror20P.rbxl` di Roblox Studio, lalu klik **Play** (gunakan tombol **`[QA TESTER F1]`** di pojok kanan bawah untuk teleportasi QA cepat atau **`11. Lihat Hantu 3D`**).
- **Mode live sync:** jalankan `rojo serve default.project.json` lalu hubungkan plugin Rojo di Roblox Studio.

### 4. Generate Ulang Map 3D (.rbxmx) & Analytics
```bash
# Regenerasi src/Workspace/FikomBuilding.rbxmx, HorrorEffects.rbxmx, blueprint PNG & HTML preview
python3 tools/generate_fikom_world.py

# Jalankan ulang simulasi Monte Carlo 20P & grafik analitik
python3 analytics/simulate_20p_fikom.py
```

---

## Struktur Repositori (`35` File `--!strict` Luau)

```text
.
├── default.project.json                 # Mapping DataModel Rojo 7.8.1
├── rokit.toml                           # Versi CLI toolchain (rojo, luau, selene, stylua, lune)
├── stylua.toml / selene.toml / .luaurc  # Konfigurasi format, lint & mode --!strict
├── Makefile & scripts/ci_verify.sh      # Otomasi build & 6-stage CI gate
├── .github/                             # CI workflow, PR template & Issue templates
├── src/
│   ├── Shared/ (11 file)                # ReplicatedStorage.Shared (Types, Constants, ChapterData,
│   │                                    # BalanceConfig, AssetManifest, LoreData, CodingPuzzleData,
│   │                                    # MapLayout, Net/{RateLimiter, Remotes, VitalsCodec})
│   ├── Server/ (14 file)                # ServerScriptService.Server (init.server, 5 MapControllers,
│   │                                    # 8 Services: CodingPuzzle, Director, EntityAI, EntityRigBuilder,
│   │                                    # Objective, PlayerState, Profile, RoundManager)
│   ├── Client/ (10 file)                # StarterPlayerScripts.Client (init.client, 6 Controllers,
│   │                                    # UI/{HudBuilder, CodingTerminalUI, StudioQAPanel})
│   ├── Workspace/FikomBuilding.rbxmx    # Model 3D FIKOM UMI Lantai 1 (2.091 BaseParts, 80 SurfaceGuis)
│   └── Lighting/HorrorEffects.rbxmx     # Atmosphere, ColorCorrection, Bloom & DepthOfField
├── tools/                               # Generator map 3D Python, viewer HTML & globalTypes.d.luau
├── tests/                               # Lune MockRoblox 20P, 36-test suite & verifier .rbxlx
├── reference/dena/                      # Denah referensi Gedung FIKOM UMI
├── analytics/                           # Simulasi 20P & plot balancing
└── docs/                                # Indeks & spesifikasi proyek (lihat docs/README.md)
```

---

## Peta Dokumentasi & Kolaborasi Tim

- **[Papan Tugas & Instruksi Tim (`docs/TEAM_TASKS.md`)](docs/TEAM_TASKS.md)** — Daftar 5 task siap bagi (branch, file kepemilikan, kriteria selesai) + panduan mengoperasikan Level 1 di Studio.
- **[Panduan Kontributor (`CONTRIBUTING.md`)](CONTRIBUTING.md)** — Alur branch `feat/*` & Pull Request, pembagian modul per peran, konvensi commit, dan checklist sebelum merge.
- **[Indeks Dokumentasi (`docs/README.md`)](docs/README.md)** — Pemetaan dokumen aktif (`v2.1.0`) vs arsip historis sprint agar kontributor baru cepat menemukan sumber kebenaran.
- **[Kontrak Bersama (`docs/SHARED_CONTRACTS.md`)](docs/SHARED_CONTRACTS.md)** — Definisi `CollectionService` Tags (`16`), Remotes (`14`), Room IDs (`29`), dan skema paket jaringan.
- **[Log Progres (`docs/PROGRESS_LOG.md`)](docs/PROGRESS_LOG.md)** — Riwayat rilis, hasil tes terbaru, dan status milestone aktif.
