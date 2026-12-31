## Ringkasan Perubahan

<!-- Jelaskan singkat apa yang diubah dan chapter/fitur mana yang disentuh -->

- Area/Modul:
- Nomor Issue terkait (jika ada): #

## Jenis Perubahan

- [ ] Fitur / Chapter baru (`feat`)
- [ ] Perbaikan bug (`fix`)
- [ ] Map 3D / Lighting (`map`)
- [ ] Dokumentasi (`docs`)
- [ ] Test / CI (`test`)

## Daftar Periksa Sebelum Merge

- [ ] Sudah baca [`CONTRIBUTING.md`](../CONTRIBUTING.md) dan tidak memodifikasi modul di luar lingkup PR ini secara tidak sengaja
- [ ] `stylua --check src tests` lulus (`0` diff)
- [ ] `selene src` lulus (`0` errors, `0` warnings)
- [ ] `lune run tests/run_all.luau` lulus semua test (`0` failed)
- [ ] `rojo build` & `python3 tests/verify_rbxlx.py` lulus (wajib jika mengubah `tools/generate_fikom_world.py`, `.rbxmx`, atau `default.project.json`)
- [ ] Tidak ikut meng-commit folder `build/`, `sourcemap.json`, atau file log sementara
- [ ] Sudah diuji di Roblox Studio (untuk perubahan UI, pencahayaan, map, atau kamera) dan Console (`F9`) bersih
