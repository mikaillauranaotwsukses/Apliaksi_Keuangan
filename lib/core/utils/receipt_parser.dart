import '../../data/models/expense_model.dart';

class ReceiptParser {
  // Parsing teks dari ML Kit untuk mencari barang dan harga
  static List<ExpenseModel> parseReceiptText(String text) {
    final List<ExpenseModel> items = [];
    final List<String> lines = text.split('\n');

    // Kata kunci yang harus diabaikan karena biasanya bukan barang belanjaan biasa
    final List<String> ignoreKeywords = [
      'total', 'subtotal', 'grand', 'tunai', 'cash', 'kembali', 'change', 
      'bayar', 'debit', 'credit', 'pajak', 'tax', 'disc', 'discount', 
      'promo', 'member', 'kartu', 'card', 'merchandise', 'telp', 'tanggal',
      'waktu', 'time', 'date', 'no.', 'no:', 'item', 'qty', 'harga', 'kembalian'
    ];

    // Regex untuk mendeteksi harga (angka ribuan/ratusan ribu, contoh: 50.000 atau 50000 atau Rp50.000)
    // Mencari pola angka yang berisi tanda titik pemisah ribuan atau angka bulat biasa antara 500 - 9999999
    final RegExp priceRegExp = RegExp(r'(?:rp\s*)?(\d{1,3}(?:\.\d{3})+|\d{3,7})', caseSensitive: false);

    for (var line in lines) {
      final cleanLine = line.trim();
      if (cleanLine.isEmpty) continue;

      // Cek apakah baris mengandung kata kunci abaikan
      bool shouldIgnore = false;
      for (var keyword in ignoreKeywords) {
        if (cleanLine.toLowerCase().contains(keyword)) {
          shouldIgnore = true;
          break;
        }
      }
      if (shouldIgnore) continue;

      // Cari semua pola harga di baris ini
      final matches = priceRegExp.allMatches(cleanLine).toList();
      if (matches.isEmpty) continue;

      // Ambil match harga terakhir di baris ini (biasanya harga total barang di baris tersebut berada di sebelah kanan/akhir)
      final priceMatch = matches.last.group(1);
      if (priceMatch == null) continue;

      // Parse harga ke integer
      final int totalLinePrice = int.tryParse(priceMatch.replaceAll('.', '')) ?? 0;
      if (totalLinePrice < 100) continue; // Abaikan angka kecil yang mungkin bukan harga

      // Ambil nama barang (teks di baris tersebut sebelum/sesudah harga)
      // Kita hapus bagian harga dari baris untuk mendapatkan nama barang
      String itemName = cleanLine.replaceAll(priceMatch, '').trim();
      
      // Hapus karakter non-alfanumerik di awal/akhir nama barang, serta kata 'Rp'
      itemName = itemName
          .replaceAll(RegExp(r'\brp\b', caseSensitive: false), '')
          .replaceAll(RegExp(r'[^\w\s\-\.\/]+'), '')
          .trim();

      // Deteksi quantity sederhana (misal ada pola "2x" atau " 2 ")
      int quantity = 1;
      final RegExp qtyRegExp = RegExp(r'\b(\d+)\s*[xX]\b|\b[xX]\s*(\d+)\b');
      final qtyMatch = qtyRegExp.firstMatch(itemName);
      if (qtyMatch != null) {
        final qtyStr = qtyMatch.group(1) ?? qtyMatch.group(2);
        if (qtyStr != null) {
          quantity = int.tryParse(qtyStr) ?? 1;
          // Hapus pola quantity dari nama barang
          itemName = itemName.replaceAll(qtyMatch.group(0)!, '').trim();
        }
      }

      // Bersihkan spasi ganda
      itemName = itemName.replaceAll(RegExp(r'\s+'), ' ');

      if (itemName.length > 2) {
        items.add(ExpenseModel(
          id: '',
          date: DateTime.now(),
          category: 'Makanan', // Default kategori awal
          itemName: itemName,
          quantity: quantity,
          price: (totalLinePrice / quantity).round(), // Harga satuan
          total: totalLinePrice,
        ));
      }
    }

    return items;
  }
}
