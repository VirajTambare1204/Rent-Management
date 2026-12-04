import 'package:cloud_firestore/cloud_firestore.dart';

class PropertyModel {
  final String id;
  final String ownerUid;
  final String name;
  final String address;

  PropertyModel({
    required this.id,
    required this.ownerUid,
    required this.name,
    required this.address,
  });

  factory PropertyModel.fromMap(String id, Map<String, dynamic> data) {
    return PropertyModel(
      id: id,
      ownerUid: data['owner_uid'] ?? '',
      name: data['name'] ?? '',
      address: data['address'] ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'owner_uid': ownerUid,
        'name': name,
        'address': address,
      };
}

class FlatModel {
  final String id;
  final String propertyId;
  final String flatNumber;
  final String mahavitaranConsumerNo;
  final String? currentTenantUid;
  final String? currentTenantName;

  FlatModel({
    required this.id,
    required this.propertyId,
    required this.flatNumber,
    required this.mahavitaranConsumerNo,
    this.currentTenantUid,
    this.currentTenantName,
  });

  factory FlatModel.fromMap(String id, Map<String, dynamic> data) {
    return FlatModel(
      id: id,
      propertyId: data['property_id'] ?? '',
      flatNumber: data['flat_number'] ?? '',
      mahavitaranConsumerNo: data['mahavitaran_consumer_no'] ?? '',
      currentTenantUid: data['current_tenant_uid'],
      currentTenantName: data['current_tenant_name'],
    );
  }

  Map<String, dynamic> toMap() => {
        'property_id': propertyId,
        'flat_number': flatNumber,
        'mahavitaran_consumer_no': mahavitaranConsumerNo,
        'current_tenant_uid': currentTenantUid,
        'current_tenant_name': currentTenantName,
      };
}

class AgreementModel {
  final String id;
  final String flatId;
  final String tenantUid;
  final double baseRent;
  final double deposit;
  final double increasePercent;
  final int lockInMonths;
  final DateTime renewalDate;
  final double walletBalance;

  AgreementModel({
    required this.id,
    required this.flatId,
    required this.tenantUid,
    required this.baseRent,
    required this.deposit,
    required this.increasePercent,
    required this.lockInMonths,
    required this.renewalDate,
    this.walletBalance = 0.0,
  });

  factory AgreementModel.fromMap(String id, Map<String, dynamic> data) {
    return AgreementModel(
      id: id,
      flatId: data['flat_id'] ?? '',
      tenantUid: data['tenant_uid'] ?? '',
      baseRent: (data['base_rent'] ?? 0).toDouble(),
      deposit: (data['deposit'] ?? 0).toDouble(),
      increasePercent: (data['increase_percent'] ?? 0).toDouble(),
      lockInMonths: data['lock_in_months'] ?? 0,
      renewalDate: (data['renewal_date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      walletBalance: (data['wallet_balance'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {
        'flat_id': flatId,
        'tenant_uid': tenantUid,
        'base_rent': baseRent,
        'deposit': deposit,
        'increase_percent': increasePercent,
        'lock_in_months': lockInMonths,
        'renewal_date': Timestamp.fromDate(renewalDate),
        'wallet_balance': walletBalance,
      };
}

class TransactionModel {
  final String id;
  final String tenantUid;
  final String flatId;
  final double amount;
  final String type; // Rent, Light, Advance
  final String status; // Pending, Approved, Rejected
  final String? receiptImageUrl;
  final DateTime date;

  TransactionModel({
    required this.id,
    required this.tenantUid,
    required this.flatId,
    required this.amount,
    required this.type,
    required this.status,
    this.receiptImageUrl,
    required this.date,
  });

  factory TransactionModel.fromMap(String id, Map<String, dynamic> data) {
    return TransactionModel(
      id: id,
      tenantUid: data['tenant_uid'] ?? '',
      flatId: data['flat_id'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      type: data['type'] ?? 'Rent',
      status: data['status'] ?? 'Pending',
      receiptImageUrl: data['receipt_image_url'],
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'tenant_uid': tenantUid,
        'flat_id': flatId,
        'amount': amount,
        'type': type,
        'status': status,
        'receipt_image_url': receiptImageUrl,
        'date': Timestamp.fromDate(date),
      };
}
class WaterTankerModel {
  final String id;
  final String ownerUid;
  final String propertyId;
  final String propertyName;
  final DateTime date;
  final int capacityLiters;
  final double totalCost;
  final String paidBy; // 'owner' or tenantUid
  final String paidByName;
  final String settlementMode; // 'wallet', 'owner_owes', or 'none'
  final double ownerOwesAmount;
  final bool isOwnerSettled;
  final Map<String, double> splits; // flatNumber -> amount

  WaterTankerModel({
    required this.id,
    required this.ownerUid,
    required this.propertyId,
    required this.propertyName,
    required this.date,
    required this.capacityLiters,
    required this.totalCost,
    required this.paidBy,
    required this.paidByName,
    required this.settlementMode,
    required this.ownerOwesAmount,
    required this.isOwnerSettled,
    required this.splits,
  });

  factory WaterTankerModel.fromMap(String id, Map<String, dynamic> data) {
    final rawSplits = data['splits'] as Map<String, dynamic>? ?? {};
    return WaterTankerModel(
      id: id,
      ownerUid: data['owner_uid'] ?? '',
      propertyId: data['property_id'] ?? '',
      propertyName: data['property_name'] ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      capacityLiters: (data['capacity_liters'] ?? 0).toInt(),
      totalCost: (data['total_cost'] ?? 0).toDouble(),
      paidBy: data['paid_by'] ?? 'owner',
      paidByName: data['paid_by_name'] ?? 'Owner',
      settlementMode: data['settlement_mode'] ?? 'none',
      ownerOwesAmount: (data['owner_owes_amount'] ?? 0).toDouble(),
      isOwnerSettled: data['is_owner_settled'] ?? true,
      splits: rawSplits.map((k, v) => MapEntry(k, (v as num).toDouble())),
    );
  }
}
class MaintenanceModel {
  final String id;
  final String ownerUid;
  final String propertyId;
  final String propertyName;
  final String? flatId;
  final String? flatNumber;
  final String workDone;
  final String vendorName;
  final DateTime date;
  final double amount;
  final String paidBy; // 'Owner' or Tenant name
  final bool chargedToTenant;

  MaintenanceModel({
    required this.id,
    required this.ownerUid,
    required this.propertyId,
    required this.propertyName,
    this.flatId,
    this.flatNumber,
    required this.workDone,
    required this.vendorName,
    required this.date,
    required this.amount,
    required this.paidBy,
    this.chargedToTenant = false,
  });

  factory MaintenanceModel.fromMap(String id, Map<String, dynamic> data) {
    return MaintenanceModel(
      id: id,
      ownerUid: data['owner_uid'] ?? '',
      propertyId: data['property_id'] ?? '',
      propertyName: data['property_name'] ?? '',
      flatId: data['flat_id'],
      flatNumber: data['flat_number'],
      workDone: data['work_done'] ?? '',
      vendorName: data['vendor_name'] ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      amount: (data['amount'] ?? 0).toDouble(),
      paidBy: data['paid_by'] ?? 'Owner',
      chargedToTenant: data['charged_to_tenant'] ?? false,
    );
  }
}