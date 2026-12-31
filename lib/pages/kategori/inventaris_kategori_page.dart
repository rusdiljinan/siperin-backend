import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../models/barang_model.dart';
import '../../services/barang_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/barang_foto.dart';
import '../../widgets/public_inventory_header.dart';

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

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _load();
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
    if (width >= 1024) return 4;
    if (width >= 800) return 3;
    if (width >= 600) return 2;
    return 1;
  }

  Widget _buildGridBarangCard(
    BuildContext context,
    BarangModel barang,
    String namaKategori,
    bool isDark,
  ) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      color: isDark ? AppColors.darkSecondary : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Responsive.borderRadius(context)),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.silk,
          width: 0.8,
        ),
      ),
      child: InkWell(
        onTap: () => context.go(
          '/kategori/${widget.kategoriId}/barang/${barang.id}?nama=$namaKategori',
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child:
                  barang.hasFoto &&
                      barang.fotoUrl != null &&
                      barang.fotoUrl!.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: BarangFoto(
                          barangId: barang.id,
                          fotoUrl: barang.fotoUrl,
                          service: context.read<BarangService>(),
                          fit: BoxFit.cover,
                        ),
                      ),
                    )
                  : ColoredBox(
                      color: AppColors.silk,
                      child: const Center(
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          size: 48,
                          color: AppColors.textGray,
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
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: isDark ? AppColors.paper : AppColors.charcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalBarangCard(
    BuildContext context,
    BarangModel barang,
    String namaKategori,
    bool isDark,
  ) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      color: isDark ? AppColors.darkSecondary : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.silk,
          width: 0.8,
        ),
      ),
      child: InkWell(
        onTap: () => context.go(
          '/kategori/${widget.kategoriId}/barang/${barang.id}?nama=$namaKategori',
        ),
        child: SizedBox(
          height: 96,
          child: Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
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
                    : const ColoredBox(
                        color: AppColors.silk,
                        child: Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    barang.nama,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: isDark ? AppColors.paper : AppColors.charcoal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final columns = _columnCount(context);
    final nama = Uri.encodeComponent(widget.kategoriNama);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ColoredBox(
      color: isDark ? AppColors.darkBackground : AppColors.paper,
      child: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: PublicInventoryHeader(
                    onBack: () => context.go('/kategori'),
                    title: widget.kategoriNama,
                    subtitle: '',
                    backTooltip: 'Kembali ke kategori',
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
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        Responsive.adaptivePadding(context).left,
                        0,
                        Responsive.adaptivePadding(context).right,
                        24,
                      ),
                      child: Responsive.isMobile(context)
                          ? Column(
                              children: [
                                for (
                                  var index = 0;
                                  index < _items.length;
                                  index++
                                ) ...[
                                  _buildHorizontalBarangCard(
                                    context,
                                    _items[index],
                                    nama,
                                    isDark,
                                  ),
                                  if (index != _items.length - 1)
                                    const SizedBox(height: 10),
                                ],
                              ],
                            )
                          : GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _items.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: columns == 4 ? 1.2 : 1.35,
                                  ),
                              itemBuilder: (context, index) =>
                                  _buildGridBarangCard(
                                    context,
                                    _items[index],
                                    nama,
                                    isDark,
                                  ),
                            ),
                    ),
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
      ),
    );
  }
}
