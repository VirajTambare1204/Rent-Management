import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_models.dart';
import '../services/firestore_service.dart';

class MaintenanceScreen extends StatefulWidget {
  final bool isMarathi;

  const MaintenanceScreen({super.key, required this.isMarathi});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  final _service = FirestoreService();

  Future<void> _showAddMaintenanceSheet() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final props = await _service.getProperties(uid).first;
    if (props.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isMarathi
                  ? 'कृपया आधी मालमत्ता जोडा.'
                  : 'Please add a property first.',
            ),
          ),
        );
      }
      return;
    }

    PropertyModel selectedProp = props.first;
    List<FlatModel> flats = await _service.getFlats(selectedProp.id).first;
    FlatModel? selectedFlat; // null = Common / Building-wide

    final workCtrl = TextEditingController();
    final vendorCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();
    String paidBy = 'Owner';
    bool chargeToTenant = false;
    bool isSaving = false;

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final m = widget.isMarathi;
          final occupiedFlats = flats.where((f) => f.currentTenantUid != null).toList();

          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m ? 'नवीन देखभाल नोंद (Maintenance)' : 'Add Maintenance Record',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  // Property selector
                  DropdownButtonFormField<PropertyModel>(
                    initialValue: selectedProp,
                    decoration: InputDecoration(
                      labelText: m ? 'इमारत निवडा' : 'Select Property',
                      border: const OutlineInputBorder(),
                    ),
                    items: props
                        .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                        .toList(),
                    onChanged: (p) async {
                      if (p == null) return;
                      final newFlats = await _service.getFlats(p.id).first;
                      setSheetState(() {
                        selectedProp = p;
                        flats = newFlats;
                        selectedFlat = null;
                        paidBy = 'Owner';
                        chargeToTenant = false;
                      });
                    },
                  ),
                  const SizedBox(height: 10),

                  // Optional Flat selector (Building-wide or specific flat)
                  DropdownButtonFormField<FlatModel?>(
                    initialValue: selectedFlat,
                    decoration: InputDecoration(
                      labelText: m ? 'फ्लॅट (ऐच्छिक)' : 'Flat (Optional)',
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem<FlatModel?>(
                        value: null,
                        child: Text(m ? 'संपूर्ण इमारत (Common Area)' : 'Entire Building (Common Area)'),
                      ),
                      ...flats.map((f) => DropdownMenuItem<FlatModel?>(
                            value: f,
                            child: Text(
                              'Flat ${f.flatNumber}${f.currentTenantName != null ? " (${f.currentTenantName})" : " (Vacant)"}',
                            ),
                          )),
                    ],
                    onChanged: (f) {
                      setSheetState(() {
                        selectedFlat = f;
                        if (f == null || f.currentTenantUid == null) {
                          chargeToTenant = false;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 10),

                  // Work done
                  TextField(
                    controller: workCtrl,
                    decoration: InputDecoration(
                      labelText: m ? 'काय काम केले? (उदा. प्लंबिंग, पेंटिंग)' : 'Work Done (e.g. Plumbing, Painting)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Vendor / Worker name
                  TextField(
                    controller: vendorCtrl,
                    decoration: InputDecoration(
                      labelText: m ? 'कोणी काम केले? (कामगार / दुकान)' : 'Done By (Worker / Vendor Name)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Amount + Date
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: amountCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: m ? 'खर्च (₹)' : 'Amount Paid (₹)',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: selectedDate,
                              firstDate: DateTime(2024),
                              lastDate: DateTime.now().add(const Duration(days: 30)),
                            );
                            if (picked != null) setSheetState(() => selectedDate = picked);
                          },
                          icon: const Icon(Icons.calendar_today, size: 18),
                          label: Text('${selectedDate.day}/${selectedDate.month}/${selectedDate.year}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Who paid
                  DropdownButtonFormField<String>(
                    initialValue: paidBy,
                    decoration: InputDecoration(
                      labelText: m ? 'पैसे कोणी भरले?' : 'Paid By',
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'Owner',
                        child: Text(m ? 'मालक (Owner)' : 'Owner'),
                      ),
                      ...occupiedFlats.map((f) {
                        final label = 'Flat ${f.flatNumber} (${f.currentTenantName})';
                        return DropdownMenuItem(value: label, child: Text(label));
                      }),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setSheetState(() {
                        paidBy = v;
                        if (v != 'Owner') chargeToTenant = false;
                      });
                    },
                  ),

                  // Optional: charge to tenant if Owner paid for a specific occupied flat
                  if (paidBy == 'Owner' && selectedFlat?.currentTenantUid != null)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        m ? 'हा खर्च भाडेकरूच्या बिलात जोडा' : 'Add this cost to tenant\'s pending dues',
                      ),
                      value: chargeToTenant,
                      onChanged: (v) => setSheetState(() => chargeToTenant = v),
                    ),

                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: isSaving
                          ? null
                          : () async {
                              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                              if (workCtrl.text.trim().isEmpty || amt <= 0) return;

                              setSheetState(() => isSaving = true);
                              await _service.addMaintenanceLog(
                                ownerUid: uid,
                                propertyId: selectedProp.id,
                                propertyName: selectedProp.name,
                                flat: selectedFlat,
                                workDone: workCtrl.text.trim(),
                                vendorName: vendorCtrl.text.trim().isEmpty
                                    ? 'N/A'
                                    : vendorCtrl.text.trim(),
                                date: selectedDate,
                                amount: amt,
                                paidBy: paidBy,
                                chargeToTenant: chargeToTenant,
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                      icon: const Icon(Icons.build_circle),
                      label: isSaving
                          ? const CircularProgressIndicator()
                          : Text(m ? 'नोंद जतन करा' : 'Save Maintenance Record'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final m = widget.isMarathi;

    return Scaffold(
      appBar: AppBar(
        title: Text(m ? 'देखभाल नोंदवही (Maintenance)' : 'Maintenance Log'),
      ),
      body: StreamBuilder<List<MaintenanceModel>>(
        stream: _service.getMaintenanceLogs(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final logs = snapshot.data ?? [];
          if (logs.isEmpty) {
            return Center(
              child: Text(
                m
                    ? 'अद्याप कोणतीही देखभाल नोंद नाही.\nखालील + बटण दाबून जोडा.'
                    : 'No maintenance records yet.\nTap + below to add one.',
                textAlign: TextAlign.center,
              ),
            );
          }

          final totalSpent = logs.fold<double>(0, (sum, item) => sum + item.amount);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Card(
                  color: Colors.teal.shade50,
                  child: ListTile(
                    leading: const Icon(Icons.handyman, color: Colors.teal),
                    title: Text(
                      m ? 'एकूण देखभाल खर्च' : 'Total Maintenance Logged',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    trailing: Text(
                      '₹${totalSpent.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: logs.length,
                  itemBuilder: (context, index) {
                    final log = logs[index];
                    final location = log.flatNumber != null
                        ? '${log.propertyName} • Flat ${log.flatNumber}'
                        : '${log.propertyName} • Common Area';

                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.teal.shade100,
                          child: const Icon(Icons.build, color: Colors.teal),
                        ),
                        title: Text(
                          log.workDone,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '$location\n'
                          '${m ? "कामगार" : "By"}: ${log.vendorName}  |  ${log.date.day}/${log.date.month}/${log.date.year}\n'
                          '${m ? "पैसे भरले" : "Paid by"}: ${log.paidBy}'
                          '${log.chargedToTenant ? (m ? " • भाडेकरूवर आकारले" : " • Billed to Tenant") : ""}',
                        ),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '₹${log.amount.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.indigo,
                              ),
                            ),
                            InkWell(
                              onTap: () => _service.deleteMaintenanceLog(log.id),
                              child: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddMaintenanceSheet,
        icon: const Icon(Icons.add),
        label: Text(m ? 'देखभाल जोडा' : 'Add Maintenance'),
      ),
    );
  }
}