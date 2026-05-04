import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db.dart';

class VenteScreen extends StatefulWidget {
  const VenteScreen({super.key});

  @override
  State<VenteScreen> createState() => _VenteScreenState();
}

class ViewSalesScreen extends StatefulWidget {
  const ViewSalesScreen({super.key});

  @override
  State<ViewSalesScreen> createState() => _ViewSalesScreenState();
}

class _ViewSalesScreenState extends State<ViewSalesScreen> {
  List<Map<String, dynamic>> sales = [];
  DateTime filterStart = DateTime.now().subtract(const Duration(days: 30));
  DateTime filterEnd = DateTime.now();

  Future<void> loadSales() async {
    final db = await DatabaseHelper().database;
    final startStr = DateFormat('yyyy-MM-dd').format(filterStart);
    final endStr = DateFormat('yyyy-MM-dd').format(filterEnd);
    
    final data = await db.query('sales',
        where: 'date BETWEEN ? AND ?',
        whereArgs: [startStr, endStr],
        orderBy: 'date DESC');
    setState(() {
      sales = data;
    });
  }

  @override
  void initState() {
    super.initState();
    loadSales();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('جميع المبيعات'),
        backgroundColor: Colors.orange,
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
                    const Icon(Icons.date_range, color: Colors.orange),
                    const SizedBox(width: 12),
                    const Text('تصفية حسب الفترة:', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: filterStart,
                            firstDate: DateTime(2000),
                            lastDate: filterEnd,
                          );
                          if (date != null) {
                            setState(() => filterStart = date);
                            loadSales();
                          }
                        },
                        child: Text(DateFormat('yyyy-MM-dd').format(filterStart)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: filterEnd,
                            firstDate: filterStart,
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            setState(() => filterEnd = date);
                            loadSales();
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
            child: sales.isEmpty
                ? const Center(child: Text('لا توجد مبيعات في هذه الفترة'))
                : ListView.builder(
                    itemCount: sales.length,
                    itemBuilder: (context, index) {
                      final sale = sales[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: ListTile(
                          title: Text(sale['item']),
                          subtitle: Text('التاريخ: ${sale['date']}'),
                          trailing: Text(
                            '${sale['total']} درهم',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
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

class _VenteScreenState extends State<VenteScreen> {
  final Map<String, double> categories = {
    "معسلات": 0.0,
    "حلويات": 0.0,
    "مملحات": 0.0,
    "فطائر": 0.0,
  };

  String? selectedCategory;
  final TextEditingController productNameController = TextEditingController();
  final TextEditingController totalPriceController = TextEditingController();

  DateTime selectedDate = DateTime.now();

  @override
  void dispose() {
    productNameController.dispose();
    totalPriceController.dispose();
    super.dispose();
  }

  Future<void> saveSale() async {
    if (selectedCategory == null ||
        productNameController.text.isEmpty ||
        double.tryParse(totalPriceController.text) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى ملء جميع الحقول')),
      );
      return;
    }

    final totalPrice = double.parse(totalPriceController.text);

    // Save to database
    final db = await DatabaseHelper().database;
    await db.insert('sales', {
      'date': DateFormat('yyyy-MM-dd').format(selectedDate),
      'item': '${selectedCategory!} - ${productNameController.text}',
      'unit_price': 0.0,
      'quantity': 0.0,
      'total': totalPrice,
    });

    // Update disponibilite (+ sale amount)
    await DatabaseHelper.updateDisponibilite(totalPrice, 'sale');

    // Clear form
    productNameController.clear();
    totalPriceController.clear();
    selectedCategory = null;

    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ تم حفظ المبيع: $totalPrice درهم')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المبيعات'),
        backgroundColor: Colors.orange,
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
                    const Icon(Icons.calendar_today, color: Colors.orange),
                    const SizedBox(width: 12),
                    Text('التاريخ: ${DateFormat('yyyy-MM-dd').format(selectedDate)}'),
                    const Spacer(),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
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

            // Category dropdown
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('فئة المنتج:', style: TextStyle(fontWeight: FontWeight.bold)),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'اختر الفئة',
                        border: OutlineInputBorder(),
                      ),
                      items: categories.keys.map((category) {
                        return DropdownMenuItem(value: category, child: Text(category));
                      }).toList(),
                      onChanged: (value) => setState(() => selectedCategory = value),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Product name
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: productNameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم المنتج المباع',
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
                    labelText: 'الإجمالي المباع',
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
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                onPressed: saveSale,
                child: const Text('حفظ المبيع'),
              ),
            ),

            const SizedBox(height: 16),

            // View sales button
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: Colors.orange),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ViewSalesScreen()),
                );
              },
              child: const Text(
                'عرض جميع المبيعات',
                style: TextStyle(fontSize: 16, color: Colors.orange),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
