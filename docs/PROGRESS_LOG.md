# Log Progres Eksekusi & Checkpoint Kuota — MALAM DI GEDUNG FIKOM (20P)

> **Proyek:** `MALAM DI GEDUNG FIKOM` (*20-Player Cooperative Indonesian University Survival Horror — FIKOM UMI Makassar, Roblox*)  
> **Status Rilis:** **v1.4.0 — Lantai 1 Complete Edition (35/35 Headless 20P Tests PASS, Hybrid Code Typing + Click Blocks, 3D Objective Waypoints, Upgraded Flashlight, Real 3D Camera-Space Jumpscare, Studio-Only Full-F1 QA Playtest Panel, Egress `10.14 KB/s`)**  
> **Pemilik Dokumen:** Product Manager & Chief Architect (`pm`) • Gatekeeper Integrasi: `qa-lead`

Dokumen ini mencatat riwayat eksekusi lengkap lintas **Wave 1 -> Checkpoint 1 -> Wave 2 -> Insiden Jeda/Lanjut Kuota -> Checkpoint 2 & Wave 3 (`v1.0.0`) -> Audit Studio & Meeting 4 -> Checkpoint 3 & Quota Guard -> Wave 4 & Checkpoint 4 (`v1.1.0`) -> Meeting 5 Final Sign-Off**, daftar seluruh branch & commit SHA, checklist fitur, serta **Template Checkpoint Batas Kuota/Token** agar sesi pengembangan berikutnya selalu dapat dilanjutkan tanpa kehilangan konteks sedikit pun.

---

## 1. Kronologi Eksekusi Lengkap (Timestamp WITA / UTC+8)

