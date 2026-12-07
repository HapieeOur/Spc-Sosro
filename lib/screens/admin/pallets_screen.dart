import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/validators.dart';
import 'package:spc_sosro/models/pallet_model.dart';
import 'package:spc_sosro/providers/pallet_provider.dart';
import 'package:spc_sosro/widgets/app_button.dart';
import 'package:spc_sosro/widgets/app_text_field.dart';
import 'package:spc_sosro/widgets/empty_state.dart';
import 'package:spc_sosro/widgets/error_view.dart';
import 'package:spc_sosro/widgets/loading_view.dart';
import 'package:spc_sosro/widgets/qr_code_widget.dart';
import 'package:uuid/uuid.dart';

class PalletsScreen extends ConsumerStatefulWidget {
  const PalletsScreen({super.key});

  @override
  ConsumerState<PalletsScreen> createState() => _PalletsScreenState();
}

class _PalletsScreenState extends ConsumerState<PalletsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'Semua';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openPalletForm([PalletItem? item]) {
    final formKey = GlobalKey<FormState>();
    final codeController = TextEditingController(text: item?.code ?? '');
    final nameController = TextEditingController(text: item?.name ?? 'Palet Kayu Standar');
    final blockController = TextEditingController(text: item?.block ?? 'Blok A');
    final rowController = TextEditingController(text: item?.row ?? 'Baris 01');
    final maxRowsController = TextEditingController(text: (item?.maxRows ?? 7).toString());
    final boxesPerRowController = TextEditingController(text: (item?.boxesPerRow ?? 10).toString());
    final notesController = TextEditingController(text: item?.notes ?? '');
    String status = item?.status ?? 'Tersedia';
    bool isSaving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final maxR = int.tryParse(maxRowsController.text) ?? 7;
            final bPerRow = int.tryParse(boxesPerRowController.text) ?? 10;
            final totalCap = maxR * bPerRow;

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
                            item == null ? 'Tambah Master Palet' : 'Edit Master Palet',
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
                              controller: codeController,
                              label: 'Kode Palet',
                              hint: 'Contoh: PLT-A01',
                              validator: (v) => Validators.validateRequired(v, fieldName: 'Kode Palet'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppTextField(
                              controller: nameController,
                              label: 'Tipe Palet',
                              hint: 'Contoh: Palet Kayu',
                              validator: (v) => Validators.validateRequired(v, fieldName: 'Tipe Palet'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: blockController,
                              label: 'Blok',
                              hint: 'Contoh: Blok A',
                              validator: (v) => Validators.validateRequired(v, fieldName: 'Blok'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppTextField(
                              controller: rowController,
                              label: 'Baris / Rak',
                              hint: 'Contoh: Baris 01',
                              validator: (v) => Validators.validateRequired(v, fieldName: 'Baris / Rak'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: maxRowsController,
                              label: 'Susun per Palet',
                              hint: '7',
                              keyboardType: TextInputType.number,
                              validator: (v) => Validators.validateRequired(v, fieldName: 'Susun'),
                              onChanged: (_) => setSheetState(() {}),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppTextField(
                              controller: boxesPerRowController,
                              label: 'Dus per Susun',
                              hint: '10',
                              keyboardType: TextInputType.number,
                              validator: (v) => Validators.validateRequired(v, fieldName: 'Dus per susun'),
                              onChanged: (_) => setSheetState(() {}),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.merahMuda,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.merahSosro.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Kapasitas Dus:',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.tinta),
                            ),
                            Text(
                              '$totalCap Dus ($maxR baris × $bPerRow dus)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: AppColors.merahSosro,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: status,
                        decoration: InputDecoration(
                          labelText: 'Status Palet',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Tersedia', child: Text('Tersedia (Kosong)')),
                          DropdownMenuItem(value: 'Terisi', child: Text('Terisi (Ada Stok)')),
                          DropdownMenuItem(value: 'Maintenance', child: Text('Maintenance / Rusak')),
                        ],
                        onChanged: (val) {
                          if (val != null) setSheetState(() => status = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: notesController,
                        label: 'Catatan (Opsional)',
                        hint: 'Catatan kondisi palet atau jalur baris...',
                      ),
                      const SizedBox(height: 20),
                      AppButton(
                        text: item == null ? 'Simpan Palet Baru' : 'Perbarui Palet',
                        isLoading: isSaving,
                        onPressed: () async {
                          if (formKey.currentState?.validate() ?? false) {
                            setSheetState(() => isSaving = true);
                            final repo = ref.read(palletRepositoryProvider);
                            final code = codeController.text.trim().toUpperCase();
                            final name = nameController.text.trim();
                            final blk = blockController.text.trim();
                            final rw = rowController.text.trim();
                            final rCount = int.tryParse(maxRowsController.text.trim()) ?? 7;
                            final bCount = int.tryParse(boxesPerRowController.text.trim()) ?? 10;
                            final nts = notesController.text.trim();

                            final newPallet = PalletItem(
                              id: item?.id ?? const Uuid().v4(),
                              code: code,
                              name: name,
                              block: blk,
                              row: rw,
                              maxRows: rCount,
                              boxesPerRow: bCount,
                              totalCapacity: rCount * bCount,
                              status: status,
                              assignedProduct: item?.assignedProduct,
                              notes: nts.isEmpty ? null : nts,
                              createdAt: item?.createdAt ?? DateTime.now(),
                            );

                            if (item == null) {
                              await repo.addPallet(newPallet);
                            } else {
                              await repo.updatePallet(newPallet);
                            }

                            ref.invalidate(warehousePalletsProvider);
                            ref.invalidate(combinedWarehouseLocationsProvider);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    item == null
                                        ? 'Palet $code berhasil ditambahkan!'
                                        : 'Palet $code berhasil diperbarui!',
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

  void _confirmDeletePallet(PalletItem pallet) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Palet?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Yakin ingin menghapus palet ${pallet.code} (${pallet.name})?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.bata, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(palletRepositoryProvider).deletePallet(pallet.id);
              ref.invalidate(warehousePalletsProvider);
              ref.invalidate(combinedWarehouseLocationsProvider);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Palet ${pallet.code} telah dihapus.'), backgroundColor: AppColors.bata),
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
    final palletsAsync = ref.watch(warehousePalletsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text(
          'Master Palet Gudang',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppColors.tinta,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AppColors.merahSosro),
            icon: const Icon(Icons.qr_code_2_rounded, size: 20),
            label: const Text('Buat QR', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () => context.push('/admin/qr-generator'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cari kode palet, blok, baris, atau produk...',
                  prefixIcon: const Icon(Icons.search, color: AppColors.abuTinta),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          }),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
              ),
            ),
          ),

          // Filter Status Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: ['Semua', 'Tersedia', 'Terisi', 'Maintenance'].map((st) {
                final isSelected = _statusFilter == st;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      st,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? Colors.white : AppColors.tinta,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppColors.merahSosro,
                    backgroundColor: Colors.white,
                    side: BorderSide(color: isSelected ? AppColors.merahSosro : AppColors.garis),
                    onSelected: (_) => setState(() => _statusFilter = st),
                  ),
                );
              }).toList(),
            ),
          ),

          // Daftar Master Palet
          Expanded(
            child: palletsAsync.when(
              data: (pallets) {
                final filtered = pallets.where((p) {
                  if (_statusFilter != 'Semua' && p.status != _statusFilter) {
                    return false;
                  }
                  if (_searchQuery.isEmpty) return true;
                  return p.code.toLowerCase().contains(_searchQuery) ||
                      p.name.toLowerCase().contains(_searchQuery) ||
                      p.locationName.toLowerCase().contains(_searchQuery) ||
                      (p.assignedProduct?.toLowerCase().contains(_searchQuery) ?? false) ||
                      (p.notes?.toLowerCase().contains(_searchQuery) ?? false);
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyState(
                    title: 'Belum Ada Palet',
                    subtitle: _searchQuery.isEmpty
                        ? 'Tambahkan master palet (beserta blok & baris) pertama Anda.'
                        : 'Tidak ada palet yang cocok dengan filter "$_searchQuery".',
                    icon: Icons.pallet,
                    actionText: _searchQuery.isEmpty ? 'Tambah Palet Baru' : null,
                    onAction: _searchQuery.isEmpty ? () => _openPalletForm() : null,
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: filtered.length,
                  itemBuilder: (context, idx) {
                    final p = filtered[idx];
                    final statusColor = p.status == 'Tersedia'
                        ? AppColors.daun
                        : (p.status == 'Terisi' ? AppColors.merahSosro : AppColors.kuningMarka);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.merahMuda,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        p.code,
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          color: AppColors.merahSosro,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        p.name,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  p.status,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 14, color: AppColors.abuTinta),
                              const SizedBox(width: 4),
                              Text(
                                p.locationName,
                                style: const TextStyle(fontSize: 12, color: AppColors.abuTinta, fontWeight: FontWeight.w600),
                              ),
                              const Spacer(),
                              Text(
                                '${p.totalCapacity} Dus (${p.maxRows} susun × ${p.boxesPerRow} dus)',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.tinta),
                              ),
                            ],
                          ),
                          if (p.assignedProduct != null) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.local_drink, size: 13, color: AppColors.merahSosro),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      p.assignedProduct!,
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (p.notes != null && p.notes!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              p.notes!,
                              style: const TextStyle(fontSize: 11.5, color: AppColors.abuTinta),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: 10),
                          const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.tinta,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                icon: const Icon(Icons.qr_code, size: 16, color: AppColors.merahSosro),
                                label: const Text('QR / Unduh', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                onPressed: () => QrCodeDialog.show(context, p.toWarehouseLocation()),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.tinta),
                                onPressed: () => _openPalletForm(p),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.bata),
                                onPressed: () => _confirmDeletePallet(p),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => const LoadingView(message: 'Memuat data master palet...'),
              error: (err, _) => ErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(warehousePalletsProvider),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.merahSosro,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Palet'),
        onPressed: () => _openPalletForm(),
      ),
    );
  }
}
