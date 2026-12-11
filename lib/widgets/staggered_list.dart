import 'package:flutter/material.dart';
import '../utils/animations.dart';

/// Entrance animation for a single item.
class StaggeredItem extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration delayPerIndex;
  final Duration duration;
  final Curve curve;
  final Offset offset;
  final double scaleFrom;
  final bool autoPlay;

  const StaggeredItem({
    super.key,
    required this.child,
    required this.index,
    this.delayPerIndex = const Duration(milliseconds: 60),
    this.duration = AppMotion.medium,
    this.curve = Curves.easeOutBack,
    this.offset = const Offset(0, 24),
    this.scaleFrom = 0.95,
    this.autoPlay = true,
  });

  @override
  State<StaggeredItem> createState() => _StaggeredItemState();
}

class _StaggeredItemState extends State<StaggeredItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    );

    if (widget.autoPlay) {
      _startAnimation();
    }
  }

  void _startAnimation() {
    final delay = widget.index * widget.delayPerIndex.inMilliseconds;
    Future.delayed(Duration(milliseconds: delay), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final opacity = _animation.value.clamp(0.0, 1.0);
        return Transform.translate(
          offset: Offset.lerp(widget.offset, Offset.zero, _animation.value)!,
          child: Transform.scale(
            scale: widget.scaleFrom + (1.0 - widget.scaleFrom) * _animation.value,
            child: Opacity(
              opacity: opacity,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Convenience list view with staggered entrance.
class StaggeredListView extends StatelessWidget {
  final List<Widget> items;
  final Duration itemDelay;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;
  final double? itemExtent;

  const StaggeredListView({
    super.key,
    required this.items,
    this.itemDelay = const Duration(milliseconds: 60),
    this.padding = EdgeInsets.zero,
    this.shrinkWrap = false,
    this.itemExtent,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: padding,
      shrinkWrap: shrinkWrap,
      itemCount: items.length,
      itemExtent: itemExtent,
      itemBuilder: (context, index) {
        return StaggeredItem(
          index: index,
          delayPerIndex: itemDelay,
          child: items[index],
        );
      },
    );
  }
}

/// Convenience column with staggered entrance.
class StaggeredColumn extends StatelessWidget {
  final List<Widget> children;
  final Duration itemDelay;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;

  const StaggeredColumn({
    super.key,
    required this.children,
    this.itemDelay = const Duration(milliseconds: 60),
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: crossAxisAlignment,
      children: List.generate(children.length, (index) {
        return StaggeredItem(
          index: index,
          delayPerIndex: itemDelay,
          child: children[index],
        );
      }),
    );
  }
}
