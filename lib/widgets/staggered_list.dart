import 'dart:async';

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
  final bool autoPlay;

  const StaggeredItem({
    super.key,
    required this.child,
    required this.index,
    this.delayPerIndex = AppMotion.stagger,
    this.duration = AppMotion.medium,
    this.curve = AppMotion.cardSwapCurve,
    this.offset = const Offset(0, AppMotion.pageSlideDistance),
    this.autoPlay = true,
  });

  @override
  State<StaggeredItem> createState() => _StaggeredItemState();
}

class _StaggeredItemState extends State<StaggeredItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  Timer? _delayTimer;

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
    final delay =
        widget.index.clamp(0, 8) * widget.delayPerIndex.inMilliseconds;
    _delayTimer?.cancel();
    _delayTimer = Timer(Duration(milliseconds: delay), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void didUpdateWidget(covariant StaggeredItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoPlay && !oldWidget.autoPlay) _startAnimation();
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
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
        final value = _animation.value.clamp(0.0, 1.0);
        return Transform.translate(
          offset: Offset.lerp(widget.offset, Offset.zero, value)!,
          child: Transform.scale(
            scale: 0.97 + 0.03 * value,
            child: Opacity(
              opacity: value,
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
    this.itemDelay = AppMotion.stagger,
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
    this.itemDelay = AppMotion.stagger,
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
