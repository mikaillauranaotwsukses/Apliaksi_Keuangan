import 'package:flutter/material.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/category_model.dart';
import '../../data/models/expense_model.dart';
import '../controllers/expense_controller.dart';
import '../widgets/neo_button.dart';
import '../widgets/neo_card.dart';

class ReviewPage extends StatefulWidget {
  final List<ExpenseModel> initialItems;

  const ReviewPage({super.key, required this.initialItems});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  final _expenseController = ExpenseController();
  late List<ExpenseModel> _items;

  // Controller list untuk menyimpan input dari user secara independen
  late List<TextEditingController> _nameControllers;
  late List<TextEditingController> _qtyControllers;
  late List<TextEditingController> _priceControllers;

  List<CategoryModel> _userCategories = [];

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.initialItems);

    // Inisialisasi controller untuk setiap form item
    _nameControllers = _items
        .map((item) => TextEditingController(text: item.itemName))
        .toList();
    _qtyControllers = _items
        .map((item) => TextEditingController(text: item.quantity.toString()))
        .toList();
    _priceControllers = _items
        .map(
          (item) => TextEditingController(
            text: CurrencyUtils.formatRibuan(item.price),
          ),
        )
        .toList();

    _expenseController.addListener(_onControllerStateChange);

    // Dengarkan perubahan kategori secara realtime dari Firestore
    _expenseController.categoriesStream.listen((categories) {
      if (mounted) {
        setState(() {
          _userCategories = categories;
          // Pastikan kategori item dicocokkan dengan kategori milik user agar tidak crash
          if (categories.isNotEmpty) {
            for (int i = 0; i < _items.length; i++) {
              final matchedCategoryIndex = categories.indexWhere(
                (c) =>
                    c.name.toLowerCase().trim() ==
                    _items[i].category.toLowerCase().trim(),
              );

              if (matchedCategoryIndex != -1) {
                // Gunakan nama kategori asli dari Firestore agar case-sensitive cocok 100%
                _items[i] = _items[i].copyWith(
                  category: categories[matchedCategoryIndex].name,
                );
              } else {
                // Jika tidak ketemu sama sekali, ubah ke kategori pertama
                _items[i] = _items[i].copyWith(category: categories.first.name);
              }
            }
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
    for (var controller in _nameControllers) {
      controller.dispose();
    }
    for (var controller in _qtyControllers) {
      controller.dispose();
    }
    for (var controller in _priceControllers) {
      controller.dispose();
    }
    _expenseController.dispose();
    super.dispose();
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
      _nameControllers[index].dispose();
      _nameControllers.removeAt(index);
      _qtyControllers[index].dispose();
      _qtyControllers.removeAt(index);
      _priceControllers[index].dispose();
      _priceControllers.removeAt(index);
    });
  }

  void _saveAll() async {
    final List<ExpenseModel> finalExpenses = [];

    for (int i = 0; i < _items.length; i++) {
      final name = _nameControllers[i].text.trim();
      final qty = int.tryParse(_qtyControllers[i].text) ?? 1;
      final price = CurrencyUtils.parseRibuan(_priceControllers[i].text);

      if (name.isEmpty || price <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Item ke-${i + 1} (${_items[i].itemName.isEmpty ? "Tanpa nama" : _items[i].itemName}) nama/harga tidak valid.',
            ),
            backgroundColor: const Color(0xFFFF5A5A),
          ),
        );
        return;
      }

      finalExpenses.add(
        _items[i].copyWith(
          itemName: name,
          quantity: qty,
          price: price,
          total: qty * price,
        ),
      );
    }

    if (finalExpenses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada item untuk disimpan.'),
          backgroundColor: Color(0xFFFFDE43),
        ),
      );
      return;
    }

    final success = await _expenseController.saveExpensesBatch(finalExpenses);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Semua data struk berhasil disimpan!'),
              ],
            ),
            backgroundColor: Color(0xFF3CD070),
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menyimpan ke Firestore: ${_expenseController.errorMessage}',
            ),
            backgroundColor: const Color(0xFFFF5A5A),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F7F1),
      appBar: AppBar(
        title: const Text(
          'REVIEW STRUK AI',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: Colors.white,
            fontSize: 18,
            letterSpacing: 0.8,
          ),
        ),
        backgroundColor: const Color(0xFF6C63FF),
        elevation: 0,
        shape: const Border(
          bottom: BorderSide(color: Color(0xFF1D1D1D), width: 3.5),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          // Flat Purple Header Banner
          Container(
            height: 90,
            decoration: const BoxDecoration(
              color: Color(0xFF6C63FF),
              border: Border(
                bottom: BorderSide(color: Color(0xFF1D1D1D), width: 3),
              ),
            ),
          ),

          _items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: NeoCard(
                      color: Colors.white,
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.inbox_outlined,
                            size: 64,
                            color: Color(0xFF7D8C9C),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'SEMUA ITEM DIHAPUS',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1D1D1D),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Silakan kembali dan lakukan scanning ulang struk belanja Anda.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF7D8C9C),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 24),
                          NeoButton(
                            color: const Color(0xFFFFDE43),
                            onPressed: () => Navigator.pop(context),
                            child: const Text(
                              'KEMBALI',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1D1D1D),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.only(
                          left: 16.0,
                          right: 16.0,
                          top: 16.0,
                          bottom: 90.0,
                        ),
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          return NeoCard(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 20),
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    // Nomor Urut (Neo Style)
                                    Container(
                                      width: 32,
                                      height: 32,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFDE43),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: const Color(0xFF1D1D1D),
                                          width: 2.5,
                                        ),
                                      ),
                                      child: Text(
                                        '${index + 1}',
                                        style: const TextStyle(
                                          color: Color(0xFF1D1D1D),
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    // Tombol Delete (Red Box)
                                    GestureDetector(
                                      onTap: () => _removeItem(index),
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFF5A5A),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFF1D1D1D),
                                            width: 2,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                // Form Field Nama Barang
                                const Text(
                                  'NAMA BARANG',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                    color: Color(0xFF1D1D1D),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _nameControllers[index],
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(
                                    hintText: 'Nama barang',
                                    prefixIcon: Icon(
                                      Icons.shopping_bag_outlined,
                                      color: Color(0xFF1D1D1D),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Dropdown Kategori
                                const Text(
                                  'KATEGORI',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                    color: Color(0xFF1D1D1D),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                if (_userCategories.isEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(
                                        color: const Color(0xFF1D1D1D),
                                        width: 3,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.category_outlined,
                                          color: Color(0xFF1D1D1D),
                                        ),
                                        SizedBox(width: 12),
                                        Text(
                                          'Memuat kategori...',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1D1D1D),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  DropdownButtonFormField<String>(
                                    key: ValueKey(_items[index].category),
                                    initialValue: _items[index].category,
                                    decoration: const InputDecoration(
                                      prefixIcon: Icon(
                                        Icons.category_outlined,
                                        color: Color(0xFF1D1D1D),
                                      ),
                                    ),
                                    items: _userCategories.map((category) {
                                      return DropdownMenuItem<String>(
                                        value: category.name,
                                        child: Text(
                                          category.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1D1D1D),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      if (value != null) {
                                        _items[index] = _items[index].copyWith(
                                          category: value,
                                        );
                                      }
                                    },
                                  ),
                                const SizedBox(height: 12),

                                // Row untuk Qty dan Harga Satuan
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'QTY',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 11,
                                              color: Color(0xFF1D1D1D),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          TextFormField(
                                            controller: _qtyControllers[index],
                                            keyboardType: TextInputType.number,
                                            decoration: const InputDecoration(
                                              prefixIcon: Icon(
                                                Icons
                                                    .production_quantity_limits,
                                                color: Color(0xFF1D1D1D),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'HARGA SATUAN',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 11,
                                              color: Color(0xFF1D1D1D),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          TextFormField(
                                            controller:
                                                _priceControllers[index],
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              CurrencyInputFormatter(),
                                            ],
                                            decoration: const InputDecoration(
                                              prefixText: 'Rp ',
                                              prefixStyle: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF1D1D1D),
                                              ),
                                              prefixIcon: Icon(
                                                Icons.payments_outlined,
                                                color: Color(0xFF1D1D1D),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),

          // Sticky Bottom Submit Button
          if (_items.isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: NeoButton(
                color: const Color(0xFFFFDE43), // Mustard Yellow
                onPressed: _expenseController.isLoading ? null : _saveAll,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.save_outlined,
                      color: Color(0xFF1D1D1D),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'SIMPAN SEMUA (${_items.length} BARANG)',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1D1D1D),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Loading Overlay
          if (_expenseController.isLoading)
            Container(
              color: Colors.black.withAlpha(100),
              child: Center(
                child: NeoCard(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28.0,
                    vertical: 20.0,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Color(0xFF6C63FF),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Menyimpan data...',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1D1D1D),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
