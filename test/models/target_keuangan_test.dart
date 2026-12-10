import 'package:flutter_kodecatatankeuangan/models/target_keuangan.dart';
import 'package:flutter_test/flutter_test.dart';

TargetKeuangan _target({
  double target = 1000000,
  double terkumpul = 0,
  DateTime? tenggat,
}) =>
    TargetKeuangan(
      targetId: 1,
      userId: 'USR-1',
      jenis: 'Tabungan',
      namaTarget: 'Laptop',
      nominalTarget: target,
      nominalTerkumpul: terkumpul,
      tenggat: tenggat ?? DateTime.now().add(const Duration(days: 30)),
    );

DateTime _hariIniPlus(int hari) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day + hari);
}

void main() {
  group('fromJson', () {
    test('angka dari MySQL datang sebagai string ("1000000.00") dan tetap terbaca', () {
      final t = TargetKeuangan.fromJson({
        'target_id': 5,
        'user_id': 'USR-1',
        'jenis': 'Penghasilan',
        'nama_target': 'Gaji',
        'nominal_target': '1000000.00',
        'nominal_terkumpul': '250000.50',
        'tenggat': '2027-06-30',
        'keterangan': 'catatan',
        'batasi_harian': 1,
      });
      expect(t.targetId, 5);
      expect(t.nominalTarget, 1000000.0);
      expect(t.nominalTerkumpul, 250000.5);
      expect(t.tenggat, DateTime(2027, 6, 30));
      expect(t.batasiHarian, isTrue);
      expect(t.jenis, 'Penghasilan');
    });

    test('batasi_harian: 1 dan true = aktif; 0, null = tidak', () {
      Map<String, dynamic> dasar(Object? v) => {
            'target_id': 1, 'nominal_target': 1, 'nominal_terkumpul': 0, 'tenggat': '2027-01-01', 'batasi_harian': v,
          };
      expect(TargetKeuangan.fromJson(dasar(1)).batasiHarian, isTrue);
      expect(TargetKeuangan.fromJson(dasar(true)).batasiHarian, isTrue);
      expect(TargetKeuangan.fromJson(dasar(0)).batasiHarian, isFalse);
      expect(TargetKeuangan.fromJson(dasar(null)).batasiHarian, isFalse);
    });

    test('data rusak memakai nilai bawaan, tidak crash', () {
      final t = TargetKeuangan.fromJson({
        'target_id': 'x', 'nominal_target': 'abc', 'nominal_terkumpul': null, 'tenggat': 'bukan tanggal',
      });
      expect(t.targetId, 0);
      expect(t.nominalTarget, 0.0);
      expect(t.nominalTerkumpul, 0.0);
      expect(t.jenis, 'Tabungan');
    });
  });

  group('rasio & persen pencapaian', () {
    test('perhitungan dasar', () {
      expect(_target(terkumpul: 250000).rasioPencapaian, 0.25);
      expect(_target(terkumpul: 250000).persenTercapai, 25);
      expect(_target(target: 300, terkumpul: 100).persenTercapai, 33);
      expect(_target(target: 300, terkumpul: 200).persenTercapai, 67);
    });

    test('target bernilai 0 TIDAK menyebabkan pembagian dengan nol', () {
      final t = _target(target: 0, terkumpul: 500);
      expect(t.rasioPencapaian, 0.0);
      expect(t.persenTercapai, 0);
    });

    test('terkumpul melebihi target dibatasi 100%', () {
      final t = _target(target: 1000, terkumpul: 5000);
      expect(t.rasioPencapaian, 1.0);
      expect(t.persenTercapai, 100);
    });
  });

  group('sisa nominal', () {
    test('selisih target - terkumpul', () {
      expect(_target(terkumpul: 400000).sisaNominal, 600000.0);
    });

    test('tidak pernah negatif saat target terlampaui', () {
      expect(_target(target: 1000, terkumpul: 5000).sisaNominal, 0.0);
    });
  });

  group('sisa hari & saran alokasi harian', () {
    test('tenggat 10 hari lagi', () {
      expect(_target(tenggat: _hariIniPlus(10)).sisaHari, 10);
    });

    test('tenggat hari ini = 0 hari', () {
      expect(_target(tenggat: _hariIniPlus(0)).sisaHari, 0);
    });

    test('tenggat sudah lewat tidak negatif', () {
      expect(_target(tenggat: _hariIniPlus(-5)).sisaHari, 0);
    });

    test('saran alokasi = sisa nominal / sisa hari', () {
      final t = _target(target: 1000000, terkumpul: 0, tenggat: _hariIniPlus(10));
      expect(t.saranAlokasiHarian, closeTo(100000.0, 0.001));
    });

    test('tenggat hari ini / lewat: dibagi 1 (bukan dibagi 0)', () {
      final t = _target(target: 500000, terkumpul: 100000, tenggat: _hariIniPlus(0));
      expect(t.saranAlokasiHarian, 400000.0);
      final lewat = _target(target: 500000, terkumpul: 100000, tenggat: _hariIniPlus(-3));
      expect(lewat.saranAlokasiHarian, 400000.0);
    });

    test('target sudah tercapai -> saran alokasi 0', () {
      final t = _target(target: 1000, terkumpul: 1000, tenggat: _hariIniPlus(5));
      expect(t.saranAlokasiHarian, 0.0);
    });
  });
}
