import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/barang_model.dart';
import '../../services/barang_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/barang_foto.dart';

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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color:
                Theme.of(context).dividerTheme.color ??
                Theme.of(context).dividerColor,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_barang != null)
            Center(
              child: BarangFotoCarousel(
                barang: _barang!,
                service: context.read<BarangService>(),
                width: 320,
                height: 320,
              ),
            ),
          if (_barang != null) const SizedBox(height: 16),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final namaKategori = Uri.encodeComponent(widget.kategoriNama);

    return CustomScrollView(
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
                      tooltip: 'Kembali ke daftar inventaris',
                      onPressed: () => context.go(
                        '/kategori/${widget.kategoriId}/barang?nama=$namaKategori',
                      ),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Detail Inventaris',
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
                child: Card(
                  margin: Responsive.adaptivePadding(context),
                  child: Padding(
                    padding: Responsive.cardPadding(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoRow(
                          context,
                          label: 'Nama Inventaris',
                          value: _barang?.nama.isNotEmpty == true
                              ? _barang!.nama
                              : '-',
                        ),
                        _infoRow(
                          context,
                          label: 'Merek',
                          value: _barang?.merek?.trim().isNotEmpty == true
                              ? _barang!.merek!.trim()
                              : '-',
                        ),
                        _infoRow(
                          context,
                          label: 'Ukuran',
                          value: _barang?.ukuran?.trim().isNotEmpty == true
                              ? _barang!.ukuran!.trim()
                              : '-',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
