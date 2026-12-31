import 'package:flutter/material.dart';

import '../domain/language.dart';

const brandGreen = Color(0xFF1B7F3B);

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset('assets/brand/logo.png',
      width: size, height: size, filterQuality: FilterQuality.medium, excludeFromSemantics: true);
}

/// عنوان الصفحة وبجانبه شعار التطبيق المصغر.
class AppTitle extends StatelessWidget {
  const AppTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppLogo(size: 28),
          const SizedBox(width: 10),
          Flexible(
            child: LayoutBuilder(builder: (context, box) {
              final line = TextPainter(
                text: TextSpan(text: text, style: DefaultTextStyle.of(context).style),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
                maxLines: 1,
              )..layout();
              final fits = line.width <= box.maxWidth;
              line.dispose();
              // العنوان الطويل يصغر وينزل إلى سطرين بدل أن يُقص.
              return Text(text,
                  maxLines: fits ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: fits ? null : const TextStyle(fontSize: 15, height: 1.2));
            }),
          ),
        ],
      );
}

/// الشعار الكبير عند فتح التطبيق، ثم ينتقل إلى [child].
class OpeningScreen extends StatefulWidget {
  const OpeningScreen({super.key, required this.child});
  final Widget child;

  @override
  State<OpeningScreen> createState() => _OpeningScreenState();
}

class _OpeningScreenState extends State<OpeningScreen> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
    ..forward().whenComplete(() {
      if (mounted) setState(() => _done = true);
    });
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _time;
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _done
      ? widget.child
      : Scaffold(
          backgroundColor: brandGreen,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppLogo(size: 220),
                const SizedBox(height: 16),
                Text(tr('اعرف سعرها', 'Know the Prices'),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        );
}
