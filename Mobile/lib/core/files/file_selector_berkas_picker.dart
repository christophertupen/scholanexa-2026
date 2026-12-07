import 'package:file_selector/file_selector.dart';

import 'berkas_picker.dart';

/// Pemilih berkas native (GTK di Linux, dialog sistem di platform lain).
class FileSelectorPemilihBerkas implements PemilihBerkas {
  const FileSelectorPemilihBerkas();

  @override
  Future<BerkasTerpilih?> pilih() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Dokumen',
          extensions: [
            'pdf',
            'doc',
            'docx',
            'xls',
            'xlsx',
            'ppt',
            'pptx',
            'txt',
            'jpg',
            'jpeg',
            'png',
            'webp',
            'zip',
            'rar',
          ],
        ),
      ],
    );

    if (file == null) {
      return null;
    }

    return BerkasTerpilih(
      nama: file.name,
      bytes: await file.readAsBytes(),
    );
  }
}
