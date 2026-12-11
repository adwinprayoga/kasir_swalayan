// File: lib/pages/main_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/transaction_provider.dart';
import 'dashboard_page.dart';
import 'history_page.dart';
import 'login_page.dart';
import 'pos_page.dart';
import 'product_management_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final employee = context.watch<AuthProvider>().currentEmployee;
    final isPemilik = employee?.isPemilik ?? false;

    // Pemisahan total navigasi dan halaman berdasarkan Role
    final pages = isPemilik
        ? const [
            DashboardPage(),
            HistoryPage(),
            ProductManagementPage(),
          ]
        : const [
            PosPage(),
            HistoryPage(),
          ];

    final navItems = isPemilik
        ? const [
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics_outlined),
              activeIcon: Icon(Icons.analytics_rounded),
              label: 'Dashboard Toko',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long_rounded),
              label: 'Semua Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              activeIcon: Icon(Icons.inventory_2_rounded),
              label: 'Kelola Produk',
            ),
          ]
        : const [
            BottomNavigationBarItem(
              icon: Icon(Icons.point_of_sale_outlined),
              activeIcon: Icon(Icons.point_of_sale_rounded),
              label: 'Kasir (POS)',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_outlined),
              activeIcon: Icon(Icons.history_rounded),
              label: 'Riwayat Saya',
            ),
          ];

    final safeIndex = _currentIndex >= pages.length ? 0 : _currentIndex;

    return Scaffold(
      body: IndexedStack(index: safeIndex, children: pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: safeIndex,
        selectedItemColor: isPemilik
            ? const Color(0xFF1D4ED8)
            : const Color(0xFF08745F),
        onTap: (index) => setState(() => _currentIndex = index),
        items: navItems,
      ),
    );
  }
}

/// Helper tombol logout yang dipakai di AppBar halaman utama
Future<void> performLogout(BuildContext context) async {
  context.read<TransactionProvider>().clearListeners();
  await context.read<AuthProvider>().logout();
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const LoginPage()),
    (route) => false,
  );
}