| Waktu (WITA) | Fase / Milestone | Ringkasan Eksekusi & Keputusan Teknis | Bukti Commit / Board `#seq` |
| :--- | :--- | :--- | :--- |
| `2026-12-29 06:59–07:01` | **Inisialisasi Swarm & Isolasi Worktree** | Pembentukan 5 peran Wave 1 dengan isolasi git worktree di `.worktrees/<role>` (dikecualikan via `.git/info/exclude`) agar bebas konflik merge pada `main`. | `#1`–`#7` (`e4c25cb`) |
| `2026-12-29 07:02–07:03` | **Toolchain Offline & Meeting 1 Kickoff** | `devops` memasang 6 binary Linux x86_64 di `~/.local/bin/` (`rojo 7.8.1`, `luau` & `luau-analyze 0.751`, `selene 0.33.0` + `roblox.yml`, `stylua 2.7.0`, `lune 0.11.2`) serta plugin global `roblox-horror-studio`. `pm` memimpin **Meeting 1** untuk mengunci kontrak `Types.luau` & `Constants.luau`. | `#8`, `#9`, `#10` (`0e37134`) |
| `2026-12-29 07:04–07:09` | **Penyelesaian Wave 1 (Data, Lore, PRD & Kontrak)** | `qa-lead` mengonfirmasi `MockRoblox` & kebutuhan geometri statis `.rbxmx` (`#11`); `data-analyst` menuntaskan clustering `k=4` (Silhouette `0.5164`) & simulasi Monte Carlo 2.500 ronde (`BalanceConfig.luau`, `#12`–`#13`); `resource-scout` menuntaskan 24 resep audio `rbxasset://` bebas-403 & 12 kaset *Skripsi Terlarang* (`#14`); `pm` mengunci PRD, Arsitektur, `SHARED_CONTRACTS.md`, `Types.luau`, `Constants.luau` (`#15`). | `#11`–`#15` (`523081f`, `6eec084`, `0ad58af`) |
| `2026-12-29 07:09–07:15` | **Checkpoint 1 Merge & Smoke Gate (`main`)** | `qa-lead` melakukan `--no-ff` merge keempat branch Wave 1 ke `main` tanpa konflik, menambahkan `tests/mock_roblox.luau`, `tests/run_all.luau` (Wave 1 `10/10` PASS), dan `tests/verify_rbxlx.py`. `stylua` & `selene` bersih (`0` error/warning). | `#16`–`#17` (`0c4ffb0`) |
| `2026-12-29 07:15–07:19` | **Wave 2 Kickoff & Meeting 2 Seam Lock** | Tiga builder paralel (`map-builder`, `gameplay-dev`, `net-ui-dev`) di-spawn dari `0c4ffb0`. `pm` memimpin **Meeting 2** (`#25`) mengunci 5 sambungan kritis (`Shared.Net.{Remotes,RateLimiter}`, `Server.MapControllers`, `Constants.PlayerStatuses.Hidden`, `MatchSummarySync.awards`, dan aturan single-root `.rbxmx` Rojo 7.8.1 dari `qa-lead` di `#26`). | `#18`–`#28` (`4f8dd83`) |
| `2026-12-29 07:19–07:22` | **Peringatan Kuota Rendah & Jeda Aman (Pause)** | Muncul peringatan `[quota]` kuota pool Gemini tersisa **`8%`** (`#29`). Percobaan pindah ke model Claude mengalami kendala kapasitas/rate `429`, sementara `net-ui-dev` (`09fc355`, `#30`) dan `map-builder` (`2fcf5a6`, `#31`) berhasil commit penuh. Seluruh 6 file server `gameplay-dev` tersimpan utuh di `.worktrees/gameplay-dev` tanpa korupsi file. | `#29`, `#30`, `#31` (`09fc355`, `2fcf5a6`) |
| `2026-12-29 12:38–12:41` | **Pemulihan Kuota & Penyelesaian Wave 2 (Resume)** | Kuota Gemini pulih ke **`100%`** pada `12:38 WITA` (dan berada di kisaran sehat **`~54%`** saat penutupan Wave 3). `coordinator` mengembalikan sesi ke Gemini (`#32`); `gameplay-dev` memverifikasi 6 file `--!strict` (`stylua`, `selene`, smoke test 20P Lune) dan commit bersih (`e3dd710`). | `#32`, `#33` (`e3dd710`) |
| `2026-12-29 12:41–12:49` | **Checkpoint 2 & Full 6-Stage Wave 3 QA Gate** | `qa-lead` me-merge ketiga branch Wave 2 ke `main` dengan **0 konflik & 0 revisi kode produksi**, memperluas `tests/run_all.luau` menjadi **22 pengujian end-to-end 20 pemain**, membangun `FikomHorror20P.rbxl` (`161,556 B`) & `.rbxlx` (`1,389,224 B`), serta memverifikasi `bash scripts/ci_verify.sh` **LULUS 100%** (`642` BaseParts, `20` Spawns, `44` SurfaceGuis, bandwidth `24.48 KB/s < 28 KB/s`). | `#34`, `#35` (`8b62b8f`) |
| `2026-12-29 12:49–12:55` | **Meeting 3 Final Sign-Off & Dokumentasi Persisten** | `pm` melakukan fast-forward sync `main` (`8b62b8f`), memimpin **Meeting 3 Release Sign-Off** (`#37`–`#38`), memperbarui `docs/MEETING_MINUTES.md`, menulis `docs/PROGRESS_LOG.md`, dan menambahkan aturan wajib **Quota / Token Limit Checkpoint Rule** di `AGENTS.md`. `qa-lead` merilis `v1.0.0` di `main` (`018b1c7`) dan membersihkan worktree Wave 1–2. | `#36`–`#42` (`bc2b2f2`, `018b1c7`) |
| `2026-12-29 16:37–16:45` | **Audit Roblox Studio `v1.0.0`, Meeting 4 & Checkpoint 3 + Quota Guard** | Resume pasca-restart server (kuota Gemini `35%`). `qa-lead` menuntaskan audit runtime Studio (`#46`: `4` P0, `4` P1, `1` P2). `pm` memimpin **Meeting 4** (`#47`) dan mengunci kontrak `v1.1.0` (`eca8390`). `qa-lead` menyelesaikan Checkpoint 3 (`90aab28`, `1ffb988`) dan menyimpan Checkpoint Kuota `16%` secara aman di `a0ba62f` sebelum batas kuota tercapai. | `#44`–`#53` (`eca8390`, `1ffb988`, `a0ba62f`) |
| `2026-12-29 17:42–17:47` | **Wave 4 (`v1.1.0` Production Polish) — 3 Branch Paralel** | Kuota Gemini pulih ke **`100%`**. Seluruh 3 builder menyelesaikan 9 perbaikan Studio (`P0-1`..`P2-9`) + 4 fitur `v1.1.0` tanpa konflik: `map-builder` (`bfc957a`, `101` `ProximityPrompt` Indonesia + `DepthOfField`), `net-ui-dev` (`5d79686`, `VitalsCodec` `3.98 KB/s` + Galeri Arsip 12 Kaset + Modifier HUD), `gameplay-dev` (`0fea581`, 3D Entity Rigs `Workspace.FikomEntities` + `ProfileService` + 5 Night Modifiers + `VoiceChatService` hook). | `#54`–`#59` (`bfc957a`, `5d79686`, `0fea581`) |
| `2026-12-29 17:47–17:55` | **Checkpoint 4 (`v1.1.0` QA Gate) & Meeting 5 Final Sign-Off** | `qa-lead` me-merge seluruh 3 branch Wave 4 (`5b46adc`, `33501b7`, `bea1021`) dengan **0 konflik & 0 revisi**, memperluas suite uji menjadi **`32/32` PASS** (`f2173e0`), dan membuktikan penurunan bandwidth 20P hingga **`3.98 KB/s`** (`PlayerVitalsSync`) / **`10.16 KB/s`** (total 12 remote). `pm` memimpin **Meeting 5 Release Sign-Off** (`#63`) & menandai `v1.1.0` **100% selesai**. | `#60`–`#64` (`f2173e0`, `4e0f04d`) |
| `2026-12-29 22:35–23:05` | **`v1.2.0-F1` High-Fidelity Gedung FIKOM UMI Makassar (Lantai 1)** | Pemetaan 1:1 sesuai denah asli `reference/dena/lantai1.jpeg` (FIKOM Universitas Muslim Indonesia Makassar, WITA): `Floor1_DekanatWS` (`1,060` BaseParts), `29` ruangan kanonis `F1_*`, `16` kamera CCTV (`CAM-01`..`CAM-16`), `20` SpawnLocation Working Space, `47` `SurfaceGui` (`48` plang Indonesia), `62` waypoint BFS, `28` loker, `12` kolong meja, `ER1` Logistik & `ER2` Arsip, plus hook struktur lantai `F2`–`F4`. Verifikasi penuh `32/32` PASS. | `#75`–`#86` (`ebe1a09`) |
| `2026-12-29 23:06–23:28` | **`v1.2.1` Optimasi FPS, NVIDIA RTX 4050 Vinegar & Live X11 Studio QA** | (1) Optimasi `tools/generate_fikom_world.py`: kurangi `PointLight` ber-bayangan dari `56 -> 5` hero lights (**-91% shadow cubemaps/frame**), `CastShadow` `1060 -> 369`, `CanTouch` `1060 -> 231`, `SurfaceGui LightInfluence = 0`. (2) Fix Flatpak NVIDIA GL (`org.freedesktop.Platform.GL.nvidia-580-196-11`) + Vinegar `config.toml` (`gpu = "prime-discrete"`, `renderer = "D3D11"`, `WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = "--disable-gpu"`). (3) Live Play Solo QA via X11 remote desktop (`0` Luau runtime error!) menemukan & langsung memperbaiki 4 bug nyata: HUD Top-Center bebas Topbar/Chat, `Spawn_01..20` rata lantai & transparan + meja kafe dipindah dari spawn, `MANNEQUIN_ENGAGE_RANGE = 68` cegah spawn-kill lobi, dan `groundedY >= 2.65` cegah kaki rig tenggelam. Diverifikasi ulang live di Roblox Studio (`E` Loker Sembunyi/Keluar, `F` Senter ON, `32/32` CI PASS). | `f99ec07`, `67299b5` |
| `2026-12-30 00:08–00:18` | **`v1.3.0` "COMPILE AGAINST DARKNESS" (Coding Exorcism + Jumpscare)** | Implementasi penuh hasil `/grill-me`: (1) Atmosfer gelap pekat (`LockdownAmbient` Brightness `0.09`, Fog `62` stud, semua lampu ruangan padam di awal + 6 beacon merah darurat + senter sempit `40°`). (2) 5 Terminal Coding 3-Level (`CodingPuzzleData.luau` + `CodingPuzzleService.luau` + `CodingTerminalUI.luau` CRT IDE): Lv.1 Logika Dasar menyalakan lampu sektor, Lv.2 C++/Python + 3 Papan Clue Asimetris (`CLUE-MR`/`CLUE-LR`/`CLUE-PRODI`), Lv.3 Kill-Switch Exorcism di `ER2` memusnahkan entitas & membuka gerbang keluar. (3) Salah compile memicu **Procedural Jumpscare layar penuh + teriakan distorsi `JumpscareScreech` + `-10` Sanity + cooldown 3s + memancing Sang Penguji Malam**. (4) Upgrade rig entitas bermata menyala & berkedut. Verifikasi penuh **`34/34` PASS**, `0` selene warnings, `1,084` BaseParts. | `2ff7c86` |
| `2026-12-30 01:33–01:58` | **`v1.3.2`–`v1.4.0` 3D Horror Overhaul, Hybrid Typing IDE, Waypoints & Studio QA Panel** | (1) Upgrade rig 3D entitas 30–35 part organik (`EntityRigBuilder.luau`) + **Real 3D Camera-Space Jumpscare** (`Jumpscare3DController.luau`) diverifikasi live di Roblox Studio (`4a95c89`). (2) Perbaikan seluruh bug terminal: anti double-fire `E`/Prompt, anti-crash `string.gsub` untuk `%`, `LOCK-12` dipindah dari dekat spawn, `KABUR [ESC]` dipindah ke kiri bawah bebas pop-up, auto-close IDE saat `Downed`, & lock input `F`/`WASD` saat mengetik. (3) **Hybrid Code Typing `TextBox` + Quick-Click Blocks** dengan normalisasi spasi/tanda kutip. (4) Upgrade Senter (`Brightness 4.4`, `Range 64`, `Angle 46°`, fill-light + tombol klik `SENTER [F]`). (5) **3D World Waypoints (`ObjectiveGuideController.luau`) + Panduan Langkah Aktif di HUD + Panel `[QA TESTER F1]` khusus `RunService:IsStudio()`**. Verifikasi penuh **`35/35` PASS** termasuk Full Playthrough 5 Terminal + 3 Clue + Exorcism! | `4a95c89`, `v1.4.0` |

