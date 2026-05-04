import 'package:flutter/material.dart';
import 'achat_screen.dart';
import 'vente_screen.dart';
import 'resultat_screen.dart';
import 'disponibilite_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Accounting App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3E0),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF6D4C41),
        title: const Text('حسابات المخبزة', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Header card
              Card(
                color: const Color(0xFFFFE0B2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 6,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6D4C41).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.cake,
                          size: 70,
                          color: Color(0xFF6D4C41),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'حسابات المخبزة',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4E342E),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'تتبع المشتريات والمبيعات يومياً بكل سهولة',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, color: Color(0xFF5D4037)),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // المشتريات - Green
              _HomeButton(
                title: 'المشتريات اليومية',
                subtitle: 'أدخل إجمالي المشتريات',
                icon: Icons.shopping_basket_outlined,
                gradient: const LinearGradient(colors: [Color(0xFF689F38), Color(0xFF4CAF50)]),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AchatScreen()),
                ),
              ),
              const SizedBox(height: 20),

              // المبيعات - Orange
              _HomeButton(
                title: 'المبيعات اليومية',
                subtitle: 'سجل مبيعات الخبز والحلويات',
                icon: Icons.point_of_sale_outlined,
                gradient: const LinearGradient(colors: [Color(0xFFFF9800), Color(0xFFFFB74D)]),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const VenteScreen()),
                ),
              ),
              const SizedBox(height: 20),

              // النتيجة - Purple
              _HomeButton(
                title: 'النتيجة النهائية',
                subtitle: 'شاهد الربح أو الخسارة',
                icon: Icons.analytics_outlined,
                gradient: const LinearGradient(colors: [Color(0xFF7B1FA2), Color(0xFF9C27B0)]),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ResultatScreen()),
                ),
              ),
              const SizedBox(height: 20),

              // الخزينة - Blue
              _HomeButton(
                title: 'الخزينة',
                subtitle: 'رصيد النقود المتوفر',
                icon: Icons.account_balance_wallet,
                gradient: const LinearGradient(colors: [Color(0xFF2196F3), Color(0xFF42A5F5)]),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const DisponibiliteScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeButton extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Gradient gradient;
  final VoidCallback onTap;

  const _HomeButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          splashColor: Colors.white.withOpacity(0.3),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                  child: Icon(icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(fontSize: 13, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios, color: Colors.white.withOpacity(0.8), size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
