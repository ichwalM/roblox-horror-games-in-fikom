# Panduan Kontributor — MALAM DI GEDUNG FIKOM

Dokumen ini menjadi panduan standar bagi seluruh developer, desainer map, dan QA yang berkontribusi melalui **GitHub** (`github.com:ichwalM/roblox-horror-games-in-fikom`).

---

## 1. Setup Lingkungan Lokal

### Prasyarat (`rokit.toml`)
Pastikan seluruh CLI berikut terpasang sesuai versi yang di-pin di [`rokit.toml`](rokit.toml):

| Tool | Versi | Fungsi |
| :--- | :--- | :--- |
| `rojo` | `7.8.1` | Build `.rbxl`/`.rbxlx`, `sourcemap.json`, dan `rojo serve` |
| `luau` / `luau-analyze` | `0.751` | Typecheck `--mode=strict` |
| `selene` | `0.33.0` | Static linter Luau memakai [`roblox.yml`](roblox.yml) (offline) |
| `stylua` | `2.7.0` | Code formatter sesuai [`stylua.toml`](stylua.toml) |
| `lune` | `0.11.2` | Menjalankan simulasi headless 20 pemain (`tests/run_all.luau`) |
| `python3` | `3.12+` | Regenerasi map 3D (`tools/generate_fikom_world.py`) & audit XML (`tests/verify_rbxlx.py`) |

