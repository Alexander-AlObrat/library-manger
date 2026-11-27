import 'package:flutter/material.dart';

/// Animated shimmer box used as a building block for skeleton loading states.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = 12,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark
        ? const Color(0xFF1F2637)
        : const Color(0xFFE5E8F0);
    final highlightColor = isDark
        ? const Color(0xFF2D364D)
        : const Color(0xFFF3F5FA);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            color: Color.lerp(baseColor, highlightColor, _controller.value),
          ),
        );
      },
    );
  }
}

/// Skeleton grid displayed while loading Games or Anime lists.
class MediaGridSkeleton extends StatelessWidget {
  const MediaGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 260,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.68,
      ),
      itemCount: 8,
      itemBuilder: (context, _) {
        return Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: const [
              Expanded(child: SkeletonBox(borderRadius: 0)),
              Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(height: 16, width: 150),
                    SizedBox(height: 8),
                    SkeletonBox(height: 12, width: 100),
                    SizedBox(height: 10),
                    Row(
                      children: [
                        SkeletonBox(height: 22, width: 56, borderRadius: 8),
                        SizedBox(width: 6),
                        SkeletonBox(height: 22, width: 56, borderRadius: 8),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Skeleton placeholder for the Item Detail view.
class ItemDetailSkeleton extends StatelessWidget {
  const ItemDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: const [
        SkeletonBox(height: 240, borderRadius: 20),
        SizedBox(height: 20),
        SkeletonBox(height: 26, width: 220),
        SizedBox(height: 12),
        Row(
          children: [
            SkeletonBox(height: 28, width: 80, borderRadius: 10),
            SizedBox(width: 8),
            SkeletonBox(height: 28, width: 80, borderRadius: 10),
            SizedBox(width: 8),
            SkeletonBox(height: 28, width: 80, borderRadius: 10),
          ],
        ),
        SizedBox(height: 20),
        SkeletonBox(height: 14),
        SizedBox(height: 8),
        SkeletonBox(height: 14),
        SizedBox(height: 8),
        SkeletonBox(height: 14, width: 240),
        SizedBox(height: 24),
        SkeletonBox(height: 84, borderRadius: 16),
      ],
    );
  }
}

/// Skeleton placeholder for scanning anime episodes in a folder.
class EpisodeListSkeleton extends StatelessWidget {
  const EpisodeListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        4,
        (_) => const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: SkeletonBox(height: 62, borderRadius: 14),
        ),
      ),
    );
  }
}
