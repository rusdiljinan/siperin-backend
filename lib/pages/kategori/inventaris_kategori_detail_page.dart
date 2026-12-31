import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../models/barang_model.dart';
import '../../services/barang_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/barang_foto.dart';
import '../../widgets/public_inventory_header.dart';

class InventarisKategoriDetailPage extends StatefulWidget {
  final int barangId;
  final int kategoriId;
  final String kategoriNama;

  const InventarisKategoriDetailPage({
    super.key,
    required this.barangId,
    required this.kategoriId,
    required this.kategoriNama,
  });

  @override
  State<InventarisKategoriDetailPage> createState() =>
      _InventarisKategoriDetailPageState();
}

class _InventarisKategoriDetailPageState
    extends State<InventarisKategoriDetailPage> {
  BarangModel? _barang;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final barang = await context.read<BarangService>().getDetail(
        widget.barangId,
      );
      if (!mounted) return;
      setState(() {
        _barang = barang;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Widget _infoRow(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: isDark ? AppColors.silk : AppColors.textGray,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            textAlign: TextAlign.center,
            style: label == 'Nama Inventaris'
                ? Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: isDark ? AppColors.paper : AppColors.charcoal,
                    fontWeight: FontWeight.w800,
                  )
                : Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: isDark ? AppColors.paper : AppColors.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final namaKategori = Uri.encodeComponent(widget.kategoriNama);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ColoredBox(
      color: isDark ? AppColors.darkBackground : AppColors.paper,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: PublicInventoryHeader(
                  onBack: () => context.go(
                    '/kategori/${widget.kategoriId}/barang?nama=$namaKategori',
                  ),
                  title: 'DETAIL INVENTARIS',
                  subtitle: widget.kategoriNama,
                  backTooltip: 'Kembali ke daftar inventaris',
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
          else
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final available =
                          constraints.maxWidth -
                          (Responsive.isMobile(context) ? 32 : 64);
                      final imageWidth = available.clamp(220.0, 360.0);
                      final b = _barang!;
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          Responsive.isMobile(context) ? 16 : 32,
                          8,
                          Responsive.isMobile(context) ? 16 : 32,
                          32,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: imageWidth,
                              height: imageWidth,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.silk,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.darkBorder
                                      : AppColors.paleGold,
                                ),
                              ),
                              child: BarangFotoCarousel(
                                barang: b,
                                service: context.read<BarangService>(),
                                width: imageWidth - 12,
                                height: imageWidth - 12,
                              ),
                            ),
                            const SizedBox(height: 22),
                            _infoRow(
                              context,
                              label: 'Nama Inventaris',
                              value: b.nama.isNotEmpty ? b.nama : '-',
                            ),
                            _infoRow(
                              context,
                              label: 'Merek',
                              value: b.merek?.trim().isNotEmpty == true
                                  ? b.merek!.trim()
                                  : '-',
                            ),
                            _infoRow(
                              context,
                              label: 'Ukuran',
                              value: b.ukuran?.trim().isNotEmpty == true
                                  ? b.ukuran!.trim()
                                  : '-',
                            ),
                            _infoRow(
                              context,
                              label: 'Ruangan',
                              value: b.ruangan.trim().isNotEmpty
                                  ? b.ruangan.trim()
                                  : '-',
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
