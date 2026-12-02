import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/barang_model.dart';
import '../../services/barang_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/barang_foto.dart';

class InventarisKategoriPage extends StatefulWidget {
  final int kategoriId;
  final String kategoriNama;

  const InventarisKategoriPage({
    super.key,
    required this.kategoriId,
    required this.kategoriNama,
  });

  @override
  State<InventarisKategoriPage> createState() => _InventarisKategoriPageState();
}

class _InventarisKategoriPageState extends State<InventarisKategoriPage> {
  final ScrollController _scrollController = ScrollController();
  final List<BarangModel> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _currentPage = 0;
  int _lastPage = 1;
  String? _fotoUrl;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadCategoryPhoto();
    _load();
  }

  Future<void> _loadCategoryPhoto() async {
    try {
      final kategori = await context.read<BarangService>().fetchKategoriDetail(
        widget.kategoriId,
      );
      if (!mounted) return;
      setState(() => _fotoUrl = kategori.fotoUrl);
    } catch (_) {}
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels <
            _scrollController.position.maxScrollExtent - 300 ||
        _loadingMore ||
        _currentPage >= _lastPage) {
      return;
    }
    _loadMore();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
      _items.clear();
      _currentPage = 0;
      _lastPage = 1;
    });
    await _fetchPage(1, initial: true);
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _loading || _currentPage >= _lastPage) return;
    setState(() => _loadingMore = true);
    await _fetchPage(_currentPage + 1);
  }

  Future<void> _fetchPage(int page, {bool initial = false}) async {
    try {
      final result = await context.read<BarangService>().fetchBarangByKategori(
        widget.kategoriId,
        page: page,
        perPage: 50,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(
          result.items.where(
            (item) => !_items.any((existing) => existing.id == item.id),
          ),
        );
        _currentPage = result.currentPage;
        _lastPage = result.lastPage;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  int _columnCount(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1400) return 6;
    if (width >= 1024) return 5;
    if (width >= 760) return 4;
    if (width >= 520) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final columns = _columnCount(context);
    final nama = Uri.encodeComponent(widget.kategoriNama);

    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: Responsive.contentMaxWidth(context),
                ),
                child: Padding(
                  padding: Responsive.adaptivePadding(context),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Kembali ke kategori',
                        onPressed: () => context.go('/kategori'),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.kategoriNama,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_fotoUrl != null && _fotoUrl!.isNotEmpty)
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.adaptivePadding(context).left,
                      vertical: 8,
                    ),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          _fotoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => ColoredBox(
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                            child: const Center(
                              child: Icon(
                                Icons.image_not_supported_outlined,
                                size: 48,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: Responsive.adaptivePadding(context),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 48),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (_items.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inventory_2_outlined, size: 48),
                    SizedBox(height: 12),
                    Text('Belum ada inventaris pada kategori ini'),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                Responsive.adaptivePadding(context).left,
                0,
                Responsive.adaptivePadding(context).right,
                24,
              ),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final barang = _items[index];
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => context.go(
                        '/kategori/${widget.kategoriId}/barang/${barang.id}?nama=$nama',
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child:
                                barang.hasFoto &&
                                    barang.fotoUrl != null &&
                                    barang.fotoUrl!.isNotEmpty
                                ? BarangFoto(
                                    barangId: barang.id,
                                    fotoUrl: barang.fotoUrl,
                                    service: context.read<BarangService>(),
                                    fit: BoxFit.cover,
                                  )
                                : ColoredBox(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.surfaceContainerHighest,
                                    child: const Center(
                                      child: Icon(
                                        Icons.image_not_supported_outlined,
                                        size: 48,
                                      ),
                                    ),
                                  ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              barang.nama,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }, childCount: _items.length),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: Responsive.isMobile(context) ? 0.9 : 1,
                ),
              ),
            ),
          if (_loadingMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
