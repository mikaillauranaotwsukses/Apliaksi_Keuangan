import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/datasources/auth_service.dart';
import '../../data/models/category_model.dart';
import '../../data/models/expense_model.dart';
import '../controllers/expense_controller.dart';
import '../widgets/neo_button.dart';
import '../widgets/neo_card.dart';
import 'camera_scan_page.dart';
import 'category_management_page.dart';

class TransactionInputPage extends StatefulWidget {
  const TransactionInputPage({super.key});

  @override
  State<TransactionInputPage> createState() => _TransactionInputPageState();
}

class _TransactionInputPageState extends State<TransactionInputPage> {
  final _formKey = GlobalKey<FormState>();
  final _expenseController = ExpenseController();
  final _authService = AuthService();

  // Daftar ikon yang tersedia
  static const Map<String, IconData> _availableIcons = {
    'restaurant': Icons.restaurant,
    'local_drink': Icons.local_drink,
    'directions_car': Icons.directions_car,
    'shopping_bag': Icons.shopping_bag,
    'theater_comedy': Icons.theater_comedy,
    'receipt': Icons.receipt,
    'medical_services': Icons.medical_services,
    'school': Icons.school,
    'home': Icons.home,
    'trending_up': Icons.trending_up,
    'card_giftcard': Icons.card_giftcard,
    'category': Icons.category,
  };

  // Controllers untuk Input Transaksi
  final _itemNameController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _priceController = TextEditingController();

  // Controller untuk Pencarian Riwayat
  final _searchController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String? _selectedCategoryId;
  String? _selectedCategoryName;
  String? _selectedFilterCategory; // Kategori filter di halaman riwayat
  DateTime? _selectedHistoryDate; // Filter tanggal di halaman riwayat

  List<CategoryModel> _categories = [];
  int _currentIndex = 0; // Tab aktif: 0 = Catat, 1 = Riwayat

  @override
  void initState() {
    super.initState();
    _expenseController.addListener(_onControllerStateChange);
    // Dengarkan perubahan kategori secara realtime dari Firestore
    _expenseController.categoriesStream.listen((categories) {
      if (mounted) {
        setState(() {
          _categories = categories;

          // Jika kategori yang sedang dipilih sudah tidak ada lagi (dihapus/diedit)
          if (_selectedCategoryId != null &&
              !categories.any((c) => c.id == _selectedCategoryId)) {
            _selectedCategoryId = null;
            _selectedCategoryName = null;
          }

          // Set kategori default ke yang pertama jika belum ada yang dipilih
          if (_selectedCategoryId == null && categories.isNotEmpty) {
            _selectedCategoryId = categories.first.id;
            _selectedCategoryName = categories.first.name;
          }
        });
      }
    });
  }

