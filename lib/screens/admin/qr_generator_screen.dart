import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/providers/location_provider.dart';
import 'package:spc_sosro/providers/pallet_provider.dart';
import 'package:spc_sosro/providers/products_provider.dart';
import 'package:spc_sosro/services/qr_export_service.dart';
import 'package:spc_sosro/widgets/app_button.dart';
import 'package:spc_sosro/widgets/app_text_field.dart';
import 'package:spc_sosro/widgets/qr_code_widget.dart';

class QrGeneratorScreen extends ConsumerStatefulWidget {
  const QrGeneratorScreen({super.key});

  @override
  ConsumerState<QrGeneratorScreen> createState() => _QrGeneratorScreenState();
}

class _QrGeneratorScreenState extends ConsumerState<QrGeneratorScreen> {
  final GlobalKey _qrBoundaryKey = GlobalKey();
  int _categoryIndex = 0; // 0: Lokasi (Blok & Rak), 1: Palet, 2: Produk, 3: Custom
  final TextEditingController _customTextController = TextEditingController(text: 'A-01');
  final TextEditingController _titleController = TextEditingController(text: 'Blok A - Rak 01');

  String _currentQrData = 'LOC:Blok A:Rak 01:A-01';
  String _currentLabel = 'Blok A - Rak 01';
  String _currentSubtitle = 'Kode: A-01 | Gudang Sosro';
  bool _isSaving = false;

