import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/barang_model.dart';
import '../services/barang_service.dart';

class BarangFoto extends StatelessWidget {
  final int barangId;
  final String? fotoUrl;
  final BarangService service;
  final double? width;
  final double? height;
  final BoxFit fit;
  final IconData placeholderIcon;

  const BarangFoto({
    super.key,
    required this.barangId,
    required this.fotoUrl,
    required this.service,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholderIcon = Icons.inventory_2_outlined,
  });

  @override
  Widget build(BuildContext context) {
    if (fotoUrl == null || fotoUrl!.isEmpty) {
      return _placeholder(context);
    }

    return FutureBuilder<Uint8List?>(
      future: service.getFoto(barangId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          if (kDebugMode) {
            debugPrint(
              '[BarangFoto] Failed to load photo $barangId: ${snapshot.error}',
            );
          }
          return _placeholder(context, icon: Icons.broken_image_outlined);
        }
        if (!snapshot.hasData || snapshot.data == null) {
          return _placeholder(context, loading: true);
        }
        return Image.memory(
          snapshot.data!,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) =>
              _placeholder(context, icon: Icons.broken_image_outlined),
        );
      },
    );
  }

  Widget _placeholder(
    BuildContext context, {
    bool loading = false,
    IconData? icon,
  }) {
    return SizedBox(
      width: width,
      height: height,
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  icon ?? placeholderIcon,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
        ),
      ),
    );
  }
}

class BarangFotoCarousel extends StatefulWidget {
  final BarangModel barang;
  final BarangService service;
  final double width;
  final double height;

  const BarangFotoCarousel({
    super.key,
    required this.barang,
    required this.service,
    required this.width,
    required this.height,
  });

  @override
  State<BarangFotoCarousel> createState() => _BarangFotoCarouselState();
}

class _BarangFotoCarouselState extends State<BarangFotoCarousel> {
  late final PageController _controller;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasSecond =
        widget.barang.hasFoto2 &&
        widget.barang.foto2Url != null &&
        widget.barang.foto2Url!.isNotEmpty;
    final hasFirst =
        widget.barang.hasFoto &&
        widget.barang.fotoUrl != null &&
        widget.barang.fotoUrl!.isNotEmpty;

    if (!hasFirst && !hasSecond) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          Icons.inventory_2,
          size: 80,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      );
    }

    final photoCount = hasFirst && hasSecond ? 2 : 1;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: PageView(
                controller: _controller,
                onPageChanged: (index) => setState(() => _index = index),
                children: [
                  if (hasFirst)
                    _PhotoMemory(
                      future: widget.service.getFoto(widget.barang.id),
                      width: widget.width,
                      height: widget.height,
                    )
                  else
                    _PhotoMemory(
                      future: widget.service.getFoto2(widget.barang.id),
                      width: widget.width,
                      height: widget.height,
                    ),
                  if (hasSecond)
                    _PhotoMemory(
                      future: widget.service.getFoto2(widget.barang.id),
                      width: widget.width,
                      height: widget.height,
                    ),
                ],
              ),
            ),
          ),
          if (photoCount == 2) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                2,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _index == index ? 10 : 7,
                  height: _index == index ? 10 : 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _index == index
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PhotoMemory extends StatelessWidget {
  final Future<Uint8List?> future;
  final double width;
  final double height;

  const _PhotoMemory({
    required this.future,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || snapshot.data == null) {
          return ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: const Center(
              child: Icon(Icons.broken_image_outlined, size: 48),
            ),
          );
        }
        return Image.memory(
          snapshot.data!,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: const Center(
              child: Icon(Icons.broken_image_outlined, size: 48),
            ),
          ),
        );
      },
    );
  }
}
