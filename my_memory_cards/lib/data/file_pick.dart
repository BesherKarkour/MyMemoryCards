import 'package:file_picker/file_picker.dart';

import '../models/upload_job.dart';

/// Opens the native picker for a book file. Only the name and size are used
/// downstream — the mock pipeline never reads the file, so content-URI
/// quirks on Android are irrelevant here.
Future<PickedBook?> pickBookFile() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['pdf', 'epub', 'docx'],
    withData: false,
  );
  final file = result?.files.single;
  if (file == null) return null;
  return PickedBook(fileName: file.name, sizeBytes: file.size);
}