  @override
  void dispose() {
    _customTextController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  void _updateQrData(String data, String label, String subtitle) {
    setState(() {
      _currentQrData = data;
      _currentLabel = label;
      _currentSubtitle = subtitle;
    });
  }

  Future<void> _downloadPhoto() async {
    setState(() => _isSaving = true);
    try {
      final path = await QrExportService.saveQrImage(_qrBoundaryKey, _currentLabel);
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
      await QrExportService.shareQrImage(_qrBoundaryKey, _currentLabel, _currentQrData);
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
    final locationsAsync = ref.watch(warehouseLocationsProvider);
    final palletsAsync = ref.watch(warehousePalletsProvider);
    final productsAsync = ref.watch(allProductsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text(
          'Buat & Unduh QR Code',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppColors.tinta,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Kartu Pratinjau QR Code Utama + Aksi Unduh Foto PNG
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  RepaintBoundary(
                    key: _qrBoundaryKey,
                    child: PrintableQrCard(
                      qrData: _currentQrData,
                      label: _currentLabel,
                      subtitle: _currentSubtitle,
                      qrSize: 210,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.merahSosro,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        icon: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.download_rounded, size: 17),
                        label: const Text('Unduh Foto', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                        onPressed: _isSaving ? null : _downloadPhoto,
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.tinta,
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        icon: const Icon(Icons.share_rounded, size: 16),
                        label: const Text('Bagikan Foto', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                        onPressed: _sharePhoto,
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.abuTinta,
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        icon: const Icon(Icons.copy, size: 15),
                        label: const Text('Salin Kode', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _currentQrData));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Kode QR disalin ke papan klip!'),
                              backgroundColor: AppColors.daun,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // 2. Kategori Pembuatan QR
            const Text(
              'Pilih Jenis QR Code yang Ingin Dibuat:',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.tinta,
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildCategoryChip(0, 'Lokasi Gudang', Icons.grid_view_rounded),
                  const SizedBox(width: 8),
                  _buildCategoryChip(1, 'Master Palet', Icons.pallet),
                  const SizedBox(width: 8),
                  _buildCategoryChip(2, 'Master Produk', Icons.local_drink),
                  const SizedBox(width: 8),
                  _buildCategoryChip(3, 'Teks Bebas / Custom', Icons.edit_note_rounded),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3. Form Pilihan Berdasarkan Kategori
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: switch (_categoryIndex) {
                0 => locationsAsync.when(
                    data: (locations) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pilih Lokasi Gudang (Blok & Rak):',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: locations.map((loc) {
                              final isSelected = _currentQrData == loc.qrData;
                              return ChoiceChip(
                                label: Text('${loc.block} - ${loc.rack}'),
                                selected: isSelected,
                                selectedColor: AppColors.merahMuda,
                                labelStyle: TextStyle(
                                  color: isSelected ? AppColors.merahSosro : AppColors.tinta,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                ),
                                side: BorderSide(
                                  color: isSelected ? AppColors.merahSosro : AppColors.garis,
                                ),
                                onSelected: (_) {
                                  _updateQrData(
                                    loc.qrData,
                                    loc.displayName,
                                    'Kode: ${loc.code} | Gudang Sosro',
                                  );
                                },
                              );
                            }).toList(),
                          ),
                        ],
                      );
                    },
                    loading: () => const Text('Memuat lokasi...'),
                    error: (e, _) => Text('Error: $e'),
                  ),
                1 => palletsAsync.when(
                    data: (pallets) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pilih Master Palet:',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: pallets.map((plt) {
                              final isSelected = _currentQrData == plt.qrData;
                              return ChoiceChip(
                                label: Text('${plt.code} (${plt.name})'),
                                selected: isSelected,
                                selectedColor: AppColors.merahMuda,
                                labelStyle: TextStyle(
                                  color: isSelected ? AppColors.merahSosro : AppColors.tinta,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                ),
                                side: BorderSide(
                                  color: isSelected ? AppColors.merahSosro : AppColors.garis,
                                ),
                                onSelected: (_) {
                                  _updateQrData(
                                    plt.qrData,
                                    'Palet ${plt.code} - ${plt.name}',
                                    'Lokasi: ${plt.locationName} | Kapasitas: ${plt.totalCapacity} Dus',
                                  );
                                },
                              );
                            }).toList(),
                          ),
                        ],
                      );
                    },
                    loading: () => const Text('Memuat master palet...'),
                    error: (e, _) => Text('Error: $e'),
                  ),
                2 => productsAsync.when(
                    data: (products) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pilih Produk Sosro:',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: products.map((prod) {
                              final qrVal = 'PROD:${prod.code}|${prod.name}|${prod.boxesPerPallet}';
                              final isSelected = _currentQrData == qrVal;
                              return ChoiceChip(
                                label: Text(prod.name),
                                selected: isSelected,
                                selectedColor: AppColors.merahMuda,
                                labelStyle: TextStyle(
                                  color: isSelected ? AppColors.merahSosro : AppColors.tinta,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                ),
                                side: BorderSide(
                                  color: isSelected ? AppColors.merahSosro : AppColors.garis,
                                ),
                                onSelected: (_) {
                                  _updateQrData(
                                    qrVal,
                                    prod.name,
                                    'SKU: ${prod.code} | ${prod.boxesPerPallet} Dus/Palet',
                                  );
                                },
                              );
                            }).toList(),
                          ),
                        ],
                      );
                    },
                    loading: () => const Text('Memuat produk...'),
                    error: (e, _) => Text('Error: $e'),
                  ),
                3 => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Input Teks atau Kode Bebas:',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const SizedBox(height: 10),
                      AppTextField(
                        controller: _titleController,
                        label: 'Judul Label',
                        hint: 'Contoh: Blok B - Rak 05',
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: _customTextController,
                        label: 'Isi Data / Kode QR',
                        hint: 'Contoh: B-05 atau http://...',
                      ),
                      const SizedBox(height: 16),
                      AppButton(
                        text: 'Terapkan & Buat QR Code',
                        onPressed: () {
                          final title = _titleController.text.trim();
                          final val = _customTextController.text.trim();
                          if (val.isNotEmpty) {
                            _updateQrData(
                              val,
                              title.isNotEmpty ? title : val,
                              'Kode Kustom | SPC Sosro',
                            );
                          }
                        },
                      ),
                    ],
                  ),
                _ => const SizedBox.shrink(),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(int index, String label, IconData icon) {
    final isActive = _categoryIndex == index;
    return InkWell(
      onTap: () {
        setState(() => _categoryIndex = index);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.merahSosro : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? AppColors.merahSosro : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isActive ? Colors.white : AppColors.tinta,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: isActive ? Colors.white : AppColors.tinta,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
