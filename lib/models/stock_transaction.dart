import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/models/stock_transaction_detail.dart';

class StockTransaction {
  final String id;
  final String transactionNo;
  final TransactionType transactionType;
  final DateTime transactionDate;
  final String operatorId;
  final String operatorNameSnapshot;
  final String? note;
  final TransactionStatus status;
  final int totalBoxes;
  final double totalPalletEquivalent;
  final String clientRequestId;
  final String? correctionOfId;
  final DateTime? voidedAt;
  final String? voidedBy;
  final String? voidReason;
  final DateTime createdAt;
  final List<StockTransactionDetail> details;

  const StockTransaction({
    required this.id,
    required this.transactionNo,
    required this.transactionType,
    required this.transactionDate,
    required this.operatorId,
    required this.operatorNameSnapshot,
    this.note,
    required this.status,
    required this.totalBoxes,
    required this.totalPalletEquivalent,
    required this.clientRequestId,
    this.correctionOfId,
    this.voidedAt,
    this.voidedBy,
    this.voidReason,
    required this.createdAt,
    this.details = const [],
  });

  factory StockTransaction.fromJson(Map<String, dynamic> json) {
    final rawType = json['transaction_type']?.toString().trim().toLowerCase() ?? '';
    final rawStatus = json['status']?.toString().trim().toLowerCase() ?? '';
    final parsedCreatedAt = json['created_at'] != null
        ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now())
        : DateTime.now();
    final parsedTxDate = json['transaction_date'] != null
        ? (DateTime.tryParse(json['transaction_date'].toString()) ?? parsedCreatedAt)
        : parsedCreatedAt;

    return StockTransaction(
      id: json['id']?.toString() ?? '',
      transactionNo: json['transaction_no']?.toString() ?? '',
      transactionType: TransactionType.values.firstWhere(
        (e) =>
            e.value.toLowerCase() == rawType ||
            e.name.toLowerCase() == rawType,
        orElse: () => TransactionType.stockIn,
      ),
      transactionDate: parsedTxDate,
      operatorId: json['operator_id']?.toString() ?? '',
      operatorNameSnapshot: json['operator_name_snapshot']?.toString() ?? '-',
      note: json['note']?.toString(),
      status: TransactionStatus.values.firstWhere(
        (e) => e.name.toLowerCase() == rawStatus,
        orElse: () => TransactionStatus.posted,
      ),
      totalBoxes: (json['total_boxes'] as num?)?.toInt() ?? 0,
      totalPalletEquivalent:
          (json['total_pallet_equivalent'] as num?)?.toDouble() ?? 0.0,
      clientRequestId: json['client_request_id']?.toString() ?? '',
      correctionOfId: json['correction_of_id']?.toString(),
      voidedAt: json['voided_at'] != null
          ? DateTime.tryParse(json['voided_at'].toString())
          : null,
      voidedBy: json['voided_by']?.toString(),
      voidReason: json['void_reason']?.toString(),
      createdAt: parsedCreatedAt,
      details: ((json['details'] ?? json['stock_transaction_details']) as List<dynamic>?)
              ?.map((e) => StockTransactionDetail.fromJson(
                  e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'transaction_no': transactionNo,
      'transaction_type': transactionType.value,
      'transaction_date': transactionDate.toIso8601String(),
      'operator_id': operatorId,
      'operator_name_snapshot': operatorNameSnapshot,
      'note': note,
      'status': status.name,
      'total_boxes': totalBoxes,
      'total_pallet_equivalent': totalPalletEquivalent,
      'client_request_id': clientRequestId,
      'correction_of_id': correctionOfId,
      'voided_at': voidedAt?.toIso8601String(),
      'voided_by': voidedBy,
      'void_reason': voidReason,
      'created_at': createdAt.toIso8601String(),
      'details': details.map((e) => e.toJson()).toList(),
    };
  }
}
