import 'package:flutter/material.dart';
import '../theme.dart';

/// Window widths where the home screen switches to the website layout.
const railWidth = 700.0, sidebarWidth = 1000.0, panelWidth = 1150.0;

/// On big screens (web, tablets) keeps a full-screen page's content at a readable width,
/// centred on the page background, like a website.
class Narrow extends StatelessWidget {
  final Widget child;
  final double max;
  const Narrow({super.key, required this.child, this.max = 760});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width <= max) return child;
    return ColoredBox(
      color: C.bg,
      child: Center(
        child: SizedBox(
          width: max,
          // Widgets that size themselves from the screen width see the column instead.
          child: MediaQuery(data: mq.copyWith(size: Size(max, mq.size.height)), child: child),
        ),
      ),
    );
  }
}
