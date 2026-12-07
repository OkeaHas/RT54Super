import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/widgets/async_block.dart';

/// AsyncBlock: keadaan gagal harus bisa dimuat ulang.
///
/// Regresi yang dijaga: `setState(() => _future = widget.future())` membuat
/// callback setState mengembalikan Future, dan Flutter melempar
/// "setState() callback argument returned a Future" tepat saat warga menekan
/// "Coba lagi" — yaitu saat layar sudah gagal sekali.
void main() {
  testWidgets('tombol coba lagi memuat ulang tanpa melempar galat', (tester) async {
    var panggilan = 0;

    Future<String> ambil() async {
      panggilan++;
      if (panggilan == 1) throw Exception('gagal pertama');
      return 'sudah jadi';
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AsyncBlock<String>(
            future: ambil,
            builder: (context, nilai) => Text(nilai),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat data'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('sudah jadi'), findsOneWidget);
    expect(panggilan, 2);
  });
}
