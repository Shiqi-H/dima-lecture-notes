import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

class Slides {
  static Future<File> file(String id) async =>
      File('${(await getApplicationDocumentsDirectory()).path}/$id.pdf');
  static Future<({File file, String name})?> pick(String id) async {
    final selected = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (selected == null) return null;
    if ((await selected.length() ?? 0) > 25000000) {
      throw const FormatException();
    }
    final temp = File('${(await file(id)).path}.part');
    await selected.readAsByteStream().cast<List<int>>().pipe(temp.openWrite());
    return (file: temp, name: selected.name);
  }

  static Future<void> delete(String id) async {
    final pdf = await file(id);
    if (await pdf.exists()) await pdf.delete();
  }
}
