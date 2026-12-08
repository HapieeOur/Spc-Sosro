import 'package:spc_sosro/models/warehouse_location.dart';

class PalletItem {
  final String id;
  final String code;
  final String name;
  final String block;
  final String row;
  final int maxRows; // susun per palet
  final int boxesPerRow; // dus per susun
  final int totalCapacity; // total dus (maxRows * boxesPerRow)
  final String status; // 'Tersedia', 'Terisi', 'Maintenance'
  final String? assignedProduct;
  final String? notes;
  final DateTime createdAt;

  const PalletItem({
    required this.id,
    required this.code,
    this.name = 'Palet',
    required this.block,
    required this.row,
    this.maxRows = 0,
    this.boxesPerRow = 0,
    this.totalCapacity = 0,
    this.status = 'Aktif',
    this.assignedProduct,
    this.notes,
    required this.createdAt,
  });

  String get displayName => '$code ($locationName)';
  String get locationName => '$block - $row';
  String get qrData => 'PALLET:$code|$block|$row';

  /// Konversi entri palet ke [WarehouseLocation] agar dapat dipilih/di-scan saat barang masuk.
  WarehouseLocation toWarehouseLocation() {
    final cleanNotes = notes?.trim();
    return WarehouseLocation(
      id: 'pallet-$code',
      block: block,
      rack: row,
      code: code,
      description:
          (cleanNotes != null && cleanNotes.isNotEmpty) ? cleanNotes : null,
      createdAt: createdAt,
    );
  }

  PalletItem copyWith({
    String? id,
    String? code,
    String? name,
    String? block,
    String? row,
    int? maxRows,
    int? boxesPerRow,
    int? totalCapacity,
    String? status,
    String? assignedProduct,
    String? notes,
    DateTime? createdAt,
  }) {
    return PalletItem(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      block: block ?? this.block,
      row: row ?? this.row,
      maxRows: maxRows ?? this.maxRows,
      boxesPerRow: boxesPerRow ?? this.boxesPerRow,
      totalCapacity: totalCapacity ?? this.totalCapacity,
      status: status ?? this.status,
      assignedProduct: assignedProduct ?? this.assignedProduct,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory PalletItem.fromJson(Map<String, dynamic> json) {
    final maxR = (json['max_rows'] ?? json['maxRows'] ?? 0) as int;
    final bPerRow = (json['boxes_per_row'] ?? json['boxesPerRow'] ?? 0) as int;
    final totCap =
        (json['total_capacity'] ?? json['totalCapacity'] ?? (maxR * bPerRow))
            as int;

    return PalletItem(
      id: json['id'] as String,
      code: json['code'] as String,
      name: json['name'] as String? ?? 'Palet',
      block: json['block'] as String? ?? 'Blok A',
      row: json['row'] as String? ?? 'Baris 01',
      maxRows: maxR,
      boxesPerRow: bPerRow,
      totalCapacity: totCap,
      status: json['status'] as String? ?? 'Aktif',
      assignedProduct: json['assigned_product'] as String?,
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'block': block,
      'row': row,
      'max_rows': maxRows,
      'boxes_per_row': boxesPerRow,
      'total_capacity': totalCapacity,
      'status': status,
      'assigned_product': assignedProduct,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

/// Menggabungkan daftar Blok & Rak gudang dengan Master Palet tanpa duplikasi kode.
List<WarehouseLocation> mergeWarehouseLocations(
  List<WarehouseLocation> locations,
  List<PalletItem> pallets,
) {
  final result = List<WarehouseLocation>.from(locations);
  final seenCodes = locations.map((l) => l.code.trim().toUpperCase()).toSet();

  for (final pallet in pallets) {
    final codeKey = pallet.code.trim().toUpperCase();
    if (seenCodes.add(codeKey)) {
      result.add(pallet.toWarehouseLocation());
    }
  }
  return result;
}
