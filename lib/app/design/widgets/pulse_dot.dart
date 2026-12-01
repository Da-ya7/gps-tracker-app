import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';

/// Concentric live beacon indicator that animates smoothly in runtime and
/// stays static under reduced motion or widget tests.
class PulseDot extends StatefulWidget {
  const PulseDot({
    super.key,
    this.color,
    this.size = 8,
    this.animate = true,
    this.semanticsLabel,
  });

  final Color? color;
  final double size;
  final bool animate;
  final String? semanticsLabel;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('TestWidgets');

  void _syncAnimation(bool shouldAnimate) {
    if (shouldAnimate) {
      _controller ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1400),
      )..repeat(reverse: true);
    } else {
      _controller?.dispose();
      _controller = null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncAnimation(widget.animate && !disableAnimations && !_isWidgetTest);
  }

  @override
  void didUpdateWidget(covariant PulseDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncAnimation(widget.animate && !disableAnimations && !_isWidgetTest);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? AppColors.of(context).primaryContainer;
    final outerSize = widget.size * 1.9;

    final dot = SizedBox(
      width: outerSize,
      height: outerSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_controller != null)
            AnimatedBuilder(
              animation: _controller!,
              builder: (context, child) {
                final scale = 0.8 + (_controller!.value * 0.45);
                final alpha = 0.28 - (_controller!.value * 0.16);
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: outerSize,
                    height: outerSize,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: alpha),
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              },
            )
          else
            Container(
              width: outerSize,
              height: outerSize,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
            ),
          Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );

    if (widget.semanticsLabel == null) return dot;
    return Semantics(
      label: widget.semanticsLabel,
      child: dot,
    );
  }
}