  void _onControllerStateChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _expenseController.removeListener(_onControllerStateChange);
    _itemNameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _searchController.dispose();
    _expenseController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6C63FF),
              onPrimary: Colors.white,
              onSurface: Color(0xFF1D1D1D),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  // Dialog untuk memilih tanggal/kategori ekspor
  Future<void> _showExportDialog() async {
    DateTime exportDate = DateTime.now();
    String exportMode = 'day'; // 'day' atau 'category'
    String? selectedCategoryName = _categories.isNotEmpty ? _categories.first.name : null;

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFFF9F7F1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
              ),
              title: const Text(
                'EKSPOR EXCEL',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF1D1D1D)),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PILIH METODE EKSPOR',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                        color: Color(0xFF7D8C9C),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Row Selector Mode Ekspor (Neo-Brutalist Toggle)
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setDialogState(() => exportMode = 'day');
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: exportMode == 'day' ? const Color(0xFFFFDE43) : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFF1D1D1D), width: 2.5),
                                boxShadow: exportMode == 'day'
                                    ? const [BoxShadow(color: Color(0xFF1D1D1D), offset: Offset(2, 2))]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'Per Hari',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  color: Color(0xFF1D1D1D),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setDialogState(() => exportMode = 'category');
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: exportMode == 'category' ? const Color(0xFFFFDE43) : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFF1D1D1D), width: 2.5),
                                boxShadow: exportMode == 'category'
                                    ? const [BoxShadow(color: Color(0xFF1D1D1D), offset: Offset(2, 2))]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'Per Kategori',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  color: Color(0xFF1D1D1D),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Section Input Dinamis Berdasarkan Pilihan
                    if (exportMode == 'day') ...[
                      const Text(
                        'PILIH TANGGAL DATA:',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                          color: Color(0xFF7D8C9C),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: exportDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setDialogState(() => exportDate = picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: const Color(0xFF1D1D1D), width: 3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                DateFormat('EEEE, dd MMMM yyyy', 'id').format(exportDate),
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D1D1D)),
                              ),
                              const Icon(Icons.calendar_today, color: Color(0xFF6C63FF), size: 18),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      const Text(
                        'PILIH KATEGORI DATA:',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                          color: Color(0xFF7D8C9C),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_categories.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: const Color(0xFF1D1D1D), width: 3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, color: Color(0xFFFF5A5A)),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Belum ada kategori. Silakan buat kategori terlebih dahulu.',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D1D1D), fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        DropdownButtonFormField<String>(
                          key: ValueKey(selectedCategoryName),
                          initialValue: selectedCategoryName,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.category_outlined, color: Color(0xFF1D1D1D)),
                          ),
                          items: _categories.map((cat) {
                            return DropdownMenuItem<String>(
                              value: cat.name,
                              child: Text(
                                cat.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D1D1D)),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() => selectedCategoryName = val);
                            }
                          },
                        ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'BATAL',
                    style: TextStyle(color: Color(0xFF1D1D1D), fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFDE43), // Mustard
                    foregroundColor: const Color(0xFF1D1D1D),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: Color(0xFF1D1D1D), width: 2.5),
                    ),
                  ),
                  icon: const Icon(Icons.download, color: Color(0xFF1D1D1D), size: 18),
                  label: const Text('UNDUH EXCEL', style: TextStyle(fontWeight: FontWeight.w900)),
                  onPressed: () async {
                    if (exportMode == 'category' && selectedCategoryName == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Silakan pilih kategori terlebih dahulu.'),
                          backgroundColor: Color(0xFFFF5A5A),
                        ),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    
                    bool success;
                    if (exportMode == 'day') {
                      success = await _expenseController.exportExpensesByDate(exportDate);
                    } else {
                      success = await _expenseController.exportExpensesByCategory(selectedCategoryName!);
                    }

                    if (mounted && !success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Gagal ekspor: ${_expenseController.errorMessage}'),
                          backgroundColor: const Color(0xFFFF5A5A),
                        ),
                      );
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _saveTransaction() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedCategoryName == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kategori belum dipilih!'),
            backgroundColor: Color(0xFFFF5A5A),
          ),
        );
        return;
      }

      final itemName = _itemNameController.text.trim();
      final quantity = int.tryParse(_quantityController.text) ?? 1;
      final price = CurrencyUtils.parseRibuan(_priceController.text);

      final success = await _expenseController.saveExpense(
        date: _selectedDate,
        category: _selectedCategoryName!,
        itemName: itemName,
        quantity: quantity,
        price: price,
      );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Transaksi berhasil disimpan!'),
                ],
              ),
              backgroundColor: Color(0xFF3CD070),
            ),
          );
          _itemNameController.clear();
          _quantityController.text = '1';
          _priceController.clear();
          setState(() => _selectedDate = DateTime.now());
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal menyimpan: ${_expenseController.errorMessage}'),
              backgroundColor: const Color(0xFFFF5A5A),
            ),
          );
        }
      }
    }
  }

  void _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF9F7F1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
        ),
        title: const Text('KONFIRMASI', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF1D1D1D))),
        content: const Text('Yakin ingin keluar dari akun ini?', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D1D1D))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('BATAL', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5A5A),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: Color(0xFF1D1D1D), width: 2.5),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('KELUAR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _authService.logout();
    }
  }

  // ─── TABS BUILDERS ─────────────────────────────────────────────────────────

  // Tab 1: Catat (Form input asli)
  Widget _buildInputView(String formattedDate) {
    return Stack(
      children: [
        // Background banner flat Neo-Brutalist
        Container(
          height: 90,
          decoration: const BoxDecoration(
            color: Color(0xFF6C63FF),
            border: Border(
              bottom: BorderSide(color: Color(0xFF1D1D1D), width: 3),
            ),
          ),
        ),
        SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              NeoCard(
                color: Colors.white,
                padding: const EdgeInsets.all(20.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'DETAIL TRANSAKSI',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1D1D1D),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Pilih Tanggal
                      const Text(
                        'PILIH TANGGAL',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: Color(0xFF1D1D1D),
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => _selectDate(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: const Color(0xFF1D1D1D), width: 3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                formattedDate,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1D1D1D),
                                ),
                              ),
                              const Icon(Icons.calendar_today, color: Color(0xFF6C63FF)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Dropdown Kategori (Dinamis dari Firestore)
                      const Text(
                        'KATEGORI PENGELUARAN',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: Color(0xFF1D1D1D),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_categories.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFF1D1D1D), width: 3),
                            borderRadius: BorderRadius.circular(12),
                            color: const Color(0xFFFFDE43).withAlpha(40),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline, color: Color(0xFF1D1D1D), size: 18),
                              SizedBox(width: 8),
                              Text('Memuat kategori...', style: TextStyle(fontWeight: FontWeight.bold)),
                              Spacer(),
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF1D1D1D)),
                              ),
                            ],
                          ),
                        )
                      else
                        DropdownButtonFormField<String>(
                          key: ValueKey(_selectedCategoryId),
                          initialValue: _selectedCategoryId,
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
                            ),
                          ),
                          items: _categories.map((cat) {
                            return DropdownMenuItem<String>(
                              value: cat.id,
                              child: Row(
                                children: [
                                  Icon(_availableIcons[cat.iconKey] ?? Icons.category, color: const Color(0xFF6C63FF), size: 20),
                                  const SizedBox(width: 8),
                                  Text(cat.name, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D1D1D))),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              final cat = _categories.firstWhere((c) => c.id == value);
                              setState(() {
                                _selectedCategoryId = value;
                                _selectedCategoryName = cat.name;
                              });
                            }
                          },
                          validator: (v) => v == null ? 'Pilih kategori' : null,
                        ),
                      const SizedBox(height: 18),

                      // Nama Barang
                      const Text(
                        'NAMA BARANG / JASA',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: Color(0xFF1D1D1D),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _itemNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'Misal: Kopi Susu',
                          prefixIcon: Icon(Icons.shopping_bag_outlined, color: Color(0xFF1D1D1D)),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Nama barang tidak boleh kosong';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // Jumlah & Harga
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'QTY',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: Color(0xFF1D1D1D),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _quantityController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    hintText: '1',
                                    prefixIcon: Icon(Icons.unfold_more_outlined, color: Color(0xFF1D1D1D)),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) {
                                      return 'Isi qty';
                                    }
                                    final n = int.tryParse(v);
                                    if (n == null || n <= 0) {
                                      return 'Min 1';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'HARGA SATUAN',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: Color(0xFF1D1D1D),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _priceController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [CurrencyInputFormatter()],
                                  decoration: const InputDecoration(
                                    hintText: '0',
                                    prefixText: 'Rp ',
                                    prefixStyle: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D1D1D)),
                                    prefixIcon: Icon(Icons.payments_outlined, color: Color(0xFF1D1D1D)),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return 'Harga kosong';
                                    }
                                    if (CurrencyUtils.parseRibuan(v) <= 0) {
                                      return 'Harus > 0';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // Tombol Simpan (Neo Button)
                      NeoButton(
                        color: const Color(0xFF6C63FF),
                        onPressed: _expenseController.isLoading ? null : _saveTransaction,
                        child: const Text(
                          'SIMPAN TRANSAKSI',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Shortcut Scan Struk (Neo-Brutalist Banner)
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CameraScanPage()),
                  );
                },
                child: NeoCard(
                  color: const Color(0xFFFFDE43), // Mustard
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF1D1D1D), width: 2.5),
                        ),
                        child: const Icon(Icons.auto_awesome, size: 28, color: Color(0xFF1D1D1D)),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SCAN STRUK DENGAN AI',
                              style: TextStyle(
                                color: Color(0xFF1D1D1D),
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'AI mendeteksi nama barang & harga belanja otomatis dari foto struk',
                              style: TextStyle(
                                color: Color(0xFF1D1D1D),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF1D1D1D)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Tab 2: Riwayat (History / Track Record)
  Widget _buildHistoryView() {
    return StreamBuilder<List<ExpenseModel>>(
      stream: _expenseController.expensesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6C63FF)),
            ),
          );
        }

        final allExpenses = snapshot.data ?? [];

        // Filter data berdasarkan Kategori & Search Text & Tanggal
        final filteredExpenses = allExpenses.where((expense) {
          final matchSearch = expense.itemName
              .toLowerCase()
              .contains(_searchController.text.toLowerCase());
          final matchCategory = _selectedFilterCategory == null ||
              expense.category == _selectedFilterCategory;
          final matchDate = _selectedHistoryDate == null ||
              _isSameDay(expense.date, _selectedHistoryDate!);
          return matchSearch && matchCategory && matchDate;
        }).toList();

        return Column(
          children: [
            // Kartu Statistik Hero
            _buildSummaryCard(filteredExpenses),

            // Bagian Filter (Cari & Kategori)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    _buildFilterSection(),
                    const SizedBox(height: 12),
                    Expanded(
                      child: filteredExpenses.isEmpty
                          ? Center(
                              child: Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFF1D1D1D), width: 3),
                                ),
                                child: const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.search_off_outlined, size: 48, color: Color(0xFF7D8C9C)),
                                    SizedBox(height: 12),
                                    Text(
                                      'Tidak ada transaksi',
                                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF1D1D1D)),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Gunakan filter lain atau catat transaksi baru.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Color(0xFF7D8C9C), fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.only(bottom: 100),
                              itemCount: filteredExpenses.length,
                              itemBuilder: (ctx, index) {
                                final expense = filteredExpenses[index];
                                final showHeader = index == 0 ||
                                    !_isSameDay(filteredExpenses[index - 1].date, expense.date);

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (showHeader) ...[
                                      Padding(
                                        padding: const EdgeInsets.only(top: 16, bottom: 8, left: 4),
                                        child: Text(
                                          _formatGroupDate(expense.date).toUpperCase(),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13,
                                            color: Color(0xFF1D1D1D),
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      ),
                                    ],
                                    _buildHistoryItem(expense),
                                  ],
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // Card Statistik di atas Riwayat (Hero Card)
  Widget _buildSummaryCard(List<ExpenseModel> expenses) {
    int total = expenses.fold(0, (sum, item) => sum + item.total);
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: NeoCard(
        color: const Color(0xFF3CD070), // Success Lime Green
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'TOTAL PENGELUARAN (FILTER)',
              style: TextStyle(color: Color(0xFF1D1D1D), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.5),
            ),
            const SizedBox(height: 6),
            Text(
              CurrencyUtils.formatRupiah(total),
              style: const TextStyle(
                color: Color(0xFF1D1D1D),
                fontSize: 30,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('TRANSAKSI', style: TextStyle(color: Color(0xFF1D1D1D), fontSize: 9, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text('${expenses.length} Item', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF1D1D1D))),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('RATA-RATA', style: TextStyle(color: Color(0xFF1D1D1D), fontSize: 9, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyUtils.formatRupiah(expenses.isEmpty ? 0 : (total / expenses.length).round()),
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF1D1D1D)),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Filter pencarian dan chips kategori di halaman riwayat
  Widget _buildFilterSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search bar & Date Filter Row
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                style: const TextStyle(fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  hintText: 'Cari nama barang...',
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF1D1D1D)),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
                  ),
                ),
                onChanged: (val) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            // Tombol Filter Tanggal
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedHistoryDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: Color(0xFF6C63FF),
                          onPrimary: Colors.white,
                          onSurface: Color(0xFF1D1D1D),
                        ),
                      ),
                      child: child!,
                    );
                  },
                );
                if (picked != null) {
                  setState(() {
                    _selectedHistoryDate = picked;
                  });
                }
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _selectedHistoryDate != null ? const Color(0xFFFFDE43) : Colors.white,
                  border: Border.all(color: const Color(0xFF1D1D1D), width: 3),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFF1D1D1D), offset: Offset(2, 2)),
                  ],
                ),
                child: const Icon(
                  Icons.calendar_today,
                  color: Color(0xFF1D1D1D),
                  size: 20,
                ),
              ),
            ),
          ],
        ),
        if (_selectedHistoryDate != null) ...[
          const SizedBox(height: 8),
          // Chip indikator filter tanggal aktif dengan tombol hapus
          InputChip(
            label: Text(
              'Tanggal: ${DateFormat('dd MMMM yyyy', 'id').format(_selectedHistoryDate!)}',
              style: const TextStyle(color: Color(0xFF1D1D1D), fontSize: 12, fontWeight: FontWeight.bold),
            ),
            backgroundColor: const Color(0xFFFFDE43),
            deleteIcon: const Icon(Icons.close, size: 16, color: Color(0xFF1D1D1D)),
            onDeleted: () {
              setState(() {
                _selectedHistoryDate = null;
              });
            },
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: Color(0xFF1D1D1D), width: 2),
            ),
          ),
        ],
        const SizedBox(height: 12),
        // Chips Filter Kategori
        SizedBox(
          height: 38,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length + 1,
            itemBuilder: (context, index) {
              final isAll = index == 0;
              final catName = isAll ? 'Semua' : _categories[index - 1].name;
              final isSelected = isAll ? _selectedFilterCategory == null : _selectedFilterCategory == catName;

              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text(catName),
                  selected: isSelected,
                  selectedColor: const Color(0xFFFFDE43), // Mustard Active
                  labelStyle: TextStyle(
                    color: const Color(0xFF1D1D1D),
                    fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
                  ),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(
                      color: Color(0xFF1D1D1D),
                      width: 2.5,
                    ),
                  ),
                  onSelected: (selected) {
                    setState(() {
                      _selectedFilterCategory = isAll ? null : catName;
                    });
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // Tampilan Item Transaksi individual dalam List
  Widget _buildHistoryItem(ExpenseModel expense) {
    return Dismissible(
      key: Key(expense.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFF5A5A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF1D1D1D), width: 2.5),
        ),
        child: const Icon(Icons.delete, color: Colors.white, size: 28),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFFF9F7F1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
            ),
            title: const Text('HAPUS TRANSAKSI?', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF1D1D1D))),
            content: Text('Yakin ingin menghapus catatan pengeluaran "${expense.itemName}"?', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D1D1D))),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('BATAL', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5A5A),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: Color(0xFF1D1D1D), width: 2.5),
                  ),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('HAPUS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) async {
        final success = await _expenseController.deleteExpense(expense.id);
        if (mounted) {
          if (success) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('"${expense.itemName}" berhasil dihapus'),
                backgroundColor: const Color(0xFF3CD070),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Gagal menghapus: ${_expenseController.errorMessage}'),
                backgroundColor: const Color(0xFFFF5A5A),
              ),
            );
          }
        }
      },
      child: NeoCard(
        color: Colors.white,
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFEBEBFF),
              border: Border.all(color: const Color(0xFF1D1D1D), width: 2.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _getCategoryIcon(expense.category),
              color: const Color(0xFF6C63FF),
              size: 24,
            ),
          ),
          title: Text(
            expense.itemName,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: Color(0xFF1D1D1D),
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                expense.category.toUpperCase(),
                style: const TextStyle(color: Color(0xFF7D8C9C), fontSize: 10, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(
                '${expense.quantity}x @ ${CurrencyUtils.formatRupiah(expense.price)}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          trailing: Text(
            CurrencyUtils.formatRupiah(expense.total),
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: Color(0xFF6C63FF),
            ),
          ),
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String categoryName) {
    try {
      final cat = _categories.firstWhere(
        (c) => c.name.toLowerCase() == categoryName.toLowerCase(),
      );
      return _availableIcons[cat.iconKey] ?? Icons.category;
    } catch (_) {
      final lower = categoryName.toLowerCase();
      if (lower.contains('makan')) return Icons.restaurant;
      if (lower.contains('minum')) return Icons.local_drink;
      if (lower.contains('transport')) return Icons.directions_car;
      if (lower.contains('belanja')) return Icons.shopping_bag;
      if (lower.contains('hiburan')) return Icons.theater_comedy;
      if (lower.contains('tagihan')) return Icons.receipt;
      if (lower.contains('sehat')) return Icons.medical_services;
      if (lower.contains('didik') || lower.contains('sekolah')) {
        return Icons.school;
      }
      return Icons.payments; // default
    }
  }

  bool _isSameDay(DateTime d1, DateTime d2) {
    return d1.year == d2.year && d1.month == d2.month && d1.day == d2.day;
  }

  String _formatGroupDate(DateTime date) {
    final now = DateTime.now();
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    if (_isSameDay(date, now)) {
      return 'Hari Ini';
    } else if (_isSameDay(date, yesterday)) {
      return 'Kemarin';
    } else {
      return DateFormat('EEEE, dd MMMM yyyy', 'id').format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final String formattedDate = DateFormat('EEEE, dd MMMM yyyy', 'id').format(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _currentIndex == 0 ? 'DOMPETKU' : 'RIWAYAT BELANJA',
              style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 18, letterSpacing: 0.8),
            ),
            if (user != null)
              Text(
                user.displayName ?? user.email ?? '',
                style: TextStyle(
                  color: Colors.white.withAlpha(210),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        backgroundColor: const Color(0xFF6C63FF),
        elevation: 0,
        shape: const Border(
          bottom: BorderSide(color: Color(0xFF1D1D1D), width: 3.5),
        ),
        actions: [
          if (_currentIndex == 0) ...[
            IconButton(
              icon: const Icon(Icons.category_outlined, color: Colors.white),
              tooltip: 'Kelola Kategori',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CategoryManagementPage()),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.auto_awesome, color: Colors.white),
              tooltip: 'Scan Struk OCR',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CameraScanPage()),
                );
              },
            ),
          ],
          IconButton(
            icon: const Icon(Icons.download, color: Colors.white),
            tooltip: 'Ekspor Excel',
            onPressed: _expenseController.isLoading ? null : _showExportDialog,
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: Color(0xFF1D1D1D), width: 3.5),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          selectedItemColor: const Color(0xFF6C63FF),
          unselectedItemColor: const Color(0xFF7D8C9C),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
          backgroundColor: Colors.white,
          elevation: 0,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.edit_document),
              label: 'Catat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history),
              label: 'Riwayat',
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: Stack(
          children: [
            _currentIndex == 0 ? _buildInputView(formattedDate) : _buildHistoryView(),
            if (_expenseController.isLoading)
              Container(
                color: Colors.black.withAlpha(100),
                child: Center(
                  child: NeoCard(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 20.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6C63FF)),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Mengekspor data...',
                          style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF1D1D1D)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
