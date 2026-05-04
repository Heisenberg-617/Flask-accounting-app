import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db.dart';

class ResultatScreen extends StatefulWidget {
  const ResultatScreen({super.key});
  @override
  State<ResultatScreen> createState() => _ResultatScreenState();
}

class _ResultatScreenState extends State<ResultatScreen> {
  DateTime startDate = DateTime.now();
  DateTime endDate = DateTime.now();

  final Map<String, TextEditingController> priceControllers = {};
  final Map<String, TextEditingController> stockControllers = {};
  final Map<String, double> rawMaterials = {
    "زيت (5 لتر)": 65.0,
    "دقيق (10 كج)": 45.0,
    "زبدة": 7.0,
    "سكر": 8.0,
    "سنيدة": 12.0,
    "بيض": 1.5,
    // Categories (enter TOTAL amount in the right field)
    "تزيين": 0.0,
    "خميرات": 0.0,
    "علب/تغليف": 0.0,
    "زرارع/مكسرات": 0.0,
    "عطرية": 0.0,
  };

  double currentStockValue = 0.0;
  double stockVariation = 0.0;
  double totalPurchases = 0.0;
  double totalSales = 0.0;
  double resultFinal = 0.0;

  double initialStockTotal = 0.0;
  bool initialStockSet = false;

  DateTime? lastInventoryDate; // optional, stored in settings

  @override
  void initState() {
    super.initState();

    rawMaterials.forEach((item, price) {
      priceControllers[item] = TextEditingController(text: price > 0 ? price.toString() : '');
      stockControllers[item] = TextEditingController();
    });

    _addListeners();
    _initDatesAndInitialStock();
  }

  void _addListeners() {
    for (var item in rawMaterials.keys) {
      stockControllers[item]!.addListener(_updateCurrentStockValue);
      priceControllers[item]!.addListener(_updateCurrentStockValue);
    }
  }

  Future<void> _initDatesAndInitialStock() async {
    // endDate default today
    endDate = DateTime.now();

    // startDate default = last result date if exists
    final lastRes = await DatabaseHelper.getLastResultDate();
    final lastInv = await DatabaseHelper.getLastInventoryDate();
    lastInventoryDate = lastInv;

    if (lastRes != null) {
      startDate = lastRes;
    } else if (lastInv != null) {
      startDate = lastInv;
    } else {
      startDate = DateTime.now().subtract(const Duration(days: 30));
    }

    // load initial stock totals
    final stockList = await DatabaseHelper.getInitialStock();
    if (stockList.isNotEmpty) {
      initialStockTotal = await DatabaseHelper.getInitialStockTotal();
      initialStockSet = true;
    }

    if (mounted) setState(() {});
  }

  void _updateCurrentStockValue() {
    double total = 0.0;
    for (var item in rawMaterials.keys) {
      final hasUnitPrice = rawMaterials[item]! > 0;
      final qty = double.tryParse(stockControllers[item]!.text) ?? 0.0;
      final price = double.tryParse(priceControllers[item]!.text) ?? rawMaterials[item]!;

      // categories: qty field is actually total amount
      total += hasUnitPrice ? (qty * price) : qty;
    }

    if (mounted) setState(() => currentStockValue = total);
  }