---

## 2. Daftar Lengkap Branch, Pemilik, Commit SHA & Deliverables

| No | Branch / Lokasi | Pemilik (`agent`) | Commit SHA Utama | Merge Commit di `main` | Ringkasan Deliverables Eksklusif |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `feat/devops-toolchain-plugin` (`.worktrees/devops`) | `devops` | `0e3713476f74` | `07e11db` (CP1) | 6 CLI binary (`rojo`, `luau`, `luau-analyze`, `selene`, `stylua`, `lune`), plugin global `roblox-horror-studio`, `default.project.json`, `stylua.toml`, `selene.toml` + `roblox.yml`, `.luaurc`, `Makefile`, `scripts/ci_verify.sh`, `.github/workflows/ci.yml`, `AGENTS.md`, 3 workspace skills. |
| 2 | `feat/data-20p-balancing` (`.worktrees/data-analyst`) | `data-analyst` | `523081f37069` | `631a161` (CP1) | `analytics/simulate_20p_fikom.py` (clustering `k=4`, 2.500 ronde Monte Carlo, Poly-2 Ridge `R²=0.9400`), CSV/JSON hasil simulasi, 4 grafik PNG (`analytics/plots/01..04*.png`), `docs/DATA_ANALYSIS_REPORT.md`, `src/Shared/BalanceConfig.luau`. |
| 3 | `feat/resources-lore` (`.worktrees/resource-scout`) | `resource-scout` | `6eec0841e014` | `6dcabd4` (CP1) | `src/Shared/AssetManifest.luau` (24 resep DSP audio `rbxasset://` bebas-403, 4 palet lantai FIKOM, 5 `LightingPresets`, `UITheme`), `src/Shared/LoreData.luau` (12 kaset *Skripsi Terlarang*, 21 plang ruangan, 8 mading, 8 kamera CCTV, dossier entitas), `docs/RESOURCE_CATALOG.md`. |
| 4 | `feat/pm-prd-contracts` (`.worktrees/pm`) | `pm` | `0ad58af69d3d` (+ commit Meeting 3) | `0340b65` (CP1) + Final Merge | `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/SHARED_CONTRACTS.md`, `docs/MEETING_MINUTES.md` (Meeting 1–3), `docs/PROGRESS_LOG.md`, aturan checkpoint kuota di `AGENTS.md`, `src/Shared/Types.luau`, `src/Shared/Constants.luau`. |
| 5 | `feat/map-gedung-fikom` (`.worktrees/map-builder`) | `map-builder` | `2fcf5a67d942` | `6145af2` (CP2) | `tools/generate_fikom_world.py`, `src/Workspace/FikomBuilding.rbxmx` (`642` BaseParts di 4 lantai `B1`–`F3`, `20` `SpawnLocation`, `44` `SurfaceGui`, `55` waypoint terhubung, `14/14` tag), `src/Lighting/HorrorEffects.rbxmx`, `src/Shared/MapLayout.luau`, `src/Server/MapControllers/*` (5 modul), blueprint PNG & HTML viewer. |
| 6 | `feat/client-net-ui` (`.worktrees/net-ui-dev`) | `net-ui-dev` | `09fc3554a369` | `bd4508c` (CP2) | `src/Shared/Net/RateLimiter.luau`, `src/Shared/Net/Remotes.luau`, `src/Client/init.client.luau`, 4 Client Controllers (`MovementStamina`, `Flashlight`, `HorrorAtmosphere`, `CCTVAndSpectator`), `src/Client/UI/HudBuilder.luau` (HUD PC + Mobile Bahasa Indonesia & 20P roster). |
| 7 | `feat/server-gameplay-ai` (`.worktrees/gameplay-dev`) | `gameplay-dev` | `e3dd7106fa61` | `2b36b35` (CP2) | `src/Server/init.server.luau` (loop batch `10 Hz` + validasi anti-exploit) & 5 Server Services (`PlayerStateService`, `ObjectiveService`, `DirectorService`, `EntityAIService` *Sang Penguji Malam* + *Manekin Penyiaran*, `RoundManager` 6 fase + 4 penghargaan + reset Ronde 2). |
| 8 | `feat/v1.1-pm-contracts` (`.worktrees/pm`) | `pm` | `eca8390ee75a` | `90aab28` (CP3) | Kontrak `v1.1.0` (`Constants.luau`: `ProfileSync`, `RoomOrder`, `VitalsCodec`, `LightingEffectNames`, `PlayerAttributes`, 5 `NightModifierSpecs`; `Types.luau`; `SHARED_CONTRACTS.md` Sec 5; Meeting 4). |
| 9 | `feat/v1.1-map-prompts` (`.worktrees/map-builder`) | `map-builder` | `bfc957aff590` | `5b46adc` (CP4) | `101` `ProximityPrompt` Indonesia (`FikomPrompt`) di `MapControllers/*`, `setPropCollected`/`resetInteractiveProps`, `DepthOfFieldEffect` + isolasi `FikomCCTVNightVision`, `:WaitForChild("Shared")`. |
| 10 | `feat/v1.1-net-ui-polish` (`.worktrees/net-ui-dev`) | `net-ui-dev` | `5d79686f9a46` | `33501b7` (CP4) | `src/Shared/Net/VitalsCodec.luau` (Luau `buffer` `6B+20B = 3.98 KB/s`), `Remotes.luau` (`12` remote + `2+buffer.len`), perbaikan client `ExitHide`/revive ring/lighting/flashlight, Galeri Arsip 12 Kaset & badge Night Modifier di `HudBuilder.luau`. |
| 11 | `feat/v1.1-server-polish` (`.worktrees/gameplay-dev`) | `gameplay-dev` | `0fea5818c5b6` | `bea1021` (CP4) | `EntityRigBuilder.luau` (`Workspace.FikomEntities` rig 3D animasi + LOS raycast exclusion), `ProfileService.luau` (`DataStoreService` + `ProfileSync`), 5 Night Modifiers, `VoiceChatService` mic-noise hook, `ExitHide`/locker `Anchored`/revive attributes/`PromptTriggered`/`CharacterAdded` fixes. |
| 12 | `feat/v1.1-pm-signoff` (`.worktrees/pm`) | `pm` | *(Commit Meeting 5)* | Final Merge `v1.1.0` | Meeting 5 Final `v1.1.0` Release Sign-Off di `docs/MEETING_MINUTES.md` & pembaruan `100%` selesai pada `docs/PROGRESS_LOG.md`. |
| — | `main` (root workspace) | `qa-lead` | `0c4ffb0` / `8b62b8f` / `1ffb988` / `f2173e0` | `HEAD` di `main` | `tests/mock_roblox.luau` (VM 20P + `VoiceChatService` + `DataStoreService` + `buffer` byte accounting), `tests/run_all.luau` (**`32/32` PASS**), `tests/verify_rbxlx.py`, `docs/QA_TEST_REPORT.md`, `README.md`, build `build/FikomHorror20P.{rbxl,rbxlx}`. |

