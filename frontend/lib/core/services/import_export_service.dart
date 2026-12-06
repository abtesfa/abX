
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ImportExportService {
  Future<List<File>> importFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: false,
    );

    if (result == null) return [];

    final dir = await getApplicationDocumentsDirectory();
    final vault = Directory(p.join(dir.path, 'vault_files'));

    await vault.create(recursive: true);

    final copied = <File>[];

    for (final item in result.files) {
      final source = item.path;
      if (source == null) continue;

      final target = File(
        p.join(
          vault.path,
          '${DateTime.now().microsecondsSinceEpoch}_${p.basename(source)}',
        ),
      );

      copied.add(await File(source).copy(target.path));
    }

    return copied;
  }

  Future<void> shareFile(String path, {String? text}) async {
    await Share.shareXFiles(
      [XFile(path)],
      text: text,
    );
  }

  Future<void> shareText(String text) async {
    await Share.share(text);
  }

  Future<void> exportFile(String path) async {
    await Share.shareXFiles(
      [XFile(path)],
      text: 'Exported from abX',
    );
  }
}
