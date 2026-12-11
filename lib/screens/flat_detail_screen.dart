import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/firestore_service.dart';

class FlatDetailScreen extends StatefulWidget {
  final FlatModel flat;
  final bool isMarathi;

  const FlatDetailScreen({
    super.key,
    required this.flat,
    required this.isMarathi,
  });

  @override
  State<FlatDetailScreen> createState() => _FlatDetailScreenState();
}

class _FlatDetailScreenState extends State<FlatDetailScreen> {
  final _service = FirestoreService();

  void _showReceiptDialog(String imageData) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(widget.isMarathi ? 'पेमेंट पावती' : 'Payment Receipt'),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: imageData.startsWith('http')
                  ? Image.network(imageData, fit: BoxFit.contain)
                  : Image.memory(base64Decode(imageData), fit: BoxFit.contain),
            ),
          ],
        ),
      ),
    );
  }

  void _showOnboardDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final rentCtrl = TextEditingController();
    final depositCtrl = TextEditingController();
    final increaseCtrl = TextEditingController(text: '5');
    final lockInCtrl = TextEditingController(text: '6');
    final walletCtrl = TextEditingController(text: '0');
    DateTime renewalDate = DateTime.now().add(const Duration(days: 330)); // ~11 months

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(widget.isMarathi ? 'भाडेकरू व करार जोडा' : 'Onboard Tenant & Agreement'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: widget.isMarathi ? 'भाडेकरूचे नाव' : 'Tenant Name',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  decoration: InputDecoration(
                    labelText: widget.isMarathi ? 'मोबाईल नंबर' : 'Mobile Number',
                    prefixText: '+91 ',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rentCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: widget.isMarathi ? 'मासिक भाडे (₹)' : 'Monthly Rent (₹)',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: depositCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: widget.isMarathi ? 'अनामत रक्कम / डिपॉझिट (₹)' : 'Security Deposit (₹)',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: increaseCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: widget.isMarathi ? 'वार्षिक वाढ (%)' : 'Annual Hike (%)',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: lockInCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: widget.isMarathi ? 'लॉक-इन (महिने)' : 'Lock-in (Months)',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: walletCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: widget.isMarathi ? 'आगाऊ भाडे / वॉलेट (₹)' : 'Advance Wallet (₹)',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(widget.isMarathi ? 'करार नूतनीकरण तारीख' : 'Renewal Date'),
                  subtitle: Text('${renewalDate.day}/${renewalDate.month}/${renewalDate.year}'),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: renewalDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 1825)),
                    );
                    if (picked != null) {
                      setDialogState(() => renewalDate = picked);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(widget.isMarathi ? 'रद्द करा' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().length != 10) return;
                await _service.onboardTenant(
                  flatId: widget.flat.id,
                  tenantName: nameCtrl.text.trim(),
                  phone10Digit: phoneCtrl.text.trim(),
                  baseRent: double.tryParse(rentCtrl.text) ?? 0,
                  deposit: double.tryParse(depositCtrl.text) ?? 0,
                  increasePercent: double.tryParse(increaseCtrl.text) ?? 0,
                  lockInMonths: int.tryParse(lockInCtrl.text) ?? 0,
                  renewalDate: renewalDate,
                  initialWallet: double.tryParse(walletCtrl.text) ?? 0,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(widget.isMarathi ? 'जतन करा' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddAdvanceDialog(String agreementId) {
    final amountCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.isMarathi ? 'आगाऊ भाडे जोडा' : 'Add Advance / Bulk Rent'),
        content: TextField(
          controller: amountCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: widget.isMarathi ? 'रक्कम (₹)' : 'Amount (₹)',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(widget.isMarathi ? 'रद्द करा' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(amountCtrl.text) ?? 0;
              if (amt <= 0) return;
              await _service.addAdvanceToWallet(agreementId, amt);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(widget.isMarathi ? 'जोडा' : 'Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.isMarathi;

    return Scaffold(
      appBar: AppBar(title: Text('${m ? "फ्लॅट" : "Flat"} ${widget.flat.flatNumber}')),
      body: StreamBuilder<AgreementModel?>(
        stream: _service.getActiveAgreement(widget.flat.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final agreement = snapshot.data;

          if (agreement == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.person_add_alt_1, size: 64, color: Colors.indigo),
                    const SizedBox(height: 16),
                    Text(
                      m ? 'हा फ्लॅट सध्या रिकामा आहे.' : 'This flat is currently vacant.',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${m ? "ग्राहक क्र." : "Consumer No"}: ${widget.flat.mahavitaranConsumerNo.isEmpty ? "N/A" : widget.flat.mahavitaranConsumerNo}',
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _showOnboardDialog,
                      icon: const Icon(Icons.add),
                      label: Text(m ? 'नवीन भाडेकरू जोडा' : 'Onboard Tenant'),
                    ),
                  ],
                ),
              ),
            );
          }

          final daysToRenewal = agreement.renewalDate.difference(DateTime.now()).inDays;
          final nextRent = agreement.baseRent * (1 + agreement.increasePercent / 100);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (daysToRenewal <= 30)
                Card(
                  color: Colors.amber.shade100,
                  child: ListTile(
                    leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                    title: Text(
                      m ? 'करार नूतनीकरण जवळ आले आहे!' : 'Agreement Renewal Approaching!',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      m
                          ? '$daysToRenewal दिवसात नूतनीकरण. नवीन भाडे: ₹${nextRent.toStringAsFixed(0)}'
                          : 'Renews in $daysToRenewal days. Revised rent: ₹${nextRent.toStringAsFixed(0)}',
                    ),
                  ),
                ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m ? 'करार तपशील' : 'Agreement Details',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const Divider(),
                      _infoRow(m ? 'मासिक भाडे' : 'Base Rent', '₹${agreement.baseRent.toStringAsFixed(0)}'),
                      _infoRow(m ? 'डिपॉझिट' : 'Security Deposit', '₹${agreement.deposit.toStringAsFixed(0)}'),
                      _infoRow(m ? 'वार्षिक वाढ' : 'Annual Hike', '${agreement.increasePercent}%'),
                      _infoRow(m ? 'लॉक-इन कालावधी' : 'Lock-in Period', '${agreement.lockInMonths} ${m ? "महिने" : "months"}'),
                      _infoRow(
                        m ? 'नूतनीकरण तारीख' : 'Renewal Date',
                        '${agreement.renewalDate.day}/${agreement.renewalDate.month}/${agreement.renewalDate.year}',
                      ),
                      _infoRow(
                        m ? 'आगाऊ वॉलेट शिल्लक' : 'Advance Wallet',
                        '₹${agreement.walletBalance.toStringAsFixed(0)}',
                        highlight: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => _showAddAdvanceDialog(agreement.id),
                icon: const Icon(Icons.account_balance_wallet),
                label: Text(m ? 'आगाऊ भाडे जमा करा (Wallet)' : 'Add Advance / Bulk Rent'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () async {
                  await _service.vacateFlat(widget.flat.id, agreement.id);
                  if (mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.person_remove),
                label: Text(m ? 'भाडेकरू काढा (फ्लॅट रिकामा करा)' : 'Vacate Flat / Remove Tenant'),
              ),
              const SizedBox(height: 24),
              Text(
                m ? 'मागील व्यवहार व पावत्या' : 'Transaction History & Receipts',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              StreamBuilder<List<TransactionModel>>(
                stream: _service.getFlatTransactions(widget.flat.id),
                builder: (context, txSnap) {
                  if (txSnap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final txs = txSnap.data ?? [];
                  if (txs.isEmpty) {
                    return Text(
                      m ? 'अद्याप कोणतेही व्यवहार नाहीत.' : 'No transactions recorded yet.',
                      style: const TextStyle(color: Colors.black54),
                    );
                  }
                  return Column(
                    children: txs.map((t) {
                      final hasReceipt =
                          t.receiptImageUrl != null && t.receiptImageUrl!.isNotEmpty;
                      final isDone = t.status == 'Approved' || t.status == 'Settled';

                      return Card(
                        child: ListTile(
                          title: Text(
                            '${t.type} — ₹${t.amount.toStringAsFixed(0)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('${t.date.day}/${t.date.month}/${t.date.year}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasReceipt)
                                IconButton(
                                  icon: const Icon(Icons.receipt_long, color: Colors.indigo),
                                  tooltip: m ? 'पावती पहा' : 'View Receipt',
                                  onPressed: () => _showReceiptDialog(t.receiptImageUrl!),
                                ),
                              Chip(
                                label: Text(t.status),
                                backgroundColor: isDone
                                    ? Colors.green.shade100
                                    : t.status == 'Rejected'
                                        ? Colors.red.shade100
                                        : Colors.orange.shade100,
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.black54)),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: highlight ? 16 : 14,
              color: highlight ? Colors.green.shade800 : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}