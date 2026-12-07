import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/validators.dart';
import 'package:spc_sosro/models/warehouse_location.dart';
import 'package:spc_sosro/providers/location_provider.dart';
import 'package:spc_sosro/widgets/app_button.dart';
import 'package:spc_sosro/widgets/app_text_field.dart';
import 'package:spc_sosro/widgets/empty_state.dart';
import 'package:spc_sosro/widgets/error_view.dart';
import 'package:spc_sosro/widgets/loading_view.dart';
import 'package:spc_sosro/widgets/qr_code_widget.dart';
import 'package:uuid/uuid.dart';

class LocationsScreen extends ConsumerStatefulWidget {
  const LocationsScreen({super.key});

  @override
  ConsumerState<LocationsScreen> createState() => _LocationsScreenState();
}

class _LocationsScreenState extends ConsumerState<LocationsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openLocationForm([WarehouseLocation? location]) {
    final formKey = GlobalKey<FormState>();
    final blockController = TextEditingController(text: location?.block ?? 'Blok A');
    final rackController = TextEditingController(text: location?.rack ?? 'Rak 01');
    final codeController = TextEditingController(text: location?.code ?? '');
    final descController = TextEditingController(text: location?.description ?? '');
    bool isSaving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Container(
              decoration: const BoxDecoration(
                color: AppColors.permukaan,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            location == null ? 'Tambah Blok & Rak Baru' : 'Edit Lokasi Gudang',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.tinta,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: blockController,
                              label: 'Nama Blok',
                              hint: 'Contoh: Blok A',
                              validator: (v) => Validators.validateRequired(v, fieldName: 'Blok'),
                              onChanged: (val) {
                                if (codeController.text.isEmpty ||
                                    codeController.text.contains('-')) {
                                  final b = val.replaceAll('Blok', '').trim();
                                  final r = rackController.text.replaceAll('Rak', '').trim();
                                  codeController.text = '$b-$r';
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppTextField(
                              controller: rackController,
                              label: 'Nama Rak / Baris',
                              hint: 'Contoh: Rak 01',
                              validator: (v) => Validators.validateRequired(v, fieldName: 'Rak'),
                              onChanged: (val) {
                                if (codeController.text.isEmpty ||
                                    codeController.text.contains('-')) {
                                  final b = blockController.text.replaceAll('Blok', '').trim();
                                  final r = val.replaceAll('Rak', '').trim();
                                  codeController.text = '$b-$r';
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: codeController,
                        label: 'Kode Lokasi / QR',
                        hint: 'Contoh: A-01',
                        validator: (v) => Validators.validateRequired(v, fieldName: 'Kode Lokasi'),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: descController,
                        label: 'Keterangan Zona (Opsional)',
                        hint: 'Contoh: Zona Teh Botol Sosro Kaca',
                      ),
                      const SizedBox(height: 20),
                      AppButton(
                        text: location == null ? 'Simpan Lokasi' : 'Perbarui Lokasi',
                        isLoading: isSaving,
                        onPressed: () async {
                          if (formKey.currentState?.validate() ?? false) {
                            setSheetState(() => isSaving = true);
                            final repo = ref.read(locationRepositoryProvider);
                            final block = blockController.text.trim();
                            final rack = rackController.text.trim();
                            final code = codeController.text.trim().toUpperCase();
                            final desc = descController.text.trim();

                            if (location == null) {
                              final newLoc = WarehouseLocation(
                                id: const Uuid().v4(),
                                block: block,
                                rack: rack,
                                code: code,
                                description: desc.isEmpty ? null : desc,
                                createdAt: DateTime.now(),
                              );
                              await repo.addLocation(newLoc);
                            } else {
                              final updated = location.copyWith(
                                block: block,
                                rack: rack,
                                code: code,
                                description: desc.isEmpty ? null : desc,
                              );
                              await repo.updateLocation(updated);
                            }

                            ref.invalidate(warehouseLocationsProvider);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    location == null
                                        ? 'Lokasi $block - $rack berhasil ditambahkan!'
                                        : 'Lokasi $block - $rack berhasil diperbarui!',
                                  ),
                                  backgroundColor: AppColors.daun,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDelete(WarehouseLocation location) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Lokasi Gudang?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'Apakah Anda yakin ingin menghapus lokasi ${location.displayName} (${location.code})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.bata, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(locationRepositoryProvider).deleteLocation(location.id);
              ref.invalidate(warehouseLocationsProvider);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Lokasi ${location.displayName} telah dihapus.'),
                    backgroundColor: AppColors.bata,
                  ),
                );
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationsAsync = ref.watch(warehouseLocationsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text(
          'Kelola Blok & Rak Gudang',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppColors.tinta,
            letterSpacing: -0.3,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AppColors.merahSosro),
            icon: const Icon(Icons.qr_code_2_rounded, size: 20),
            label: const Text('Buat QR', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () => context.push('/admin/qr-generator'),
          ),
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.merahSosro,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.add_location_alt_outlined, size: 18),
              label: const Text(
                'Tambah',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              onPressed: () => _openLocationForm(),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cari Blok, Rak, atau kode lokasi...',
                  hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  prefixIcon: const Icon(Icons.search_rounded, color: AppColors.abuTinta, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: AppColors.abuTinta, size: 18),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                onChanged: (val) {
                  setState(() => _searchQuery = val.trim().toLowerCase());
                },
              ),
            ),
          ),

          // Content List
          Expanded(
            child: locationsAsync.when(
              loading: () => const LoadingView(message: 'Memuat lokasi blok & rak...'),
              error: (err, _) => ErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(warehouseLocationsProvider),
              ),
              data: (locations) {
                final filtered = locations.where((l) {
                  if (_searchQuery.isEmpty) return true;
                  return l.block.toLowerCase().contains(_searchQuery) ||
                      l.rack.toLowerCase().contains(_searchQuery) ||
                      l.code.toLowerCase().contains(_searchQuery) ||
                      (l.description?.toLowerCase().contains(_searchQuery) ?? false);
                }).toList();

                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.warehouse_outlined,
                    title: 'Tidak Ada Lokasi',
                    subtitle: 'Belum ada blok dan rak yang sesuai dengan pencarian Anda.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final loc = filtered[index];
                    return _buildLocationCard(loc);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(WarehouseLocation loc) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.merahMuda,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.grid_view_rounded,
                  color: AppColors.merahSosro,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          loc.displayName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.tinta,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Text(
                            loc.code,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.tinta,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (loc.description != null && loc.description!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        loc.description!,
                        style: const TextStyle(fontSize: 12, color: AppColors.abuTinta),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Button Buat / Lihat QR Code
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.merahSosro,
                  side: const BorderSide(color: AppColors.merahSosro),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.qr_code, size: 16),
                label: const Text(
                  'Buat / Lihat QR',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
                onPressed: () => QrCodeDialog.show(context, loc),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.abuTinta),
                    onPressed: () => _openLocationForm(loc),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.bata),
                    onPressed: () => _confirmDelete(loc),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
