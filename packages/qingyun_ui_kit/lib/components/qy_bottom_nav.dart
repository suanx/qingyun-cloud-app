import 'package:flutter/material.dart';

import '../theme/qy_tokens.dart';
import 'qy_line_icon.dart';
import 'qy_page_transitions.dart';

/// 悬浮白色胶囊底栏：首页 / 文件 / 中间加号 / 传输 / 我的。
/// 中心加号为独立上传操作，不占 Tab 索引。
class QyBottomNav extends StatelessWidget {
  const QyBottomNav({
    super.key,
    required this.currentIndex,
    required this.onChanged,
    this.onAdd,
  });

  final int currentIndex;
  final ValueChanged<int> onChanged;
  final VoidCallback? onAdd;

  static const List<String> _labels = <String>['首页', '文件', '传输', '我的'];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.all(Radius.circular(33)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 24,
                  offset: Offset(0, 6)),
            ],
          ),
          child: SizedBox(
            height: 66,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: <Widget>[
                  Expanded(
                      child: _Tab(
                          index: 0,
                          label: _labels[0],
                          active: currentIndex == 0,
                          onTap: () => onChanged(0))),
                  Expanded(
                      child: _Tab(
                          index: 1,
                          label: _labels[1],
                          active: currentIndex == 1,
                          onTap: () => onChanged(1))),
                  SizedBox(
                    width: 70,
                    height: 66,
                    child: Center(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onAdd,
                        child: const SizedBox(
                          width: 62,
                          height: 44,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius:
                                  BorderRadius.all(Radius.circular(22)),
                            ),
                            child:
                                Icon(Icons.add, size: 28, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                      child: _Tab(
                          index: 2,
                          label: _labels[2],
                          active: currentIndex == 2,
                          onTap: () => onChanged(2))),
                  Expanded(
                      child: _Tab(
                          index: 3,
                          label: _labels[3],
                          active: currentIndex == 3,
                          onTap: () => onChanged(3))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab(
      {required this.index,
      required this.label,
      required this.active,
      required this.onTap});

  final int index;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 66,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AnimatedScale(
              scale: active ? 1.04 : 1,
              duration: QyTokens.shortMotion,
              curve: qyProtoCurve,
              child: _NavIcon(index: index, active: active),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({required this.index, required this.active});

  final int index;
  final bool active;

  static const List<QyLineIconKind> _kinds = <QyLineIconKind>[
    QyLineIconKind.home,
    QyLineIconKind.cloud,
    QyLineIconKind.transfer,
    QyLineIconKind.smile,
  ];

  @override
  Widget build(BuildContext context) {
    return QyLineIcon(
      kind: _kinds[index],
      size: 27,
      color: const Color(0xFF1A1A1A),
      filled: active,
    );
  }
}
