import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'glass.dart';

class PillButton extends StatelessWidget {
  const PillButton(
    this.text,
    this.onTap, {
    super.key,
    this.icon,
    this.color,
    this.ink,
    this.height = 54,
    this.expand = false,
    this.busy = false,
  });
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color, ink;
  final double height;
  final bool expand, busy;

  @override
  Widget build(BuildContext context) {
    final c = context.c, bg = color ?? c.accent, fg = ink ?? (color == null ? c.onAccent : c.ink);
    return Opacity(
      opacity: onTap == null && !busy ? .5 : 1,
      child: Bouncy(
        onTap: busy ? null : onTap,
        child: Ink(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy)
                SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.6, color: fg))
              else if (icon != null)
                Icon(icon, size: 22, color: fg),
              if (busy || icon != null) const SizedBox(width: 10),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ui(16.5, w: 600, color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration field(BuildContext context, String label, {Widget? suffix}) {
  final c = context.c;
  OutlineInputBorder b(Color k, double w) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(20),
    borderSide: BorderSide(color: k, width: w),
  );
  return InputDecoration(
    labelText: label,
    labelStyle: ui(16, color: c.soft),
    suffixIcon: suffix,
    filled: true,
    fillColor: c.card,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
    enabledBorder: b(Colors.transparent, 0),
    focusedBorder: b(c.accent, 2),
    errorBorder: b(c.warn, 1.4),
    focusedErrorBorder: b(c.warn, 2),
    errorStyle: ui(14, w: 480, color: c.warn),
  );
}

Future<T?> sheet<T>(BuildContext context, WidgetBuilder body) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: context.c.paper,
  constraints: const BoxConstraints(maxWidth: 540),
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(34))),
  builder: (c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 28, 24, 26), child: body(c)),
    ),
  ),
);

void toast(BuildContext context, String text) {
  final wide = MediaQuery.sizeOf(context).width >= 980;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text, style: ui(15.5, w: 500)),
        behavior: SnackBarBehavior.floating,
        margin: wide ? null : const EdgeInsets.fromLTRB(16, 0, 16, 104),
        width: wide ? 460 : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
    );
}

class Stepper2 extends StatelessWidget {
  const Stepper2(this.label, this.value, this.less, this.more, {super.key});
  final String label, value;
  final VoidCallback? less, more;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 5, 6, 5),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: ui(16.5, w: 480, color: c.ink)),
          ),
          IconButton(
            onPressed: less,
            tooltip: '$label dikurangi',
            icon: Icon(Icons.remove_rounded, color: c.ink),
          ),
          SizedBox(
            width: 72,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: ui(16.5, w: 620, color: c.ink).copyWith(fontFeatures: tabular),
            ),
          ),
          IconButton(
            onPressed: more,
            tooltip: '$label ditambah',
            icon: Icon(Icons.add_rounded, color: c.ink),
          ),
        ],
      ),
    );
  }
}
