import 'package:flutter/material.dart';

import '../theme.dart';

/// The three small plaques of a friend row (boards 9 and 11).
class MiniPlaques extends StatelessWidget {
  const MiniPlaques(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '${fa(count)} پلاک',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 9,
              height: 11,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: i < count ? K.brass : const Color(0xFF34363B),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(2), bottom: Radius.circular(4)),
              ),
            ),
        ]),
      );
}