---

## 3. Ringkasan Metrik Verifikasi Akhir (`v1.0.0` vs `v1.1.0`)

- **Format & Lint Statis:** `stylua --check src tests` (`0` diff) • `selene src` (`0` error, `0` warning) • `--!strict` pada seluruh **`28` file Luau produksi** (`9` Shared, `13` Server, `6` Client).
- **Simulasi Headless Lune 20 Pemain (`tests/run_all.luau`):** **`32 PASSED | 0 FAILED`** (`0` runtime error) — mencakup `22` uji inti `v1.0.0` (1P, 8P, 20P + Ronde 2) + `5` uji regresi Studio `v1.1.0` (`P0-1`..`P1-8`) + `5` uji fitur `v1.1.0` (`VitalsCodec`, `ProfileService` + HUD Gallery, 5 Night Modifiers, `VoiceChatService` hook).
- **Audit Geometri & Artefak Build (`tests/verify_rbxlx.py`):**
  - `build/FikomHorror20P.rbxl` (`189,731 bytes`) & `build/FikomHorror20P.rbxlx` (`1,465,643 bytes`)
  - **`642` BaseParts** (`Basement_B1`: 159 • `Floor1_LobbyTUAuditorium`: 189 • `Floor2_ClassesAndLabs`: 192 • `Floor3_BroadcastingWing`: 102)
  - **`20` `SpawnLocation`**, **`28` loker persembunyian** (`Anchored = true` + single-occupant mutex), **`101` `ProximityPrompt` Indonesia**, **`44` `SurfaceGui`** (`52` plang Bahasa Indonesia), **`55` waypoint** lintas 4 lantai, **`14/14` `CollectionService` Tags**, **`4/4` efek `Lighting`** langsung di bawah `Lighting`, dan rig 3D **`Workspace.FikomEntities`**.

### Perbandingan Bandwidth Jaringan 20 Pemain (`10 Hz`)
| Metrik Egress per Klien (20 Pemain) | `v1.0.0` | `v1.1.0` (`VitalsCodec` `buffer`) | Penurunan | Target Anggaran |
| :--- | :---: | :---: | :---: | :---: |
| **`PlayerVitalsSync` @ `10 Hz` (wire-framed)** | `19.42 KB/s` | **`3.98 KB/s`** (`406 B` payload / `408 B` wire) | **`-79.5%`** | `< 6.00 KB/s` (LULUS) |
| **Total Trafik Aktif 20P (seluruh 12 remote)** | `24.48 KB/s` | **`10.16 KB/s`** | **`-58.5%`** | `< 28.00 KB/s` (LULUS) |
| **Setara Raw Un-Interned JSON / Buffer** | `62.07 KB/s` | **`11.57 KB/s`** | **`-81.4%`** | `< 50.00 KB/s` (LULUS) |

---

## 4. Checklist Tugas Proyek (`[x]` Selesai vs `[ ]` Ide Sprint Berikutnya / v1.1)

### Selesai di Rilis `v1.0.0`
- [x] Instalasi offline 6 CLI toolchain Roblox (`rojo`, `luau`, `luau-analyze`, `selene`, `stylua`, `lune`) & plugin global `roblox-horror-studio`
- [x] Desain PRD, Arsitektur 10Hz, dan penguncian `Types.luau`, `Constants.luau`, serta `docs/SHARED_CONTRACTS.md`
- [x] Pemodelan ML/Monte Carlo 2.500 ronde untuk 1–20 pemain (`BalanceConfig.luau` + 4 visualisasi analitik)
- [x] Katalog 24 resep audio prosedural `rbxasset://` bebas-403, 5 preset pencahayaan horor, dan 12 transkrip lore *Skripsi Terlarang*
- [x] Pembangunan prosedural 4 lantai Gedung FIKOM (`FikomBuilding.rbxmx` 642 part, blueprint PNG, HTML floorplan viewer, `MapControllers`)
- [x] Implementasi 5 Server Services otoritatif (`CrowdNoiseHeat` anti-zerg >5 pemain, `SquadSanityAura`, FSM *Sang Penguji Malam* & LOS freeze *Manekin Penyiaran*, revive 3.5 detik, CCTV ping)
- [x] Implementasi `RateLimiter`, `Remotes`, 4 Client Controllers, dan `HudBuilder` responsif PC + Mobile Bahasa Indonesia
- [x] Verifikasi penuh 6 tahap `bash scripts/ci_verify.sh` (`22/22` tes Lune 20P + audit `.rbxl`/`.rbxlx`)
- [x] Dokumentasi Meeting 1–3 (`docs/MEETING_MINUTES.md`), log progres persisten (`docs/PROGRESS_LOG.md`), dan aturan checkpoint kuota (`AGENTS.md`)

### Selesai di Rilis `v1.1.0` (`100%` Selesai & Terverifikasi `32/32` PASS)
- [x] **Kontrak `v1.1.0` & Audit Studio (`feat/v1.1-pm-contracts`, `eca8390`):** Mengunci skema biner `VitalsCodec`, `ProfileSync`, 5 *Night Modifiers*, 3D Entity Rigs, `VoiceChatService` hook, serta 9 perbaikan `P0`/`P1`/`P2` Studio.
- [x] **Kompresi Biner `buffer` Luau pada `PlayerVitalsSync` (`feat/v1.1-net-ui-polish`, `5d79686`):** `src/Shared/Net/VitalsCodec.luau` (`406 B` payload / `408 B` wire = **`3.98 KB/s @ 10Hz`**, **-79.5%** dari `v1.0.0`, `< 6.00 KB/s`).
- [x] **DataStore Progres Kosmetik & Koleksi Arsip Permanen (`feat/v1.1-server-polish` + `feat/v1.1-net-ui-polish`):** `ProfileService.luau` + `ProfileSync` + Galeri 12 Kaset *Skripsi Terlarang* di `HudBuilder.luau`.
- [x] **5 Variasi Modifier Malam (*Jadwal Sidang Acak*):** `NormalLockdown`, `HujanBadaiPetir`, `PemadamanSektorF2`, `PengujiTamu`, dan `SiaranCepat` terintegrasi lintas server & HUD.
- [x] **Rig 3D Entitas Prosedural, `101` `ProximityPrompt` Indonesia, Perbaikan `P0`/`P1`/`P2` Studio & `VoiceChatService` Hook (`feat/v1.1-map-prompts` + `feat/v1.1-server-polish`):** `EntityRigBuilder.luau` (`Workspace.FikomEntities`), `ExitHide` + `Anchored = true`, `PlayerAttributes` + revive ring, `LightingEffectNames` terisolasi dari `FikomCCTVNightVision`, `CharacterAdded`/`Humanoid.Died`, dan `VoiceNoise` -> `CrowdNoiseHeat`.
- [x] **Checkpoint 4 QA (`f2173e0`) & Meeting 5 Final `v1.1.0` Sign-Off (`feat/v1.1-pm-signoff`):** `32/32` tes Lune PASS, `bash scripts/ci_verify.sh` Exit Code `0`, total egress 20P `10.16 KB/s`.

