import 'package:flutter_kodecatatankeuangan/models/catatan_keuangan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('awal: semua nol', () {
    final c = CatatanKeuangan(userId: 'USR-1');
    expect(c.totalPemasukan, 0.0);
    expect(c.totalPengeluaran, 0.0);
    expect(c.saldo, 0.0);
    expect(c.userId, 'USR-1');
  });

  test('pemasukan menambah total pemasukan dan saldo', () {
    final c = CatatanKeuangan(userId: 'U');
    c.updateSaldoSetelahTransaksi('Pemasukan', 100000);
    expect(c.totalPemasukan, 100000.0);
    expect(c.totalPengeluaran, 0.0);
    expect(c.saldo, 100000.0);
  });

  test('pengeluaran menambah total pengeluaran dan mengurangi saldo', () {
    final c = CatatanKeuangan(userId: 'U');
    c.updateSaldoSetelahTransaksi('Pemasukan', 100000);
    c.updateSaldoSetelahTransaksi('Pengeluaran', 30000);
    expect(c.totalPengeluaran, 30000.0);
    expect(c.saldo, 70000.0);
  });

  test('saldo boleh negatif bila pengeluaran melebihi pemasukan', () {
    final c = CatatanKeuangan(userId: 'U');
    c.updateSaldoSetelahTransaksi('Pengeluaran', 50000);
    expect(c.saldo, -50000.0);
    expect(c.hitungSaldo(), -50000.0);
  });

  test('hitungSaldo = pemasukan - pengeluaran dari nilai awal', () {
    final c = CatatanKeuangan(userId: 'U', totalPemasukan: 500, totalPengeluaran: 200);
    expect(c.hitungSaldo(), 300.0);
    expect(c.getTotalSaldo(), 300.0);
  });
}
