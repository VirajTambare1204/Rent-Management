import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_models.dart';
import '../services/firestore_service.dart';

class WaterTankerScreen extends StatefulWidget {
  final bool isMarathi;

  const WaterTankerScreen({super.key, required this.isMarathi});

  @override
  State<WaterTankerScreen> createState() => _WaterTankerScreenState();
}

class _WaterTankerScreenState extends State<WaterTankerScreen> {
  final _service = FirestoreService();

  Future<void> _showAddTankerSheet() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final props = await _service.getProperties(uid).first;
    if (props.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isMarathi
                  ? 'कृपया आधी मालमत्ता आणि फ्लॅट जोडा.'
                  : 'Please add a property and flats first.',
            ),
          ),
        );
      }
      return;
    }

    PropertyModel selectedProp = props.first;
    List<FlatModel> occupiedFlats = (await _service.getFlats(selectedProp.id).first)
        .where((f) => f.currentTenantUid != null)
        .toList();

    DateTime selectedDate = DateTime.now();
    final capacityCtrl = TextEditingController(text: '10000');
    final costCtrl = TextEditingController();

    String paidBy = 'owner'; // 'owner' or tenantUid
    String paidByName = 'Owner';
    String settlementMode = 'wallet'; // Default: auto-credit Advance Wallet
    String splitMode = 'equal_all'; // 'equal_all', 'selected', 'ratio'

    Set<String> selectedFlatIds = occupiedFlats.map((f) => f.id).toSet();
    Map<String, TextEditingController> ratioCtrls = {
      for (final f in occupiedFlats) f.id: TextEditingController(text: '1'),
    };
    bool isSaving = false;

    Map<String, double> calculateShares() {
      final cost = double.tryParse(costCtrl.text.trim()) ?? 0.0;
      if (cost <= 0 || occupiedFlats.isEmpty) return {};

      final activeFlats = splitMode == 'equal_all'
          ? occupiedFlats
          : occupiedFlats.where((f) => selectedFlatIds.contains(f.id)).toList();

      if (activeFlats.isEmpty) return {};

      if (splitMode == 'ratio') {
        double totalWeight = 0;
        final weights = <String, double>{};
        for (final f in activeFlats) {
          final w = double.tryParse(ratioCtrls[f.id]?.text.trim() ?? '0') ?? 0;
          weights[f.id] = w;
          totalWeight += w;
        }
        if (totalWeight <= 0) return {};
        return {
          for (final f in activeFlats)
            f.id: double.parse((cost * (weights[f.id]! / totalWeight)).toStringAsFixed(0)),
        };
      } else {
        final perFlat = double.parse((cost / activeFlats.length).toStringAsFixed(0));
        return {for (final f in activeFlats) f.id: perFlat};
      }
    }

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final m = widget.isMarathi;
          final shares = calculateShares();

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
                    m ? 'नवीन पाण्याचा टँकर जोडा' : 'Add Water Tanker',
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
                      final flats = (await _service.getFlats(p.id).first)
                          .where((f) => f.currentTenantUid != null)
                          .toList();
                      setSheetState(() {
                        selectedProp = p;
                        occupiedFlats = flats;
                        selectedFlatIds = flats.map((f) => f.id).toSet();
                        ratioCtrls = {
                          for (final f in flats) f.id: TextEditingController(text: '1'),
                        };
                        paidBy = 'owner';
                        paidByName = 'Owner';
                      });
                    },
                  ),
                  const SizedBox(height: 10),

                  // Date + Capacity + Cost
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: capacityCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: m ? 'क्षमता (लिटर)' : 'Capacity (Liters)',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: costCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setSheetState(() {}),
                          decoration: InputDecoration(
                            labelText: m ? 'एकूण रक्कम (₹)' : 'Total Cost (₹)',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(m ? 'तारीख' : 'Date'),
                    subtitle: Text('${selectedDate.day}/${selectedDate.month}/${selectedDate.year}'),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime(2024),
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                      );
                      if (picked != null) setSheetState(() => selectedDate = picked);
                    },
                  ),
                  const Divider(),

                  // Who Paid?
                  DropdownButtonFormField<String>(
                    initialValue: paidBy,
                    decoration: InputDecoration(
                      labelText: m ? 'पैसे कोणी भरले?' : 'Paid By',
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'owner',
                        child: Text(m ? 'मालक (Owner)' : 'Owner'),
                      ),
                      ...occupiedFlats.map((f) => DropdownMenuItem(
                            value: f.currentTenantUid!,
                            child: Text('Flat ${f.flatNumber} — ${f.currentTenantName}'),
                          )),
                    ],
                    onChanged: (val) {
                      if (val == null) return;
                      setSheetState(() {
                        paidBy = val;
                        if (val == 'owner') {
                          paidByName = 'Owner';
                        } else {
                          final match = occupiedFlats.firstWhere((f) => f.currentTenantUid == val);
                          paidByName = 'Flat ${match.flatNumber} (${match.currentTenantName})';
                        }
                      });
                    },
                  ),

                  // Settlement mode when a tenant paid
                  if (paidBy != 'owner') ...[
                    const SizedBox(height: 10),
                    Text(
                      m ? 'भाडेकरूला परतावा कसा द्यायचा?' : 'Reimburse Paying Tenant Via:',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: 'wallet',
                      groupValue: settlementMode,
                      title: Text(m ? 'आगाऊ वॉलेटमध्ये जमा करा (Default)' : 'Auto-Credit Advance Wallet (Default)'),
                      onChanged: (v) => setSheetState(() => settlementMode = v!),
                    ),
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: 'owner_owes',
                      groupValue: settlementMode,
                      title: Text(m ? 'स्वतंत्र नोंद ठेवा (मालक देणे आहे)' : 'Track Separately (Owner Owes Tenant)'),
                      onChanged: (v) => setSheetState(() => settlementMode = v!),
                    ),
                  ],

                  const Divider(),

                  // Split Mode
                  DropdownButtonFormField<String>(
                    initialValue: splitMode,
                    decoration: InputDecoration(
                      labelText: m ? 'विभागणी प्रकार' : 'Split Method',
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'equal_all',
                        child: Text(m ? 'सर्व भाडेकरूंमध्ये समान' : 'Equal (All Occupied Flats)'),
                      ),
                      DropdownMenuItem(
                        value: 'selected',
                        child: Text(m ? 'निवडक फ्लॅट्समध्ये समान' : 'Selected Flats Only (Equal)'),
                      ),
                      DropdownMenuItem(
                        value: 'ratio',
                        child: Text(m ? 'प्रमाणानुसार (Custom Ratio)' : 'Custom Ratio / Weight'),
                      ),
                    ],
                    onChanged: (v) => setSheetState(() => splitMode = v ?? 'equal_all'),
                  ),
                  const SizedBox(height: 10),

                  // Flat list with checkboxes / ratio inputs & live ₹ preview
                  if (occupiedFlats.isEmpty)
                    Text(
                      m ? 'या इमारतीत कोणतेही भाडेकरू नाहीत.' : 'No occupied flats in this building.',
                      style: const TextStyle(color: Colors.red),
                    )
                  else
                    ...occupiedFlats.map((flat) {
                      final isChecked = splitMode == 'equal_all' || selectedFlatIds.contains(flat.id);
                      final shareAmt = shares[flat.id] ?? 0;

                      return Row(
                        children: [
                          if (splitMode != 'equal_all')
                            Checkbox(
                              value: isChecked,
                              onChanged: (checked) {
                                setSheetState(() {
                                  if (checked == true) {
                                    selectedFlatIds.add(flat.id);
                                  } else {
                                    selectedFlatIds.remove(flat.id);
                                  }
                                });
                              },
                            ),
                          Expanded(
                            child: Text('Flat ${flat.flatNumber} (${flat.currentTenantName})'),
                          ),
                          if (splitMode == 'ratio' && isChecked)
                            SizedBox(
                              width: 55,
                              child: TextField(
                                controller: ratioCtrls[flat.id],
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                onChanged: (_) => setSheetState(() {}),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  labelText: 'Ratio',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                          const SizedBox(width: 8),
                          Text(
                            '₹${shareAmt.toStringAsFixed(0)}',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
                          ),
                        ],
                      );
                    }),

                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: isSaving
                          ? null
                          : () async {
                              final cost = double.tryParse(costCtrl.text.trim()) ?? 0;
                              final cap = int.tryParse(capacityCtrl.text.trim()) ?? 0;
                              if (cost <= 0 || shares.isEmpty) return;

                              setSheetState(() => isSaving = true);
                              final included = occupiedFlats
                                  .where((f) => shares.containsKey(f.id))
                                  .toList();

                              await _service.addWaterTanker(
                                ownerUid: uid,
                                propertyId: selectedProp.id,
                                propertyName: selectedProp.name,
                                date: selectedDate,
                                capacityLiters: cap,
                                totalCost: cost,
                                paidBy: paidBy,
                                paidByName: paidByName,
                                settlementMode: settlementMode,
                                includedFlats: included,
                                flatAmounts: shares,
                              );

                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                      icon: const Icon(Icons.water_drop),
                      label: isSaving
                          ? const CircularProgressIndicator()
                          : Text(m ? 'टँकर जतन करा व वाटा पाठवा' : 'Save Tanker & Split Dues'),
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
        title: Text(m ? 'पाण्याचा टँकर व्यवस्थापन' : 'Water Tanker Manager'),
      ),
      body: StreamBuilder<List<WaterTankerModel>>(
        stream: _service.getWaterTankers(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final tankers = snapshot.data ?? [];
          if (tankers.isEmpty) {
            return Center(
              child: Text(
                m
                    ? 'अद्याप कोणतीही टँकर नोंद नाही.\nखालील + बटण दाबून जोडा.'
                    : 'No water tanker records yet.\nTap + below to add one.',
                textAlign: TextAlign.center,
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: tankers.length,
            itemBuilder: (context, index) {
              final t = tankers[index];
              final owesTenant = !t.isOwnerSettled && t.ownerOwesAmount > 0;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${t.propertyName} • ${t.capacityLiters}L',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          Text(
                            '₹${t.totalCost.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.indigo,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${t.date.day}/${t.date.month}/${t.date.year}  |  ${m ? "पैसे भरले" : "Paid by"}: ${t.paidByName}',
                        style: const TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: t.splits.entries
                            .map((e) => Chip(
                                  label: Text('${e.key}: ₹${e.value.toStringAsFixed(0)}'),
                                  visualDensity: VisualDensity.compact,
                                ))
                            .toList(),
                      ),
                      if (t.paidBy != 'owner' && t.settlementMode == 'wallet')
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            m
                                ? '✓ परतावा भाडेकरूच्या Advance Wallet मध्ये जमा केला'
                                : '✓ Reimbursement auto-credited to tenant Advance Wallet',
                            style: TextStyle(color: Colors.green.shade800, fontSize: 12),
                          ),
                        ),
                      if (owesTenant)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                m
                                    ? 'मालक देणे आहे: ₹${t.ownerOwesAmount.toStringAsFixed(0)}'
                                    : 'Owner Owes Tenant: ₹${t.ownerOwesAmount.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () => _service.markTankerOwnerSettled(t.id),
                                child: Text(m ? 'परत केले (Settled)' : 'Mark Paid'),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTankerSheet,
        icon: const Icon(Icons.add),
        label: Text(m ? 'टँकर जोडा' : 'Add Tanker'),
      ),
    );
  }
}