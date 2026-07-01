import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/category_model.dart';
import '../../data/models/expense_model.dart';
import '../controllers/expense_controller.dart';
import 'camera_scan_page.dart';
import 'category_management_page.dart';
import '../../data/datasources/auth_service.dart';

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
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6C63FF),
              onPrimary: Colors.white,
              onSurface: Color(0xFF2C3A59),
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

  // Dialog untuk memilih tanggal ekspor
  Future<void> _showExportDialog() async {
    DateTime exportDate = DateTime.now();
    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: const Text('Pilih Tanggal Ekspor'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            DateFormat('EEEE, dd MMMM yyyy', 'id')
                                .format(exportDate),
                            style: const TextStyle(
                                fontWeight: FontWeight.w500),
                          ),
                          const Icon(Icons.calendar_today,
                              color: Color(0xFF6C63FF), size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal',
                      style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.download, color: Colors.white),
                  label: const Text('Ekspor Excel',
                      style: TextStyle(color: Colors.white)),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final success = await _expenseController
                        .exportExpensesByDate(exportDate);
                    if (mounted && !success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Gagal ekspor: ${_expenseController.errorMessage}'),
                          backgroundColor: Colors.redAccent,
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
            content: Text('Silakan pilih kategori terlebih dahulu'),
            backgroundColor: Colors.orange,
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
              backgroundColor: Colors.green,
            ),
          );
          _itemNameController.clear();
          _quantityController.text = '1';
          _priceController.clear();
          setState(() => _selectedDate = DateTime.now());
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Gagal menyimpan: ${_expenseController.errorMessage}'),
              backgroundColor: Colors.red,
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Logout'),
        content: const Text('Yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout',
                style: TextStyle(color: Colors.white)),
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
        // Background dekoratif
        Container(
          height: 100,
          decoration: const BoxDecoration(
            color: Color(0xFF6C63FF),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(32),
              bottomRight: Radius.circular(32),
            ),
          ),
        ),
        SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 8,
                shadowColor: const Color(0x10000000),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Detail Transaksi',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2C3A59),
                          ),
                        ),
                        const Divider(height: 24, thickness: 1.2),

                        // Pilih Tanggal
                        const Text('Pilih Tanggal',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF7D8C9C))),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => _selectDate(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              border:
                                  Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(formattedDate,
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF2C3A59))),
                                const Icon(Icons.calendar_today,
                                    color: Color(0xFF6C63FF)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Dropdown Kategori (Dinamis dari Firestore)
                        const Text('Kategori Pengeluaran',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF7D8C9C))),
                        const SizedBox(height: 8),
                        if (_categories.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              border:
                                  Border.all(color: Colors.orange.shade200),
                              borderRadius: BorderRadius.circular(12),
                              color: Colors.orange.shade50,
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.info_outline,
                                    color: Colors.orange, size: 18),
                                SizedBox(width: 8),
                                Text('Memuat kategori...'),
                                Spacer(),
                                SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2)),
                              ],
                            ),
                          )
                        else
                          DropdownButtonFormField<String>(
                            key: ValueKey(_selectedCategoryId),
                            initialValue: _selectedCategoryId,
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 4),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                            ),
                            items: _categories.map((cat) {
                              return DropdownMenuItem<String>(
                                  value: cat.id, child: Text(cat.name));
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                final cat = _categories
                                    .firstWhere((c) => c.id == value);
                                setState(() {
                                  _selectedCategoryId = value;
                                  _selectedCategoryName = cat.name;
                                });
                              }
                            },
                            validator: (v) =>
                                v == null ? 'Pilih kategori' : null,
                          ),
                        const SizedBox(height: 20),

                        // Nama Barang
                        const Text('Nama Barang',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF7D8C9C))),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _itemNameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            hintText: 'Misal: Kopi Susu',
                            prefixIcon: const Icon(
                                Icons.shopping_bag_outlined),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Nama barang tidak boleh kosong';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Jumlah & Harga
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                  children: [
                                    const Text('Jumlah',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF7D8C9C))),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _quantityController,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        hintText: '1',
                                        prefixIcon: const Icon(
                                            Icons.unfold_more_outlined),
                                        border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12)),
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
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Text('Harga Satuan',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF7D8C9C))),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _priceController,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        CurrencyInputFormatter()
                                      ],
                                      decoration: InputDecoration(
                                        hintText: '0',
                                        prefixText: 'Rp ',
                                        prefixIcon: const Icon(
                                            Icons.payments_outlined),
                                        border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                      ),
                                      validator: (v) {
                                        if (v == null || v.trim().isEmpty) {
                                          return 'Harga kosong';
                                        }
                                        if (CurrencyUtils.parseRibuan(v) <=
                                            0) {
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

                          // Tombol Simpan
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF6C63FF),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 2,
                              ),
                              onPressed: _expenseController.isLoading
                                  ? null
                                  : _saveTransaction,
                              child: const Text(
                                'SIMPAN TRANSAKSI',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Shortcut Scan Struk
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const CameraScanPage()),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8F8CF2), Color(0xFF6C63FF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF6C63FF).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.auto_awesome, size: 32, color: Colors.white),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Scan Struk dengan AI',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Gemini AI deteksi barang & harga otomatis dari foto struk',
                                style: TextStyle(
                                  color: Color(0xDDFFFFFF),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios,
                            color: Colors.white, size: 18),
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
            // Summary Card & Filters Section (Tetap berada di atas)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryCard(filteredExpenses),
                  const SizedBox(height: 16),
                  _buildFilterSection(),
                ],
              ),
            ),

            // List Riwayat (Scrollable)
            Expanded(
              child: filteredExpenses.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text(
                            allExpenses.isEmpty
                                ? 'Belum ada transaksi dicatat'
                                : 'Tidak ada transaksi yang cocok',
                            style: TextStyle(
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: filteredExpenses.length,
                      itemBuilder: (ctx, index) {
                        final expense = filteredExpenses[index];
                        final showHeader = index == 0 ||
                            !_isSameDay(filteredExpenses[index - 1].date,
                                expense.date);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (showHeader) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                    top: 16, bottom: 8, left: 4),
                                child: Text(
                                  _formatGroupDate(expense.date),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Color(0xFF7D8C9C),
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
        );
      },
    );
  }

  // Card Statistik di atas Riwayat
  Widget _buildSummaryCard(List<ExpenseModel> expenses) {
    int total = expenses.fold(0, (sum, item) => sum + item.total);
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: const Color(0xFF6C63FF),
      elevation: 4,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Total Pengeluaran (Filter)',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              CurrencyUtils.formatRupiah(total),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${expenses.length} Transaksi',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Text(
                  'Rata-rata: ${CurrencyUtils.formatRupiah(expenses.isEmpty ? 0 : (total / expenses.length).round())}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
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
                decoration: InputDecoration(
                  hintText: 'Cari nama barang...',
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF6C63FF)),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade200),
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
                );
                if (picked != null) {
                  setState(() {
                    _selectedHistoryDate = picked;
                  });
                }
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _selectedHistoryDate != null
                      ? const Color(0xFF6C63FF)
                      : Colors.white,
                  border: Border.all(
                    color: _selectedHistoryDate != null
                        ? const Color(0xFF6C63FF)
                        : Colors.grey.shade300,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.calendar_today,
                  color: _selectedHistoryDate != null ? Colors.white : const Color(0xFF6C63FF),
                  size: 22,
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
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
            backgroundColor: const Color(0xFF6C63FF),
            deleteIcon: const Icon(Icons.close, size: 16, color: Colors.white),
            onDeleted: () {
              setState(() {
                _selectedHistoryDate = null;
              });
            },
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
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
              final isSelected = isAll
                  ? _selectedFilterCategory == null
                  : _selectedFilterCategory == catName;

              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text(catName),
                  selected: isSelected,
                  selectedColor: const Color(0xFF6C63FF),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey.shade700,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: isSelected
                          ? Colors.transparent
                          : Colors.grey.shade300,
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
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: const Text('Hapus Transaksi?'),
            content: Text(
                'Yakin ingin menghapus catatan pengeluaran "${expense.itemName}"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal',
                    style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Hapus',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) async {
        final success =
            await _expenseController.deleteExpense(expense.id);
        if (mounted) {
          if (success) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('"${expense.itemName}" berhasil dihapus'),
                backgroundColor: Colors.green,
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    'Gagal menghapus: ${_expenseController.errorMessage}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      },
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.symmetric(vertical: 5),
        elevation: 2,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFEBEBFF),
            child: Icon(
              _getCategoryIcon(expense.category),
              color: const Color(0xFF6C63FF),
            ),
          ),
          title: Text(
            expense.itemName,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFF2C3A59),
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                expense.category,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              const SizedBox(height: 2),
              Text(
                '${expense.quantity}x @ ${CurrencyUtils.formatRupiah(expense.price)}',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
              ),
            ],
          ),
          trailing: Text(
            CurrencyUtils.formatRupiah(expense.total),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF6C63FF),
            ),
          ),
        ),
      ),
    );
  }

  // Pilih icon berdasarkan nama kategori dari Firestore, dengan fallback pencocokan teks
  IconData _getCategoryIcon(String categoryName) {
    try {
      final cat = _categories.firstWhere(
        (c) => c.name.toLowerCase() == categoryName.toLowerCase(),
      );
      return _availableIcons[cat.iconKey] ?? Icons.category;
    } catch (_) {
      // Fallback lama berbasis pencocokan kata (jika kategori dihapus atau data lama)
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
    final String formattedDate =
        DateFormat('EEEE, dd MMMM yyyy', 'id').format(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _currentIndex == 0 ? 'Catat Pengeluaran' : 'Riwayat Pengeluaran',
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 18),
            ),
            if (user != null)
              Text(
                user.displayName ?? user.email ?? '',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                ),
              ),
          ],
        ),
        backgroundColor: const Color(0xFF6C63FF),
        elevation: 0,
        actions: [
          if (_currentIndex == 0) ...[
            // Tombol Kelola Kategori
            IconButton(
              icon: const Icon(Icons.category_outlined, color: Colors.white),
              tooltip: 'Kelola Kategori',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const CategoryManagementPage()),
                );
              },
            ),
            // Tombol Scan Struk
            IconButton(
              icon: const Icon(Icons.receipt_long, color: Colors.white),
              tooltip: 'Scan Struk OCR',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const CameraScanPage()),
                );
              },
            ),
          ],
          // Tombol Ekspor Excel
          IconButton(
            icon: const Icon(Icons.file_download, color: Colors.white),
            tooltip: 'Ekspor ke Excel',
            onPressed:
                _expenseController.isLoading ? null : _showExportDialog,
          ),
          // Tombol Logout
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: const Color(0xFF6C63FF),
        unselectedItemColor: Colors.grey.shade500,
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
      // SafeArea membalut body Scaffold agar bebas clashing dengan tombol navigasi HP
      body: SafeArea(
        top: false,
        bottom: true,
        child: Stack(
          children: [
            // Pilihan view tab aktif
            _currentIndex == 0
                ? _buildInputView(formattedDate)
                : _buildHistoryView(),

            // Loading overlay
            if (_expenseController.isLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.4),
                child: const Center(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: 28.0, vertical: 20.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF6C63FF)),
                          ),
                          SizedBox(height: 16),
                          Text('Sedang memproses...',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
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
