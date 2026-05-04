import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db.dart';

class AchatScreen extends StatefulWidget {
  const AchatScreen({super.key});

  @override
  State<AchatScreen> createState() => _AchatScreenState();
}

class ViewPurchasesScreen extends StatefulWidget {
  const ViewPurchasesScreen({super.key});

  @override
  State<ViewPurchasesScreen> createState() => _ViewPurchasesScreenState();
}

class _ViewPurchasesScreenState extends State<ViewPurchasesScreen> {
  List<Map<String, dynamic>> purchases = [];
  DateTime filterStart = DateTime.now().subtract(const Duration(days: 30));
  DateTime filterEnd = DateTime.now();

  Future<void> loadPurchases() async {
    final db = await DatabaseHelper().database;
    final startStr = DateFormat('yyyy-MM-dd').format(filterStart);
    final endStr = DateFormat('yyyy-MM-dd').format(filterEnd);
    
    print('🔍 Loading purchases $startStr to $endStr'); // DEBUG
    
    final data = await db.query('purchases',
        where: 'date BETWEEN ? AND ?',
        whereArgs: [startStr, endStr],
        orderBy: 'date DESC');
        
    print('📊 Found ${data.length} purchases'); // CONFIRM COUNT
    setState(() {
      purchases = data;
    });
  }

  @override
  void initState() {
    super.initState();
    loadPurchases();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('جميع المشتريات'),
        backgroundColor: const Color(0xFF689F38),
      ),
      body: Column(
        children: [
          // Date filter
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.date_range, color: Color(0xFF689F38)),
                    const SizedBox(width: 12),
                    const Text('تصفية حسب الفترة:', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF689F38)),
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: filterStart,
                            firstDate: DateTime(2000),
                            lastDate: filterEnd,
                          );
                          if (date != null) {
                            setState(() => filterStart = date);
                            loadPurchases();
                          }
                        },
                        child: Text(DateFormat('yyyy-MM-dd').format(filterStart)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF689F38)),
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: filterEnd,
                            firstDate: filterStart,
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            setState(() => filterEnd = date);
                            loadPurchases();
                          }
                        },
                        child: Text(DateFormat('yyyy-MM-dd').format(filterEnd)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: purchases.isEmpty
                ? const Center(child: Text('لا توجد مشتريات في هذه الفترة'))
                : ListView.builder(
                    itemCount: purchases.length,
                    itemBuilder: (context, index) {
                      final purchase = purchases[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: ListTile(
                          title: Text(purchase['item']),
                          subtitle: Text('التاريخ: ${purchase['date']}'),
                          trailing: Text(
                            '${purchase['total']} درهم',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _AchatScreenState extends State<AchatScreen> {
  final TextEditingController productNameController = TextEditingController();
  final TextEditingController totalPriceController = TextEditingController();
  DateTime selectedDate = DateTime.now();

  @override
  void dispose() {
    productNameController.dispose();
    totalPriceController.dispose();
    super.dispose();
  }

  Future<void> savePurchase() async {
    if (productNameController.text.isEmpty ||
        double.tryParse(totalPriceController.text) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى ملء جميع الحقول')),
      );
      return;
    }

    final totalPrice = double.parse(totalPriceController.text);

    try {
      print('🟢 SAVING PURCHASE: ${productNameController.text} - $totalPrice درهم');
      
      // Save to database
      final db = await DatabaseHelper().database;
      final insertId = await db.insert('purchases', {
        'date': DateFormat('yyyy-MM-dd').format(selectedDate),
        'item': productNameController.text,
        'unit_price': 0.0,
        'quantity': 0.0,
        'total': totalPrice,
        'is_category': 0,
      });
      print('🟢 PURCHASE SAVED with ID: $insertId');

      // Update disponibilite (- purchase amount)
      await DatabaseHelper.updateDisponibilite(-totalPrice, 'purchase');
      print('🟢 KHAZINA UPDATED');

      // Clear form ✅ EXACTLY LIKE VENTESCREEN
      productNameController.clear();
      totalPriceController.clear();

      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ تم حفظ المشتريات: $totalPrice درهم')),
        );
      }
    } catch (e) {
      print('🔴 PURCHASE ERROR: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المشتريات'),
        backgroundColor: const Color(0xFF689F38),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Date picker
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, color: Color(0xFF689F38)),
                    const SizedBox(width: 12),
                    Text('التاريخ: ${DateFormat('yyyy-MM-dd').format(selectedDate)}'),
                    const Spacer(),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF689F38)),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (date != null) setState(() => selectedDate = date);
                      },
                      child: const Text('تغيير'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Product name
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: productNameController,
                  decoration: const InputDecoration(
                    labelText: 'عنوان: (مثال: تقضية شباكية)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.inventory_2),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Total price
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: totalPriceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'المبلغ الإجمالي',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.attach_money),
                    suffixText: 'درهم',
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Save button
            SizedBox(
              height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF689F38),
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                onPressed: savePurchase,
                child: const Text('حفظ المشتريات'),
              ),
            ),

            const SizedBox(height: 16),

            // View purchases button
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: Color(0xFF689F38)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ViewPurchasesScreen()),
                );
              },
              child: const Text(
                'عرض جميع المشتريات',
                style: TextStyle(fontSize: 16, color: Color(0xFF689F38)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}