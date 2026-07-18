// Mobile implementation: save to temp dir then share using share_plus
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> saveAndShare({
  required List<int> bytes,
  required String fileName,
  String? shareText,
  String? shareSubject,
  DateTime? date,
  DateFormat? dateFormatter,
}) async {
  final Directory tempDir = await getTemporaryDirectory();
  final String filePath = '${tempDir.path}/$fileName';
  final File file = File(filePath);
  await file.writeAsBytes(bytes);

  final text = shareText ?? 
      (date != null && dateFormatter != null
          ? 'Laporan pengeluaran tanggal ${dateFormatter.format(date)}'
          : 'Laporan pengeluaran');

  final subject = shareSubject ?? 
      (date != null && dateFormatter != null
          ? 'Laporan Pengeluaran - ${dateFormatter.format(date)}'
          : 'Laporan Pengeluaran');

  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(filePath)],
      text: text,
      subject: subject,
    ),
  );
}
