import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_models.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Stream all properties owned by the logged-in owner
  Stream<List<PropertyModel>> getProperties(String ownerUid) {
    return _db
        .collection('properties')
        .where('owner_uid', isEqualTo: ownerUid)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => PropertyModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  // Add a new property (building)
  Future<void> addProperty(String ownerUid, String name, String address) async {
    await _db.collection('properties').add({
      'owner_uid': ownerUid,
      'name': name,
      'address': address,
    });
  }

  // Update an existing property's name and address
  Future<void> updateProperty(String propertyId, String name, String address) async {
    await _db.collection('properties').doc(propertyId).update({
      'name': name,
      'address': address,
    });
  }

  // Delete a property and all flats linked to it
  Future<void> deleteProperty(String propertyId) async {
    final batch = _db.batch();

    final flatsSnap = await _db
        .collection('flats')
        .where('property_id', isEqualTo: propertyId)
        .get();

    for (final flatDoc in flatsSnap.docs) {
      final agSnap = await _db
          .collection('agreements')
          .where('flat_id', isEqualTo: flatDoc.id)
          .where('is_active', isEqualTo: true)
          .get();
      for (final agDoc in agSnap.docs) {
        batch.update(agDoc.reference, {'is_active': false});
      }
      batch.delete(flatDoc.reference);
    }

    batch.delete(_db.collection('properties').doc(propertyId));
    await batch.commit();
  }

  // Stream all flats inside a specific property
  Stream<List<FlatModel>> getFlats(String propertyId) {
    return _db
        .collection('flats')
        .where('property_id', isEqualTo: propertyId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => FlatModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  // Stream all flats across all properties (for mapping flat numbers in alerts)
  Stream<List<FlatModel>> getAllFlats() {
    return _db.collection('flats').snapshots().map((snap) => snap.docs
        .map((doc) => FlatModel.fromMap(doc.id, doc.data()))
        .toList());
  }

  // Add a new flat to a property
  Future<void> addFlat({
    required String propertyId,
    required String flatNumber,
    required String consumerNo,
  }) async {
    await _db.collection('flats').add({
      'property_id': propertyId,
      'flat_number': flatNumber,
      'mahavitaran_consumer_no': consumerNo,
      'current_tenant_uid': null,
      'current_tenant_name': null,
    });
  }

  // Onboard a tenant + create agreement + auto-create tenant user profile
  Future<void> onboardTenant({
    required String flatId,
    required String tenantName,
    required String phone10Digit,
    required double baseRent,
    required double deposit,
    required double increasePercent,
    required int lockInMonths,
    required DateTime renewalDate,
    double initialWallet = 0.0,
  }) async {
    final fullPhone = '+91$phone10Digit';

    final existingUser = await _db
        .collection('users')
        .where('phone', isEqualTo: fullPhone)
        .limit(1)
        .get();

    String tenantUid;
    if (existingUser.docs.isNotEmpty) {
      tenantUid = existingUser.docs.first.id;
    } else {
      final userDoc = await _db.collection('users').add({
        'phone': fullPhone,
        'role': 'tenant',
        'name': tenantName,
      });
      tenantUid = userDoc.id;
    }

    await _db.collection('agreements').add({
      'flat_id': flatId,
      'tenant_uid': tenantUid,
      'tenant_phone': fullPhone,
      'base_rent': baseRent,
      'deposit': deposit,
      'increase_percent': increasePercent,
      'lock_in_months': lockInMonths,
      'renewal_date': Timestamp.fromDate(renewalDate),
      'wallet_balance': initialWallet,
      'is_active': true,
    });

    await _db.collection('flats').doc(flatId).update({
      'current_tenant_uid': tenantUid,
      'current_tenant_name': tenantName,
    });
  }

  // Stream the active agreement for a specific flat
  Stream<AgreementModel?> getActiveAgreement(String flatId) {
    return _db
        .collection('agreements')
        .where('flat_id', isEqualTo: flatId)
        .where('is_active', isEqualTo: true)
        .limit(1)
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) return null;
      return AgreementModel.fromMap(snap.docs.first.id, snap.docs.first.data());
    });
  }

  // Stream all active rental agreements (for renewal & unpaid rent alerts)
  Stream<List<AgreementModel>> getAllActiveAgreements() {
    return _db
        .collection('agreements')
        .where('is_active', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => AgreementModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  // Add advance/bulk rent to tenant's wallet
  Future<void> addAdvanceToWallet(String agreementId, double amountToAdd) async {
    await _db.collection('agreements').doc(agreementId).update({
      'wallet_balance': FieldValue.increment(amountToAdd),
    });
  }

  // Vacate flat (archive agreement & mark flat vacant)
  Future<void> vacateFlat(String flatId, String agreementId) async {
    await _db.collection('agreements').doc(agreementId).update({
      'is_active': false,
    });
    await _db.collection('flats').doc(flatId).update({
      'current_tenant_uid': null,
      'current_tenant_name': null,
    });
  }

  // Find a flat matching a 12-digit Mahavitaran consumer number
  Future<FlatModel?> findFlatByConsumerNo(String consumerNo) async {
    final snap = await _db
        .collection('flats')
        .where('mahavitaran_consumer_no', isEqualTo: consumerNo.trim())
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;
    return FlatModel.fromMap(snap.docs.first.id, snap.docs.first.data());
  }

  // Assign a scanned light bill as a pending transaction for the tenant
  Future<void> addLightBillTransaction({
    required String flatId,
    required String tenantUid,
    required double amount,
  }) async {
    await _db.collection('transactions').add({
      'flat_id': flatId,
      'tenant_uid': tenantUid,
      'amount': amount,
      'type': 'Light',
      'status': 'Pending',
      'receipt_image_url': null,
      'date': Timestamp.now(),
    });
  }

  // Look up a tenant's Firestore doc ID using their logged-in phone number
  Future<String?> getTenantDocIdByPhone(String phone) async {
    final snap = await _db
        .collection('users')
        .where('phone', isEqualTo: phone)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return snap.docs.first.id;
  }

  // Stream the active agreement for a specific tenant
  Stream<AgreementModel?> getTenantActiveAgreement(String tenantUid) {
    return _db
        .collection('agreements')
        .where('tenant_uid', isEqualTo: tenantUid)
        .where('is_active', isEqualTo: true)
        .limit(1)
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) return null;
      return AgreementModel.fromMap(snap.docs.first.id, snap.docs.first.data());
    });
  }

  // Stream all transactions for a specific tenant
  Stream<List<TransactionModel>> getTenantTransactions(String tenantUid) {
    return _db
        .collection('transactions')
        .where('tenant_uid', isEqualTo: tenantUid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => TransactionModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  // Stream all transactions for a specific flat (for Owner's Flat Detail log)
  Stream<List<TransactionModel>> getFlatTransactions(String flatId) {
    return _db
        .collection('transactions')
        .where('flat_id', isEqualTo: flatId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => TransactionModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  // Stream all transactions (for checking which tenants paid rent this month)
  Stream<List<TransactionModel>> getAllTransactions() {
    return _db.collection('transactions').snapshots().map((snap) => snap.docs
        .map((doc) => TransactionModel.fromMap(doc.id, doc.data()))
        .toList());
  }

  // Tenant compresses & saves UPI receipt directly in Firestore (100% Free Spark Plan)
  Future<void> submitTenantPayment({
    required String tenantUid,
    required String flatId,
    required double amount,
    required String type, // 'Total', 'Rent', 'Light', 'Water', 'Maintenance'
    required File receiptImage,
  }) async {
    final bytes = await receiptImage.readAsBytes();
    final base64Image = base64Encode(bytes);

    await _db.collection('transactions').add({
      'tenant_uid': tenantUid,
      'flat_id': flatId,
      'amount': amount,
      'type': type,
      'status': 'PendingApproval',
      'receipt_image_url': base64Image,
      'date': Timestamp.now(),
    });
  }

  // Owner streams all payments waiting for approval
  Stream<List<TransactionModel>> getPendingApprovals() {
    return _db
        .collection('transactions')
        .where('status', isEqualTo: 'PendingApproval')
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TransactionModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  // Owner approves or rejects a submitted receipt
  // If 'Total' is approved, automatically settle all Pending Light/Water/Maintenance bills
  Future<void> updateTransactionStatus(String transactionId, String newStatus) async {
    final txRef = _db.collection('transactions').doc(transactionId);
    final txDoc = await txRef.get();
    final data = txDoc.data();

    final batch = _db.batch();
    batch.update(txRef, {'status': newStatus});

    if (newStatus == 'Approved' && data != null) {
      final type = data['type'] as String? ?? '';
      final tenantUid = data['tenant_uid'] as String? ?? '';

      if (tenantUid.isNotEmpty) {
        final pendingSnap = await _db
            .collection('transactions')
            .where('tenant_uid', isEqualTo: tenantUid)
            .where('status', isEqualTo: 'Pending')
            .get();

        for (final doc in pendingSnap.docs) {
          final docType = doc.data()['type'] as String? ?? '';
          if (type == 'Total' || docType == type) {
            batch.update(doc.reference, {'status': 'Settled'});
          }
        }
      }
    }

    await batch.commit();
  }
  // Stream all water tanker records for the owner
  Stream<List<WaterTankerModel>> getWaterTankers(String ownerUid) {
    return _db
        .collection('water_tankers')
        .where('owner_uid', isEqualTo: ownerUid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => WaterTankerModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  // Record a water tanker, split cost among selected flats, and handle tenant-paid settlement
  Future<void> addWaterTanker({
    required String ownerUid,
    required String propertyId,
    required String propertyName,
    required DateTime date,
    required int capacityLiters,
    required double totalCost,
    required String paidBy, // 'owner' or tenantUid
    required String paidByName,
    required String settlementMode, // 'wallet', 'owner_owes', or 'none'
    required List<FlatModel> includedFlats,
    required Map<String, double> flatAmounts, // flatId -> share amount
  }) async {
    final batch = _db.batch();
    final Map<String, double> splitsByFlatNumber = {};
    double payerOwnShare = 0.0;

    for (final flat in includedFlats) {
      final share = flatAmounts[flat.id] ?? 0.0;
      if (share <= 0) continue;
      splitsByFlatNumber['Flat ${flat.flatNumber}'] = share;

      // If this tenant paid for the tanker, do NOT charge them a pending bill
      if (paidBy != 'owner' && flat.currentTenantUid == paidBy) {
        payerOwnShare = share;
        continue;
      }

      // Create a Pending 'Water' transaction for every other participating tenant
      if (flat.currentTenantUid != null) {
        final txRef = _db.collection('transactions').doc();
        batch.set(txRef, {
          'flat_id': flat.id,
          'tenant_uid': flat.currentTenantUid,
          'amount': share,
          'type': 'Water',
          'status': 'Pending',
          'receipt_image_url': null,
          'date': Timestamp.fromDate(date),
        });
      }
    }

    // Calculate how much the owner owes back to the paying tenant (if a tenant paid)
    final double reimburseAmount =
        paidBy == 'owner' ? 0.0 : (totalCost - payerOwnShare).clamp(0.0, totalCost);

    // Default mode: auto-credit the paying tenant's Advance Wallet
    if (paidBy != 'owner' && settlementMode == 'wallet' && reimburseAmount > 0) {
      final agSnap = await _db
          .collection('agreements')
          .where('tenant_uid', isEqualTo: paidBy)
          .where('is_active', isEqualTo: true)
          .limit(1)
          .get();

      if (agSnap.docs.isNotEmpty) {
        batch.update(agSnap.docs.first.reference, {
          'wallet_balance': FieldValue.increment(reimburseAmount),
        });
      }
    }

    final tankerRef = _db.collection('water_tankers').doc();
    batch.set(tankerRef, {
      'owner_uid': ownerUid,
      'property_id': propertyId,
      'property_name': propertyName,
      'date': Timestamp.fromDate(date),
      'capacity_liters': capacityLiters,
      'total_cost': totalCost,
      'paid_by': paidBy,
      'paid_by_name': paidByName,
      'settlement_mode': paidBy == 'owner' ? 'none' : settlementMode,
      'owner_owes_amount':
          (paidBy != 'owner' && settlementMode == 'owner_owes') ? reimburseAmount : 0.0,
      'is_owner_settled': !(paidBy != 'owner' && settlementMode == 'owner_owes' && reimburseAmount > 0),
      'splits': splitsByFlatNumber,
    });

    await batch.commit();
  }

  // Mark an 'Owner Owes Tenant' tanker balance as settled
  Future<void> markTankerOwnerSettled(String tankerId) async {
    await _db.collection('water_tankers').doc(tankerId).update({
      'is_owner_settled': true,
    });
  }
  // Stream all maintenance records for the owner
  Stream<List<MaintenanceModel>> getMaintenanceLogs(String ownerUid) {
    return _db
        .collection('maintenance_logs')
        .where('owner_uid', isEqualTo: ownerUid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => MaintenanceModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  // Add a maintenance record (and optionally bill the tenant if flat-specific)
  Future<void> addMaintenanceLog({
    required String ownerUid,
    required String propertyId,
    required String propertyName,
    FlatModel? flat,
    required String workDone,
    required String vendorName,
    required DateTime date,
    required double amount,
    required String paidBy,
    required bool chargeToTenant,
  }) async {
    final batch = _db.batch();

    final logRef = _db.collection('maintenance_logs').doc();
    batch.set(logRef, {
      'owner_uid': ownerUid,
      'property_id': propertyId,
      'property_name': propertyName,
      'flat_id': flat?.id,
      'flat_number': flat?.flatNumber,
      'work_done': workDone,
      'vendor_name': vendorName,
      'date': Timestamp.fromDate(date),
      'amount': amount,
      'paid_by': paidBy,
      'charged_to_tenant': chargeToTenant,
    });

    // If owner paid and chose to bill this flat's tenant, add a Pending Maintenance due
    if (chargeToTenant && flat != null && flat.currentTenantUid != null && amount > 0) {
      final txRef = _db.collection('transactions').doc();
      batch.set(txRef, {
        'flat_id': flat.id,
        'tenant_uid': flat.currentTenantUid,
        'amount': amount,
        'type': 'Maintenance',
        'status': 'Pending',
        'receipt_image_url': null,
        'date': Timestamp.fromDate(date),
      });
    }

    await batch.commit();
  }

  // Delete a maintenance record
  Future<void> deleteMaintenanceLog(String logId) async {
    await _db.collection('maintenance_logs').doc(logId).delete();
  }
}