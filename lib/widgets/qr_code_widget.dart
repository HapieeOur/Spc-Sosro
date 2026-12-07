import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr/qr.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/transaction_filter.dart';
import 'package:spc_sosro/models/warehouse_location.dart';
import 'package:spc_sosro/services/qr_export_service.dart';

class QrCodeWidget extends StatelessWidget {
  final String data;
  final double size;
  final Color color;
  final Color backgroundColor;

  const QrCodeWidget({
    super.key,
    required this.data,
    this.size = 200,
    this.color = Colors.black,
    this.backgroundColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    try {
      final qrCode = QrCode.fromData(
        data: data,
        errorCorrectLevel: QrErrorCorrectLevel.M,
      );
      final qrImage = QrImage(qrCode);

      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(12),
        child: CustomPaint(
          size: Size(size, size),
          painter: _QrPainter(qrImage: qrImage, color: color),
        ),
      );
    } catch (e) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Icon(Icons.qr_code_2, size: 48, color: AppColors.abuTinta),
        ),
      );
    }
  }
}

class _QrPainter extends CustomPainter {
  final QrImage qrImage;
  final Color color;

  _QrPainter({required this.qrImage, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final moduleCount = qrImage.moduleCount;
    final pixelSize = size.width / moduleCount;

    for (int x = 0; x < moduleCount; x++) {
      for (int y = 0; y < moduleCount; y++) {
        if (qrImage.isDark(y, x)) {
          final rect = Rect.fromLTWH(
            x * pixelSize,
            y * pixelSize,
            pixelSize,
            pixelSize,
          );
          canvas.drawRect(rect, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Kartu QR berlatar putih bersih siap diunduh sebagai foto PNG dan dicetak.
class PrintableQrCard extends StatelessWidget {
  final String qrData;
  final String label;
  final String subtitle;
  final double qrSize;

  const PrintableQrCard({
    super.key,
    required this.qrData,
    required this.label,
    required this.subtitle,
    this.qrSize = 200,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.merahMuda,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'PT SINAR SOSRO • SPC WMS',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppColors.merahSosro,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: QrCodeWidget(
              data: qrData,
              size: qrSize,
              color: Colors.black,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: AppColors.tinta,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.abuTinta,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class QrCodeDialog extends StatefulWidget {
  final WarehouseLocation location;

  const QrCodeDialog({super.key, required this.location});

  static void show(BuildContext context, WarehouseLocation location) {
    showDialog<void>(
      context: context,
      builder: (ctx) => QrCodeDialog(location: location),
    );
  }

  @override
  State<QrCodeDialog> createState() => _QrCodeDialogState();
}

class _QrCodeDialogState extends State<QrCodeDialog> {
  final GlobalKey _qrBoundaryKey = GlobalKey();
  bool _isSaving = false;

  Future<void> _downloadPhoto() async {
    setState(() => _isSaving = true);
    try {
      final path = await QrExportService.saveQrImage(
        _qrBoundaryKey,
        '${widget.location.code}_${widget.location.displayName}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Foto QR berhasil disimpan: $path'),
            backgroundColor: AppColors.daun,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengunduh foto QR: $e'),
            backgroundColor: AppColors.bata,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _sharePhoto() async {
    try {
      await QrExportService.shareQrImage(
        _qrBoundaryKey,
        widget.location.displayName,
        widget.location.qrData,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membagikan foto QR: $e'),
            backgroundColor: AppColors.bata,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = widget.location;
    final subtitle = 'Kode: ${loc.code}${loc.description != null ? " • ${loc.description}" : ""}';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.qr_code_scanner, color: AppColors.merahSosro, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'QR Code Gudang',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.tinta,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.abuTinta),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            RepaintBoundary(
              key: _qrBoundaryKey,
              child: PrintableQrCard(
                qrData: loc.qrData,
                label: loc.displayName,
                subtitle: subtitle,
                qrSize: 200,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Unduh sebagai foto PNG lalu cetak dan tempelkan di rak/palet gudang agar operator dapat memindainya.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.abuTinta, height: 1.4),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.tinta,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.share_rounded, size: 17),
                    label: const Text('Bagikan', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: _sharePhoto,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.merahSosro,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Unduh Foto', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: _isSaving ? null : _downloadPhoto,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class QrScanModal extends StatefulWidget {
  final List<WarehouseLocation> locations;
  final ValueChanged<WarehouseLocation> onLocationSelected;
  final bool enableCamera;

  const QrScanModal({
    super.key,
    required this.locations,
    required this.onLocationSelected,
    this.enableCamera = true,
  });

  static void show(
    BuildContext context, {
    required List<WarehouseLocation> locations,
    required ValueChanged<WarehouseLocation> onLocationSelected,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => QrScanModal(
        locations: locations,
        onLocationSelected: onLocationSelected,
      ),
    );
  }

  @override
  State<QrScanModal> createState() => _QrScanModalState();
}

class _QrScanModalState extends State<QrScanModal> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  final TextEditingController _manualController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  MobileScannerController? _scannerController;
  String _searchQuery = '';
  bool _isScanned = false;
  bool _isTorchOn = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    if (widget.enableCamera) {
      _scannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: CameraFacing.back,
        torchEnabled: false,
      );
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _manualController.dispose();
    _searchController.dispose();
    _scannerController?.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isScanned) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.trim().isNotEmpty) {
        _isScanned = true;
        _processCode(raw);
        break;
      }
    }
  }

  void _onSelect(WarehouseLocation loc) {
    widget.onLocationSelected(loc);
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Lokasi dipilih: ${loc.displayName} (${loc.code})'),
        backgroundColor: AppColors.daun,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _processCode(String raw) {
    final clean = raw.trim();
    final query = clean.toLowerCase();
    if (query.isEmpty) return;

    // 1. Dukungan format QR Palet: PALLET:PLT-A01|Blok A|Baris 01|70
    if (clean.startsWith('PALLET:')) {
      final parts = clean.replaceFirst('PALLET:', '').split('|');
      final pCode = parts.isNotEmpty ? parts[0] : '';
      final pBlock = parts.length > 1 ? parts[1] : 'Blok A';
      final pRow = parts.length > 2 ? parts[2] : 'Baris 01';
      final loc = WarehouseLocation(
        id: 'pallet-$pCode',
        block: pBlock,
        rack: pRow,
        code: pCode,
        description: 'Palet $pCode',
        createdAt: DateTime.now(),
      );
      _onSelect(loc);
      return;
    }

    // 2. Dukungan format QR Baris: ROW:Blok A-Baris 01|10
    if (clean.startsWith('ROW:')) {
      final parts = clean.replaceFirst('ROW:', '').split('|');
      final first = parts.isNotEmpty ? parts[0] : '';
      final blockAndRow = first.split('-');
      final blk = blockAndRow.isNotEmpty ? blockAndRow[0] : 'Blok A';
      final rw = blockAndRow.length > 1 ? blockAndRow[1] : 'Baris 01';
      final loc = WarehouseLocation(
        id: 'row-$first',
        block: blk,
        rack: rw,
        code: first,
        description: 'Baris $first',
        createdAt: DateTime.now(),
      );
      _onSelect(loc);
      return;
    }

    // 3. Pencocokan dengan lokasi / palet terdaftar
    for (final loc in widget.locations) {
      if (loc.code.toLowerCase() == query ||
          loc.qrData.toLowerCase() == query ||
          loc.displayName.toLowerCase().contains(query) ||
          query.contains(loc.code.toLowerCase())) {
        _onSelect(loc);
        return;
      }
    }

    // 4. Auto-detect format Blok-Rak sederhana (contoh: A-01, B-02)
    if (clean.contains('-')) {
      final parts = clean.split('-');
      final b = parts[0].replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').trim();
      final r = parts[1].replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').trim();
      final loc = WarehouseLocation(
        id: 'custom-$clean',
        block: b.toUpperCase().startsWith('BLOK') ? b : 'Blok ${b.toUpperCase()}',
        rack: r.toUpperCase().startsWith('RAK') ? r : 'Rak $r',
        code: clean.toUpperCase(),
        description: 'Pindai QR Kode $clean',
        createdAt: DateTime.now(),
      );
      _onSelect(loc);
      return;
    }

    _isScanned = false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('QR Code "$raw" tidak cocok dengan lokasi manapun di master.'),
        backgroundColor: AppColors.bata,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredLocations = filterLocations(widget.locations, _searchQuery);

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: AppColors.permukaan,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.garis,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.qr_code_scanner, color: AppColors.merahSosro, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Pindai QR / Cari Lokasi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.tinta,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.garis),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  if (widget.enableCamera && _scannerController != null) ...[
                    // Live Camera Viewfinder Frame
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: SizedBox(
                        width: 240,
                        height: 240,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            MobileScanner(
                              controller: _scannerController!,
                              onDetect: _onDetect,
                              errorBuilder: (context, error) {
                                return Container(
                                  color: const Color(0xFFF1F5F9),
                                  child: const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.videocam_off_outlined, color: AppColors.bata, size: 36),
                                          SizedBox(height: 6),
                                          Text(
                                            'Kamera Belum Aktif / Izin Ditolak',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                              color: AppColors.tinta,
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            'Gunakan fitur cari lokasi atau ketik manual di bawah.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(fontSize: 10, color: AppColors.abuTinta),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.merahSosro, width: 2.5),
                              ),
                            ),
                            AnimatedBuilder(
                              animation: _animController,
                              builder: (context, child) {
                                return Positioned(
                                  top: 15 + (_animController.value * 200),
                                  left: 15,
                                  right: 15,
                                  child: Container(
                                    height: 2.5,
                                    decoration: BoxDecoration(
                                      color: AppColors.merahSosro,
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.merahSosro.withValues(alpha: 0.9),
                                          blurRadius: 8,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ActionChip(
                          avatar: Icon(
                            _isTorchOn ? Icons.flash_on : Icons.flash_off,
                            size: 16,
                            color: _isTorchOn ? AppColors.kuningMarka : AppColors.tinta,
                          ),
                          label: Text(_isTorchOn ? 'Flash ON' : 'Flash OFF', style: const TextStyle(fontSize: 11)),
                          onPressed: () async {
                            await _scannerController!.toggleTorch();
                            setState(() => _isTorchOn = !_isTorchOn);
                          },
                        ),
                        const SizedBox(width: 10),
                        ActionChip(
                          avatar: const Icon(Icons.flip_camera_ios, size: 16, color: AppColors.tinta),
                          label: const Text('Ganti Kamera', style: TextStyle(fontSize: 11)),
                          onPressed: () => _scannerController!.switchCamera(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Arahkan kamera ke QR Code Blok, Rak, atau Palet di gudang',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.abuTinta,
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Search & Pilih Cepat Lokasi / Palet
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Cari atau Pilih Cepat Blok, Rak & Palet:',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.tinta,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    key: const Key('qr_search_field'),
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Cari kode, blok, rak, atau nama palet...',
                      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.abuTinta),
                      prefixIcon: const Icon(Icons.search, size: 19, color: AppColors.abuTinta),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18, color: AppColors.abuTinta),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.garis),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.garis),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                  const SizedBox(height: 10),
                  if (filteredLocations.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.garis),
                      ),
                      child: Text(
                        _searchQuery.trim().isEmpty
                            ? 'Belum ada lokasi atau palet terdaftar.'
                            : 'Tidak ditemukan hasil untuk "${_searchQuery.trim()}".',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: AppColors.abuTinta),
                      ),
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: filteredLocations.map((loc) {
                          final isPallet = loc.id.startsWith('pallet-');
                          return ActionChip(
                            avatar: Icon(
                              isPallet ? Icons.pallet : Icons.qr_code,
                              size: 16,
                              color: AppColors.merahSosro,
                            ),
                            label: Text(
                              isPallet ? '${loc.code} (${loc.displayName})' : loc.displayName,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                            ),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.garis),
                            onPressed: () => _onSelect(loc),
                          );
                        }).toList(),
                      ),
                    ),
                  const SizedBox(height: 20),

                  // Manual Code Entry Fallback
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Atau Masukkan Kode / URL QR Manual:',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.tinta,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _manualController,
                          decoration: InputDecoration(
                            hintText: 'Contoh: A-01, PLT-A01, atau LOC:Blok A:Rak 01',
                            hintStyle: const TextStyle(fontSize: 12, color: AppColors.abuTinta),
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: AppColors.garis),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                          onSubmitted: _processCode,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.merahSosro,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () => _processCode(_manualController.text),
                        child: const Text('Terapkan', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