  double _getItemTotal(String item) {
    final hasUnitPrice = rawMaterials[item]! > 0;
    final qty = double.tryParse(stockControllers[item]!.text) ?? 0.0;
    final price = double.tryParse(priceControllers[item]!.text) ?? rawMaterials[item]!;
    return hasUnitPrice ? (qty * price) : qty;
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: startDate,
      firstDate: DateTime(2000),
      lastDate: endDate,
    );
    if (picked != null && mounted) setState(() => startDate = picked);
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: endDate,
      firstDate: startDate,
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) setState(() => endDate = picked);
  }

  Future<void> calculateResult() async {
    if (endDate.isBefore(startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ تاريخ النهاية يجب أن يكون بعد تاريخ البداية')),
      );
      return;
    }

    final db = await DatabaseHelper().database;
    final periodStart = DateFormat('yyyy-MM-dd').format(startDate);
    final periodEnd = DateFormat('yyyy-MM-dd').format(endDate);

    final purchases = await db.query(
      'purchases',
      where: 'date BETWEEN ? AND ?',
      whereArgs: [periodStart, periodEnd],
    );
    final sales = await db.query(
      'sales',
      where: 'date BETWEEN ? AND ?',
      whereArgs: [periodStart, periodEnd],
    );

    totalPurchases = purchases.fold<double>(0.0, (sum, p) => sum + (p['total'] as num).toDouble());
    totalSales = sales.fold<double>(0.0, (sum, s) => sum + (s['total'] as num).toDouble());

    stockVariation = currentStockValue - initialStockTotal;
    resultFinal = totalSales - totalPurchases + stockVariation; // produits - achats + variation

    // persist last result calculation date (next default start date)
    await DatabaseHelper.setLastResultDate(endDate);

    if (mounted) {
      setState(() {});
      _showResults();
    }
  }

  void _setInitialStockDialog() {
    final Map<String, TextEditingController> initPriceControllers = {};
    final Map<String, TextEditingController> initStockControllers = {};
    rawMaterials.forEach((item, price) {
      initPriceControllers[item] = TextEditingController(text: price > 0 ? price.toString() : '');
      initStockControllers[item] = TextEditingController();
    });

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('تعيين المخزون الأولي'),
          content: SizedBox(
            width: double.maxFinite,
            height: 500,
            child: Column(
              children: [
                const Text('أدخل كميات/مبالغ المواد في بداية النشاط:',
                    style: TextStyle(fontSize: 14, color: Colors.grey)),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: rawMaterials.keys.map((item) {
                        final hasUnitPrice = rawMaterials[item]! > 0;
                        final priceController = initPriceControllers[item]!;
                        final stockController = initStockControllers[item]!;

                        final qty = double.tryParse(stockController.text) ?? 0.0;
                        final price = double.tryParse(priceController.text) ?? rawMaterials[item]!;
                        final itemTotal = hasUnitPrice ? (qty * price) : qty;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: Text(item, style: const TextStyle(fontWeight: FontWeight.bold))),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    if (hasUnitPrice)
                                      Expanded(
                                        child: TextField(
                                          controller: priceController,
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: 'ثمن الوحدة',
                                            border: OutlineInputBorder(),
                                          ),
                                          onChanged: (_) => setDialogState(() {}),
                                        ),
                                      ),
                                    if (hasUnitPrice) const SizedBox(width: 8),
                                    Expanded(
                                      child: TextField(
                                        controller: stockController,
                                        keyboardType: TextInputType.number,
                                        decoration: InputDecoration(
                                          labelText: hasUnitPrice ? 'الكمية' : 'المبلغ الإجمالي',
                                          border: const OutlineInputBorder(),
                                        ),
                                        onChanged: (_) => setDialogState(() {}),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text('${itemTotal.toStringAsFixed(2)} درهم')),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                List<Map<String, dynamic>> stockItems = [];
                double totalInitialStock = 0.0;

                for (var item in rawMaterials.keys) {
                  final hasUnitPrice = rawMaterials[item]! > 0;
                  final qty = double.tryParse(initStockControllers[item]!.text) ?? 0.0;
                  final price = double.tryParse(initPriceControllers[item]!.text) ?? rawMaterials[item]!;
                  if (qty <= 0) continue;

                  final total = hasUnitPrice ? (qty * price) : qty;

                  stockItems.add({
                    'item': item,
                    'unit_price': hasUnitPrice ? price : 0.0,
                    'quantity': qty, // for category: qty == total amount entered
                    'total': total,
                  });
                  totalInitialStock += total;
                }

                if (stockItems.isNotEmpty) {
                  await DatabaseHelper.setInitialStock(stockItems);
                  await DatabaseHelper.setLastInventoryDate(DateTime.now());

                  if (!mounted) return;
                  Navigator.pop(context);

                  setState(() {
                    initialStockTotal = totalInitialStock;
                    initialStockSet = true;
                    lastInventoryDate = DateTime.now();
                  });

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('✅ تم حفظ المخزون الأولي: ${totalInitialStock.toStringAsFixed(2)} درهم'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('حفظ المخزون الأولي'),
            ),
          ],
        ),
      ),
    );
  }

  void _showResults() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('النتيجة النهائية'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _ResultRow('الفترة:', '${DateFormat('yyyy-MM-dd').format(startDate)} إلى ${DateFormat('yyyy-MM-dd').format(endDate)}'),
              _ResultRow('المبيعات:', '${totalSales.toStringAsFixed(2)} درهم'),
              _ResultRow('المشتريات:', '${totalPurchases.toStringAsFixed(2)} درهم'),
              _ResultRow('المخزون الحالي:', '${currentStockValue.toStringAsFixed(2)} درهم'),
              _ResultRow('المخزون الأولي:', '${initialStockTotal.toStringAsFixed(2)} درهم'),
              _ResultRow('تغير المخزون:', '${stockVariation.toStringAsFixed(2)} درهم',
                  color: stockVariation > 0 ? Colors.green : Colors.red),
              const Divider(),
              _ResultRow(
                'النتيجة النهائية:',
                '${resultFinal.toStringAsFixed(2)} درهم',
                isBold: true,
                fontSize: 20,
                color: resultFinal >= 0 ? Colors.green : Colors.red,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('موافق')),
          if (initialStockSet)
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                List<Map<String, dynamic>> newStockItems = [];

                for (var item in rawMaterials.keys) {
                  final hasUnitPrice = rawMaterials[item]! > 0;
                  final qty = double.tryParse(stockControllers[item]!.text) ?? 0.0;
                  final price = double.tryParse(priceControllers[item]!.text) ?? rawMaterials[item]!;
                  if (qty <= 0) continue;

                  final total = hasUnitPrice ? (qty * price) : qty;
                  newStockItems.add({
                    'item': item,
                    'unit_price': hasUnitPrice ? price : 0.0,
                    'quantity': qty,
                    'total': total,
                  });
                }

                await DatabaseHelper.setInitialStock(newStockItems);
                await DatabaseHelper.setLastInventoryDate(DateTime.now());

                if (!mounted) return;
                setState(() {
                  initialStockTotal = currentStockValue;
                  lastInventoryDate = DateTime.now();
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('✅ تم تحديث المخزون الأولي')),
                );
              },
              child: const Text('حفظ كمخزون أولي جديد'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('النتيجة النهائية'),
        backgroundColor: const Color(0xFF7B1FA2),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Editable period
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.date_range, color: Color(0xFF7B1FA2)),
                        SizedBox(width: 12),
                        Text('الفترة:', style: TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7B1FA2)),
                            onPressed: _pickStartDate,
                            child: Text(DateFormat('yyyy-MM-dd').format(startDate)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7B1FA2)),
                            onPressed: _pickEndDate,
                            child: Text(DateFormat('yyyy-MM-dd').format(endDate)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'الافتراضي: البداية = آخر يوم تم حساب النتيجة فيه، النهاية = اليوم',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Total stock
            Card(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF7B1FA2), Color(0xFFAB47BC)]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Text('إجمالي المخزون الحالي:',
                        style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('${currentStockValue.toStringAsFixed(2)} درهم',
                        style: const TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),
            const Text('مخزونك الحالي:', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),

            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: rawMaterials.keys.length,
              itemBuilder: (context, index) {
                final item = rawMaterials.keys.elementAt(index);
                final hasUnitPrice = rawMaterials[item]! > 0;
                final total = _getItemTotal(item);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (hasUnitPrice)
                              Expanded(
                                child: TextField(
                                  controller: priceControllers[item],
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: 'ثمن الوحدة',
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                    prefixIcon: const Icon(Icons.attach_money),
                                  ),
                                ),
                              ),
                            if (hasUnitPrice) const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: stockControllers[item],
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: hasUnitPrice ? 'الكمية' : 'المبلغ الإجمالي',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  prefixIcon: const Icon(Icons.inventory_2),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text('${total.toStringAsFixed(2)} درهم',
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7B1FA2),
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                onPressed: calculateResult,
                child: const Text('حساب النتيجة النهائية'),
              ),
            ),

            const SizedBox(height: 16),
            Text(
              'المخزون الأولي الحالي: ${initialStockSet ? initialStockTotal.toStringAsFixed(2) : "غير محدد"} درهم',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: initialStockSet ? Colors.green : Colors.orange,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 24),
            SizedBox(
              height: 55,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                onPressed: initialStockSet ? null : _setInitialStockDialog,
                icon: const Icon(Icons.inventory_2),
                label: Text(initialStockSet ? '✅ تم تعيين المخزون الأولي' : 'تعيين المخزون الأولي'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (var c in priceControllers.values) {
      c.dispose();
    }
    for (var c in stockControllers.values) {
      c.dispose();
    }
    super.dispose();
  }
}

Widget _ResultRow(String label, String value, {Color? color, bool isBold = false, double fontSize = 14}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: fontSize)),
        Text(value, style: TextStyle(color: color, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: fontSize)),
      ],
    ),
  );
}
