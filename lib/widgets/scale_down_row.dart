import 'package:flutter/widgets.dart';

/// يسكّل محتوى الصف كان النص كبير برشا، بدل ما يطير خارج الشاشة.
class ScaleDownRow extends StatelessWidget {
  const ScaleDownRow({
    super.key,
    required this.children,
    this.alignment = AlignmentDirectional.centerStart,
  });

  final List<Widget> children;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: children,
      ),
    );
  }
}