### Ide Pengembangan Masa Depan (`v1.2+` Backlog Opsional)
- [ ] **Roblox Studio Live Team-Playtest & Audio Mastering:** Uji langsung 20 pemain di server Roblox Publish untuk tuning volume DSP `SoundService` dan penempatan kamera sinematik intro.
- [ ] **Sistem Badge & Leaderboard Publik:** Tambah `BadgeService` untuk pencapaian ekstraksi 20 pemain tanpa korban dan penyelesaian semua 5 *Night Modifiers*.
- [ ] **Skin Senter & Gelar Mahasiswa (*Title Cosmetics*):** Mengaitkan `unlockedTitles`/`equippedTitle` pada `ProfileService` ke papan nama 3D di lobi.

---

## 5. Template Checkpoint Batas Kuota / Token (Siap Salin)

Salin dan tempel blok di bawah ini ke bagian bawah `docs/PROGRESS_LOG.md` **setiap kali muncul peringatan `[quota]` (`<= 15%` tersisa), sebelum pergantian sesi, atau setelah menyelesaikan satu Wave**:

```markdown
### [CHECKPOINT KUOTA / SESI] — YYYY-MM-DD HH:MM WITA
- **Agen / Peran Aktif:** `<nama-agen>` (model: `<nama-model>`, sisa kuota: `<X%>`, waktu reset: `<ISO-timestamp>`)
- **Lokasi Worktree & Branch:** `<path-worktree>` • branch: `<feat/... atau main>`
- **Commit SHA Terakhir yang Aman:** `<git rev-parse HEAD>` (`git status`: `clean` / `<daftar file belum di-commit>`)
- **Pekerjaan yang Baru Selesai & Terverifikasi:**
  - `<item 1 + status stylua/selene/lune/rojo>`
  - `<item 2>`
- **Pekerjaan yang Sedang Berjalan / Belum Selesai:**
  - [ ] `<file atau fungsi berikutnya yang harus dikerjakan>`
  - [ ] `<pengujian atau merge gate yang menunggu>`
- **Perintah Exact untuk Melanjutkan Sesi (Resume Command):**
  ```bash
  git -C <path-worktree> status && bash scripts/ci_verify.sh
  ```
```


---

### [CHECKPOINT KUOTA / SESI] — 2026-12-29 16:43 WITA
- **Agen / Peran Aktif:** `qa-lead` & `coordinator` (Gemini pool sisa kuota: **`16%`**, reset pada `2026-12-29T09:38:34Z` / `17:38 WITA`)
- **Lokasi Worktree & Branch:** `/home/ichwal/Roblox-horor-game-fikom` • branch: `main` (`.worktrees/pm` sudah dibersihkan)
- **Commit SHA Terakhir yang Aman Sebelum Checkpoint Ini:** `1ffb988` (`Checkpoint 3` merged: `feat/v1.1-pm-contracts` `eca8390` -> `90aab28` + `mock_roblox.luau` `VoiceChatService` & `buffer` byte accounting + `run_all.luau` v1.1 contract checks; `stylua --check src tests` `0` diffs, `selene src` `0` errors/warnings, `lune run tests/run_all.luau` `22/22` PASS)
- **Pekerjaan yang Baru Selesai & Terverifikasi Sesi Ini:**
  - `v1.0.0` Roblox Studio Live-Play & Code Audit (`#46`): identifikasi lengkap `4 P0` blockers (`ExitHide` empty `targetId`, `Status` attribute & revive ring, 3D entity rigs, `ProximityPrompt` + collected prop hiding + radio hold UX), `4 P1` bugs (locker `Anchored = true` physics ejection, `Lighting` `DepthOfFieldEffect` + `FikomCCTVNightVision` isolation, server `CharacterAdded`/`Humanoid.Died`, initial flashlight state), dan `1 P2` (`MapControllers` `WaitForChild`).
  - Meeting 4 `v1.1.0` Contract Lock (`#47`–`#49`): `src/Shared/Constants.luau`, `src/Shared/Types.luau`, `docs/SHARED_CONTRACTS.md` Section 5, `docs/MEETING_MINUTES.md`, dan `docs/PROGRESS_LOG.md`.
  - Checkpoint 3 merge & verifikasi penuh pada `main` (`90aab28`, `1ffb988`, `#51`).
- **Pekerjaan yang Menunggu Wave 4 Setelah Reset Kuota (`SHARED_CONTRACTS.md` Section 5):**
  - [ ] `map-builder` (`feat/v1.1-map-prompts`): P0-4 Indonesian `ProximityPrompt`s + prop visibility helper, P1-6 `DepthOfFieldEffect` + `Constants.LightingEffectNames` isolated from `FikomCCTVNightVision`, P2-9 `:WaitForChild("Shared")` across `MapControllers/*`
  - [ ] `gameplay-dev` (`feat/v1.1-server-polish`): P0-1 `ExitHide` authoritative fix, P0-2 `PlayerAttributes` sync, P0-3 `EntityRigBuilder.luau` 3D rigs + keyframe animation + LOS exclusion, P0-4 `ProximityPrompt.Triggered` + hide collected props + smooth radio UX, P1-5 locker `Anchored = true`, P1-7 `CharacterAdded`/`Humanoid.Died`, `ProfileService.luau` DataStore, 5 Night Modifiers (*Jadwal Sidang Acak*), `VitalsCodec.encodeBatch` on `PlayerVitalsSync`, optional `VoiceChatService` mic-noise hook
  - [ ] `net-ui-dev` (`feat/v1.1-net-ui-polish`): `VitalsCodec.luau` (`6B+20B = 406 B/tick = 3.96 KB/s @ 10Hz < 6.00 KB/s`), `Remotes.luau` (`12` incl. `ProfileSync` + `buffer` byte accounting), P0-1/P0-2 client hide/revive ring fix, P1-6 `LightingEffectNames` direct under `Lighting`, P1-8 flashlight default `false`, `HudBuilder` 12-tape Lore Gallery & Night Modifier UI
  - [ ] `qa-lead` (Wave 4 QA & Checkpoint 4): Tambah suite regresi P0/P1 + fitur `v1.1.0` (`< 6.00 KB/s` `VitalsCodec` buffer gate, `ProfileService`, 5 Night Modifiers, 3D rigs, `VoiceChatService`), jalankan `bash scripts/ci_verify.sh`, dan Meeting 5 `v1.1.0` sign-off
- **Perintah Exact untuk Melanjutkan Sesi (Resume Command):**
  ```bash
  git -C /home/ichwal/Roblox-horor-game-fikom status && bash scripts/ci_verify.sh
  ```


---

