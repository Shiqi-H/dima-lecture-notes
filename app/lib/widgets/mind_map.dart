import 'package:material_ui/material_ui.dart';

import '../models/outline.dart';

// 一次只展开一个章节，不然手机上字太小
// 点要点会关掉页面，并把句子编号 (index) 传回去
class MindMapScreen extends StatefulWidget {
  const MindMapScreen({super.key, required this.outline});
  final Outline outline;

  @override
  State<MindMapScreen> createState() => _MindMapScreenState();
}

class _MindMapScreenState extends State<MindMapScreen> {
  OutlineSection? open;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final outline = widget.outline;
    return Scaffold(
      appBar: AppBar(title: const Text('Mind map')),
      body: SafeArea(
        child: InteractiveViewer(
          maxScale: 6,
          child: SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _Branch(
                  node: _Node(
                    outline.title,
                    colors.primary,
                    colors.onPrimary,
                    width: 130,
                  ),
                  children: [
                    for (final section in outline.sections)
                      _Branch(
                        node: _Node(
                          section.title,
                          colors.primaryContainer,
                          colors.onPrimaryContainer,
                          expanded: section == open,
                          onTap: () => setState(
                            () => open = section == open ? null : section,
                          ),
                        ),
                        children: [
                          if (section == open)
                            for (final point in section.points)
                              _Node(
                                point.text,
                                colors.surfaceContainerHighest,
                                colors.onSurface,
                                width: 240,
                                onTap: () =>
                                    Navigator.pop(context, point.index),
                              ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Node extends StatelessWidget {
  const _Node(
    this.text,
    this.color,
    this.textColor, {
    this.width = 170,
    this.expanded,
    this.onTap,
  });
  final String text;
  final Color color, textColor;
  final double width;
  final bool? expanded;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    expanded: expanded,
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: BoxConstraints(maxWidth: width, minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [Text(text, style: TextStyle(color: textColor))],
          ),
        ),
      ),
    ),
  );
}

// 左边是节点，右边是它的子节点 (children)
class _Branch extends StatelessWidget {
  const _Branch({required this.node, required this.children});
  final Widget node;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.outline;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        node,
        if (children.isNotEmpty)
          Container(width: 16, height: 1.5, color: color),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, child) in children.indexed)
              CustomPaint(
                painter: _Link(color, i == 0, i == children.length - 1),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 5, 0, 5),
                  child: child,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// 画连接线：第一个只画下半段竖线，最后一个只画上半段
class _Link extends CustomPainter {
  const _Link(this.color, this.first, this.last);
  final Color color;
  final bool first, last;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    final middle = size.height / 2;
    canvas
      ..drawLine(
        Offset(0, first ? middle : 0),
        Offset(0, last ? middle : size.height),
        paint,
      )
      ..drawLine(Offset(0, middle), Offset(16, middle), paint);
  }

  @override
  bool shouldRepaint(_Link old) => true;
}
