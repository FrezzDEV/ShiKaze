import 'package:material_ui/material_ui.dart';


class SkeletonBlock extends StatefulWidget {
  const SkeletonBlock({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<SkeletonBlock> createState() => _SkeletonBlockState();
}

class _SkeletonBlockState extends State<SkeletonBlock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final shift = -1.5 + (_controller.value * 3);
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(shift, 0),
            end: Alignment(shift + 1.2, 0),
            colors: const [
              Color(0xFFEAE8E3),
              Color(0xFFF7F6F3),
              Color(0xFFEAE8E3),
            ],
            stops: const [0.15, 0.5, 0.85],
          ).createShader(bounds),
          child: child,
        );
      },
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: const Color(0xFFEAE8E3),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) => SkeletonBlock(
        width: size,
        height: size,
        radius: size / 2,
      );
}

class MangaCardSkeleton extends StatelessWidget {
  const MangaCardSkeleton({super.key, this.coverHeight = 190});

  final double coverHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBlock(height: coverHeight, radius: 11),
        const SizedBox(height: 8),
        const SkeletonBlock(width: 92, height: 11, radius: 5),
        const SizedBox(height: 6),
        const SkeletonBlock(width: 62, height: 9, radius: 5),
      ],
    );
  }
}

class PopularRowSkeleton extends StatelessWidget {
  const PopularRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 3; i++) ...[
          const Expanded(child: MangaCardSkeleton()),
          if (i < 2) const SizedBox(width: 10),
        ],
      ],
    );
  }
}

class ContinueCardSkeleton extends StatelessWidget {
  const ContinueCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 122,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9E6DF)),
      ),
      child: Row(
        children: [
          const SkeletonBlock(width: 105, height: 102, radius: 10),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonBlock(width: 84, height: 9, radius: 5),
                const SizedBox(height: 8),
                const SkeletonBlock(width: 122, height: 14, radius: 5),
                const SizedBox(height: 7),
                const SkeletonBlock(width: 76, height: 10, radius: 5),
                const SizedBox(height: 11),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: const SkeletonBlock(height: 4, radius: 8),
                ),
                const SizedBox(height: 7),
                const SkeletonBlock(width: 62, height: 9, radius: 5),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const SkeletonCircle(size: 36),
        ],
      ),
    );
  }
}

class ReaderPageSkeleton extends StatelessWidget {
  const ReaderPageSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        children: [
          const SkeletonBlock(height: 560, radius: 0),
          const SizedBox(height: 10),
          Container(
            height: 128,
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF0EEE9),
              borderRadius: BorderRadius.circular(2),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBlock(width: 165, height: 10, radius: 4),
                SizedBox(height: 13),
                SkeletonBlock(width: 285, height: 9, radius: 4),
                SizedBox(height: 13),
                SkeletonBlock(width: 230, height: 9, radius: 4),
                SizedBox(height: 13),
                SkeletonBlock(width: 170, height: 9, radius: 4),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const SkeletonBlock(height: 560, radius: 0),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class MangaArt extends StatelessWidget {
  const MangaArt({super.key, this.height = 160, this.radius = 16, this.label = '漫', this.dark = false});

  final double height;
  final double radius;
  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [Color(0xFF101010), Color(0xFF3F2826), Color(0xFF120F0E)]
                : const [Color(0xFFDDB6A7), Color(0xFF70463D), Color(0xFF161313)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: -24,
              top: 22,
              child: Transform.rotate(
                angle: -0.23,
                child: Container(
                  width: 190,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.46),
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -42,
              bottom: 24,
              child: Transform.rotate(
                angle: -0.72,
                child: Container(
                  width: 190,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9B58E).withValues(alpha: 0.48),
                    borderRadius: BorderRadius.circular(40),
                  ),
                ),
              ),
            ),
            Center(
              child: Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.96),
                  fontSize: height * 0.34,
                  fontWeight: FontWeight.w300,
                  shadows: const [Shadow(blurRadius: 14, color: Colors.black54)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, this.onTap, this.dark = false});

  final IconData icon;
  final VoidCallback? onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: dark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.74),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: dark ? Colors.white : const Color(0xFF171717), size: 21),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action});

  final String title;
  final String? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const Spacer(),
        if (action != null)
          Text(action!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF303030))),
      ],
    );
  }
}

class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const items = <(IconData, String)>[
    (Icons.home_rounded, 'Главная'),
    (Icons.grid_view_rounded, 'Библиотека'),
    (Icons.schedule_rounded, 'История'),
    (Icons.person_outline_rounded, 'Профиль'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth / items.length;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeInOutCubic,
                  left: itemWidth * index,
                  top: 0,
                  bottom: 0,
                  width: itemWidth,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F0EC),
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(items[i].$1, size: 22, color: index == i ? const Color(0xFF171717) : const Color(0xFF77736B)),
                                const SizedBox(height: 3),
                                Text(
                                  items[i].$2,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: index == i ? const Color(0xFF171717) : const Color(0xFF77736B),
                                    fontWeight: index == i ? FontWeight.w700 : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE9E6DF)),
              ),
              child: Icon(icon, size: 43, color: const Color(0xFFB8B4AC)),
            ),
            const SizedBox(height: 22),
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, height: 1.45, color: Color(0xFF66635D)),
            ),
          ],
        ),
      ),
    );
  }
}
