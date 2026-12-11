import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_models.dart';
import '../services/firestore_service.dart';
import 'property_detail_screen.dart';
import 'ocr_scanner_screen.dart';
import 'approvals_screen.dart';
import 'flat_detail_screen.dart';
import 'water_tanker_screen.dart';
import 'maintenance_screen.dart';
import '../widgets/dashboard_charts.dart';

class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({super.key});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  final FirestoreService _service = FirestoreService();
  bool _isMarathi = false;
  bool _renewalPopupShown = false;

  // Add Property Dialog
  void _showAddPropertyDialog() {
    final nameController = TextEditingController();
    final addressController = TextEditingController();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_isMarathi ? 'नवीन मालमत्ता जोडा' : 'Add New Property'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: _isMarathi ? 'इमारतीचे नाव' : 'Building / Property Name',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: addressController,
              decoration: InputDecoration(
                labelText: _isMarathi ? 'पत्ता' : 'Address',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_isMarathi ? 'रद्द करा' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty) return;
              await _service.addProperty(
                uid,
                nameController.text.trim(),
                addressController.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(_isMarathi ? 'जतन करा' : 'Save'),
          ),
        ],
      ),
    );
  }

  // Edit Property Warning & Form Pop-up
  void _showEditPropertyDialog(PropertyModel prop) {
    final nameController = TextEditingController(text: prop.name);
    final addressController = TextEditingController(text: prop.address);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.edit_note, color: Colors.orange),
            const SizedBox(width: 8),
            Expanded(
              child: Text(_isMarathi ? 'मालमत्ता संपादित करा' : 'Edit Property'),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isMarathi
                  ? 'चेतावणी: तुम्ही "${prop.name}" चे तपशील बदलणार आहात.'
                  : 'Warning: You are about to edit "${prop.name}".',
              style: TextStyle(color: Colors.orange.shade900, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: _isMarathi ? 'इमारतीचे नाव' : 'Building / Property Name',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: addressController,
              decoration: InputDecoration(
                labelText: _isMarathi ? 'पत्ता' : 'Address',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_isMarathi ? 'रद्द करा' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty) return;
              await _service.updateProperty(
                prop.id,
                nameController.text.trim(),
                addressController.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(_isMarathi ? 'बदल जतन करा' : 'Confirm Edit'),
          ),
        ],
      ),
    );
  }

  // Delete Property Warning Pop-up
  void _showDeletePropertyDialog(PropertyModel prop) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red),
            const SizedBox(width: 8),
            Expanded(
              child: Text(_isMarathi ? 'मालमत्ता हटवायची का?' : 'Delete Property?'),
            ),
          ],
        ),
        content: Text(
          _isMarathi
              ? 'चेतावणी: तुम्ही "${prop.name}" आणि त्यातील सर्व फ्लॅट्स कायमचे हटवणार आहात. ही कृती पूर्ववत करता येणार नाही.'
              : 'Warning: You are about to permanently delete "${prop.name}" and all flats inside it. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_isMarathi ? 'रद्द करा' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              await _service.deleteProperty(prop.id);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(_isMarathi ? 'होय, हटवा' : 'Yes, Delete'),
          ),
        ],
      ),
    );
  }

  // Trigger 30 / 15 / 5-day Renewal Pop-up once per app session
  void _maybeShowRenewalPopup(
    List<AgreementModel> expiringAgreements,
    Map<String, FlatModel> flatMap,
  ) {
    if (_renewalPopupShown || expiringAgreements.isEmpty) return;
    _renewalPopupShown = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.notifications_active, color: Colors.deepOrange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isMarathi ? 'करार नूतनीकरण सूचना' : 'Agreement Renewal Alert',
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: expiringAgreements.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (_, i) {
                final ag = expiringAgreements[i];
                final flat = flatMap[ag.flatId];
                final daysLeft = ag.renewalDate.difference(DateTime.now()).inDays;

                String stageLabel;
                if (daysLeft < 0) {
                  stageLabel = _isMarathi
                      ? '${daysLeft.abs()} दिवस उलटून गेले (Expired)'
                      : 'Expired ${daysLeft.abs()} days ago';
                } else if (daysLeft <= 5) {
                  stageLabel = _isMarathi
                      ? 'अंतिम सूचना: $daysLeft दिवस बाकी'
                      : '5-Day Urgent Alert: $daysLeft days left';
                } else if (daysLeft <= 15) {
                  stageLabel = _isMarathi
                      ? '15 दिवसांची सूचना: $daysLeft दिवस बाकी'
                      : '15-Day Alert: $daysLeft days left';
                } else {
                  stageLabel = _isMarathi
                      ? '30 दिवसांची सूचना: $daysLeft दिवस बाकी'
                      : '30-Day Alert: $daysLeft days left';
                }

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${_isMarathi ? "फ्लॅट" : "Flat"} ${flat?.flatNumber ?? "-"} — ${flat?.currentTenantName ?? "Tenant"}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(stageLabel),
                );
              },
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_isMarathi ? 'ठीक आहे' : 'Got It'),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildAnalyticsHeader(
    String uid,
    List<AgreementModel> agreements,
    List<TransactionModel> txs,
  ) {
    final now = DateTime.now();
    final expectedRent = agreements.fold<double>(0, (s, a) => s + a.baseRent);
    final collectedRent = txs
        .where((t) =>
            (t.type == 'Rent' || t.type == 'Total') &&
            t.status == 'Approved' &&
            t.date.year == now.year &&
            t.date.month == now.month)
        .fold<double>(0, (s, t) => s + t.amount);

    return StreamBuilder<List<WaterTankerModel>>(
      stream: _service.getWaterTankers(uid),
      builder: (context, waterSnap) {
        final waterCost = (waterSnap.data ?? [])
            .where((w) => w.date.year == now.year && w.date.month == now.month)
            .fold<double>(0, (s, w) => s + w.totalCost);

        return StreamBuilder<List<MaintenanceModel>>(
          stream: _service.getMaintenanceLogs(uid),
          builder: (context, maintSnap) {
            final maintCost = (maintSnap.data ?? [])
                .where((m) => m.date.year == now.year && m.date.month == now.month)
                .fold<double>(0, (s, m) => s + m.amount);

            return OwnerAnalyticsCard(
              collectedRent: collectedRent,
              expectedRent: expectedRent,
              waterExpense: waterCost,
              maintenanceExpense: maintCost,
              isMarathi: _isMarathi,
            );
          },
        );
      },
    );
  }

  Widget _buildAlertsSection() {
    return StreamBuilder<List<FlatModel>>(
      stream: _service.getAllFlats(),
      builder: (context, flatSnap) {
        final flats = flatSnap.data ?? [];
        final flatMap = {for (final f in flats) f.id: f};

        return StreamBuilder<List<AgreementModel>>(
          stream: _service.getAllActiveAgreements(),
          builder: (context, agSnap) {
            final agreements = agSnap.data ?? [];

            return StreamBuilder<List<TransactionModel>>(
              stream: _service.getAllTransactions(),
              builder: (context, txSnap) {
                final txs = txSnap.data ?? [];
                final now = DateTime.now();
                final ownerUid = FirebaseAuth.instance.currentUser?.uid ?? '';

                // 1. Pending UPI Approvals
                final pendingApprovals =
                    txs.where((t) => t.status == 'PendingApproval').toList();

                // 2. Unpaid Rent This Month (for previous month's billing cycle)
                final unpaidRentAgreements = agreements.where((ag) {
                  final hasPaidThisMonth = txs.any((t) =>
                      t.flatId == ag.flatId &&
                      (t.type == 'Rent' || t.type == 'Total') &&
                      (t.status == 'Approved' || t.status == 'PendingApproval') &&
                      t.date.year == now.year &&
                      t.date.month == now.month);
                  return !hasPaidThisMonth;
                }).toList();

                // 3. Expiring Agreements (<= 30 days or already expired)
                final expiringAgreements = agreements.where((ag) {
                  final daysLeft = ag.renewalDate.difference(now).inDays;
                  return daysLeft <= 30;
                }).toList()
                  ..sort((a, b) => a.renewalDate.compareTo(b.renewalDate));

                _maybeShowRenewalPopup(expiringAgreements, flatMap);

                final analyticsWidget =
                    _buildAnalyticsHeader(ownerUid, agreements, txs);

                if (pendingApprovals.isEmpty &&
                    unpaidRentAgreements.isEmpty &&
                    expiringAgreements.isEmpty) {
                  return analyticsWidget;
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    analyticsWidget,
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isMarathi ? 'महत्त्वाच्या सूचना (Alerts)' : 'Alerts & Action Needed',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),

                          // Alert 1: Pending UPI Approvals
                          if (pendingApprovals.isNotEmpty)
                            Card(
                              color: Colors.blue.shade50,
                              child: ListTile(
                                leading: const Icon(Icons.verified_user, color: Colors.blue),
                                title: Text(
                                  _isMarathi
                                      ? '${pendingApprovals.length} पेमेंट मंजुरीसाठी प्रलंबित'
                                      : '${pendingApprovals.length} Payment(s) Waiting Approval',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  _isMarathi
                                      ? 'पावती तपासण्यासाठी येथे क्लिक करा'
                                      : 'Tap to review uploaded UPI receipts',
                                ),
                                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ApprovalsScreen(isMarathi: _isMarathi),
                                    ),
                                  );
                                },
                              ),
                            ),

                          // Alert 2: Pending Rent This Month
                          if (unpaidRentAgreements.isNotEmpty)
                            Card(
                              color: Colors.red.shade50,
                              child: ExpansionTile(
                                leading: const Icon(Icons.money_off, color: Colors.red),
                                title: Text(
                                  _isMarathi
                                      ? '${unpaidRentAgreements.length} फ्लॅट्सचे भाडे बाकी आहे'
                                      : '${unpaidRentAgreements.length} Flat(s) Rent Pending',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                children: unpaidRentAgreements.map((ag) {
                                  final flat = flatMap[ag.flatId];
                                  return ListTile(
                                    dense: true,
                                    title: Text(
                                      '${_isMarathi ? "फ्लॅट" : "Flat"} ${flat?.flatNumber ?? "-"} — ${flat?.currentTenantName ?? "Tenant"}',
                                    ),
                                    trailing: Text(
                                      '₹${ag.baseRent.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red,
                                      ),
                                    ),
                                    onTap: flat == null
                                        ? null
                                        : () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => FlatDetailScreen(
                                                  flat: flat,
                                                  isMarathi: _isMarathi,
                                                ),
                                              ),
                                            );
                                          },
                                  );
                                }).toList(),
                              ),
                            ),

                          // Alert 3: Expiring / Expired Agreements (Always Visible until updated)
                          if (expiringAgreements.isNotEmpty)
                            Card(
                              color: Colors.amber.shade50,
                              child: ExpansionTile(
                                initiallyExpanded: true,
                                leading: const Icon(Icons.event_repeat, color: Colors.deepOrange),
                                title: Text(
                                  _isMarathi
                                      ? '${expiringAgreements.length} करार नूतनीकरण बाकी'
                                      : '${expiringAgreements.length} Agreement(s) Ending Soon',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                children: expiringAgreements.map((ag) {
                                  final flat = flatMap[ag.flatId];
                                  final daysLeft = ag.renewalDate.difference(now).inDays;
                                  final isUrgent = daysLeft <= 5;

                                  return ListTile(
                                    dense: true,
                                    title: Text(
                                      '${_isMarathi ? "फ्लॅट" : "Flat"} ${flat?.flatNumber ?? "-"} — ${flat?.currentTenantName ?? "Tenant"}',
                                    ),
                                    subtitle: Text(
                                      daysLeft < 0
                                          ? (_isMarathi
                                              ? '${daysLeft.abs()} दिवस उलटले'
                                              : 'Expired ${daysLeft.abs()} days ago')
                                          : (_isMarathi
                                              ? '$daysLeft दिवस बाकी (${ag.renewalDate.day}/${ag.renewalDate.month}/${ag.renewalDate.year})'
                                              : '$daysLeft days left (${ag.renewalDate.day}/${ag.renewalDate.month}/${ag.renewalDate.year})'),
                                      style: TextStyle(
                                        color: isUrgent ? Colors.red : Colors.orange.shade900,
                                        fontWeight: isUrgent ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: flat == null
                                        ? null
                                        : () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => FlatDetailScreen(
                                                  flat: flat,
                                                  isMarathi: _isMarathi,
                                                ),
                                              ),
                                            );
                                          },
                                  );
                                }).toList(),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(_isMarathi ? 'मालक डॅशबोर्ड' : 'Owner Dashboard'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _isMarathi = !_isMarathi),
            child: Text(
              _isMarathi ? 'ENG' : 'मराठी',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Icon(Icons.home_work_rounded, color: Colors.white, size: 40),
                  const SizedBox(height: 8),
                  Text(
                    _isMarathi ? 'भाडे व्यवस्थापन' : 'Rent Manager',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.apartment),
              title: Text(_isMarathi ? 'माझ्या मालमत्ता' : 'My Properties'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.add_business),
              title: Text(_isMarathi ? 'नवीन मालमत्ता जोडा' : 'Add New Property'),
              onTap: () {
                Navigator.pop(context);
                _showAddPropertyDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.document_scanner),
              title: Text(_isMarathi ? 'लाईट बिल स्कॅन करा (OCR)' : 'Scan Light Bill (OCR)'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OcrScannerScreen(isMarathi: _isMarathi),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.verified_user),
              title: Text(_isMarathi ? 'पेमेंट मंजुरी' : 'Payment Approvals'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ApprovalsScreen(isMarathi: _isMarathi),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.water_drop),
              title: Text(_isMarathi ? 'पाण्याचा टँकर' : 'Water Tanker Manager'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WaterTankerScreen(isMarathi: _isMarathi),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.build_circle),
              title: Text(_isMarathi ? 'देखभाल नोंदवही' : 'Maintenance Log'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MaintenanceScreen(isMarathi: _isMarathi),
                  ),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.translate),
              title: Text(_isMarathi ? 'Switch to English' : 'मराठी मध्ये बदला'),
              onTap: () {
                setState(() => _isMarathi = !_isMarathi);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: Text(
                _isMarathi ? 'लॉग आउट' : 'Logout',
                style: const TextStyle(color: Colors.red),
              ),
              onTap: () => FirebaseAuth.instance.signOut(),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 84),
        children: [
          _buildAlertsSection(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              _isMarathi ? 'माझ्या मालमत्ता' : 'My Properties',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          StreamBuilder<List<PropertyModel>>(
            stream: _service.getProperties(uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final properties = snapshot.data ?? [];
              if (properties.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      _isMarathi
                          ? 'अद्याप कोणतीही मालमत्ता नाही.\nखालील + बटण दाबून इमारत जोडा.'
                          : 'No properties yet.\nTap + below to add your first building.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: properties.length,
                itemBuilder: (context, index) {
                  final prop = properties[index];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.apartment)),
                      title: Text(
                        prop.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(prop.address.isEmpty ? 'No address' : prop.address),
                      trailing: PopupMenuButton<String>(
                        onSelected: (choice) {
                          if (choice == 'edit') {
                            _showEditPropertyDialog(prop);
                          } else if (choice == 'delete') {
                            _showDeletePropertyDialog(prop);
                          }
                        },
                        itemBuilder: (ctx) => [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                const Icon(Icons.edit, size: 18, color: Colors.orange),
                                const SizedBox(width: 8),
                                Text(_isMarathi ? 'संपादित करा' : 'Edit'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                const Icon(Icons.delete, size: 18, color: Colors.red),
                                const SizedBox(width: 8),
                                Text(_isMarathi ? 'हटवा' : 'Delete'),
                              ],
                            ),
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PropertyDetailScreen(
                              property: prop,
                              isMarathi: _isMarathi,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddPropertyDialog,
        icon: const Icon(Icons.add),
        label: Text(_isMarathi ? 'मालमत्ता जोडा' : 'Add Property'),
      ),
    );
  }
}