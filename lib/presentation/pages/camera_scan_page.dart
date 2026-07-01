import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/models/expense_model.dart';
import 'review_page.dart';

// Mengambil API Key secara aman dari environment compile-time (--dart-define)
const String _geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

class CameraScanPage extends StatefulWidget {
  const CameraScanPage({super.key});

  @override
  State<CameraScanPage> createState() => _CameraScanPageState();
}

class _CameraScanPageState extends State<CameraScanPage> {
  final ImagePicker _picker = ImagePicker();
  bool _isProcessing = false;
  String _statusMessage = '';

  Future<void> _processImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (image == null) return;

      if (_geminiApiKey.isEmpty) {
        _showErrorDialog(
          'API Key Gemini tidak terdeteksi.\n\nHarap buat file "secrets.json" di root project '
          'dan jalankan aplikasi menggunakan command:\n'
          'flutter run --dart-define-from-file=secrets.json',
        );
        return;
      }

      setState(() {
        _isProcessing = true;
        _statusMessage = 'Menganalisis struk dengan AI...';
      });

      // Baca gambar sebagai bytes — XFile.readAsBytes() works on Web & Mobile
      final imageBytes = await image.readAsBytes();

      // Inisialisasi Gemini dengan model vision
      final model = GenerativeModel(
        model: 'gemini-2.5-flash',
        apiKey: _geminiApiKey,
      );

      // Prompt yang sangat spesifik untuk parsing struk belanja Indonesia
      const prompt = '''
Kamu adalah asisten parsing struk belanja. Analisis gambar struk ini dan ekstrak setiap item pembelian.

ATURAN PARSING:
1. Fokus hanya pada BARANG/PRODUK yang dibeli, bukan baris subtotal, total, pajak, diskon, kembalian, atau keterangan lainnya
2. Nama barang bisa terdiri dari beberapa baris — gabungkan menjadi SATU nama lengkap
3. Qty (jumlah) biasanya ada pola seperti "1x", "2 x", atau angka sebelum nama barang
4. Harga adalah nilai rupiah untuk SATU item tersebut
5. Abaikan baris seperti: Total, Subtotal, Grand Total, Diskon, Pajak, PPN, Cash, Tunai, Kembali, kembalian, Pilihan, Catatan, Telor Bebek, Daging Sapi (jika merupakan catatan/topping, bukan nama barang utama)

KRITERIA HARGA:
- Harga biasanya berbentuk "Rp65.000", "Rp 60.000", "65000", "65.000" dll
- Harga satu baris produk, BUKAN total keseluruhan

OUTPUT: Kembalikan HANYA JSON array berikut, tanpa teks lain sama sekali:
[
  {
    "itemName": "Nama lengkap barang",
    "quantity": 1,
    "price": 65000
  }
]

Jika tidak ada item yang bisa diidentifikasi, kembalikan: []
''';

      final content = [
        Content.multi([TextPart(prompt), DataPart('image/jpeg', imageBytes)]),
      ];

      setState(() => _statusMessage = 'Memproses hasil AI...');
      final response = await model.generateContent(content);
      final responseText = response.text ?? '';

      // Ekstrak JSON dari response
      final jsonStr = _extractJson(responseText);
      if (jsonStr == null) {
        _showErrorDialog(
          'AI tidak dapat membaca struk ini dengan jelas. Coba ambil foto ulang dengan pencahayaan lebih baik.',
        );
        return;
      }

      final List<dynamic> parsedList = jsonDecode(jsonStr);
      final List<ExpenseModel> items = parsedList
          .map((item) {
            return ExpenseModel(
              id: '',
              date: DateTime.now(),
              category: 'Makanan',
              itemName: item['itemName']?.toString() ?? '',
              quantity: (item['quantity'] as num?)?.toInt() ?? 1,
              price: (item['price'] as num?)?.toInt() ?? 0,
              total:
                  ((item['quantity'] as num?)?.toInt() ?? 1) *
                  ((item['price'] as num?)?.toInt() ?? 0),
            );
          })
          .where((e) => e.itemName.isNotEmpty && e.price > 0)
          .toList();

      if (mounted) {
        setState(() => _isProcessing = false);
        if (items.isEmpty) {
          _showErrorDialog(
            'AI tidak menemukan item belanjaan di struk ini. Pastikan foto jelas dan struk terlihat sempurna.',
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => ReviewPage(initialItems: items)),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        _showErrorDialog('Terjadi kesalahan: ${e.toString()}');
      }
    }
  }

  // Ekstrak blok JSON dari response teks AI
  String? _extractJson(String text) {
    final startIndex = text.indexOf('[');
    final endIndex = text.lastIndexOf(']');
    if (startIndex == -1 || endIndex == -1 || endIndex <= startIndex) {
      return null;
    }
    return text.substring(startIndex, endIndex + 1);
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 26),
            SizedBox(width: 8),
            Expanded(child: Text('Gagal Membaca Struk')),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Coba Lagi',
              style: TextStyle(color: Color(0xFF6C63FF)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Scan Struk Belanja',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF6C63FF),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF6C63FF), Color(0xFF8F8CF2)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: _isProcessing
              ? Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  child: Padding(
                    padding: const EdgeInsets.all(36.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Color(0xFF6C63FF),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'AI Sedang Membaca Struk',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2C3A59),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _statusMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Ilustrasi
                      Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.document_scanner,
                          size: 72,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Badge AI
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome,
                              color: Colors.white,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Powered by Gemini AI',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      const Text(
                        'Pindai Struk Belanja',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'AI kami akan mendeteksi nama barang dan harga secara akurat — bahkan untuk nama barang multi-baris.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xEEFFFFFF),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 48),

                      // Tombol Kamera
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF6C63FF),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 4,
                          ),
                          icon: const Icon(Icons.photo_camera, size: 24),
                          label: const Text(
                            'AMBIL FOTO DENGAN KAMERA',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () => _processImage(ImageSource.camera),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Tombol Galeri
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(
                              color: Colors.white,
                              width: 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.photo_library, size: 24),
                          label: const Text(
                            'PILIH DARI GALERI FOTO',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () => _processImage(ImageSource.gallery),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
