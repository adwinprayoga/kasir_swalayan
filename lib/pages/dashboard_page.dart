// File: lib/pages/dashboard_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/auth_provider.dart';
import '../providers/transaction_provider.dart';
import 'main_page.dart';

const _ink = Color(0xFF19342C);
const _green = Color(0xFF08745F);
const _muted = Color(0xFF73827B);
const _page = Color(0xFFF4F7F5);

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  String _rupiah(num amount) =>
      'Rp ${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

  double _salesBetween(
    List<StoreTransaction> transactions,
    DateTime start,
    DateTime end,
  ) =>
      transactions
          .where((tx) => !tx.date.isBefore(start) && tx.date.isBefore(end))
          .fold<double>(0, (sum, tx) => sum + tx.totalAmount);

  double _knownProfitBetween(
    List<StoreTransaction> transactions,
    DateTime start,
    DateTime end,
  ) =>
      transactions
          .where(
            (tx) =>
                !tx.date.isBefore(start) &&
                tx.date.isBefore(end) &&
                tx.grossProfit != null,
          )
          .fold<double>(0, (sum, tx) => sum + tx.grossProfit!);

  String _delta(double current, double previous) {
    if (previous <= 0) {
      return current > 0 ? 'Ada omzet baru' : 'Belum ada pembanding';
    }
    final change = ((current - previous) / previous) * 100;
    final arrow = change > 0
        ? '↑'
        : change < 0
            ? '↓'
            : '•';
    return '$arrow ${change.abs().toStringAsFixed(1)}% dari periode setara';
  }

  Color _deltaColor(double current, double previous) =>
      current >= previous ? _green : const Color(0xFFC05A46);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final auth = context.watch<AuthProvider>();
    final transactions = provider.transactions;
    final employee = auth.currentEmployee;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrow = todayStart.add(const Duration(days: 1));
    final yesterday = todayStart.subtract(const Duration(days: 1));
    final monthStart = DateTime(now.year, now.month);
    final previousMonthStart = DateTime(now.year, now.month - 1);
    final previousMonthDays = DateUtils.getDaysInMonth(
      previousMonthStart.year,
      previousMonthStart.month,
    );
    final comparableMonthEnd = DateTime(
      previousMonthStart.year,
      previousMonthStart.month,
      (now.day < previousMonthDays ? now.day : previousMonthDays) + 1,
    );
    final yearStart = DateTime(now.year);
    final previousYearStart = DateTime(now.year - 1);
    final previousYearDays = DateUtils.getDaysInMonth(now.year - 1, now.month);
    final comparableYearEnd = DateTime(
      now.year - 1,
      now.month,
      (now.day < previousYearDays ? now.day : previousYearDays) + 1,
    );

    final todaySales = _salesBetween(transactions, todayStart, tomorrow);
    final yesterdaySales = _salesBetween(transactions, yesterday, todayStart);
    final mtdSales = _salesBetween(transactions, monthStart, tomorrow);
    final previousMonthSales = _salesBetween(
      transactions,
      previousMonthStart,
      comparableMonthEnd,
    );
    final ytdSales = _salesBetween(transactions, yearStart, tomorrow);
    final previousYearSales = _salesBetween(
      transactions,
      previousYearStart,
      comparableYearEnd,
    );
    final mtdProfit = _knownProfitBetween(transactions, monthStart, tomorrow);
    final mtdKnownCostCount = transactions
        .where(
          (tx) =>
              !tx.date.isBefore(monthStart) &&
              tx.date.isBefore(tomorrow) &&
              tx.grossProfit != null,
        )
        .length;
    final todayTransactions = transactions
        .where(
          (tx) => !tx.date.isBefore(todayStart) && tx.date.isBefore(tomorrow),
        )
        .toList();
    final cashSales = todayTransactions
        .where((tx) => tx.getPaymentMethod() == 'Tunai')
        .fold<double>(0, (sum, tx) => sum + tx.totalAmount);
    final qrisSales = todayTransactions
        .where((tx) => tx.getPaymentMethod() == 'QRIS')
        .fold<double>(0, (sum, tx) => sum + tx.totalAmount);
    final averageOrder = todayTransactions.isEmpty
        ? 0.0
        : todaySales / todayTransactions.length;
    final recent = transactions.take(5).toList();

    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: _page,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ringkasan toko',
              style: TextStyle(
                color: _ink,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            Text(
              '${employee?.isPemilik == true ? 'Pemilik' : 'Kasir'}: ${employee?.name ?? 'Pengguna'}',
              style: const TextStyle(
                color: _muted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => performLogout(context),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {},
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _todayHero(
                    todaySales,
                    yesterdaySales,
                    todayTransactions.length,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _periodCard(
                          title: 'Bulan ini',
                          tag: 'MTD · vs LM',
                          value: _rupiah(mtdSales),
                          comparison: _delta(mtdSales, previousMonthSales),
                          comparisonColor: _deltaColor(
                            mtdSales,
                            previousMonthSales,
                          ),
                          icon: Icons.calendar_month_rounded,
                          tint: const Color(0xFFE3F3ED),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: _periodCard(
                          title: 'Tahun ini',
                          tag: 'YTD · vs LY',
                          value: _rupiah(ytdSales),
                          comparison: _delta(ytdSales, previousYearSales),
                          comparisonColor: _deltaColor(
                            ytdSales,
                            previousYearSales,
                          ),
                          icon: Icons.insights_rounded,
                          tint: const Color(0xFFE8EDFF),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _profitCard(mtdProfit, mtdKnownCostCount),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _smallMetric(
                          icon: Icons.receipt_long_rounded,
                          label: 'Transaksi hari ini',
                          value: '${todayTransactions.length}',
                          tint: const Color(0xFFFFF0D8),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: _smallMetric(
                          icon: Icons.shopping_basket_rounded,
                          label: 'Rata-rata struk',
                          value: _rupiah(averageOrder),
                          tint: const Color(0xFFE2F2FF),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _sectionTitle('Pembayaran hari ini', 'Mix metode'),
                  const SizedBox(height: 9),
                  _paymentMix(cashSales, qrisSales, todaySales),
                  const SizedBox(height: 20),
                  _sectionTitle('Transaksi terbaru', '5 terakhir'),
                  const SizedBox(height: 9),
                  if (recent.isEmpty)
                    _emptyRecent()
                  else
                    ...recent.map((tx) => _recentTransaction(tx, _rupiah)),
                ],
              ),
            ),
    );
  }

  Widget _todayHero(double today, double yesterday, int count) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF075E4D), Color(0xFF12866B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26075E4D),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'OMZET HARI INI',
                    style: TextStyle(
                      color: Color(0xFFD1EFE5),
                      fontSize: 11,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$count transaksi',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              _rupiah(today),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: -.5,
              ),
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Icon(
                  today >= yesterday
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  color: const Color(0xFFD1EFE5),
                  size: 17,
                ),
                const SizedBox(width: 5),
                Text(
                  _delta(today, yesterday),
                  style: const TextStyle(
                    color: Color(0xFFD1EFE5),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Text(
                  '  ·  vs kemarin',
                  style: TextStyle(color: Color(0xFFB7DED2), fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _periodCard({
    required String title,
    required String tag,
    required String value,
    required String comparison,
    required Color comparisonColor,
    required IconData icon,
    required Color tint,
  }) =>
      Container(
        constraints: const BoxConstraints(minHeight: 146),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: const Color(0xFFE7EEEA)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 18, color: _green),
                ),
                const Spacer(),
                Text(
                  tag,
                  style: const TextStyle(
                    fontSize: 9,
                    letterSpacing: .6,
                    color: _muted,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: _muted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              comparison,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: comparisonColor,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );

  Widget _profitCard(double profit, int knownTransactions) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFCF3),
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: const Color(0xFFF2E8C9)),
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0CE),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.savings_outlined,
                color: Color(0xFF9A6A13),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Laba kotor estimasi · bulan ini',
                    style: TextStyle(
                      color: Color(0xFF725B2C),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    knownTransactions == 0
                        ? 'Belum ada data modal'
                        : _rupiah(profit),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    knownTransactions == 0
                        ? 'Laba tampil setelah transaksi baru'
                        : 'Dihitung dari $knownTransactions transaksi dengan data modal',
                    style: const TextStyle(color: _muted, fontSize: 9),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_outward_rounded,
              color: Color(0xFF9A6A13),
              size: 18,
            ),
          ],
        ),
      );

  Widget _smallMetric({
    required IconData icon,
    required String label,
    required String value,
    required Color tint,
  }) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: const Color(0xFFE7EEEA)),
        ),
        child: Row(
          children: [
            Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: _green),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _sectionTitle(String title, String trailing) => Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Text(
            trailing,
            style: const TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );

  Widget _paymentMix(double cash, double qris, double total) {
    final cashShare = total == 0 ? 0.0 : cash / total;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFE7EEEA)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _paymentItem(Icons.payments_outlined, 'Tunai', cash),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _paymentItem(Icons.qr_code_2_rounded, 'QRIS', qris),
              ),
            ],
          ),
          const SizedBox(height: 13),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  if (cashShare > 0)
                    Expanded(
                      flex: (cashShare * 1000).round().clamp(1, 1000).toInt(),
                      child: const ColoredBox(color: Color(0xFF13866C)),
                    ),
                  if (cashShare < 1)
                    Expanded(
                      flex: ((1 - cashShare) * 1000)
                          .round()
                          .clamp(1, 1000)
                          .toInt(),
                      child: const ColoredBox(color: Color(0xFFB7D5FF)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentItem(IconData icon, String label, double amount) => Row(
        children: [
          Container(
            width: 31,
            height: 31,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F5F2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: _green),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _rupiah(amount),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _recentTransaction(StoreTransaction tx, String Function(num) rupiah) {
    final isCash = tx.getPaymentMethod() == 'Tunai';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE7EEEA)),
      ),
      child: Row(
        children: [
          Container(
            width: 37,
            height: 37,
            decoration: BoxDecoration(
              color: isCash ? const Color(0xFFFFF0D8) : const Color(0xFFE5F0FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isCash ? Icons.payments_outlined : Icons.qr_code_2_rounded,
              size: 18,
              color: _green,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.receiptNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${tx.date.day.toString().padLeft(2, '0')}/${tx.date.month.toString().padLeft(2, '0')} · ${tx.getPaymentMethod()} · ${tx.employeeName}',
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
          Text(
            rupiah(tx.totalAmount),
            style: const TextStyle(
              color: _ink,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyRecent() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          children: [
            Icon(Icons.receipt_long_outlined, color: _muted),
            SizedBox(width: 10),
            Text(
              'Transaksi akan muncul setelah penjualan pertama.',
              style: TextStyle(color: _muted, fontSize: 11),
            ),
          ],
        ),
      );
}