### [CHECKPOINT KUOTA / MILESTONE `v1.2.0-F1`] — 2026-12-29 21:44 WITA
- **Agen / Peran Aktif:** `qa-lead` & `coordinator` (Gemini pool sisa kuota: **`<= 16%`**, reset pada `2026-12-29T14:38:34Z` / `22:38 WITA`)
- **Lokasi Worktree & Branch:** `/home/ichwal/Roblox-horor-game-fikom` • branch: `main` (seluruh `.worktrees/*` Wave 5A & 5B sudah dibersihkan & di-prune)
- **Pekerjaan `v1.2.0-F1` yang Baru Selesai & Terverifikasi (`100%` Lantai 1 FIKOM UMI Makassar):**
  - **Wave 5A (Checkpoint 5):** Merged `feat/v1.2-f1-contracts` (`7d6991c` -> `2fd7872`) & `feat/v1.2-f1-assets-lore` (`760e662` -> `7b1b970`) — 4 floor taxonomy (`F1..F4`, `ACTIVE_FLOORS = {"F1"}`), `29` canonical `F1_*` rooms (`RoomOrder` `1..29 <= 31`), `16` WITA CCTV specs (`CAM-01`..`CAM-16`), `12` F1 investigation tapes, FIKOM UMI industrial-modern emerald/gold/wood/glass palette.
  - **Wave 5B (Checkpoint 6):** Merged `feat/v1.2-f1-world-gfx` (`99706c1`), `feat/v1.2-f1-ui-cctv` (`2c3464b`), & `feat/v1.2-f1-gameplay` (`f30da41`) — **`1,060` anchored BaseParts** 1:1 dari `reference/dena/lantai1.jpeg` (`Floor1_DekanatWS` + hooks `Floor2_ICLabs`/`Floor3_AulaKelasLibrary`/`Floor4_Classrooms`), `2` 3D Gazebos (`GZ_West`/`GZ_East`), `47` Indonesian `SurfaceGui`s, `16` physical CCTVs (`CAM-01`..`CAM-16`) + `WITA` HUD, `62` bidirectional waypoints, `101` Indonesian `ProximityPrompt`s, `0` stale legacy strings.
  - **Verifikasi CI Penuh (`scripts/ci_verify.sh`):** `stylua --check src tests` (`0` diffs), `selene src` (`0` errors/warnings), `lune run tests/run_all.luau` (**`32/32 PASSED`**), `VitalsCodec` **`3.98 KB/s @ 10Hz`** (`< 6.00 KB/s`), full active 20P egress **`10.14 KB/s`** (`< 28.00 KB/s`), `rojo build` + `verify_rbxlx.py` PASS (`FikomHorror20P.rbxl` & `.rbxlx`).
- **Pekerjaan Sprint Berikutnya (`v1.2.1-F2` Setelah Reset Kuota):**
  - [ ] `v1.2.1-F2`: Bangun Lantai 2 (`Floor2_ICLabs`) dari denah Lantai 2 saat tersedia & hubungkan tangga vertikal `F1_ST_StairsSouth <-> F2`.
  - [ ] `v1.2.2-F3/F4`: Bangun Lantai 3 (`Floor3_AulaKelasLibrary`) & Lantai 4 (`Floor4_Classrooms`).
- **Perintah Exact untuk Melanjutkan Sesi (Resume Command):**
  ```bash
  git -C /home/ichwal/Roblox-horor-game-fikom status && bash scripts/ci_verify.sh
  ```


---

### [MILESTONE `v1.5.0` — Authentic Gedung FIKOM UMI Exterior & Interior Overhaul] — 2026-12-30 02:36 WITA
- **Agen / Peran Aktif:** `coordinator` / `map-builder` / `qa-lead`
- **Lokasi & Branch:** `/home/ichwal/Roblox-horor-game-fikom` • branch: `main`
- **Sumber Referensi Visual Asli:** `/home/ichwal/Videos/Fikom-Cari-Orang` (`referensi/web/gedung-fikom-malam.webp`, `gedung-fikom-siang.webp`, `WORKING-SPACE_21-1536x1024.jpg`, `Gazebo-1536x864.jpg`, `Gadde-Gadde-1536x1024.png`, `foto_HD_2-1536x843.jpg`, `Virtual-Tour-Fikom-UMI/Screenshot 00-16-17..00-18-08.png`, `pratinjau_v5/1-fikom.jpg`, `kode_v5/bangunan.py` & `halaman.py`).
- **Pembaruan Visual Eksterior & Interior Lantai 1 (tetap 100% 1:1 `lantai1.jpeg`):**
  - **Eksterior 4 Lantai Modern Cantilevered (`ExteriorFacade_Floors2to4`):** Fasad L-shape menjorok `+2.2` studs dengan pita spandrel putih-abu horizontal, lis/cornice baja hitam matte, kaca curtain-wall gelap reflektif + mullion vertikal hitam, jendela malam remang amber-oranye ala `gedung-fikom-malam.webp`, parapet putih atap, dan kotak kaca Lantai 2 menonjol (*bay window*).
  - **Landmark Pelataran Depan (`ExteriorLandmarks_FIKOM`):** Tugu papan nama vertikal hitam matte *"FAKULTAS ILMU KOMPUTER — Universitas Muslim Indonesia"* (Teknik Informatika & Sistem Informasi) dengan uplight, kanopi pergola besi hitam + umpak bata merah ekspos + ramp aksesibilitas pipa baja silver, kanopi membran putih-krem miring di drop-off barat, gazebo industrial hitam bertingkat + planter kayu oak & lidah mertua, pijakan *stepping stone* bersela rumput, pagar semak hijau dengan uplight hangat, serta pohon kampus tropis Makassar.
  - **Interior Lantai 1 Asli:** Lantai marmer gelap berurat (`Dark Marble`) di Working Space & Lobby/Koridor Dekanat, dinding bata merah ekspos (`Brick`) & semen ekspos (`Concrete`), plafon industrial hitam + rel lampu sorot di Working Space, meja kayu oak lengkung + kotak peti kayu + kursi jaring hitam, lemari kaca piala FIKOM UMI, papan Visi & Misi, mural tipografi *"INFORMATION SYSTEM • INFORMATICS"*, pipa hydrant merah vertikal, partisi kaca hitam berstiker (`WORKING SPACE • TARIK`, `gadde • gadde`, `DEKANAT`, `PRODI TI/SI`) dengan bukaan pintu walkable, plafon kayu drop-ceiling + AC cassette di MR & DS, dan rak snack putih-merah *"gadde • gadde"* di Small Shop.
  - **QA Helper:** Tambah tombol `10. Eksterior FIKOM` pada `StudioQAPanel` (`QA_Teleport` `EXTERIOR_VIEW` langsung menghadap fasad utama 4 lantai).
- **Verifikasi CI & Performa (`scripts/ci_verify.sh` Exit 0):**
  - `1,526` BaseParts (`CastShadow=true` turun dari `369 -> 286`, `Shadow PointLights = 5` — nol tambahan beban shadow!).
  - `stylua --check src tests` (`0` diffs), `selene src` (`0` errors / `0` warnings), `lune run tests/run_all.luau` (**`35/35 PASSED`**), `verify_rbxlx.py` PASS (`build/FikomHorror20P.rbxl` `254,099 B`, `16/16` tags, `63` SurfaceGuis).


