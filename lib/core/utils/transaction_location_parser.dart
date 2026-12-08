/// Hasil ekstraksi informasi Blok / Lokasi dari catatan (`note`) transaksi.
class TransactionLocationInfo {
  final bool hasLocation;
  final String? blockLabel;
  final String? code;
  final String? extraNote;

  const TransactionLocationInfo({
    required this.hasLocation,
    this.blockLabel,
    this.code,
    this.extraNote,
  });

  /// Mengurai string `note` transaksi dengan format:
  /// - `Lokasi: Blok A - Rak 01 [A-01]`
  /// - `Lokasi: Blok B - Baris 02 [PLT-B02] • Titipan shift pagi`
  /// - `Blok A - Rak 01`
  /// - Catatan non-lokasi (mis. `SJ-2026/04/001 - Truk B 9123 SOS`)
  factory TransactionLocationInfo.parse(String? note) {
    final trimmed = note?.trim() ?? '';
    if (trimmed.isEmpty) {
      return const TransactionLocationInfo(hasLocation: false);
    }

    final lokasiRegex = RegExp(
      r'^lokasi\s*:\s*([^•\n]+?)(?:\s*•\s*(.*))?$',
      caseSensitive: false,
      dotAll: true,
    );
    final lokasiMatch = lokasiRegex.firstMatch(trimmed);
    if (lokasiMatch != null) {
      final rawLocation = (lokasiMatch.group(1) ?? '').trim();
      final rawExtra = (lokasiMatch.group(2) ?? '').trim();
      return _parseLocationSegment(
        rawLocation,
        extraNote: rawExtra.isEmpty ? null : rawExtra,
      );
    }

    final blokRegex = RegExp(
      r'^(blok\s+[^•\n]+?)(?:\s*•\s*(.*))?$',
      caseSensitive: false,
      dotAll: true,
    );
    final blokMatch = blokRegex.firstMatch(trimmed);
    if (blokMatch != null) {
      final rawLocation = (blokMatch.group(1) ?? '').trim();
      final rawExtra = (blokMatch.group(2) ?? '').trim();
      return _parseLocationSegment(
        rawLocation,
        extraNote: rawExtra.isEmpty ? null : rawExtra,
      );
    }

    return TransactionLocationInfo(
      hasLocation: false,
      extraNote: trimmed,
    );
  }

  static TransactionLocationInfo _parseLocationSegment(
    String rawLocation, {
    String? extraNote,
  }) {
    if (rawLocation.isEmpty) {
      return TransactionLocationInfo(
        hasLocation: false,
        extraNote: extraNote,
      );
    }

    final codeRegex = RegExp(r'^(.*?)\s*\[([^\]]+)\]\s*$');
    final codeMatch = codeRegex.firstMatch(rawLocation);
    if (codeMatch != null) {
      final label = (codeMatch.group(1) ?? '').trim();
      final code = (codeMatch.group(2) ?? '').trim();
      return TransactionLocationInfo(
        hasLocation: label.isNotEmpty || code.isNotEmpty,
        blockLabel: label.isEmpty ? code : label,
        code: code.isEmpty ? null : code,
        extraNote: extraNote,
      );
    }

    return TransactionLocationInfo(
      hasLocation: true,
      blockLabel: rawLocation,
      extraNote: extraNote,
    );
  }

  /// Teks siap tampil untuk badge lokasi di kartu transaksi.
  String get displayBadgeText {
    if (!hasLocation || blockLabel == null || blockLabel!.isEmpty) {
      return 'Blok: Belum tercatat';
    }
    if (code != null && code!.isNotEmpty) {
      return '$blockLabel ($code)';
    }
    return blockLabel!;
  }
}
