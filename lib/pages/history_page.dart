// File: lib/pages/history_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import 'detail_page.dart';

const _historyInk = Color(0xFF19342C);
const _historyGreen = Color(0xFF08745F);
const _historyMuted = Color(0xFF73827B);

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  String _range = 'Semua';
  String _payment = 'Semua';
  String _query = '';

  String _rupiah(num amount) =>
      'Rp ${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

  String _timestamp(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final day = date.day.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day ${months[date.month - 1]} ${date.year} · $hour:$minute';
  }

  bool _matchesRange(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_range) {
      case 'Hari ini':
        return date.year == today.year &&
            date.month == today.month &&
            date.day == today.day;
      case '7 hari':
        return !date.isBefore(today.subtract(const Duration(days: 6))) &&
            date.isBefore(today.add(const Duration(days: 1)));
      case 'Bulan ini':
        return date.year == now.year && date.month == now.month;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final transactions = context.watch<TransactionProvider>().transactions;
    final query = _query.trim().toLowerCase();
    final visible = transactions.where((tx) {
      final matchesItem = tx.items.any(
        (item) => item.name.toLowerCase().contains(query),
      );
      final matchesQuery =
          query.isEmpty ||
          tx.receiptNumber.toLowerCase().contains(query) ||
          tx.employeeName.toLowerCase().contains(query) ||
          matchesItem;
      final matchesPayment =
          _payment == 'Semua' || tx.getPaymentMethod() == _payment;
      return matchesQuery && matchesPayment && _matchesRange(tx.date);
    }).toList();
    final sales = visible.fold<double>(0, (sum, tx) => sum + tx.totalAmount);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F7F5),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Riwayat penjualan',
              style: TextStyle(
                color: _historyInk,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              'Rincian transaksi tersimpan di Cloud Firestore',
              style: TextStyle(
                color: _historyMuted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 5, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF075E4D), Color(0xFF12866B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'HASIL FILTER',
                          style: TextStyle(
                            color: Color(0xFFD1EFE5),
                            fontSize: 10,
                            letterSpacing: 1.3,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${visible.length} transaksi',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 42,
                    color: Colors.white.withValues(alpha: .25),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'TOTAL OMZET',
                          style: TextStyle(
                            color: Color(0xFFD1EFE5),
                            fontSize: 10,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _rupiah(sales),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Cari nomor struk, nama barang, atau kasir',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _historyMuted,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE7EEEA)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: Color(0xFF55A58F),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: 4,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (context, index) {
                final label = ['Semua', 'Hari ini', '7 hari', 'Bulan ini'][index];
                final selected = _range == label;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _range = label),
                  backgroundColor: Colors.white,
                  selectedColor: _historyGreen,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : _historyMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                  side: BorderSide(
                    color: selected ? _historyGreen : const Color(0xFFE2EAE5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 36,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (context, index) {
                final label = ['Semua', 'Tunai', 'QRIS'][index];
                final selected = _payment == label;
                return ChoiceChip(
                  avatar: index == 0
                      ? null
                      : Icon(
                          index == 1
                              ? Icons.payments_outlined
                              : Icons.qr_code_2_rounded,
                          size: 14,
                          color: selected ? Colors.white : _historyMuted,
                        ),
                  label: Text(label),
                  selected: selected,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _payment = label),
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0xFF315B4D),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : _historyMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                  side: BorderSide(
                    color: selected
                        ? const Color(0xFF315B4D)
                        : const Color(0xFFE2EAE5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: visible.isEmpty
                ? _emptyState()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 3, 16, 20),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 9),
                    itemBuilder: (context, index) =>
                        _transactionCard(context, visible[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _transactionCard(BuildContext context, StoreTransaction tx) {
    final isCash = tx.getPaymentMethod() == 'Tunai';
    final cashTx = tx is CashTransaction ? tx : null;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DetailPage(transaction: tx)),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: const Color(0xFFE7EEEA)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: isCash
                      ? const Color(0xFFFFF0D8)
                      : const Color(0xFFE5F0FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isCash ? Icons.payments_outlined : Icons.qr_code_2_rounded,
                  color: _historyGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tx.receiptNumber,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _historyInk,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isCash
                                ? const Color(0xFFFFF5E6)
                                : const Color(0xFFEDF3FF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            tx.getPaymentMethod(),
                            style: TextStyle(
                              color: isCash
                                  ? const Color(0xFF986A1B)
                                  : const Color(0xFF42609A),
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...tx.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Row(
                          children: [
                            const Text(
                              '• ',
                              style: TextStyle(
                                color: _historyGreen,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _historyInk,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              '${item.quantity}x',
                              style: const TextStyle(
                                color: _historyMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (cashTx != null && cashTx.cashReceived != null) ...[
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F8F5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFDCEBE3)),
                        ),
                        child: Text(
                          'Tunai: ${_rupiah(cashTx.cashReceived!)} · Kembali: ${_rupiah(cashTx.effectiveChange ?? 0)}',
                          style: const TextStyle(
                            color: Color(0xFF285949),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 5),
                    Text(
                      '${_timestamp(tx.date)} · ${tx.employeeName}',
                      style: const TextStyle(color: _historyMuted, fontSize: 9),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _rupiah(tx.totalAmount),
                    style: const TextStyle(
                      color: _historyInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFFA0ACA6),
                    size: 18,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() => Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F1EC),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  size: 34,
                  color: _historyGreen,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Belum ada transaksi',
                style: TextStyle(
                  color: _historyInk,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Coba ubah filter atau lakukan penjualan baru.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _historyMuted, fontSize: 11),
              ),
            ],
          ),
        ),
      );
}