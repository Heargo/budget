import 'package:material_ui/material_ui.dart';

import '../../theme/palettes.dart';

/// Horizontal snapping cards of the same height, with tappable dots below.
/// Room is kept for [slots] cards (a third one is planned) even when fewer
/// [pages] are given.
class HomeCarousel extends StatefulWidget {
  const HomeCarousel({
    super.key,
    required this.pages,
    this.slots = 3,
    this.height = 236,
  });

  final List<Widget> pages;
  final int slots;
  final double height;

  @override
  State<HomeCarousel> createState() => _HomeCarouselState();
}

class _HomeCarouselState extends State<HomeCarousel> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index >= widget.pages.length) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: PageView(
            key: const Key('home.carousel'),
            controller: _controller,
            onPageChanged: (i) => setState(() => _page = i),
            children: [
              for (final page in widget.pages)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: page,
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.slots; i++)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _goTo(i),
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: Center(
                    child: AnimatedContainer(
                      key: Key('home.carousel.dot.$i'),
                      duration: const Duration(milliseconds: 200),
                      width: i == _page ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _page ? p.ink : p.textSecondary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
