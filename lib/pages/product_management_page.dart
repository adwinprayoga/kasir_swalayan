// File: lib/pages/product_management_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';
import 'main_page.dart';

class ProductManagementPage extends StatelessWidget {
  const ProductManagementPage({super.key});

  String _rupiah(num amount) =>
      'Rp ${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

  Future<void> _showProductForm(
    BuildContext context, {
    StoreProduct? existing,
  }) async {
    final idCtrl = TextEditingController(
      text: existing?.id ??
          'BRG${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}',
    );
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl =
        TextEditingController(text: existing?.price.toString() ?? '');
    final costCtrl =
        TextEditingController(text: existing?.cost.toString() ?? '');
    final stockCtrl =
        TextEditingController(text: existing?.stock.toString() ?? '20');
    String category = existing?.category ?? 'Sembako';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(
            existing == null ? 'Tambah Produk Baru' : 'Edit Produk',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: idCtrl,
                  enabled: existing == null,
                  decoration: const InputDecoration(labelText: 'Kode Barang'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Produk'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: ['Sembako', 'Minuman', 'Makanan', 'Kebutuhan']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => category = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Harga Jual (Rp)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: costCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Harga Modal (Rp)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: stockCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Stok Tersedia'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
              ),
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
                final cost = int.tryParse(costCtrl.text.trim()) ?? 0;
                final stock = int.tryParse(stockCtrl.text.trim()) ?? 0;
                if (name.isEmpty || price <= 0) return;

                final product = StoreProduct(
                  id: idCtrl.text.trim(),
                  name: name,
                  category: category,
                  price: price,
                  cost: cost,
                  stock: stock,
                  iconCode:
                      existing?.iconCode ?? Icons.inventory_2_outlined.codePoint,
                );
                await context.read<TransactionProvider>().saveProduct(product);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<TransactionProvider>().products;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F7F5),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Manajemen Produk & Stok',
              style: TextStyle(
                color: Color(0xFF19342C),
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              'Khusus Pemilik Toko · Sinkron Cloud Firestore',
              style: TextStyle(color: Color(0xFF73827B), fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => performLogout(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF1D4ED8),
        foregroundColor: Colors.white,
        onPressed: () => _showProductForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Produk Baru'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        itemCount: products.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final p = products[index];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE7EEEA)),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(p.icon, color: const Color(0xFF1D4ED8)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: Color(0xFF19342C),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${p.category} · Modal ${_rupiah(p.cost)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF73827B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            _rupiah(p.price),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF08745F),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.stock <= 5
                                  ? const Color(0xFFFFE4E6)
                                  : const Color(0xFFEAF4EF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Stok: ${p.stock}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: p.stock <= 5
                                    ? const Color(0xFFBE123C)
                                    : const Color(0xFF08745F),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined, color: Color(0xFF1D4ED8)),
                  onPressed: () => _showProductForm(context, existing: p),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}