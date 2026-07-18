import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/models/category_model.dart';
import '../../data/models/expense_model.dart';
import '../controllers/expense_controller.dart';
import '../widgets/neo_button.dart';
import '../widgets/neo_card.dart';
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
  final _expenseController = ExpenseController();

  bool _isProcessing = false;
  String _statusMessage = '';
  List<CategoryModel> _userCategories = [];
  String _selectedCategoryOption = 'ai_suggest'; // Default: AI Suggestion

  @override
  void initState() {
    super.initState();
    // Dengarkan perubahan kategori secara realtime dari Firestore
    _expenseController.categoriesStream.listen((categories) {
      if (mounted) {
        setState(() {
          _userCategories = categories;
        });
      }
    });
  }

  @override
  void dispose() {
    _expenseController.dispose();
    super.dispose();
  }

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
    "price": 65000,
    "category": "Kategori barang singkat (misal: Makanan, Transportasi, Belanja, Hiburan, Tagihan, Kesehatan, Pakaian, dll)"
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
      final List<String> categoriesToCreate = [];
      final List<ExpenseModel> items = [];

      for (var item in parsedList) {
        final name = item['itemName']?.toString() ?? '';
        final qty = (item['quantity'] as num?)?.toInt() ?? 1;
        final price = (item['price'] as num?)?.toInt() ?? 0;
        
        String categoryName = 'Lain-lain';
        
        if (_selectedCategoryOption == 'ai_suggest') {
          final suggestedCat = (item['category']?.toString() ?? 'Lain-lain').trim();
          if (suggestedCat.isNotEmpty) {
            // Ubah menjadi Title Case agar konsisten (misal: Makanan)
            categoryName = suggestedCat[0].toUpperCase() + suggestedCat.substring(1);
          }
          
          // Cek apakah kategori ini sudah ada di database user (case insensitive)
          final exists = _userCategories.any(
            (c) => c.name.toLowerCase().trim() == categoryName.toLowerCase().trim()
          );
          
          if (!exists && !categoriesToCreate.contains(categoryName)) {
            categoriesToCreate.add(categoryName);
          }
        } else {
          // Gunakan kategori spesifik pilihan user
          categoryName = _selectedCategoryOption;
        }

        if (name.isNotEmpty && price > 0) {
          items.add(ExpenseModel(
            id: '',
            date: DateTime.now(),
            category: categoryName,
            itemName: name,
            quantity: qty,
            price: price,
            total: qty * price,
          ));
        }
      }

      // Jika ada kategori baru dari AI yang belum terdaftar di Firestore, buat secara otomatis
      if (_selectedCategoryOption == 'ai_suggest' && categoriesToCreate.isNotEmpty) {
        setState(() => _statusMessage = 'Menambahkan kategori baru ke database...');
        for (final newCat in categoriesToCreate) {
          await _expenseController.addCategory(newCat, 'category');
        }
      }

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
        backgroundColor: const Color(0xFFF9F7F1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFFF5A5A), size: 26),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'GAGAL MEMBACA',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF1D1D1D)),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D1D1D)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'COBA LAGI',
              style: TextStyle(color: Color(0xFF1D1D1D), fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F7F1),
      appBar: AppBar(
        title: const Text(
          'SCAN STRUK BELANJA',
          style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 18, letterSpacing: 0.8),
        ),
        backgroundColor: const Color(0xFF6C63FF),
        elevation: 0,
        shape: const Border(
          bottom: BorderSide(color: Color(0xFF1D1D1D), width: 3.5),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: _isProcessing
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: NeoCard(
                  color: Colors.white,
                  padding: const EdgeInsets.all(36.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Color(0xFF6C63FF),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'MEMPROSES STRUK',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF1D1D1D),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _statusMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF7D8C9C),
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Ilustrasi Neo-Brutalist Box (Centered)
                    Center(
                      child: NeoCard(
                        color: const Color(0xFFFFDE43), // Mustard
                        padding: const EdgeInsets.all(28),
                        rotation: -0.03,
                        child: const Icon(
                          Icons.document_scanner_outlined,
                          size: 72,
                          color: Color(0xFF1D1D1D),
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),

                    // Kategori Dropdown Selector (Neo-Brutalist)
                    const Text(
                      'KATEGORI TUJUAN SCAN',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: Color(0xFF1D1D1D),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: ValueKey(_selectedCategoryOption),
                      initialValue: _selectedCategoryOption,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'ai_suggest',
                          child: Row(
                            children: [
                              Icon(Icons.auto_awesome, color: Color(0xFF6C63FF), size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Saran/Preferensi AI',
                                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D1D1D)),
                              ),
                            ],
                          ),
                        ),
                        ..._userCategories.map((cat) {
                          return DropdownMenuItem(
                            value: cat.name,
                            child: Row(
                              children: [
                                const Icon(Icons.folder_outlined, color: Color(0xFF7D8C9C), size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  cat.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D1D1D)),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedCategoryOption = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 24),

                    // Badge AI (Centered)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF1D1D1D), width: 2),
                          boxShadow: const [
                            BoxShadow(color: Color(0xFF1D1D1D), offset: Offset(2, 2)),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome,
                              color: Color(0xFF6C63FF),
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Powered by Gemini AI',
                              style: TextStyle(
                                color: Color(0xFF1D1D1D),
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    const Center(
                      child: Text(
                        'PINDAI STRUK BELANJA',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1D1D1D),
                          letterSpacing: 0.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Pilih apakah Anda ingin memasukkan seluruh barang struk ke dalam satu kategori pilihan Anda, atau biarkan AI mendeteksi kategori yang cocok untuk setiap barang.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF7D8C9C),
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 36),

                    // Tombol Kamera
                    NeoButton(
                      color: const Color(0xFFFFDE43), // Mustard Yellow
                      onPressed: () => _processImage(ImageSource.camera),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.photo_camera, color: Color(0xFF1D1D1D), size: 22),
                          const SizedBox(width: 8),
                          Text(
                            'AMBIL FOTO KAMERA',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF1D1D1D),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Tombol Galeri
                    NeoButton(
                      color: Colors.white,
                      onPressed: () => _processImage(ImageSource.gallery),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.photo_library, color: Color(0xFF1D1D1D), size: 22),
                          const SizedBox(width: 8),
                          Text(
                            'PILIH DARI GALERI',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF1D1D1D),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