Cara install cepat menggunakan [Rokit](https://github.com/rojo-rbx/rokit):
```bash
rokit install
```
Pastikan `~/.rokit/bin` (atau `~/.local/bin`) ada di `PATH` shell Anda. Skrip [`scripts/ci_verify.sh`](scripts/ci_verify.sh) otomatis menambahkan keduanya.

---

## 2. Alur Kerja GitHub (Branch & Pull Request)

Jangan bekerja atau melakukan *push* langsung ke `main` untuk fitur baru agar tidak menimpa pekerjaan anggota tim lain:

1. **Sinkronkan `main` terbaru & cek tugas tersedia di [`docs/TEAM_TASKS.md`](docs/TEAM_TASKS.md):**
   ```bash
   git checkout main
   git pull origin main
   ```
2. **Buat branch fitur sesuai lingkup tugas:**
   ```bash
   git checkout -b feat/<area>-<ringkas>
   # Contoh:
   # git checkout -b feat/chapter-03-dekanat
   # git checkout -b feat/map-floor2-iclabs
   # git checkout -b fix/ui-terminal-scroll
   ```
3. **Kerjakan hanya file di area kepemilikan PR Anda** (lihat Bagian 4) agar minim *merge conflict*.
4. **Format, uji, dan verifikasi lokal** sebelum commit:
   ```bash
   make format
   bash scripts/ci_verify.sh
   ```
5. **Commit dengan pesan jelas** (Conventional Commits):
   - `feat(chapter): ...` — fitur gameplay/chapter baru
   - `fix(ui): ...` — perbaikan bug UI/client/server
   - `map(f1): ...` — pembaruan generator map 3D / `MapControllers`
   - `docs(...): ...` — pembaruan dokumentasi
   - `test(...): ...` — penambahan test di `tests/run_all.luau`
6. **Push branch & buka Pull Request ke `main`:**
   ```bash
   git push -u origin feat/<area>-<ringkas>
   ```
   Isi template Pull Request di GitHub (`.github/PULL_REQUEST_TEMPLATE.md`) dan pastikan GitHub Actions CI (`.github/workflows/ci.yml`) berstatus hijau sebelum *merge*.

---

## 3. Aturan Wajib Kode & Aset

1. **Strict Luau (`--!strict`):** Setiap file `.luau` di bawah `src/` wajib diawali `--!strict`. Tipe bersama diletakkan di [`src/Shared/Types.luau`](src/Shared/Types.luau), dan konstanta/ID ruangan/tag/remote dipusatkan di [`src/Shared/Constants.luau`](src/Shared/Constants.luau) (hindari *magic strings*).
2. **Server Authority & Anti-Exploit:** Jangan pernah memercayai posisi, status *alive*, progres puzzle, atau interaksi dari klien begitu saja. Validasi `typeof(...)`, finite numbers (`x == x and math.abs(x) < math.huge`), jarak di server (`<= 12` stud), serta `RateLimiter` di setiap `RemoteEvent`. Bersihkan koneksi dan state pemain di `Players.PlayerRemoving`.
3. **Anggaran Jaringan 20 Pemain (`< 28 KB/s`):** Replikasi vital dijalankan ter-batch `10 Hz` via binary Luau `buffer` ([`src/Shared/Net/VitalsCodec.luau`](src/Shared/Net/VitalsCodec.luau), target `< 6 KB/s` per klien). Vektor kosmetik berfrekuensi tinggi (seperti arah senter) menggunakan `UnreliableRemoteEvent` (`FlashlightAimUnreliable`).
4. **Jangan Edit `.rbxmx` Secara Manual:** [`src/Workspace/FikomBuilding.rbxmx`](src/Workspace/FikomBuilding.rbxmx) dan [`src/Lighting/HorrorEffects.rbxmx`](src/Lighting/HorrorEffects.rbxmx) di-generate secara deterministik oleh [`tools/generate_fikom_world.py`](tools/generate_fikom_world.py). Untuk mengubah geometri bangunan, ruangan, atau lampu, ubah skrip Python tersebut lalu jalankan:
   ```bash
   python3 tools/generate_fikom_world.py
   ```
   Pastikan `PointLight` ber-bayangan (`Shadows=True`) tetap dibatasi `<= 10` *hero lights* agar performa Studio/20P tetap lancar.
5. **Audio Bebas-403:** Gunakan path audio bawaan `rbxasset://sounds/...` dan efek DSP (`AssetManifest.luau`), bukan asset ID eksternal yang berisiko gagal dimuat di klien lain.
6. **File Hasil Build Sementara Tidak Di-commit:** Folder `build/` dan `sourcemap.json` sudah masuk `.gitignore`.
7. **Studio Playtest Cepat:** Jika menguji di Roblox Studio, gunakan panel **`[QA TESTER F1]`** (`RunService:IsStudio()`) di kanan bawah layar untuk teleportasi ke terminal/clue, mematikan AI sementara, menguji 3D jumpscare, atau melihat showcase rig entitas 3D.

---

## 4. Peta Kepemilikan Modul Tim

Gunakan tabel ini untuk membagi task antar kontributor agar tidak saling menimpa file yang sama:

| Peran / Track | File & Direktori Utama | Catatan Koordinasi |
| :--- | :--- | :--- |
| **Gameplay, Chapter & Puzzle** | `src/Shared/{ChapterData,CodingPuzzleData}.luau`, `src/Server/Services/*`, `src/Server/init.server.luau` | Sinkronkan perubahan kontrak/remote ke `Constants.luau`, `Types.luau`, dan `docs/SHARED_CONTRACTS.md` lebih dulu |
| **3D World & Map Lighting** | `tools/generate_fikom_world.py`, `src/Workspace/FikomBuilding.rbxmx`, `src/Lighting/HorrorEffects.rbxmx`, `src/Shared/MapLayout.luau`, `src/Server/MapControllers/*` | Selalu jalankan `python3 tools/generate_fikom_world.py` + `tests/verify_rbxlx.py` setelah ubah layout |
| **Client UI, UX & Controllers** | `src/Client/init.client.luau`, `src/Client/Controllers/*`, `src/Client/UI/*`, `src/Shared/Net/*` | Uji kompatibilitas headless `MockRoblox` (`Camera == nil` aman) |
| **Assets, Audio & Balancing** | `src/Shared/{AssetManifest,LoreData,BalanceConfig}.luau`, `analytics/*` | Pastikan preset lighting tetap *navigable* dan audio `rbxasset://` valid |
| **QA & Automation** | `tests/{mock_roblox,run_all}.luau`, `tests/verify_rbxlx.py`, `docs/QA_TEST_REPORT.md` | Tambahkan test di `tests/run_all.luau` untuk setiap fitur/chapter baru |

---

## 5. Daftar Periksa Sebelum Merge (Definition of Done)

- [ ] `stylua --check src tests` lulus (`0` diff)
- [ ] `selene src` lulus (`0` error, `0` warning)
- [ ] `lune run tests/run_all.luau` seluruh test lulus (`36/36+ PASS`, `0` error)
- [ ] `rojo build` + `python3 tests/verify_rbxlx.py` lulus (jika mengubah map/scripts/project tree)
- [ ] Fitur yang berdampak ke visual/HUD sudah diuji di **Roblox Studio Play Solo** dengan Console (`F9`) bersih
- [ ] Dokumentasi terkait ([`docs/PROGRESS_LOG.md`](docs/PROGRESS_LOG.md) / [`docs/SHARED_CONTRACTS.md`](docs/SHARED_CONTRACTS.md)) diperbarui bila ada perubahan kontrak atau milestone
