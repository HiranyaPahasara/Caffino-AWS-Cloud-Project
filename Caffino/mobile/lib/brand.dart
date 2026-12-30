import 'package:flutter/material.dart';

import 'dart:math' as math;

const cream = Color(0xffffefd6),
    gold = Color(0xffffd99c),
    dark = Color(0xff32190f),
    light = Color(0xffe7bf9a),
    brown = Color(0xff512a18),
    edge = Color(0xff865133);
TextStyle heading(double size) => TextStyle(
  fontFamily: 'Boogaloo',
  fontSize: size,
  height: 1.06,
  color: cream,
);
Widget label(String s) => Text(
  s.toUpperCase(),
  style: const TextStyle(
    color: light,
    fontWeight: FontWeight.bold,
    letterSpacing: 1.65,
    fontSize: 10,
  ),
);
Widget img(String file, double width) =>
    Image.asset('assets/$file', width: width, fit: BoxFit.contain);
Widget panel(Widget child, {Color color = brown}) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(22),
    border: Border.all(color: edge),
  ),
  child: child,
);
Widget action(String text, VoidCallback? onTap) => SizedBox(
  width: double.infinity,
  child: FilledButton(
    onPressed: onTap,
    style: FilledButton.styleFrom(
      backgroundColor: gold,
      foregroundColor: dark,
      minimumSize: const Size(40, 48),
      textStyle: const TextStyle(
        fontFamily: 'Nunito',
        fontWeight: FontWeight.w700,
        fontSize: 15,
      ),
    ),
    child: Text(text),
  ),
);
const gap = SizedBox(height: 16);

class Intro extends StatefulWidget {
  final VoidCallback done;
  const Intro(this.done, {super.key});
  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final AnimationController a =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 5160),
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed && mounted) widget.done();
      });
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) a.forward();
    });
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = math.min(
      410.0,
      math.min(
        MediaQuery.sizeOf(context).width,
        MediaQuery.sizeOf(context).height * .68,
      ),
    );
    final reduce = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      onTap: widget.done,
      child: AnimatedBuilder(
        animation: a,
        builder: (context, child) {
          double t = reduce ? 4700 : a.value * 5160;
          double phase(double start, double length) =>
              Curves.easeOut.transform(((t - start) / length).clamp(0, 1));
          return Opacity(
            opacity: 1 - phase(4900, 260),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/bg.webp'),
                  fit: BoxFit.cover,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                fit: StackFit.expand,
                children: [
                  if (!reduce)
                    Center(
                      child: Transform.translate(
                        offset: Offset(0, -55 - width * .075),
                        child: Opacity(
                          opacity: 1 - phase(3980, 500),
                          child: child!,
                        ),
                      ),
                    ),
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Opacity(
                            opacity: phase(4010, 500),
                            child: Transform.scale(
                              scale: .8 + .2 * phase(4010, 500),
                              child: img('seal.png', 190),
                            ),
                          ),
                          gap,
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: List.generate(7, (i) {
                              final k = phase(4140 + i * 65, 400);
                              return Opacity(
                                opacity: k,
                                child: Transform.translate(
                                  offset: Offset(0, 24 * (1 - k)),
                                  child: Text(
                                    'CAFFINO'[i],
                                    style: heading(i == 0 ? 62 : 51),
                                  ),
                                ),
                              );
                            }),
                          ),
                          gap,
                          Opacity(
                            opacity: phase(4650, 210),
                            child: label('—   Freshly brewed   —'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        child: img('pour.webp', width),
      ),
    );
  }
}

class Latte extends StatefulWidget {
  final VoidCallback onTap;
  const Latte(this.onTap, {super.key});
  @override
  State<Latte> createState() => _LatteState();
}

class _LatteState extends State<Latte> with SingleTickerProviderStateMixin {
  bool heart = false;
  late final a = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat(reverse: true);
  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, b) {
      final w = b.maxWidth;
      final h = w * .80;
      return Container(
        height: h,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const RadialGradient(
            center: Alignment(.6, .4),
            radius: .85,
            colors: [Color(0xff995934), Color(0xff69351f), Color(0xff502517)],
          ),
          border: Border.all(color: edge),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -w * .17,
              top: h * .01,
              child: Semantics(
                label: 'Change latte art',
                button: true,
                child: GestureDetector(
                  onTap: () => setState(() => heart = !heart),
                  child: AnimatedBuilder(
                    animation: a,
                    builder: (_, child) =>
                        Transform.rotate(angle: -.06 * a.value, child: child),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 650),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween(begin: .8, end: 1.0).animate(anim),
                          child: child,
                        ),
                      ),
                      child: Image.asset(
                        'assets/${heart ? 'heart' : 'art'}.webp',
                        width: w * .73,
                        key: ValueKey(heart),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: h * .08,
              left: w * .06,
              bottom: h * .08,
              width: w * .42,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  FittedBox(child: label('The house edit')),
                  Text('VELVET\nLATTE.', style: heading(w * .119)),
                  Text(
                    'Slow mornings.\nSilky espresso.',
                    style: TextStyle(fontSize: w * .038, color: cream),
                  ),
                  FilledButton(
                    onPressed: widget.onTap,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(24, 42),
                      backgroundColor: gold,
                      foregroundColor: dark,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: const TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Craft yours'),
                          SizedBox(width: 3),
                          Icon(Icons.north_east, size: 13),
                        ],
                      ),
                    ),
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

class Dock extends StatelessWidget {
  final int page, count;
  final ValueChanged<int> select;
  const Dock(this.page, this.count, this.select, {super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 99,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          top: 33,
          child: CustomPaint(
            painter: _Bar(),
            child: Row(children: [side(0), const SizedBox(width: 68), side(3)]),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: Column(
            children: [
              Semantics(
                button: true,
                label: 'BrewAI',
                child: GestureDetector(
                  onTap: () => select(2),
                  child: Container(
                    width: 52,
                    height: 52,
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: Alignment(-.35, -.5),
                        radius: 1,
                        colors: [cream, gold, Color(0xffd98247)],
                      ),
                    ),
                    child: img('ai.png', 28),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'BrewAI',
                style: TextStyle(
                  color: gold,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget side(int from) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Row(
        children: List.generate(2, (j) {
          final i = from + j;
          final selected = i == page;
          final name = ['Home', 'Menu', '', 'Rewards', 'Bag'][i];
          return Expanded(
            flex: selected ? 2 : 1,
            child: Semantics(
              button: true,
              label: name,
              child: GestureDetector(
                onTap: () => select(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 43,
                  decoration: BoxDecoration(
                    color: selected ? gold : Colors.transparent,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Center(
                    child: FittedBox(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Badge(
                            isLabelVisible: i == 4 && count > 0,
                            label: Text('$count'),
                            child: Icon(
                              [
                                Icons.home_outlined,
                                Icons.menu_book_rounded,
                                Icons.coffee,
                                Icons.card_giftcard,
                                Icons.shopping_bag_outlined,
                              ][i],
                              color: selected ? dark : cream,
                              size: 21,
                            ),
                          ),
                          if (selected)
                            Text(
                              ' $name ',
                              style: const TextStyle(
                                color: dark,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    ),
  );
}

class _Bar extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final shape = Path.combine(
      PathOperation.difference,
      Path()..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(40)),
      ),
      Path()..addOval(
        Rect.fromCircle(center: Offset(size.width / 2, 0), radius: 32),
      ),
    );
    canvas.drawShadow(shape, Colors.black, 8, false);
    canvas.drawPath(shape, Paint()..color = const Color(0xff251109));
    canvas.drawPath(
      shape,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_Bar oldDelegate) => false;
}
