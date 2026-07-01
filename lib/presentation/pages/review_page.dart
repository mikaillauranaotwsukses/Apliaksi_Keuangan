import 'package:flutter/material.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/expense_model.dart';
import '../controllers/expense_controller.dart';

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

  final List<String> _categories = [
    'Makanan',
    'Transportasi',
    'Belanja',
    'Hiburan',
    'Tagihan',
    'Kesehatan',
    'Lain-lain',
  ];

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.initialItems);
    
    // Inisialisasi controller untuk setiap form item
    _nameControllers = _items.map((item) => TextEditingController(text: item.itemName)).toList();
    _qtyControllers = _items.map((item) => TextEditingController(text: item.quantity.toString())).toList();
    _priceControllers = _items.map((item) => TextEditingController(text: CurrencyUtils.formatRibuan(item.price))).toList();
    
    _expenseController.addListener(_onControllerStateChange);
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
            content: Text('Item ke-${i + 1} (${_items[i].itemName.isEmpty ? "Tanpa nama" : _items[i].itemName}) nama/harga tidak valid.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      
      finalExpenses.add(_items[i].copyWith(
        itemName: name,
        quantity: qty,
        price: price,
        total: qty * price,
      ));
    }

    if (finalExpenses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada item untuk disimpan.'),
          backgroundColor: Colors.orange,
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
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan ke Firestore: ${_expenseController.errorMessage}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Review Struk Belanja',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF6C63FF),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          // Background Gradient Dekoratif
          Container(
            height: 120,
            decoration: const BoxDecoration(
              color: Color(0xFF6C63FF),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
          ),
          
          _items.isEmpty
              ? Center(
                  child: Card(
                    margin: const EdgeInsets.all(24.0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.inbox_outlined, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text(
                            'Semua Item Dihapus',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Silakan kembali dan lakukan scanning ulang struk belanja Anda.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6C63FF),
                            ),
                            onPressed: () => Navigator.pop(context),
                            child: const Text('KEMBALI', style: TextStyle(color: Colors.white)),
                          )
                        ],
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 80.0),
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          return Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            margin: const EdgeInsets.only(bottom: 16),
                            elevation: 4,
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: const Color(0xFFEBEBFF),
                                        child: Text(
                                          '${index + 1}',
                                          style: const TextStyle(
                                            color: Color(0xFF6C63FF),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                        onPressed: () => _removeItem(index),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 20),
                                  
                                  // Form Field Nama Barang
                                  TextFormField(
                                    controller: _nameControllers[index],
                                    textCapitalization: TextCapitalization.words,
                                    decoration: const InputDecoration(
                                      labelText: 'Nama Barang',
                                      prefixIcon: Icon(Icons.shopping_bag_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  
                                  // Dropdown Kategori
                                  DropdownButtonFormField<String>(
                                    initialValue: _items[index].category,
                                    decoration: const InputDecoration(
                                      labelText: 'Kategori',
                                      prefixIcon: Icon(Icons.category_outlined),
                                    ),
                                    items: _categories.map((category) {
                                      return DropdownMenuItem<String>(
                                        value: category,
                                        child: Text(category),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      if (value != null) {
                                        _items[index] = _items[index].copyWith(category: value);
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  
                                  // Row untuk Qty dan Harga Satuan
                                  Row(
                                    children: [
                                      Expanded(
                                        flex: 2,
                                        child: TextFormField(
                                          controller: _qtyControllers[index],
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: 'Qty',
                                            prefixIcon: Icon(Icons.production_quantity_limits),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        flex: 3,
                                        child: TextFormField(
                                          controller: _priceControllers[index],
                                          keyboardType: TextInputType.number,
                                          inputFormatters: [CurrencyInputFormatter()],
                                          decoration: const InputDecoration(
                                            labelText: 'Harga Satuan',
                                            prefixText: 'Rp ',
                                            prefixIcon: Icon(Icons.payments_outlined),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
          
          // Floating Action Area di Bagian Bawah
          if (_items.isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 6,
                  ),
                  icon: const Icon(Icons.save_outlined, size: 24),
                  label: Text(
                    'SIMPAN SEMUA (${_items.length} BARANG)',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  onPressed: _expenseController.isLoading ? null : _saveAll,
                ),
              ),
            ),
            
          // Loading Overlay
          if (_expenseController.isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.4),
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 28.0, vertical: 20.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6C63FF))),
                        SizedBox(height: 16),
                        Text(
                          'Menyimpan data...',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
