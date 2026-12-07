// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/app.dart';
import 'package:frontend/models/status_kind.dart';
import 'package:frontend/services/data_gateway.dart';
import 'package:frontend/services/nhost_config.dart';
import 'package:frontend/util/format.dart';
import 'package:frontend/widgets/async_block.dart';

void main() {
  test('rupiah memisah ribuan dan memakai minus U+2212', () {
    expect(rupiah(4250000), 'Rp 4.250.000');
    expect(rupiah(0), 'Rp 0');
    expect(rupiah(-620000, symbol: false), '\u2212620.000');
  });

  test('rupiahShort memadatkan angka panjang', () {
    expect(rupiahShort(4250000), '4,25 jt');
    expect(rupiahShort(-620000), '\u2212620 rb');
    expect(rupiahShort(1.8e9), '1,8 M');
    expect(rupiahShort(250), '250');
  });

  test('statusKindOf menerima nilai kolom status dengan fallback', () {
    expect(statusKindOf('menunggak'), StatusKind.nunggak);
    expect(statusKindOf('  LUNAS '), StatusKind.lunas);
    expect(statusKindOf(null), StatusKind.umum);
    expect(statusKindOf('entah-apa'), StatusKind.umum);
  });

  test('gerbang data: Nhost menyala tapi belum login → data contoh', () async {
    // kNhostEnabled true; AppSession masih kosong pada uji ini.
    expect(kNhostEnabled, isTrue);
    expect(Rt54Data.live, isFalse);

    final kas = await Rt54Data.ringkasan();
    expect(kas.saldo, 4250000);
    expect(kas.masuk, 1850000);

    expect((await Rt54Data.profil()).nama, 'Budi Santoso');
    expect((await Rt54Data.pengumuman(batas: 3)).length, 3);
  });

  test('pesanRamah menunjuk ke berkas panduan, bukan galat mentah', () {
    const galatTrack =
        "field 'users_by_pk' not found in type: 'query_root'";
    expect(pesanRamah(galatTrack), contains('belum di-track'));
    expect(pesanRamah(galatTrack), contains('hasura-permissions.md'));

    expect(
      pesanRamah("field 'insert_iuran_one' not found in type: 'mutation_root'"),
      contains('izin tulis'),
    );
    expect(pesanRamah('SocketException: Failed host lookup'),
        contains('Nhost'));
    expect(pesanRamah('invalid-jwt'), contains('masuk kembali'));

    // Galat tak dikenal diteruskan apa adanya, dipotong bila kepanjangan.
    expect(pesanRamah('ada yang aneh'), 'ada yang aneh');
    expect(pesanRamah('x' * 500).length, lessThan(300));
  });

  testWidgets('beranda warga terender dari lapisan data', (tester) async {
    await tester.pumpWidget(const Rt54App(mode: AppMode.dummy));
    await tester.pumpAndSettle();

    expect(find.text('Halo, selamat malam'), findsOneWidget);
    expect(find.text('Budi Santoso · No. 12'), findsOneWidget);
    expect(find.text('SALDO KAS RT'), findsOneWidget);
    expect(find.text('Rp 4.250.000'), findsOneWidget);
    expect(find.text('AKSI CEPAT'), findsOneWidget);
  });

  testWidgets('profil warga tidak membocorkan nama backend', (tester) async {
    await tester.pumpWidget(const Rt54App(mode: AppMode.dummy));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.person_outline).last);
    await tester.pumpAndSettle();

    // Istilah dapur tidak boleh muncul di layar warga.
    expect(find.textContaining('Nhost'), findsNothing);
    expect(find.textContaining('kNhostEnabled'), findsNothing);
    expect(find.text('Ubah profil'), findsOneWidget);
  });

  testWidgets('form ubah profil menolak nama kosong', (tester) async {
    // Layar tinggi supaya seluruh kartu "Akun" terlihat tanpa menggulir —
    // kalau tidak, tombolnya berada di bawah bilah navigasi dan tap-nya lewat.
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const Rt54App(mode: AppMode.dummy));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.person_outline).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ubah profil'), warnIfMissed: true);
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsWidgets);

    // Nama awal terisi dari data contoh; kosongkan lalu simpan.
    await tester.enterText(find.byType(TextFormField).first, '');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Nama tidak boleh kosong'), findsOneWidget);
  });
}
