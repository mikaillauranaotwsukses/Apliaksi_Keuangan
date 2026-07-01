// Mobile implementation: save to temp dir then share using share_plus
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> saveAndShare({
  required List<int> bytes,
  required String fileName,
  required DateTime date,
  required DateFormat dateFormatter,
}) async {
  final Directory tempDir = await getTemporaryDirectory();
  final String filePath = '${tempDir.path}/$fileName';
  final File file = File(filePath);
  await file.writeAsBytes(bytes);

  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(filePath)],
      text: 'Laporan pengeluaran tanggal ${dateFormatter.format(date)}',
      subject: 'Laporan Pengeluaran - ${dateFormatter.format(date)}',
    ),
  );
}
