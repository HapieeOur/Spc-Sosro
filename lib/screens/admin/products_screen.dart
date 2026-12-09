import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/errors/app_exception.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/date_formatter.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/core/utils/validators.dart';
import 'package:spc_sosro/models/product.dart';
import 'package:spc_sosro/models/stock_transaction_detail.dart';
import 'package:spc_sosro/providers/history_provider.dart';
import 'package:spc_sosro/providers/products_provider.dart';
import 'package:spc_sosro/widgets/app_button.dart';
import 'package:spc_sosro/widgets/app_text_field.dart';
import 'package:spc_sosro/widgets/confirm_dialog.dart';
import 'package:spc_sosro/widgets/empty_state.dart';
import 'package:spc_sosro/widgets/error_view.dart';
import 'package:spc_sosro/widgets/loading_view.dart';
import 'package:spc_sosro/widgets/product_thumbnail.dart';
import 'package:spc_sosro/widgets/status_chip.dart';

Widget _buildProductThumbnail(
  String? imageUrl, {
  double? width,
  double? height,
  double borderRadius = 12,
  String? productName,
}) {
  return ProductThumbnail(
    imageUrl: imageUrl,
    productName: productName,
    width: width ?? 48,
    height: height ?? (width ?? 48),
    borderRadius: borderRadius,
  );
}

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isGridView = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openProductDialog([Product? product]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ProductFormSheet(
        product: product,
        onSaved: () {
          ref.invalidate(allProductsProvider);
          ref.invalidate(activeProductsProvider);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(allProductsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text(
          'Master Produk',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 22,
            color: AppColors.tinta,
            letterSpacing: -0.3,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: _isGridView ? 'Tampilan List' : 'Tampilan Grid',
            icon: Icon(
              _isGridView ? Icons.view_list_rounded : Icons.grid_view_rounded,
              color: AppColors.abuTinta,
            ),
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.merahSosro,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text(
                'Tambah',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              onPressed: () => _openProductDialog(),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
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
                  hintText: 'Cari kode atau nama produk Sosro...',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF94A3B8),
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.abuTinta,
                    size: 20,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            color: AppColors.abuTinta,
                            size: 18,
                          ),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val.trim();
                  });
                },
              ),
            ),
          ),

          // Product Feed
          Expanded(
            child: productsAsync.when(
              data: (products) {
                final filtered = products.where((p) {
                  if (_searchQuery.isEmpty) return true;
                  return p.code.toLowerCase().contains(
                        _searchQuery.toLowerCase(),
                      ) ||
                      p.name.toLowerCase().contains(_searchQuery.toLowerCase());
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyState(
                    title: 'Produk Tidak Ditemukan',
                    subtitle: _searchQuery.isEmpty
                        ? 'Belum ada data master produk Sosro.'
                        : 'Tidak ada produk yang cocok dengan pencarian "$_searchQuery".',
                    icon: Icons.inventory_2_outlined,
                    actionText: _searchQuery.isEmpty
                        ? 'Tambah Produk Pertama'
                        : null,
                    onAction: _searchQuery.isEmpty
                        ? () => _openProductDialog()
                        : null,
                  );
                }

                if (_isGridView) {
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final product = filtered[index];
                      return _buildGridProductCard(product);
                    },
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    return _buildListProductCard(product);
                  },
                );
              },
              loading: () =>
                  const LoadingView(message: 'Memuat katalog produk...'),
              error: (err, _) => ErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(allProductsProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridProductCard(Product product) {
    return InkWell(
      onTap: () => _openProductDialog(product),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Container Gambar Produk
            _buildProductThumbnail(
              product.imageUrl,
              height: 105,
              width: double.infinity,
              borderRadius: 14,
              productName: product.name,
            ),
            const SizedBox(height: 10),

            // Badge Kode Produk
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                product.code,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.merahSosro,
                ),
              ),
            ),
            const SizedBox(height: 4),

            // Nama Produk
            Text(
              product.name,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.tinta,
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),

            // Kapasitas Palet & Tombol Edit
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product.boxesPerPallet} Dus',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.merahSosro,
                      ),
                    ),
                    Text(
                      '${product.rowsPerPallet}b × ${product.boxesPerRow}d',
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.merahMuda,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    size: 15,
                    color: AppColors.merahSosro,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListProductCard(Product product) {
    return InkWell(
      onTap: () => _openProductDialog(product),
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
        child: Row(
          children: [
            _buildProductThumbnail(
              product.imageUrl,
              width: 52,
              height: 52,
              borderRadius: 12,
              productName: product.name,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      product.code,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.merahSosro,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.tinta,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Kapasitas: ${product.boxesPerPallet} dus (${product.rowsPerPallet} baris × ${product.boxesPerRow} dus)',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductFormSheet extends ConsumerStatefulWidget {
  final Product? product;
  final VoidCallback onSaved;

  const _ProductFormSheet({this.product, required this.onSaved});

  @override
  ConsumerState<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends ConsumerState<_ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _codeController;
  late TextEditingController _nameController;
  late TextEditingController _rowsController;
  late TextEditingController _boxesPerRowController;
  late TextEditingController _minStockController;
  String? _imageUrl;
  bool _isActive = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _codeController = TextEditingController(text: p?.code ?? '');
    _nameController = TextEditingController(text: p?.name ?? '');
    _rowsController = TextEditingController(
      text: p != null ? '${p.rowsPerPallet}' : '5',
    );
    _boxesPerRowController = TextEditingController(
      text: p != null ? '${p.boxesPerRow}' : '10',
    );
    _minStockController = TextEditingController(
      text: p != null ? '${p.minStockBoxes}' : '50',
    );
    _imageUrl = p?.imageUrl;
    _isActive = p?.isActive ?? true;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _rowsController.dispose();
    _boxesPerRowController.dispose();
    _minStockController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 75,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        final base64String = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        setState(() => _imageUrl = base64String);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengambil gambar: $e'),
            backgroundColor: AppColors.bata,
          ),
        );
      }
    }
  }

  void _showImagePickerOptions() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Tambah Foto Produk',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.tinta,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.merahSosro,
                  ),
                  title: const Text('Ambil Foto Kamera'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.merahSosro,
                  ),
                  title: const Text('Pilih dari Galeri'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.local_drink_outlined,
                    color: AppColors.merahSosro,
                  ),
                  title: const Text('Pilih dari Preset Minuman Sosro'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showPresetSosroPicker();
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.link_rounded,
                    color: AppColors.merahSosro,
                  ),
                  title: const Text('Input URL Gambar Langsung'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showUrlInputDialog();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPresetSosroPicker() {
    final presets = [
      {
        'name': 'Teh Botol Sosro Kotak',
        'url':
            'https://images.unsplash.com/photo-1544787219-7f47ccb76574?w=400',
      },
      {
        'name': 'Teh Botol Sosro Beling',
        'url':
            'https://images.unsplash.com/photo-1556881286-fc6915169721?w=400',
      },
      {
        'name': 'Fruit Tea Apel',
        'url':
            'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?w=400',
      },
      {
        'name': 'Fruit Tea Blackcurrant',
        'url':
            'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?w=400',
      },
      {
        'name': 'Tebs Sparkling',
        'url':
            'https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?w=400',
      },
      {
        'name': 'Air Mineral Prim-A',
        'url':
            'https://images.unsplash.com/photo-1548839140-29a749e1bc4e?w=400',
      },
    ];

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Gambar Preset Sosro',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.tinta,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: presets.map((p) {
                  return ActionChip(
                    avatar: const Icon(
                      Icons.local_drink,
                      size: 16,
                      color: AppColors.merahSosro,
                    ),
                    label: Text(p['name']!),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.garis),
                    onPressed: () {
                      setState(() => _imageUrl = p['url']);
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showUrlInputDialog() {
    final urlController = TextEditingController(text: _imageUrl ?? '');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Masukkan URL Gambar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: urlController,
          decoration: const InputDecoration(
            hintText: 'https://example.com/foto-produk.jpg',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.merahSosro,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (urlController.text.trim().isNotEmpty) {
                setState(() => _imageUrl = urlController.text.trim());
              }
              Navigator.pop(ctx);
            },
            child: const Text('Terapkan'),
          ),
        ],
      ),
    );
  }

  void _showProductHistory() {
    final product = widget.product;
    if (product == null) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProductTransactionHistorySheet(product: product),
    );
  }

  Future<void> _deleteProduct() async {
    final product = widget.product;
    if (product == null) return;

    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Hapus Produk',
      message:
          'Apakah Anda yakin ingin menghapus produk "${product.name}" (${product.code})? '
          'Produk yang sudah memiliki riwayat transaksi tidak dapat dihapus permanen.',
      confirmText: 'Ya, Hapus Produk',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);
    try {
      await ref
          .read(productRepositoryProvider)
          .adminDeleteProduct(productId: product.id, code: product.code);
      widget.onSaved();
      if (mounted) {
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text('Produk ${product.name} berhasil dihapus.'),
            backgroundColor: AppColors.daun,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final message = e is AppException ? e.message : e.toString();
        messenger.showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus produk: $message'),
            backgroundColor: AppColors.bata,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _isLoading = true);
      try {
        await ref
            .read(productRepositoryProvider)
            .adminSaveProduct(
              productId: widget.product?.id,
              code: _codeController.text.trim().toUpperCase(),
              name: _nameController.text.trim(),
              rowsPerPallet: int.parse(_rowsController.text.trim()),
              boxesPerRow: int.parse(_boxesPerRowController.text.trim()),
              minStockBoxes: int.parse(_minStockController.text.trim()),
              isActive: _isActive,
              imageUrl: _imageUrl,
            );

        widget.onSaved();
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.product == null
                    ? 'Produk baru berhasil ditambahkan!'
                    : 'Data produk berhasil diperbarui!',
              ),
              backgroundColor: AppColors.daun,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal menyimpan produk: $e'),
              backgroundColor: AppColors.bata,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.permukaan,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEditing ? 'Edit Produk' : 'Tambah Produk Baru',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.tinta,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Section Foto Produk (Requirement 8)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    _buildProductThumbnail(
                      _imageUrl,
                      width: 68,
                      height: 68,
                      borderRadius: 10,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Foto Produk',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.tinta,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _imageUrl != null
                                ? 'Foto telah ditambahkan'
                                : 'Tambahkan foto dari kamera, galeri, atau preset',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.abuTinta,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              InkWell(
                                onTap: _showImagePickerOptions,
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.merahMuda,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.add_a_photo_outlined,
                                        size: 14,
                                        color: AppColors.merahSosro,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _imageUrl != null
                                            ? 'Ganti Foto'
                                            : 'Pilih Foto',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.merahSosro,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (_imageUrl != null) ...[
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () => setState(() => _imageUrl = null),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Hapus',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.bata,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Kode Produk
              AppTextField(
                controller: _codeController,
                label: 'Kode Produk',
                hint: 'Contoh: TBS-250',
                validator: (v) =>
                    Validators.validateRequired(v, fieldName: 'Kode Produk'),
              ),
              const SizedBox(height: 14),

              // Nama Produk
              AppTextField(
                controller: _nameController,
                label: 'Nama Produk',
                hint: 'Contoh: Teh Botol Sosro Kotak 250ml',
                validator: (v) =>
                    Validators.validateRequired(v, fieldName: 'Nama Produk'),
              ),
              const SizedBox(height: 14),

              // Konfigurasi Palet
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _rowsController,
                      label: 'Baris / Palet',
                      hint: '5',
                      keyboardType: TextInputType.number,
                      validator: (v) =>
                          Validators.validatePositiveInt(v, fieldName: 'Baris'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      controller: _boxesPerRowController,
                      label: 'Dus / Baris',
                      hint: '10',
                      keyboardType: TextInputType.number,
                      validator: (v) => Validators.validatePositiveInt(
                        v,
                        fieldName: 'Dus/baris',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Min Stok
              AppTextField(
                controller: _minStockController,
                label: 'Batas Minimum Stok Gudang (Dus)',
                hint: 'Contoh: 100',
                keyboardType: TextInputType.number,
                validator: (v) =>
                    Validators.validatePositiveInt(v, fieldName: 'Min. stok'),
              ),
              const SizedBox(height: 14),

              // Status Aktif
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Status Produk Aktif',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.tinta,
                    ),
                  ),
                  Switch(
                    value: _isActive,
                    activeColor: AppColors.daun,
                    activeTrackColor: AppColors.daun.withValues(alpha: 0.5),
                    onChanged: (val) => setState(() => _isActive = val),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              AppButton(
                text: isEditing ? 'Simpan Perubahan' : 'Tambah Produk',
                isLoading: _isLoading,
                onPressed: _submit,
              ),
              if (isEditing) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.tinta,
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: const Text(
                      'Riwayat Transaksi Produk',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: _isLoading ? null : _showProductHistory,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.bata,
                      side: const BorderSide(color: AppColors.bata),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text(
                      'Hapus Produk',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: _isLoading ? null : _deleteProduct,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductTransactionHistorySheet extends ConsumerWidget {
  final Product product;

  const _ProductTransactionHistorySheet({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(
      productTransactionsProvider(product.id),
    );

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.86,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.permukaan,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.garis,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 10),
              child: Row(
                children: [
                  _buildProductThumbnail(
                    product.imageUrl,
                    width: 46,
                    height: 46,
                    borderRadius: 10,
                    productName: product.name,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Riwayat Transaksi Produk',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.tinta,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${product.name} • ${product.code}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.abuTinta,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.abuTinta,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            Expanded(
              child: transactionsAsync.when(
                loading: () => const LoadingView(
                  message: 'Memuat riwayat transaksi produk...',
                ),
                error: (err, _) => ErrorView(
                  message: err.toString(),
                  onRetry: () =>
                      ref.invalidate(productTransactionsProvider(product.id)),
                ),
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return const EmptyState(
                      title: 'Belum Ada Transaksi',
                      subtitle:
                          'Produk ini belum pernah tercatat dalam transaksi masuk atau keluar.',
                      icon: Icons.receipt_long_outlined,
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: transactions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final tx = transactions[index];
                      final isStockIn =
                          tx.transactionType == TransactionType.stockIn;
                      final detail = tx.details
                          .cast<StockTransactionDetail?>()
                          .firstWhere(
                            (item) => item?.productId == product.id,
                            orElse: () => null,
                          );

                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.of(context).pop();
                            context.push('/admin/transaction/${tx.id}');
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isStockIn
                                            ? AppColors.daunMuda
                                            : AppColors.biruTrukMuda,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        isStockIn ? 'MASUK' : 'KELUAR',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                          color: isStockIn
                                              ? AppColors.daunTua
                                              : AppColors.biruTruk,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        tx.transactionNo,
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.tinta,
                                        ),
                                      ),
                                    ),
                                    StatusChip(status: tx.status),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            DateFormatter.formatTransactionDateTime(
                                              tx.transactionDate,
                                              tx.createdAt,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.tinta,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Operator: ${tx.operatorNameSnapshot}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.abuTinta,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${NumberFormatter.formatNumber(detail?.totalBoxes ?? 0)} Dus',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.merahSosro,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
