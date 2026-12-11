import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../models/app_models.dart';
import '../services/firestore_service.dart';
import '../widgets/dashboard_charts.dart';

class TenantDashboard extends StatefulWidget {
  const TenantDashboard({super.key});

  @override
  State<TenantDashboard> createState() => _TenantDashboardState();
}

class _TenantDashboardState extends State<TenantDashboard> {
  final _service = FirestoreService();
  final _picker = ImagePicker();
  bool _isMarathi = false;
  String? _tenantDocId;
  bool _loadingId = true;

  @override
  void initState() {
    super.initState();
    _loadTenantId();
  }

  String _previousMonthLabel(DateTime now) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final prevMonthDate = DateTime(now.year, now.month - 1, 1);
    return '${months[prevMonthDate.month - 1]} ${prevMonthDate.year}';
  }

  Future<void> _loadTenantId() async {
    final phone = FirebaseAuth.instance.currentUser?.phoneNumber;
    if (phone != null) {
      final id = await _service.getTenantDocIdByPhone(phone);
      if (mounted) {
        setState(() {
          _tenantDocId = id;
          _loadingId = false;
        });
      }
    } else {
      if (mounted) setState(() => _loadingId = false);
    }
  }

  Future<void> _showSubmitPaymentDialog({
    required AgreementModel agreement,
    required double pendingLight,
    required double pendingWater,
    required double pendingMaintenance,
    required double totalDue,
  }) async {
    String selectedType = 'Total';
    final amountCtrl = TextEditingController(text: totalDue.toStringAsFixed(0));
    File? receiptFile;
    bool isUploading = false;

    double amountForType(String type) {
      switch (type) {
        case 'Total':
          return totalDue;
        case 'Rent':
          return agreement.baseRent;
        case 'Light':
          return pendingLight;
        case 'Water':
          return pendingWater;
        case 'Maintenance':
          return pendingMaintenance;
        default:
          return totalDue;
      }
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(_isMarathi ? 'पेमेंट पावती पाठवा' : 'Submit Payment Receipt'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: InputDecoration(
                    labelText: _isMarathi ? 'प्रकार' : 'Payment Type',
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'Total',
                      child: Text(_isMarathi ? 'एकूण रक्कम (Total All Dues)' : 'Total (All Dues)'),
                    ),
                    const DropdownMenuItem(value: 'Rent', child: Text('Rent / भाडे')),
                    const DropdownMenuItem(value: 'Light', child: Text('Light Bill / लाईट बिल')),
                    const DropdownMenuItem(value: 'Water', child: Text('Water Tanker / पाण्याचा टँकर')),
                    const DropdownMenuItem(value: 'Maintenance', child: Text('Maintenance / देखभाल')),
                  ],
                  onChanged: isUploading
                      ? null
                      : (v) {
                          if (v == null) return;
                          setDialogState(() {
                            selectedType = v;
                            amountCtrl.text = amountForType(v).toStringAsFixed(0);
                          });
                        },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  enabled: !isUploading,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: _isMarathi ? 'भरलेली रक्कम (₹)' : 'Amount Paid (₹)',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: isUploading
                      ? null
                      : () async {
                          final picked = await _picker.pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 800,
                            imageQuality: 40,
                          );
                          if (picked != null) {
                            setDialogState(() => receiptFile = File(picked.path));
                          }
                        },
                  icon: const Icon(Icons.upload_file),
                  label: Text(
                    receiptFile == null
                        ? (_isMarathi ? 'UPI स्क्रीनशॉट निवडा' : 'Pick UPI Screenshot')
                        : (_isMarathi ? 'स्क्रीनशॉट निवडला ✓' : 'Screenshot Selected ✓'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isUploading ? null : () => Navigator.pop(ctx),
              child: Text(_isMarathi ? 'रद्द करा' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: (isUploading || receiptFile == null)
                  ? null
                  : () async {
                      final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                      if (amt <= 0) return;

                      setDialogState(() => isUploading = true);
                      try {
                        await _service
                            .submitTenantPayment(
                              tenantUid: _tenantDocId!,
                              flatId: agreement.flatId,
                              amount: amt,
                              type: selectedType,
                              receiptImage: receiptFile!,
                            )
                            .timeout(const Duration(seconds: 20));

                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                _isMarathi
                                    ? 'पावती मालकाच्या मंजुरीसाठी पाठवली आहे!'
                                    : 'Receipt submitted for owner approval!',
                              ),
                            ),
                          );
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() => isUploading = false);
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: Colors.red,
                              content: Text('Upload failed: $e'),
                            ),
                          );
                        }
                      }
                    },
              child: isUploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isMarathi ? 'पाठवा' : 'Submit'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = _isMarathi;

    return Scaffold(
      appBar: AppBar(
        title: Text(m ? 'भाडेकरू डॅशबोर्ड' : 'Tenant Dashboard'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _isMarathi = !_isMarathi),
            child: Text(m ? 'ENG' : 'मराठी', style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: _loadingId
          ? const Center(child: CircularProgressIndicator())
          : _tenantDocId == null
              ? Center(child: Text(m ? 'भाडेकरू प्रोफाइल सापडले नाही.' : 'Tenant profile not found.'))
              : StreamBuilder<AgreementModel?>(
                  stream: _service.getTenantActiveAgreement(_tenantDocId!),
                  builder: (context, agreementSnap) {
                    if (agreementSnap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final agreement = agreementSnap.data;
                    if (agreement == null) {
                      return Center(
                        child: Text(m ? 'कोणताही सक्रिय करार नाही.' : 'No active rental agreement found.'),
                      );
                    }

                    return StreamBuilder<List<TransactionModel>>(
                      stream: _service.getTenantTransactions(_tenantDocId!),
                      builder: (context, txSnap) {
                        final txs = txSnap.data ?? [];
                        final now = DateTime.now();

                        final pendingLight = txs
                            .where((t) => t.type == 'Light' && t.status == 'Pending')
                            .fold<double>(0, (sum, t) => sum + t.amount);

                        final pendingWater = txs
                            .where((t) => t.type == 'Water' && t.status == 'Pending')
                            .fold<double>(0, (sum, t) => sum + t.amount);

                        final pendingMaintenance = txs
                            .where((t) => t.type == 'Maintenance' && t.status == 'Pending')
                            .fold<double>(0, (sum, t) => sum + t.amount);

                        final rentPaidThisMonth = txs.any((t) =>
                            (t.type == 'Rent' || t.type == 'Total') &&
                            (t.status == 'Approved' || t.status == 'PendingApproval') &&
                            t.date.year == now.year &&
                            t.date.month == now.month);

                        final rentDue = rentPaidThisMonth ? 0.0 : agreement.baseRent;
                        final totalDue = rentDue + pendingLight + pendingWater + pendingMaintenance;

                        final paidThisMonth = txs
                            .where((t) =>
                                t.status == 'Approved' &&
                                t.date.year == now.year &&
                                t.date.month == now.month)
                            .fold<double>(0, (sum, t) => sum + t.amount);

                        return ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            TenantAnalyticsCard(
                              paidThisMonth: paidThisMonth,
                              rentDue: rentDue,
                              lightDue: pendingLight,
                              waterDue: pendingWater,
                              maintenanceDue: pendingMaintenance,
                              isMarathi: m,
                            ),
                            const SizedBox(height: 12),
                            Card(
                              color: Colors.indigo.shade50,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m
                                          ? '${_previousMonthLabel(now)} चे देय'
                                          : 'Dues for ${_previousMonthLabel(now)}',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                    ),
                                    const Divider(),
                                    _row(m ? 'मासिक भाडे' : 'Monthly Rent', '₹${rentDue.toStringAsFixed(0)}'),
                                    _row(m ? 'प्रलंबित लाईट बिल' : 'Pending Light Bill', '₹${pendingLight.toStringAsFixed(0)}'),
                                    if (pendingWater > 0)
                                      _row(m ? 'पाण्याचा टँकर वाटा' : 'Water Tanker Share', '₹${pendingWater.toStringAsFixed(0)}'),
                                    if (pendingMaintenance > 0)
                                      _row(m ? 'देखभाल खर्च' : 'Maintenance', '₹${pendingMaintenance.toStringAsFixed(0)}'),
                                    const Divider(),
                                    _row(
                                      m ? 'एकूण देय रक्कम (Total)' : 'Total Payable',
                                      '₹${totalDue.toStringAsFixed(0)}',
                                      highlight: true,
                                    ),
                                    _row(m ? 'आगाऊ वॉलेट शिल्लक' : 'Advance Wallet', '₹${agreement.walletBalance.toStringAsFixed(0)}'),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: () => _showSubmitPaymentDialog(
                                  agreement: agreement,
                                  pendingLight: pendingLight,
                                  pendingWater: pendingWater,
                                  pendingMaintenance: pendingMaintenance,
                                  totalDue: totalDue,
                                ),
                                icon: const Icon(Icons.payment),
                                label: Text(m ? 'पेमेंट केले (पावती अपलोड करा)' : 'Mark as Paid (Upload UPI Receipt)'),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m ? 'माझा करार' : 'My Agreement',
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                    const Divider(),
                                    _row(m ? 'डिपॉझिट' : 'Security Deposit', '₹${agreement.deposit.toStringAsFixed(0)}'),
                                    _row(m ? 'लॉक-इन' : 'Lock-in', '${agreement.lockInMonths} ${m ? "महिने" : "months"}'),
                                    _row(
                                      m ? 'नूतनीकरण तारीख' : 'Renewal Date',
                                      '${agreement.renewalDate.day}/${agreement.renewalDate.month}/${agreement.renewalDate.year}',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              m ? 'अलीकडील व्यवहार' : 'Recent Transactions',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            ...txs.map((t) => Card(
                                  child: ListTile(
                                    title: Text('${t.type} — ₹${t.amount.toStringAsFixed(0)}'),
                                    subtitle: Text('${t.date.day}/${t.date.month}/${t.date.year}'),
                                    trailing: Chip(
                                      label: Text(t.status),
                                      backgroundColor: (t.status == 'Approved' || t.status == 'Settled')
                                          ? Colors.green.shade100
                                          : t.status == 'Rejected'
                                              ? Colors.red.shade100
                                              : Colors.orange.shade100,
                                    ),
                                  ),
                                )),
                          ],
                        );
                      },
                    );
                  },
                ),
    );
  }

  Widget _row(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontWeight: highlight ? FontWeight.bold : FontWeight.normal),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: highlight ? 16 : 14,
              color: highlight ? Colors.indigo : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}