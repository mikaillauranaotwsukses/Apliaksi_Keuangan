import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../../data/models/expense_model.dart';

// Import platform-specific libs hanya saat dibutuhkan
import 'excel_exporter_mobile.dart'
    if (dart.library.html) 'excel_exporter_web.dart' as platform_save;

class ExcelExporter {
  static final _currencyFormatter = NumberFormat.decimalPattern('id');
  static final _dateFormatter = DateFormat('dd-MM-yyyy');

  // Export per hari, setiap kategori punya sheet sendiri
  static Future<void> exportByDayAndShare(
    List<ExpenseModel> expenses,
    DateTime date,
  ) async {
    if (expenses.isEmpty) {
      throw Exception('Tidak ada data pengeluaran untuk tanggal ini.');
    }

    final excel = Excel.createExcel();

    // Kelompokkan pengeluaran per kategori
    final Map<String, List<ExpenseModel>> byCategory = {};
    for (final expense in expenses) {
      byCategory.putIfAbsent(expense.category, () => []).add(expense);
    }

    // Hapus sheet default 'Sheet1' yang dibuat otomatis oleh library
    if (excel.getDefaultSheet() != null) {
      excel.delete(excel.getDefaultSheet()!);
    }

    // Buat sheet per kategori
    final Map<String, int> categoryTotals = {};
    for (final entry in byCategory.entries) {
      final categoryName = entry.key;
      final items = entry.value;
      final sheet = excel[categoryName];

      // ── Header sheet ──
      _addHeaderRow(sheet, [
        'No',
        'Nama Barang',
        'Qty',
        'Harga Satuan',
        'Total',
      ]);

      // ── Baris data ──
      int no = 1;
      int categoryTotal = 0;
      for (final item in items) {
        sheet.appendRow([
          IntCellValue(no++),
          TextCellValue(item.itemName),
          IntCellValue(item.quantity),
          TextCellValue('Rp ${_currencyFormatter.format(item.price)}'),
          TextCellValue('Rp ${_currencyFormatter.format(item.total)}'),
        ]);
        categoryTotal += item.total;
      }

      // ── Baris total per kategori ──
      sheet.appendRow([
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue('TOTAL'),
        TextCellValue('Rp ${_currencyFormatter.format(categoryTotal)}'),
      ]);

      categoryTotals[categoryName] = categoryTotal;
    }

    // ── Sheet Ringkasan ──
    final summarySheet = excel['Ringkasan'];
    _addHeaderRow(summarySheet, ['Kategori', 'Total Pengeluaran']);

    int grandTotal = 0;
    for (final entry in categoryTotals.entries) {
      summarySheet.appendRow([
        TextCellValue(entry.key),
        TextCellValue('Rp ${_currencyFormatter.format(entry.value)}'),
      ]);
      grandTotal += entry.value;
    }

    summarySheet.appendRow([
      TextCellValue('GRAND TOTAL'),
      TextCellValue('Rp ${_currencyFormatter.format(grandTotal)}'),
    ]);

    // Simpan bytes
    final List<int>? fileBytes = excel.save();
    if (fileBytes == null) {
      throw Exception('Gagal membuat file Excel di memori.');
    }

    final String dateStr = _dateFormatter.format(date).replaceAll('-', '_');
    final String fileName = 'Pengeluaran_$dateStr.xlsx';

    // Platform-aware: Web → download browser, Mobile → share sheet
    await platform_save.saveAndShare(
      bytes: fileBytes,
      fileName: fileName,
      date: date,
      dateFormatter: _dateFormatter,
    );
  }

  static void _addHeaderRow(Sheet sheet, List<String> headers) {
    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());
  }
}
