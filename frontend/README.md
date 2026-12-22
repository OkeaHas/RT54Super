# RT 54 Super — frontend (Flutter)

Aplikasi mobile RT 54 Super. Lihat [README utama](../README.md) untuk gambaran
proyek, fitur, dan akun demo.

## Menjalankan

```bash
flutter pub get
flutter run
```

Mode data diatur di `lib/services/nhost_config.dart`:

- `kNhostEnabled = true` → data live dari Nhost (butuh project aktif + login)
- `kNhostEnabled = false` → data contoh dari `lib/data/dummy.dart`, tanpa jaringan

## Uji

```bash
flutter analyze
flutter test
```

## Peta kode

| Berkas | Peran |
|---|---|
| `lib/app.dart` | gerbang sesi: masuk → aktivasi → beranda per peran |
| `lib/services/data_gateway.dart` | SATU PINTU data untuk semua layar (`Rt54Data`) |
| `lib/services/rt54_repository.dart` | semua query/mutasi GraphQL |
| `lib/services/nhost_config.dart` | flag mode, subdomain, region |
| `lib/theme/app_tokens.dart` | token IDDS (warna, radius, jarak) |
| `lib/models/domain.dart` | model ↔ baris PostgreSQL |
