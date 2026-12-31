import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/kategori_model.dart';
import '../../services/barang_service.dart';
import '../../utils/responsive.dart';

class KategoriPage extends StatefulWidget {
  const KategoriPage({super.key});

  @override
  State<KategoriPage> createState() => _KategoriPageState();
}

class _KategoriPageState extends State<KategoriPage> {
  bool _loading = true;
  String? _error;
  List<KategoriModel> _kategori = const [];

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
      final items = await context.read<BarangService>().fetchKategoriList();
      if (!mounted) return;
      setState(() {
        _kategori = items;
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

  IconData _iconForCategory(String name) {
    final value = name.toLowerCase();
    if (value.contains('elektron')) return Icons.devices_outlined;
    if (value.contains('furnitur') || value.contains('mebel')) {
      return Icons.chair_outlined;
    }
    if (value.contains('kendaraan')) return Icons.directions_car_outlined;
    if (value.contains('alat') || value.contains('tulis')) {
      return Icons.edit_note_outlined;
    }
    if (value.contains('bangunan')) return Icons.apartment_outlined;
    return Icons.category_outlined;
  }

  Widget _buildCategoryCard(BuildContext context, KategoriModel kategori) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () {
          final nama = Uri.encodeComponent(kategori.nama);
          context.go('/kategori/${kategori.id}/barang?nama=$nama');
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: kategori.fotoUrl != null && kategori.fotoUrl!.isNotEmpty
                  ? ClipRect(
                      child: Image.network(
                        kategori.fotoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Center(
                          child: Icon(
                            _iconForCategory(kategori.nama),
                            size: 56,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    )
                  : ColoredBox(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      child: Center(
                        child: Icon(
                          _iconForCategory(kategori.nama),
                          size: 56,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                kategori.nama,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalCategoryCard(
    BuildContext context,
    KategoriModel kategori,
  ) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () {
          final nama = Uri.encodeComponent(kategori.nama);
          context.go('/kategori/${kategori.id}/barang?nama=$nama');
        },
        child: SizedBox(
          height: 96,
          child: Row(
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: kategori.fotoUrl != null && kategori.fotoUrl!.isNotEmpty
                    ? Image.network(
                        kategori.fotoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Center(
                          child: Icon(
                            _iconForCategory(kategori.nama),
                            size: 40,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      )
                    : ColoredBox(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        child: Center(
                          child: Icon(
                            _iconForCategory(kategori.nama),
                            size: 40,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    kategori.nama,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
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

  int _columnCount(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1024) return 4;
    if (width >= 800) return 3;
    if (width >= 600) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final columns = _columnCount(context);

    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Padding(
                  padding: Responsive.adaptivePadding(context),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          'INVENTARIS BALAI PELATIHAN KESEHATAN\nPROVINSI RIAU',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: () => context.go('/login'),
                        icon: const Icon(Icons.login),
                        label: const Text('Login'),
                      ),
                    ],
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
          else if (_kategori.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.category_outlined, size: 48),
                    SizedBox(height: 12),
                    Text('Belum ada kategori inventaris'),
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
                                index < _kategori.length;
                                index++
                              ) ...[
                                _buildHorizontalCategoryCard(
                                  context,
                                  _kategori[index],
                                ),
                                if (index != _kategori.length - 1)
                                  const SizedBox(height: 10),
                              ],
                            ],
                          )
                        : GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _kategori.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: columns == 4 ? 1.2 : 1.35,
                                ),
                            itemBuilder: (context, index) {
                              final kategori = _kategori[index];
                              return _buildCategoryCard(context, kategori);
                            },
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
