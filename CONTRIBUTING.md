# Panduan Kontribusi Tim LoopKos Flutter

## 1. Aturan Branch

Jangan melakukan commit perubahan fitur besar secara langsung ke branch `main`.

Buat branch baru dengan format berikut:

- `feat/<nama-fitur>` untuk penambahan fitur.
- `fix/<nama-bug>` untuk perbaikan bug.

## 2. Format Pesan Commit

Gunakan awalan (*prefix*) yang jelas pada setiap pesan commit:

- `feat:` untuk penambahan fitur atau helper baru.
- `fix:` untuk perbaikan bug.
- `test:` untuk penambahan atau perbaikan pengujian.
- `docs:` untuk dokumentasi.
- `ci:` untuk konfigurasi GitHub Actions.

Contoh pesan commit:

```bash
git commit -m "feat: add dark theme"
git commit -m "fix: repair login validation"
git commit -m "test: add theme configuration test"
git commit -m "docs: add contributing guidelines"
```

## 3. Alur Pull Request & Review

1. Push branch ke GitHub dan buka Pull Request menuju branch `main`.
2. Cantumkan `Closes #<issue-number>` pada deskripsi Pull Request.
3. Pastikan pengecekan otomatis Flutter CI (`flutter analyze` dan `flutter test`) berhasil dengan status hijau.
4. Minta minimal satu anggota tim untuk melakukan review dan memberikan persetujuan (*Approve*) sebelum perubahan di-merge oleh Lead.
