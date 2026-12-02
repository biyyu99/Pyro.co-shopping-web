import 'package:flutter_test/flutter_test.dart';
import 'package:pyro_co/main.dart';
import 'package:pyro_co/models/models.dart';
import 'package:pyro_co/utils/formatters.dart';

void main() {
  test('Formatters.rupiah formats IDR cleanly', () {
    expect(Formatters.rupiah(120000), contains('120.000'));
  });

  test('ProductModel parses numeric string prices from PostgreSQL', () {
    final p = ProductModel.fromJson({
      'id': 1,
      'nama_produk': 'T-Shirt Pyro',
      'harga': '120000.00',
      'stok': 10,
      'nama_kategori': 'Pakaian Pria',
    });
    expect(p.harga, 120000.0);
    expect(p.stok, 10);
    expect(p.namaKategori, 'Pakaian Pria');
  });

  testWidgets('PyroCoApp renders splash wordmark on launch', (tester) async {
    await tester.pumpWidget(const PyroCoApp());
    expect(find.text('PYRO.CO'), findsOneWidget);
  });
}
