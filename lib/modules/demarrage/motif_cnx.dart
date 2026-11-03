import 'package:flutter/material.dart';

// Motif de fond « CNX 4.0 » en lettres détourées, sur le démarrage et la présentation.
class MotifCnx extends StatelessWidget {
  const MotifCnx({super.key});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 76,
      height: 1.2,
      fontWeight: FontWeight.w800,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.16),
    );

    return IgnorePointer(
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          maxWidth: double.infinity,
          maxHeight: double.infinity,
          child: Transform.translate(
            offset: const Offset(-40, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var ligne = 0; ligne < 10; ligne++)
                  Padding(
                    padding: EdgeInsets.only(left: ligne.isOdd ? 0 : 90),
                    child: Text('CNX 4.0 CNX 4.0', maxLines: 1, softWrap: false, style: style),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
