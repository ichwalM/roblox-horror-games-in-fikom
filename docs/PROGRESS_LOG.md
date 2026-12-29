# Log Progres Eksekusi & Checkpoint Kuota — MALAM DI GEDUNG FIKOM (20P)

> **Proyek:** `MALAM DI GEDUNG FIKOM` (*20-Player Cooperative Indonesian University Survival Horror — Roblox*)  
> **Status Rilis:** **v1.0.0 — LULUS QA & SIAP RILIS (`22/22` Headless 20P Tests PASS, `scripts/ci_verify.sh` Exit Code `0`)**  
> **Pemilik Dokumen:** Product Manager & Chief Architect (`pm`) • Gatekeeper Integrasi: `qa-lead`

Dokumen ini mencatat riwayat eksekusi lengkap lintas **Wave 1 -> Checkpoint 1 -> Wave 2 -> Insiden Jeda/Lanjut Kuota -> Checkpoint 2 & Wave 3 QA -> Meeting 3 Final Sign-Off**, daftar seluruh branch & commit SHA, checklist fitur, serta **Template Checkpoint Batas Kuota/Token** agar sesi pengembangan berikutnya selalu dapat dilanjutkan tanpa kehilangan konteks sedikit pun.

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
| `2026-12-29 16:37–16:45` | **Audit Roblox Studio `v1.0.0` & Meeting 4 (`v1.1.0` Kickoff)** | Resume pasca-restart server (kuota Gemini `35%`). `qa-lead` menuntaskan audit runtime Studio (`#46`: `4` P0, `4` P1, `1` P2). `pm` memimpin **Meeting 4** (`#47`) dan mengunci kontrak `v1.1.0` (`VitalsCodec` `buffer` `3.96 KB/s`, `ProfileSync`/`DataStoreService`, 5 *Night Modifiers*, 3D Entity Rigs `Workspace.FikomEntities`, `ProximityPrompt`, `VoiceChatService` hook) pada `feat/v1.1-pm-contracts`. | `#44`–`#47` (`feat/v1.1-pm-contracts`) |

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
| — | `main` (root workspace) | `qa-lead` | `0c4ffb0` (CP1) / `8b62b8f` (CP2/W3) | `HEAD` di `main` | `tests/mock_roblox.luau` (runtime Lune 20P VM + OBB Raycast + `.rbxmx` loader), `tests/run_all.luau` (`22/22` pengujian integrasi 20P), `tests/verify_rbxlx.py`, `docs/QA_TEST_REPORT.md`, `README.md`, build `build/FikomHorror20P.{rbxl,rbxlx}`. |

---

## 3. Ringkasan Metrik Verifikasi Akhir (`v1.0.0`)

- **Format & Lint Statis:** `stylua --check src tests` (`0` diff) • `selene src` (`0` error, `0` warning) • `--!strict` pada seluruh `25` file Luau produksi (`8` Shared, `11` Server, `6` Client).
- **Simulasi Headless Lune 20 Pemain (`tests/run_all.luau`):** **`22 PASSED | 0 FAILED`** (`0` runtime error) — mencakup uji 1P, 8P, dan 20P penuh dari `LobbyWaiting` hingga `PostMatchSummary` & reset otomatis Ronde 2.
- **Audit Geometri & Artefak Build (`tests/verify_rbxlx.py`):**
  - `build/FikomHorror20P.rbxl` (`161,556 bytes`) & `build/FikomHorror20P.rbxlx` (`1,389,224 bytes`)
  - **`642` BaseParts** (`Basement_B1`: 159 • `Floor1_LobbyTUAuditorium`: 189 • `Floor2_ClassesAndLabs`: 192 • `Floor3_BroadcastingWing`: 102)
  - **`20` `SpawnLocation`**, **`28` loker persembunyian** (single-occupant mutex teruji 20P serentak), **`44` `SurfaceGui`** (`52` plang Bahasa Indonesia), **`55` waypoint** lintas 4 lantai, **`14/14` `CollectionService` Tags**, **`4/4` efek `Lighting`**.
- **Anggaran Jaringan 20 Pemain (`< 28.00 KB/s`):**
  - Snapshot `10 Hz` `PlayerVitalsSync` (wire-framed): **`19.42 KB/s` per klien**
  - Total trafik aktif seluruh 11 remote pada 20 pemain: **`24.48 KB/s` per klien** (di bawah batas proyek `28.00 KB/s` dan batas lunak Roblox `50.00 KB/s`).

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

### Ide Pengembangan Sprint Berikutnya (`v1.1.0` Sedang Berjalan)
- [x] **Kontrak `v1.1.0` & Audit Studio (`feat/v1.1-pm-contracts`):** Mengunci skema biner `VitalsCodec`, `ProfileSync`, 5 *Night Modifiers*, 3D Entity Rigs, `VoiceChatService` hook, serta 9 perbaikan `P0`/`P1`/`P2` Studio.
- [ ] **Kompresi Delta Biner `buffer` Luau pada `PlayerVitalsSync` (`net-ui-dev`):** Implementasi `src/Shared/Net/VitalsCodec.luau` (`406 B/tick` = `3.96 KB/s @ 10Hz` < `6.00 KB/s`).
- [ ] **DataStore Progres Kosmetik & Koleksi Arsip Permanen (`gameplay-dev` + `net-ui-dev`):** Implementasi `ProfileService.luau` + `ProfileSync` + Galeri 12 Kaset *Skripsi Terlarang* di HUD.
- [ ] **Variasi Modifier Malam ("Jadwal Sidang Acak") (`gameplay-dev` + `net-ui-dev`):** Implementasi `NormalLockdown`, `HujanBadaiPetir`, `PemadamanSektorF2`, `PengujiTamu`, dan `SiaranCepat`.
- [ ] **Rig 3D Entitas Prosedural, `ProximityPrompt`, & Spatial Voice Hook (`map-builder` + `gameplay-dev`):** `EntityRigBuilder.luau` (`Workspace.FikomEntities`), `ProximityPrompt` Indonesia, perbaikan `P0`/`P1` Studio, dan hook `VoiceChatService`.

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
