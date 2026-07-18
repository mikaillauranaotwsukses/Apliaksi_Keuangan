// Web implementation: trigger browser download using package:web
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:web/web.dart' as web;

Future<void> saveAndShare({
  required List<int> bytes,
  required String fileName,
  String? shareText,
  String? shareSubject,
  DateTime? date,
  DateFormat? dateFormatter,
}) async {
  // Konversi List<int> ke Uint8List lalu ke JSArray
  final uint8list = Uint8List.fromList(bytes);

  // Buat Blob dari bytes Excel
  final blobParts = [uint8list.toJS].toJS;
  final blobOptions = web.BlobPropertyBag(
    type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  );
  final blob = web.Blob(blobParts, blobOptions);

  // Buat URL objek dan trigger download
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement;
  anchor.href = url;
  anchor.setAttribute('download', fileName);
  anchor.click();
  web.URL.revokeObjectURL(url);
}
