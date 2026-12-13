import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../network/api_client.dart';
import '../network/api_exception.dart';

/// Kontrak pengunduh berkas agar halaman mudah diuji tanpa plugin platform.
abstract interface class PengunduhBerkas {
  /// Unduh [path] dari API lalu buka dengan aplikasi bawaan perangkat.
  Future<String> unduhDanBuka(String path);
}

/// Implementasi nyata: unduh ke folder dokumen aplikasi lalu buka.
class OpenFilePengunduhBerkas implements PengunduhBerkas {
  OpenFilePengunduhBerkas(this._api);

  final ApiClient _api;

  @override
  Future<String> unduhDanBuka(String path) async {
    final berkas = await _api.downloadFile(path);
    final direktori = await getApplicationDocumentsDirectory();
    final folder = Directory('${direktori.path}/unduhan');
    await folder.create(recursive: true);

    final namaAman = berkas.nama.split(RegExp(r'[/\\]')).last;
    final target = File('${folder.path}/$namaAman');
    await target.writeAsBytes(berkas.bytes, flush: true);

    final hasil = await OpenFilex.open(target.path);

    if (hasil.type != ResultType.done) {
      throw ApiException(
        message: 'Berkas tersimpan di ${target.path}, '
            'tetapi tidak dapat dibuka otomatis.',
      );
    }

    return target.path;
  }
}
