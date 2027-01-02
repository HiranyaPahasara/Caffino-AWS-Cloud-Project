import 'dart:ui' show ImageFilter;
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
  final String title;
  final bool available;
  const Latte(
    this.onTap, {
    super.key,
    this.title = 'Velvet Latte',
    this.available = true,
  });
  @override
  State<Latte> createState() => _LatteState();
}

class _LatteState extends State<Latte> {
  bool heart = false;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, b) {
      final w = b.maxWidth;
      final h = w * .80;
      final size = w * .766;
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
              right: -w * .146,
              top: h * .064,
              width: size,
              height: size,
              child: IgnorePointer(
                child: CustomPaint(painter: const _CupRings()),
              ),
            ),
            Positioned(
              right: -w * .146,
              top: h * .064,
              child: Semantics(
                label: 'Change latte art',
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => heart = !heart),
                  child: SizedBox.square(
                    dimension: size,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned(
                          left: size * .09,
                          top: size * .19,
                          width: size * .84,
                          height: size * .76,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.all(
                                Radius.elliptical(size * .42, size * .38),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0x990e0401),
                                  offset: Offset(size * .017, size * .036),
                                  blurRadius: size * .052,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Image.asset(
                          'assets/latte8.webp',
                          excludeFromSemantics: true,
                        ),
                        AnimatedOpacity(
                          opacity: heart ? 1 : 0,
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 650),
                          child: Image.asset(
                            'assets/heart8.webp',
                            excludeFromSemantics: true,
                          ),
                        ),
                        if (!MediaQuery.disableAnimationsOf(context)) ...[
                          Positioned(
                            left: size * .209,
                            top: size * .216,
                            width: size * .582,
                            height: size * .506,
                            child: IgnorePointer(
                              child: ClipOval(
                                child: RepaintBoundary(
                                  child: Image.asset(
                                    heart
                                        ? 'assets/heart9.webp'
                                        : 'assets/latte9.webp',
                                    fit: BoxFit.fill,
                                    excludeFromSemantics: true,
                                    frameBuilder:
                                        (context, child, frame, sync) =>
                                            AnimatedOpacity(
                                              opacity: frame == null ? 0 : 1,
                                              duration: const Duration(
                                                milliseconds: 160,
                                              ),
                                              child: child,
                                            ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: size * .06,
                            top: -size * .03,
                            width: size * .46,
                            height: size * .46,
                            child: Image.asset(
                              'assets/mist8.webp',
                              opacity: const AlwaysStoppedAnimation<double>(
                                .88,
                              ),
                              excludeFromSemantics: true,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: h * .08,
              left: w * .06,
              bottom: h * .08,
              width: w * .36,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  FittedBox(child: label('The house edit')),
                  Text(
                    widget.title == 'Velvet Latte'
                        ? 'VELVET\nLATTE.'
                        : widget.title.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: heading(
                      w * (widget.title.length > 12 ? .087 : .115),
                    ),
                  ),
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
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(widget.available ? 'Craft yours' : 'Menu'),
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

class Dock extends StatefulWidget {
  final int page, count;
  final ValueChanged<int> select;
  const Dock(this.page, this.count, this.select, {super.key});
  @override
  State<Dock> createState() => _DockState();
}

// A continuous curve lets the center button sit above the glass.
class _DockShape extends CustomClipper<Path> {
  const _DockShape();
  @override
  Path getClip(Size s) {
    final m = s.width / 2, w = s.width, h = s.height;
    return Path()
      ..moveTo(21, 0)
      ..lineTo(m - 44, 0)
      ..cubicTo(m - 27, 0, m - 34, 33, m, 33)
      ..cubicTo(m + 34, 33, m + 27, 0, m + 44, 0)
      ..lineTo(w - 21, 0)
      ..quadraticBezierTo(w, 0, w, 21)
      ..lineTo(w, h - 21)
      ..quadraticBezierTo(w, h, w - 21, h)
      ..lineTo(21, h)
      ..quadraticBezierTo(0, h, 0, h - 21)
      ..lineTo(0, 21)
      ..quadraticBezierTo(0, 0, 21, 0)
      ..close();
  }

  @override
  bool shouldReclip(_DockShape oldClipper) => false;
}

class _GlassRim extends CustomPainter {
  const _GlassRim();
  @override
  void paint(Canvas canvas, Size s) {
    final shape = const _DockShape().getClip(s);
    final bounds = Offset.zero & s;
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xeefff5da),
            Color(0x38ffdcba),
            Color(0x99ffe0af),
            Color(0x34ffdcba),
            Color(0xbbfff3dc),
          ],
        ).createShader(bounds),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(s.width, 0)
        ..lineTo(s.width, 7)
        ..quadraticBezierTo(s.width * .75, 1, s.width * .49, 14)
        ..quadraticBezierTo(s.width * .24, 26, 0, 15)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x29fff3e4), Color(0x05ffebc9), Color(0x25fff8e1)],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_GlassRim oldDelegate) => false;
}

class _DockState extends State<Dock> with SingleTickerProviderStateMixin {
  late final pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      pulse.stop();
      pulse.value = 0;
    } else if (!pulse.isAnimating) {
      pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['Home', 'Menu', 'BrewAI', 'Passport', 'Bag'];
    const icons = [
      Icons.home_outlined,
      Icons.local_cafe_outlined,
      Icons.auto_awesome_rounded,
      Icons.loyalty_outlined,
      Icons.shopping_bag_outlined,
    ];
    const selected = [
      Icons.home_rounded,
      Icons.local_cafe_rounded,
      Icons.auto_awesome_rounded,
      Icons.loyalty_rounded,
      Icons.shopping_bag_rounded,
    ];
    return SizedBox(
      height: 86,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 62,
            child: ClipPath(
              clipper: const _DockShape(),
              clipBehavior: Clip.antiAlias,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
                child: CustomPaint(
                  foregroundPainter: const _GlassRim(),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xb8bb8661),
                          Color(0x97693923),
                          Color(0xad351a11),
                          Color(0xba6c402b),
                        ],
                        stops: [0, .22, .84, 1],
                      ),
                    ),
                    child: LayoutBuilder(
                      builder: (_, b) => AnimatedAlign(
                        alignment: Alignment(
                          widget.page <= 4 ? widget.page / 2 - 1 : 0,
                          0,
                        ),
                        duration: const Duration(milliseconds: 270),
                        curve: Curves.easeOutCubic,
                        child: Container(
                          width: b.maxWidth / 5 - 8,
                          height: 52,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: widget.page > 4
                                ? null
                                : const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0x55fff8df),
                                      Color(0x15ffce94),
                                    ],
                                  ),
                            border: widget.page > 4
                                ? null
                                : Border.all(color: const Color(0x55ffdbac)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(5, (i) {
              final active = widget.page == i;
              final ai = i == 2;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: active,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.select(i),
                    child: SizedBox(
                      height: ai ? 86 : 62,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (ai)
                            AnimatedBuilder(
                              animation: pulse,
                              builder: (_, child) {
                                final p = pulse.value;
                                return Container(
                                  width: 48,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: cream,
                                      width: 1.4,
                                    ),
                                    gradient: const RadialGradient(
                                      center: Alignment(-.36, -.6),
                                      radius: .92,
                                      colors: [
                                        Color(0xfffffcf1),
                                        gold,
                                        Color(0xffdc9559),
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: gold.withValues(
                                          alpha: .18 + .14 * p,
                                        ),
                                        blurRadius: 7 + 6 * p,
                                        spreadRadius: 1 + p,
                                      ),
                                    ],
                                  ),
                                  child: Transform.rotate(
                                    angle: (p - .5) * .15,
                                    child: Transform.scale(
                                      scale: 1 + .08 * p,
                                      child: child,
                                    ),
                                  ),
                                );
                              },
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: dark,
                                size: 26,
                              ),
                            )
                          else
                            Badge(
                              isLabelVisible: i == 4 && widget.count > 0,
                              label: Text('${widget.count}'),
                              backgroundColor: gold,
                              textColor: dark,
                              child: Icon(
                                active ? selected[i] : icons[i],
                                size: 23,
                                color: active ? gold : cream,
                              ),
                            ),
                          SizedBox(height: ai ? 12 : 3),
                          SizedBox(
                            height: 15,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                labels[i],
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: active || ai ? gold : cream,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _CupRings extends CustomPainter {
  const _CupRings();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = const Color(0x39fbc887);
    final center = Offset(s.width * .5, s.height * .469);
    for (final radius in [.49, .54]) {
      c.drawCircle(center, s.width * radius, p);
    }
  }

  @override
  bool shouldRepaint(_CupRings oldDelegate) => false;
}