---

### [BLUEPRINT & INSTRUCTION LOCK `v2.0.0` — Maksimal Kualitas Grafik, Hantu Realistis & Mode Cerita 4 Bab] — 2026-12-30 20:28 WITA
- **Status:** Instruksi & kontrak tim sudah diperbarui oleh `coordinator` (`AGENTS.md`, `.agents/skills/fikom-team-onboarding/SKILL.md`, `.agents/skills/roblox-20p-horror-design/SKILL.md`, `docs/SHARED_CONTRACTS.md` Section 7).
- **Perubahan Aturan Penting:**
  1. **Quota/Token Limit Rule:** Wajib catat status task di `docs/PROGRESS_LOG.md` -> `git commit` -> `git push` ke `origin`.
  2. **Standar Kualitas Maksimal ("Build Pelan-Pelan Tapi Maksimal di Satu Fitur"):** Dilarang hasil setengah-setengah. Eksekusi **Fase 1** (*Grafik Realistis + Hantu & Jumpscare Ultra-Seram*) sampai tuntas + teruji live Studio sebelum mengerjakan **Fase 2** (*Mode Cerita 4 Bab "Tragedi Skripsi 1998" + Bank Soal Acak + 2 Ending*).
- **Status Git Lokal:** 5 file dokumentasi/instruksi di atas telah diubah dan menunggu `git commit` + `git push` serta eksekusi swarm **Fase 1** (`resource-scout`, `map-builder`, `gameplay-dev`, `net-ui-dev`, `qa-lead`) di path workspace baru (`/home/ichwal/Horor-Roblox-Games/Roblox-horor-game-fikom`).
- **Perintah Resume untuk Swarm di Workspace Baru:**
  ```bash
  cd /home/ichwal/Horor-Roblox-Games/Roblox-horor-game-fikom && git status -sb
  ```


---

### [MILESTONE v2.0.0-Fase1 — Grafik Realistis & Hantu Ultra-Seram] — 2026-12-30 20:36 WITA
- **Agen / Peran Aktif:** `qa-lead` (verifikasi kualitas Fase 1 pasca-CI pass)
- **Lokasi & Branch:** `/home/ichwal/Horor-Roblox-Games/Roblox-horor-game-fikom` • branch: `main`
- **Audit Kualitas Kode, Strict Luau & Headless Safety:**
  - **`src/Server/Services/EntityRigBuilder.luau` (`--!strict`, `1,969` baris):**
    - Ekspor tipe `RigParts` penuh; pembuatan `Part.Shape` dan `ParticleEmitter` dibungkus `pcall` sehingga 100% aman di runtime headless Lune `MockRoblox` maupun Roblox Studio.
    - Seluruh part non-fisik (`Anchored = true`, `CanCollide/CanTouch/CanQuery = false`), part detail halus memakai `CastShadow = false`, dan kedua `PointLight` entitas (`LanternGlow`, `TallyGlow`) memakai `Shadows = false` agar tidak membebani budget shadow. Pembersihan `ACTIVE_RIGS` & `Workspace.FikomEntities` tertangani via `createRig` / `destroyAll()`, serta `updateRigPose` menjaga kaki tetap menapak lantai (`targetRootY` `3.35` / `2.75`) tanpa merusak uji posisi tinggi (`y = 80`).
    - **`SangPengujiMalam` (`104` `BasePart`s):** kranium pucat retak (`CraniumPlate`), pelipis memar, tulang pipi, alis & retakan dahi, rongga hidung, soket mata dalam dengan pupil `Neon` merah + kilau putih, rahang menganga dengan `10` gigi bergerigi atas/bawah, `3` ruas leher + `7` ruas tulang belakang, tulang selangka, sternum + `6` pasang tulang rusuk melengkung (`12` rusuk), toga/mantel/robekan akademis + selempang fakultas, `6` helai rambut basah, lengan bersendi dengan `4` cakar per tangan, kaki bersendi, `HorrorShadowMist` + `CrimsonEmberMist`, serta animasi kedutan kepala & terjang `Hunt`.
    - **`ManekinPenyiaran` (`84` `BasePart`s):** tubuh porselen/fiberglass retak, rompi almamater FIKOM hijau-zamrud robek + badge + keliman robek, rongga sensor dada + `5` kabel `CorrodedMetal` menjuntai, sendi bola berkarat (leher, bahu, pinggul, siku, pergelangan, lutut), retakan vertikal berdarah di wajah tanpa raut + celah mata/mulut kosong bermata putih kecil, `5` jari kurus per tangan, `HorrorShadowMist`, serta pose terpelintir `FrozenObserved` vs `WeepingStalk`.
  - **`src/Client/Controllers/Jumpscare3DController.luau` (`--!strict`, `758` baris):**
    - Pembungkus `pcall` untuk `Reflectance`, `Shape`, dan `VisageDreadMist` `ParticleEmitter`; seluruh `79` `BasePart`s `Anchored = true`, `CanCollide/CanTouch/CanQuery = false`, `CastShadow = false`, dan `step(dt)` aman saat `Workspace.CurrentCamera == nil` (headless-safe) dengan pembersihan penuh di `_cleanupModel()` / `destroy()`.
    - Visage kamera 3D (`79` `BasePart`s): kranium retak (`4` fisura), alis berkerut, tulang pipi & pipi cekung, jembatan/rongga hidung, soket hitam + pupil `Neon` + jejak air mata mengilap, rahang bawah yang terlepas (`isJaw`) dengan `14` gigi bergerigi atas/bawah, `12` helai rambut (`8` berkibar `isHair`), sepasang tangan skeletal bercakar (`isHand`), serta 2 `PointLight` non-shadow (`JumpscareSurgicalRim` dingin + `JumpscareStrobe` merah/putih) yang menerjang dari `4.4 -> 1.55` stud dengan tremor multi-harmonik.
  - **`src/Client/Controllers/HorrorAtmosphereController.luau` (`--!strict`):**
    - Rantai audio DSP `rbxasset://` bebas-403 + `FikomSFX_PanicBreath` + resolusi efek `Lighting` langsung via `Constants.LightingEffectNames` tanpa mengganggu `FikomCCTVNightVision`.
- **Hasil CI 6-Tahap (`bash scripts/ci_verify.sh` — PASS bersih):**
  - `stylua --check`, `selene src`, `rojo sourcemap` + `luau-analyze --mode=strict`, `lune run tests/run_all.luau` (**`35/35 PASSED`, `0 FAILED`**), `rojo build` (`.rbxl` & `.rbxlx`), serta `python3 tests/verify_rbxlx.py` semuanya lulus bersih.
- **Gerbang Berikutnya:**
  - [x] Live Roblox Studio visual QA check (`v2.0.0-Fase1.1`): ditemukan & diperbaiki `SurfaceGui.CanvasSize` 1:1 (menghilangkan regangan font spanduk/papan nama), penyesuaian jarak `LUNGE_END_STUDS = 2.75` + lampu depan `Jumpscare3DController` agar bebas *near-clip*, pemindahan `ToastBanner` ke `Y = 218` (bebas tumpang tindih `ObjectivePanel`), penonjolan tulang rusuk `SangPengujiMalam` & penghalusan retak wajah `ManekinPenyiaran`, serta penambahan tombol QA `11. Lihat Hantu 3D`.
  - [ ] Siap masuk ke **Fase 2** (*Mode Cerita 4 Bab "Tragedi Skripsi 1998" + Bank Soal Acak + 2 Ending*) saat diarahkan pengguna.


