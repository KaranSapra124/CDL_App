import 'package:flutter/material.dart';

import '../core/theme.dart';

const goldGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [C.gold, C.gold2],
);

const kH1 = TextStyle(fontSize: 26, height: 1.2, fontWeight: FontWeight.w700);
const kH2 = TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w700);

/// "₹5,000" with Indian digit grouping (the prototype's inr()).
String inr(int n) {
  final s = n.toString();
  if (s.length <= 3) return '₹$s';
  var rest = s.substring(0, s.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '₹${groups.join(',')},${s.substring(s.length - 3)}';
}

/// White floating message, as the prototype's toast.
void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message, style: const TextStyle(color: C.ink, fontWeight: FontWeight.w600)),
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
    ));
}

/// Opens a bottom sheet in the prototype's style (rounded top, dark panel, grab bar).
Future<T?> showCdSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .92),
        decoration: const BoxDecoration(
          color: C.bg2,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                builder(ctx),
              ],
            ),
          ),
        ),
      ),
    );

class GoldButton extends StatelessWidget {
  const GoldButton({super.key, required this.label, this.onPressed, this.small = false, this.ghost = false, this.color});

  final String label;
  final VoidCallback? onPressed;
  final bool small;
  final bool ghost;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? C.gold;
    final radius = BorderRadius.circular(small ? 11 : 14);
    return Opacity(
      opacity: onPressed == null ? .4 : 1,
      child: SizedBox(
        width: small ? null : double.infinity,
        height: small ? 40 : 50,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Ink(
              decoration: BoxDecoration(
                gradient: ghost ? null : goldGradient,
                border: ghost ? Border.all(color: accent) : null,
                borderRadius: radius,
              ),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: small ? 16 : 20),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: small ? 13 : 15,
                      fontWeight: FontWeight.w700,
                      color: ghost ? accent : C.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BackLink extends StatelessWidget {
  const BackLink(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: C.gold,
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 44),
          alignment: Alignment.centerLeft,
        ),
        child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      );
}

class Pill extends StatelessWidget {
  const Pill(this.text, this.color, {super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
      );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color = C.mut});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w600, color: color),
      );
}

class SubText extends StatelessWidget {
  const SubText(this.text, {super.key, this.size = 14, this.align, this.color});

  final String text;
  final double size;
  final TextAlign? align;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: align,
        style: TextStyle(color: color ?? C.sub, fontSize: size, height: 1.5),
      );
}

/// Dark card with a line border (the prototype's .card).
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.border,
    this.gradient,
    this.color = C.card,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? border;
  final Gradient? gradient;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: gradient == null ? color : null,
          gradient: gradient,
          border: Border.all(color: border ?? C.line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: child,
      );
}

/// Header block at the top of each tab. Right padding leaves room for the avatar and bell.
class TopHead extends StatelessWidget {
  const TopHead({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 18, 124, 14),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D2040), C.bg],
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: children),
      );
}

class SectionHead extends StatelessWidget {
  const SectionHead(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
        child: Row(
          children: [
            Expanded(child: Text(title, style: kH2)),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

class ProgressLine extends StatelessWidget {
  const ProgressLine({super.key, required this.value, this.track = C.line, this.height = 6});

  final double value;
  final Color track;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: Container(
          height: height,
          color: track,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(
              height: height,
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [C.gold, C.gold2])),
            ),
          ),
        ),
      );
}

class FilterChipBtn extends StatelessWidget {
  const FilterChipBtn({super.key, required this.label, this.selected = false, this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? C.gold : C.card,
        shape: StadiumBorder(side: BorderSide(color: selected ? C.gold : C.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          // No alignment on this container: it would stretch the chip to the full width of its parent.
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                height: 18 / 12.5,
                fontWeight: FontWeight.w600,
                color: selected ? C.ink : C.sub,
              ),
            ),
          ),
        ),
      );
}

/// "✓ text" or "1 text" line used in the payment and checkout lists.
class CheckLine extends StatelessWidget {
  const CheckLine(this.mark, this.text, {super.key, this.markColor = C.ok, this.bottom = 10});

  final String mark;
  final String text;
  final Color markColor;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 16,
              child: Text(mark, style: TextStyle(color: markColor, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 10),
            Expanded(child: SubText(text)),
          ],
        ),
      );
}

/// Numbered circle used for lesson rows, certificate steps and case fixes.
class Dot extends StatelessWidget {
  const Dot(this.child, {super.key, this.bg = C.chipBg, this.fg = C.mut});

  final Widget child;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: DefaultTextStyle(
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
          child: child,
        ),
      );
}
