class WarehouseLocation {
  final String id;
  final String block;
  final String rack;
  final String code;
  final String? description;
  final DateTime createdAt;

  const WarehouseLocation({
    required this.id,
    required this.block,
    required this.rack,
    required this.code,
    this.description,
    required this.createdAt,
  });

  String get displayName => '$block - $rack';
  String get qrData => 'LOC:$block:$rack:$code';

  factory WarehouseLocation.fromJson(Map<String, dynamic> json) {
    return WarehouseLocation(
      id: json['id'] as String,
      block: json['block'] as String,
      rack: json['rack'] as String,
      code: json['code'] as String? ?? '${json['block']}-${json['rack']}',
      description: json['description'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'block': block,
      'rack': rack,
      'code': code,
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
  }

  WarehouseLocation copyWith({
    String? id,
    String? block,
    String? rack,
    String? code,
    String? description,
    DateTime? createdAt,
  }) {
    return WarehouseLocation(
      id: id ?? this.id,
      block: block ?? this.block,
      rack: rack ?? this.rack,
      code: code ?? this.code,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
