# Indeks Dokumentasi — MALAM DI GEDUNG FIKOM

Panduan cepat bagi kontributor GitHub untuk membedakan **sumber kebenaran aktif (`v2.1.0`)**, **spesifikasi desain & kontrak**, serta **arsip historis sprint awal**.

---

## 1. Wajib Dibaca Kontributor Baru (Aktif `v2.1.0`)

| Dokumen | Isi & Tujuan | Kapan Dibaca |
| :--- | :--- | :--- |
| [`../README.md`](../README.md) | Gambaran umum proyek, fitur `v2.1.0`, quickstart CLI & struktur folder (`35` modul Luau) | Pertama kali saat *clone* repo |
| [`../CONTRIBUTING.md`](../CONTRIBUTING.md) | Setup Rokit, alur branch/PR GitHub, aturan `--!strict` & generator map, kepemilikan modul | Sebelum membuat branch & commit pertama |
| [`TEAM_TASKS.md`](TEAM_TASKS.md) | Daftar 5 tugas aktif siap bagi untuk tim GitHub + panduan mengoperasikan & playtest Level 1 | Saat memilih/membagikan task sprint |
| [`PROGRESS_LOG.md`](PROGRESS_LOG.md) | Log kronologis progres terbaru (`v1.0.0` → **`v2.1.0`**), metrik verifikasi, & catatan milestone berikutnya | Sebelum memilih task / melanjutkan sprint |
| [`SHARED_CONTRACTS.md`](SHARED_CONTRACTS.md) | Kontrak `Constants`, `Types`, `CollectionService` Tags, Remotes, `VitalsCodec` buffer, `v1.2.0-F1` FIKOM UMI & `v2.0.0` | Sebelum mengubah API Client↔Server, Tags, atau UI/Server bridge |
| [`../AGENTS.md`](../AGENTS.md) | Aturan coding, kualitas visual, anggaran jaringan, dan checkpoint untuk developer maupun AI agent | Saat memakai AI coding assistant / mengikuti standar repo |

> **Catatan Sumber Kebenaran:**
> Jika ada perbedaan angka/ruangan antara dokumen historis Wave 1–4 (`Basement_B1`, `21` rooms, `642` parts) dan kode saat ini, selalu ikuti file kode kanonis berikut:
> - **Peta Ruangan, Tag & Remotes:** [`src/Shared/Constants.luau`](../src/Shared/Constants.luau) & [`src/Shared/Types.luau`](../src/Shared/Types.luau)
> - **Alur 10 Chapter:** [`src/Shared/ChapterData.luau`](../src/Shared/ChapterData.luau)
> - **Soal Coding & Clue Boards:** [`src/Shared/CodingPuzzleData.luau`](../src/Shared/CodingPuzzleData.luau)
> - **Pencahayaan, Audio & Palet:** [`src/Shared/AssetManifest.luau`](../src/Shared/AssetManifest.luau)
> - **Geometri Bangunan Lantai 1:** [`tools/generate_fikom_world.py`](../tools/generate_fikom_world.py)

---

## 2. Referensi Teknis, QA & Aset

| Dokumen | Isi & Status |
| :--- | :--- |
| [`ARCHITECTURE.md`](ARCHITECTURE.md) | Arsitektur Client-Server Authoritative, diagram alur remote `10 Hz`, dan batas keamanan `RateLimiter` *(catatan: struktur modul di beberapa sub-bab mencerminkan baseline Wave 1–2; daftar file terbaru ada di `README.md`)* |
| [`PRD.md`](PRD.md) | Product Requirements Document: visi gameplay 20P, loop fase ronde, *Crowd-Noise Heat*, dan denah FIKOM UMI Makassar Lantai 1 |
| [`QA_TEST_REPORT.md`](QA_TEST_REPORT.md) | Arsitektur `MockRoblox` headless, rincian test suite Lune, audit `.rbxlx`, dan metrik bandwidth 20P (`3.98 KB/s` Vitals) |
| [`RESOURCE_CATALOG.md`](RESOURCE_CATALOG.md) | Katalog 24 resep audio `rbxasset://` bebas-403, material swatch, dan struktur 12 transkrip lore *Skripsi Terlarang* |
| [`DATA_ANALYSIS_REPORT.md`](DATA_ANALYSIS_REPORT.md) | Hasil analisis klaster `k=4` pemain & simulasi Monte Carlo 2.500 ronde (`BalanceConfig.luau`) |
| [`map_blueprints/fikom_4floors_blueprint.png`](map_blueprints/fikom_4floors_blueprint.png) | Blueprint visual denah yang di-generate otomatis oleh `tools/generate_fikom_world.py` |
| [`MEETING_MINUTES.md`](MEETING_MINUTES.md) | Arsip notulensi sinkronisasi antar-peran dari Wave 1–5 |

---

## 3. Panduan Cepat: "Mau Ubah Apa → Edit File Mana?"

- **Menambah/mengubah isi Chapter 1–10 atau urutan misi HUD:** edit [`src/Shared/ChapterData.luau`](../src/Shared/ChapterData.luau), [`src/Client/UI/HudBuilder.luau`](../src/Client/UI/HudBuilder.luau), dan [`src/Client/Controllers/ObjectiveGuideController.luau`](../src/Client/Controllers/ObjectiveGuideController.luau).
- **Menambah/memperbaiki soal coding atau Clue Board:** edit [`src/Shared/CodingPuzzleData.luau`](../src/Shared/CodingPuzzleData.luau) (pastikan sinkron dengan skenario di [`tests/run_all.luau`](../tests/run_all.luau)).
- **Mengubah pencahayaan horor, warna ruangan, atau audio DSP:** edit [`src/Shared/AssetManifest.luau`](../src/Shared/AssetManifest.luau) dan (untuk default place Lighting) [`tools/generate_fikom_world.py`](../tools/generate_fikom_world.py).
- **Mengubah tembok, pintu, furnitur, atau membuat Lantai 2 (`F2`):** edit [`tools/generate_fikom_world.py`](../tools/generate_fikom_world.py) dan [`src/Shared/MapLayout.luau`](../src/Shared/MapLayout.luau), lalu jalankan ulang `python3 tools/generate_fikom_world.py`.
- **Mengubah perilaku AI hantu atau rig 3D hantu:** edit [`src/Server/Services/EntityAIService.luau`](../src/Server/Services/EntityAIService.luau) / [`EntityRigBuilder.luau`](../src/Server/Services/EntityRigBuilder.luau) dan [`src/Client/Controllers/Jumpscare3DController.luau`](../src/Client/Controllers/Jumpscare3DController.luau).
