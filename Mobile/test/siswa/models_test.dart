import 'package:flutter_test/flutter_test.dart';
import 'package:projek/shared/models/jadwal_item.dart';
import 'package:projek/siswa/models/materi_item.dart';
import 'package:projek/shared/models/nilai_semester_item.dart';
import 'package:projek/siswa/models/tugas_item.dart';
import 'package:projek/siswa/models/tugas_ringkasan.dart';
import 'package:projek/core/utils/formatters.dart';

void main() {
  group('JadwalItem.fromGraphql', () {
    test('memetakan relasi mapel dan guru serta memangkas detik', () {
      final item = JadwalItem.fromGraphql({
        'id': 7,
        'hari': 'rabu',
        'jamMulai': '07:30:00',
        'jamSelesai': '09:00:00',
        'ruang': 'R. 204',
        'mataPelajaran': {'namaMapel': 'Matematika Wajib'},
        'guru': {'nama': 'Drs. Hermawan'},
      });

      expect(item.id, 7);
      expect(item.hari, 'rabu');
      expect(item.jamMulai, '07:30');
      expect(item.jamSelesai, '09:00');
      expect(item.ruang, 'R. 204');
      expect(item.mataPelajaran, 'Matematika Wajib');
      expect(item.guru, 'Drs. Hermawan');
    });

    test('memakai nilai aman saat relasi tidak lengkap', () {
      final item = JadwalItem.fromGraphql({
        'id': 1,
        'jamMulai': null,
        'jamSelesai': null,
      });

      expect(item.jamMulai, '');
      expect(item.jamSelesai, '');
      expect(item.ruang, isNull);
      expect(item.mataPelajaran, 'Mata pelajaran');
      expect(item.guru, '');
    });
  });

  group('statusJadwal', () {
    final sekarang = DateTime(2026, 1, 1, 8, 0);

    test('berlangsung saat waktu berada di antara jam mulai dan selesai', () {
      expect(
        statusJadwal(
          jamMulai: '07:30',
          jamSelesai: '09:00',
          sekarang: sekarang,
        ),
        StatusJadwal.berlangsung,
      );
    });

    test('selesai saat jam selesai sudah lewat', () {
      expect(
        statusJadwal(
          jamMulai: '06:30',
          jamSelesai: '07:00',
          sekarang: sekarang,
        ),
        StatusJadwal.selesai,
      );
    });

    test('akan datang saat jam mulai belum tiba', () {
      expect(
        statusJadwal(
          jamMulai: '09:15',
          jamSelesai: '10:45',
          sekarang: sekarang,
        ),
        StatusJadwal.akanDatang,
      );
    });

    test('format jam tidak valid dianggap akan datang', () {
      expect(
        statusJadwal(
          jamMulai: '',
          jamSelesai: '',
          sekarang: sekarang,
        ),
        StatusJadwal.akanDatang,
      );
    });
  });

  test('namaHariIndonesia mengikuti urutan DateTime.weekday', () {
    expect(namaHariIndonesia(DateTime(2026, 1, 5)), 'senin');
    expect(namaHariIndonesia(DateTime(2026, 1, 7)), 'rabu');
    expect(namaHariIndonesia(DateTime(2026, 1, 11)), 'minggu');
  });

  group('TugasRingkasan', () {
    test('menghitung tugas yang belum dikumpulkan', () {
      const ringkasan = TugasRingkasan(total: 5, terkumpul: 2);

      expect(ringkasan.tertunda, 3);
      expect(ringkasan.kosong, isFalse);
    });

    test('tidak menghasilkan angka negatif saat pengumpulan berlebih', () {
      const ringkasan = TugasRingkasan(total: 2, terkumpul: 4);

      expect(ringkasan.tertunda, 0);
    });

    test('menandai kelas tanpa tugas sebagai kosong', () {
      const ringkasan = TugasRingkasan(total: 0, terkumpul: 0);

      expect(ringkasan.tertunda, 0);
      expect(ringkasan.kosong, isTrue);
    });
  });

  group('NilaiSemesterItem.fromJson', () {
    test('membaca nilai desimal dan relasi mata pelajaran', () {
      final item = NilaiSemesterItem.fromJson({
        'id': 9,
        'semester': 'ganjil',
        'nilai': '88.50',
        'status_lulus': 'lulus',
        'catatan_guru': 'Baik.',
        'mata_pelajaran': {'nama_mapel': 'Matematika Wajib'},
      });

      expect(item.id, 9);
      expect(item.semester, 'ganjil');
      expect(item.nilai, 88.5);
      expect(item.mataPelajaran, 'Matematika Wajib');
      expect(item.statusLulus, 'lulus');
      expect(item.catatanGuru, 'Baik.');
    });

    test('memakai nilai aman saat data tidak lengkap', () {
      final item = NilaiSemesterItem.fromJson({'id': 1, 'nilai': null});

      expect(item.semester, '');
      expect(item.nilai, isNull);
      expect(item.mataPelajaran, 'Mata pelajaran');
    });
  });

  group('RingkasanNilai', () {
    test('menghitung rata-rata dari nilai yang tersedia', () {
      final ringkasan = RingkasanNilai.dari([
        const NilaiSemesterItem(
          id: 1,
          semester: 'ganjil',
          mataPelajaran: 'Matematika',
          nilai: 90,
        ),
        const NilaiSemesterItem(
          id: 2,
          semester: 'ganjil',
          mataPelajaran: 'Fisika',
          nilai: 87,
        ),
      ]);

      expect(ringkasan.rataRata, 88.5);
      expect(ringkasan.jumlah, 2);
      expect(ringkasan.predikat, 'A');
    });

    test('mengabaikan nilai kosong dan memakai predikat sesuai ambang', () {
      final ringkasan = RingkasanNilai.dari([
        const NilaiSemesterItem(
          id: 1,
          semester: 'ganjil',
          mataPelajaran: 'Matematika',
          nilai: 70,
        ),
        const NilaiSemesterItem(
          id: 2,
          semester: 'ganjil',
          mataPelajaran: 'Fisika',
        ),
      ]);

      expect(ringkasan.rataRata, 70);
      expect(ringkasan.jumlah, 1);
      expect(ringkasan.predikat, 'C');
    });

    test('predikat kosong saat belum ada nilai', () {
      final ringkasan = RingkasanNilai.dari(const []);

      expect(ringkasan.rataRata, isNull);
      expect(ringkasan.jumlah, 0);
      expect(ringkasan.predikat, '—');
    });
  });

  group('formatter pendukung jadwal', () {
    test('tahun ajaran berganti pada Juli', () {
      expect(AppFormatters.tahunAjaran(DateTime(2026, 6, 30)), '2025/2026');
      expect(AppFormatters.tahunAjaran(DateTime(2026, 7, 1)), '2026/2027');
    });

    test('minggu ke dihitung per tujuh hari', () {
      expect(AppFormatters.mingguKe(DateTime(2026, 1, 1)), 1);
      expect(AppFormatters.mingguKe(DateTime(2026, 1, 8)), 2);
      expect(AppFormatters.mingguKe(DateTime(2026, 1, 26)), 4);
    });

    test('singkatan hari memakai huruf kapital', () {
      expect(AppFormatters.hariSingkat(DateTime(2026, 1, 5)), 'SEN');
      expect(AppFormatters.hariSingkat(DateTime(2026, 1, 7)), 'RAB');
    });
  });

  group('MateriItem.fromJson', () {
    test('memetakan relasi mapel, guru, dan lampiran', () {
      final item = MateriItem.fromJson({
        'id': 5,
        'judul': 'Pengantar Aljabar',
        'deskripsi': 'Bentuk aljabar.',
        'file_name': 'modul.pdf',
        'file_path': '/api/uploads/materi/modul.pdf',
        'created_at': '2026-11-02T03:00:00Z',
        'mata_pelajaran': {'nama_mapel': 'Matematika'},
        'guru': {'nama': 'Drs. Hermawan'},
      });

      expect(item.id, 5);
      expect(item.judul, 'Pengantar Aljabar');
      expect(item.mataPelajaran, 'Matematika');
      expect(item.guru, 'Drs. Hermawan');
      expect(item.fileName, 'modul.pdf');
      expect(item.punyaLampiran, isTrue);
      expect(item.createdAt, DateTime.utc(2026, 11, 2, 3));
    });

    test('memakai nilai aman saat relasi tidak lengkap', () {
      final item = MateriItem.fromJson({'id': 1});

      expect(item.judul, 'Materi');
      expect(item.mataPelajaran, 'Mata pelajaran');
      expect(item.guru, '');
      expect(item.punyaLampiran, isFalse);
      expect(item.createdAt, isNull);
    });
  });

  group('TugasItem dan statusTugas', () {
    test('menggabungkan pengumpulan dari daftar', () {
      final tugas = TugasItem.fromJson({
        'id': 3,
        'judul': 'Latihan Aljabar',
        'deadline': '2026-11-10T16:59:00Z',
        'mata_pelajaran': {'nama_mapel': 'Matematika'},
        'guru': {'nama': 'Drs. Hermawan'},
      }).denganPengumpulan(
        const PengumpulanItem(
          id: 8,
          tugasId: 3,
          status: 'dinilai',
          nilai: 78,
        ),
      );

      expect(tugas.mataPelajaran, 'Matematika');
      expect(tugas.pengumpulan?.nilai, 78);
      expect(tugas.pengumpulan?.predikat, 'B');
      expect(tugas.status(sekarang: DateTime.utc(2026, 11, 20)),
          StatusTugas.dinilai);
    });

    test('menentukan status dari tenggat dan pengumpulan', () {
      final sekarang = DateTime.utc(2026, 11, 5, 10);

      expect(
        statusTugas(
          pengumpulan: null,
          deadline: DateTime.utc(2026, 11, 6),
          sekarang: sekarang,
        ),
        StatusTugas.belumDikumpul,
      );
      expect(
        statusTugas(
          pengumpulan: null,
          deadline: DateTime.utc(2026, 11, 4),
          sekarang: sekarang,
        ),
        StatusTugas.terlambat,
      );
      expect(
        statusTugas(
          pengumpulan: const PengumpulanItem(
            id: 1,
            tugasId: 1,
            status: 'dikumpulkan',
          ),
          deadline: DateTime.utc(2026, 11, 4),
          sekarang: sekarang,
        ),
        StatusTugas.sudahDikumpul,
      );
      expect(
        statusTugas(
          pengumpulan: const PengumpulanItem(
            id: 1,
            tugasId: 1,
            status: 'terlambat',
          ),
          deadline: DateTime.utc(2026, 11, 4),
          sekarang: sekarang,
        ),
        StatusTugas.terlambat,
      );
    });

    test('terkunci hanya bila belum dikumpul dan tenggat lewat', () {
      final tugas = TugasItem(
        id: 1,
        judul: 'Essay',
        mataPelajaran: 'Bahasa Inggris',
        guru: 'Bu Dewi',
        deadline: DateTime.utc(2026, 11, 4),
      );

      expect(tugas.terkunci(sekarang: DateTime.utc(2026, 11, 5)), isTrue);
      expect(
        tugas.terkunci(sekarang: DateTime.utc(2026, 11, 3)),
        isFalse,
      );
    });
  });

  group('formatter pendukung belajar', () {
    test('semester berganti pada Juli dan Januari', () {
      expect(AppFormatters.semesterAkademik(DateTime(2026, 6, 30)), 'Genap');
      expect(AppFormatters.semesterAkademik(DateTime(2026, 7, 1)), 'Ganjil');
    });

    test('hariSama membandingkan tanggal kalender', () {
      expect(
        AppFormatters.hariSama(
          DateTime(2026, 11, 5, 8),
          DateTime(2026, 11, 5, 20),
        ),
        isTrue,
      );
      expect(
        AppFormatters.hariSama(
          DateTime(2026, 11, 5),
          DateTime(2026, 11, 6),
        ),
        isFalse,
      );
    });

    test('ukuran berkas ditampilkan ringkas', () {
      expect(AppFormatters.ukuranBerkas(500), '500 B');
      expect(AppFormatters.ukuranBerkas(2048), '2 KB');
      expect(AppFormatters.ukuranBerkas(2 * 1024 * 1024), '2,0 MB');
    });
  });
}
