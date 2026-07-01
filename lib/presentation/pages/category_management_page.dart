import 'package:flutter/material.dart';
import '../../data/models/category_model.dart';
import '../controllers/expense_controller.dart';
import '../widgets/neo_card.dart';

class CategoryManagementPage extends StatefulWidget {
  const CategoryManagementPage({super.key});

  @override
  State<CategoryManagementPage> createState() => _CategoryManagementPageState();
}

class _CategoryManagementPageState extends State<CategoryManagementPage> {
  final _controller = ExpenseController();

  // Daftar ikon yang tersedia untuk dipilih oleh user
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

  IconData _getIconData(String key) {
    return _availableIcons[key] ?? Icons.category;
  }

  void _showAddDialog() {
    final textController = TextEditingController();
    String selectedIconKey = 'category'; // Default icon

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF9F7F1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
        ),
        title: const Text(
          'TAMBAH KATEGORI',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF1D1D1D)),
        ),
        content: StatefulBuilder(
          builder: (context, setDialogState) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: textController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'Nama kategori baru',
                      prefixIcon: Icon(Icons.category_outlined, color: Color(0xFF1D1D1D)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'PILIH IKON KATEGORI',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      color: Color(0xFF7D8C9C),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Grid Ikon Neo-Brutalist
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _availableIcons.entries.map((entry) {
                      final isSelected = selectedIconKey == entry.key;
                      return InkWell(
                        onTap: () {
                          setDialogState(() {
                            selectedIconKey = entry.key;
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFFFFDE43) : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFF1D1D1D),
                              width: 2.5,
                            ),
                            boxShadow: isSelected
                                ? const [BoxShadow(color: Color(0xFF1D1D1D), offset: Offset(2, 2))]
                                : null,
                          ),
                          child: Icon(
                            entry.value,
                            color: const Color(0xFF1D1D1D),
                            size: 24,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('BATAL', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFDE43), // Mustard Yellow
              foregroundColor: const Color(0xFF1D1D1D),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: Color(0xFF1D1D1D), width: 2.5),
              ),
            ),
            onPressed: () async {
              final name = textController.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              await _controller.addCategory(name, selectedIconKey);
            },
            child: const Text('SIMPAN', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(CategoryModel category) {
    final textController = TextEditingController(text: category.name);
    String selectedIconKey = category.iconKey;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF9F7F1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
        ),
        title: const Text(
          'EDIT KATEGORI',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF1D1D1D)),
        ),
        content: StatefulBuilder(
          builder: (context, setDialogState) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: textController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.edit_outlined, color: Color(0xFF1D1D1D)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'PILIH IKON KATEGORI',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      color: Color(0xFF7D8C9C),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Grid Ikon Neo-Brutalist
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _availableIcons.entries.map((entry) {
                      final isSelected = selectedIconKey == entry.key;
                      return InkWell(
                        onTap: () {
                          setDialogState(() {
                            selectedIconKey = entry.key;
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFFFFDE43) : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFF1D1D1D),
                              width: 2.5,
                            ),
                            boxShadow: isSelected
                                ? const [BoxShadow(color: Color(0xFF1D1D1D), offset: Offset(2, 2))]
                                : null,
                          ),
                          child: Icon(
                            entry.value,
                            color: const Color(0xFF1D1D1D),
                            size: 24,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('BATAL', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFDE43), // Mustard Yellow
              foregroundColor: const Color(0xFF1D1D1D),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: Color(0xFF1D1D1D), width: 2.5),
              ),
            ),
            onPressed: () async {
              final name = textController.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              await _controller.updateCategory(category.id, name, selectedIconKey);
            },
            child: const Text('SIMPAN', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(CategoryModel category) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF9F7F1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
        ),
        title: const Text('HAPUS KATEGORI?', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF1D1D1D))),
        content: Text(
          'Yakin ingin menghapus kategori "${category.name}"?\n\nTransaksi yang sudah menggunakan kategori ini tidak terpengaruh.',
          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D1D1D)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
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
            onPressed: () async {
              Navigator.pop(ctx);
              await _controller.deleteCategory(category.id);
            },
            child: const Text('HAPUS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
          'KELOLA KATEGORI',
          style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 18, letterSpacing: 0.8),
        ),
        backgroundColor: const Color(0xFF6C63FF),
        elevation: 0,
        shape: const Border(
          bottom: BorderSide(color: Color(0xFF1D1D1D), width: 3.5),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        backgroundColor: const Color(0xFFFFDE43), // Mustard Yellow
        foregroundColor: const Color(0xFF1D1D1D),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF1D1D1D), width: 3),
        ),
        icon: const Icon(Icons.add, color: Color(0xFF1D1D1D), size: 24),
        label: const Text(
          'TAMBAH KATEGORI',
          style: TextStyle(color: Color(0xFF1D1D1D), fontWeight: FontWeight.w900, letterSpacing: 0.5),
        ),
      ),
      body: Stack(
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
          StreamBuilder<List<CategoryModel>>(
            stream: _controller.categoriesStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6C63FF)),
                  ),
                );
              }

              final categories = snapshot.data ?? [];

              if (categories.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: NeoCard(
                      color: Colors.white,
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.category_outlined, size: 56, color: Color(0xFF7D8C9C)),
                          const SizedBox(height: 16),
                          const Text(
                            'BELUM ADA KATEGORI',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1D1D1D)),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Tekan tombol + di bawah untuk menambah kategori baru.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF7D8C9C), fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final category = categories[index];
                  return NeoCard(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                          _getIconData(category.iconKey),
                          color: const Color(0xFF6C63FF),
                        ),
                      ),
                      title: Text(
                        category.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: Color(0xFF1D1D1D),
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () => _showEditDialog(category),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFDE43),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFF1D1D1D), width: 2),
                              ),
                              child: const Icon(Icons.edit_outlined, color: Color(0xFF1D1D1D), size: 20),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => _showDeleteDialog(category),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF5A5A),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFF1D1D1D), width: 2),
                              ),
                              child: const Icon(Icons.delete_outline, color: Colors.white, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
