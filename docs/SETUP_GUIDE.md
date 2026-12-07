

## 1. Prasyarat
- Flutter SDK 3.47.9 (channel stable, Dart SDK ^3.13.7)
- VS Code / Android Studio dengan ekstensi Flutter & Dart
- Emulator Android atau perangkat fisik dengan USB Debugging aktif

## 2. Langkah Menjalankan
```bash
git clone https://github.com/merzxnrn/LoopKos-Flutter.git
cd LoopKos-Flutter
flutter pub get
flutter run
```

## 3. Verifikasi Lokal Sebelum Push
```bash
flutter analyze
flutter test
```

## 4. Troubleshooting Umum
- **Dependensi gagal terunduh**: Jalankan `flutter clean` lalu `flutter pub get`.
- **Commit tidak muncul di profil GitHub**: Pastikan `git config user.email` sama dengan email atau alamat noreply (ID+username@users.noreply.github.com) di GitHub Settings → Emails.