---

### [MILESTONE `v2.1.0` — Navigable Horror Lighting, Upgraded Architecture, Uncluttered Early HUD & 10-Chapter Progression] — 2026-12-30 21:22 WITA
- **Agen / Peran Aktif:** `coordinator` (melanjutkan fokus pelan-pelan tapi maksimal pada visual, keterbacaan lorong, dan kejelasan awal permainan)
- **Lokasi & Branch:** `/home/ichwal/Horor-Roblox-Games/Roblox-horor-game-fikom` • branch: `main`
- **Peningkatan yang Diimplementasikan:**
  1. **Pencahayaan Horor Navigable (`src/Shared/AssetManifest.luau`, `src/Server/MapControllers/LightingBlackoutController.luau`, `src/Lighting/HorrorEffects.rbxmx`):**
     - Mengangkat `LockdownAmbient` (`Ambient = Color3.fromRGB(16, 20, 28)`, `OutdoorAmbient = Color3.fromRGB(28, 38, 56)`, `Brightness = 0.36`, `ExposureCompensation = -0.06`, `FogEnd = 175`) serta menyeimbangkan `FlickerWarning` dan `BlackoutHunt` agar koridor tidak pernah gelap buta `#000000`.
     - Lampu ruangan yang belum dinyalakan (`Powered = false`) kini mempertahankan pendar cahaya darurat dingin redup (`Brightness = 0.22..0.34`, `Enabled = true` kecuali saat kedipan *flicker cutout*) sehingga pintu & dinding tetap terbaca jelas tanpa menghilangkan suasana horor.
  2. **Peningkatan Detail Arsitektur & Penunjuk Arah (`tools/generate_fikom_world.py` -> `2,091` `BaseParts`, `80` `SurfaceGuis`, `71` `Lights`):**
     - Menambahkan garis neon pemandu di kusen atas semua 24 pintu (`_GuideF`, `_GuideB`), strip pemandu lantai koridor (`CorridorGuide_*`), lis plint dinding (`Skirt_*`), serta rusuk/baffle plafon Working Space & Lorong Dekanat.
  3. **Penyederhanaan HUD Awal & Sistem 10 Chapter Bertahap (`src/Shared/ChapterData.luau`, `src/Client/UI/HudBuilder.luau`, `src/Client/Controllers/ObjectiveGuideController.luau`, `src/Server/Services/RoundManager.luau`, `src/Server/Services/EntityAIService.luau`):**
     - Menetapkan kerangka **10 Chapter (`Chapter 1..10`)**: Chapter 1 (*Cahaya Working Space*) & Chapter 2 (*Pesan dari Dekanat*) kini super ringkas, menyembunyikan daftar Sekring/Breaker/Radio/Rekaman/Modifier saat Chapter 1–2 agar pemain baru tidak bingung (`objPanel` mengecil menjadi `344x118`), serta memfokuskan waypoint 3D ke 1 target aktif per chapter dan memperpanjang `SPAWN_GRACE_REMAINING_SEC` menjadi `45.0` detik di Chapter 1.
- **Verifikasi CI Penuh (`bash scripts/ci_verify.sh` — PASS):**
  - `stylua --check src tests` (`0` diff), `selene src` (`0` errors, `0` warnings), `lune run tests/run_all.luau` (**`36/36 PASSED`, `0 FAILED`** termasuk `v2.1.0 ChaptersAndNavigableLighting`), `rojo build` (`.rbxl` `291,145 B`, `.rbxlx` `3,943,822 B`), dan `python3 tests/verify_rbxlx.py` PASS.
- **Verifikasi Live Roblox Studio Play Solo (`2026-12-30 21:32 WITA`):**
  - Diuji langsung di `DISPLAY=:1` (Flatpak Vinegar): pencahayaan interior dinding bata & lorong terbaca jelas, `TERM-L1-WS` (`true`, `==`) transisi mulus ke `CHAPTER 2/10 • PESAN DARI DEKANAT`, prompt terminal yang selesai otomatis nonaktif (`CodingPuzzleService`), `SquadRosterPanel` solo disembunyikan pada Chapter 1–2 sehingga HUD bebas tumpang tindih, dan Developer Console (`F9`) mencatat **`0 errors | 0 warnings`**.
  - **Status Git:** Tersinkronisasi penuh dengan `origin/main` (`main`). Siap lanjut memperdalam gameplay **Chapter 2 & Chapter 3** secara bertahap pada sesi berikutnya.


---

### [CHECKPOINT `v2.1.1-docs` — Penataan Dokumentasi Kolaborasi Kontributor GitHub] — 2026-12-31 19:16 WITA
- **Agen / Peran Aktif:** `coordinator` / `devops`
- **Lokasi & Branch:** `/home/ichwal/Horor-Roblox-Games/Roblox-horor-game-fikom` • branch: `main`
- **Pembaruan Dokumentasi GitHub untuk Tim Kontributor:**
  - **`README.md`:** Diperbarui dari catatan lama `v1.1.0` ke status faktual **`v2.1.0`** (`2,091` BaseParts `Floor1_DekanatWS`, `29` ruangan, `10` Chapter, Coding Exorcism 3-Tier, `35` file Luau `--!strict`, `36/36` tests, quickstart Rokit & Studio `[QA TESTER F1]`).
  - **`CONTRIBUTING.md`:** Diperluas menjadi panduan kontributor GitHub (setup `rokit install`, alur branch `feat/*` & PR, larangan edit manual `.rbxmx`, pembagian kepemilikan modul tim, konvensi commit, dan checklist DoD).
  - **`docs/README.md`:** Menambahkan indeks dokumentasi resmi agar kontributor baru bisa langsung membedakan sumber kebenaran aktif vs arsip historis sprint Wave 1–5 + panduan cepat *Mau Ubah Apa → Edit File Mana*.
  - **`.github/PULL_REQUEST_TEMPLATE.md` & `.github/ISSUE_TEMPLATE/{bug_report,feature_chapter}.md`:** Template standar PR dan Issue GitHub untuk kolaborasi tim.
  - **`docs/TEAM_TASKS.md`:** Menambahkan papan instruksi & daftar 5 task paralel siap bagi (`feat/chapter-progression-gates`, `feat/ui-chapter-3-to-10`, `feat/map-f1-door-and-props`, `feat/ai-horror-pacing`, `feat/qa-e2e-and-multiplayer`) beserta panduan pengoperasian & playtest manual Level 1.
  - **`AGENTS.md`, `.agents/skills/fikom-team-onboarding/SKILL.md`, `docs/QA_TEST_REPORT.md`, & `scripts/ci_verify.sh`:** Disinkronkan ke metrik & arsitektur `v2.1.0` + dukungan `PATH` otomatis untuk `~/.rokit/bin`.




