import 'package:flutter/material.dart';

import '../../styles/plating_theme.dart';

/// "Powered by KPE" credit with the KPE mark and the support phone number.
/// [onDark] picks text colours for the dark side menu instead of a light page.
class ComPoweredByKpe extends StatelessWidget {
  const ComPoweredByKpe({Key? key, this.onDark = false, this.markSize = 34}) : super(key: key);
  final bool onDark;
  final double markSize;

  static const String supportPhone = '086-719-6233';

  @override
  Widget build(BuildContext context) {
    final strong = onDark ? Colors.white : PlatingColors.ink;
    final soft = onDark ? Colors.white54 : PlatingColors.inkSoft;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/images/kpe_logo_mark.png',
            width: markSize, height: markSize, filterQuality: FilterQuality.medium),
        const SizedBox(width: 10),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Powered by KPE',
                style: PlatingText.body
                    .copyWith(color: strong, fontSize: 13, fontWeight: FontWeight.w700)),
            Text('Tel. $supportPhone',
                style: PlatingText.body.copyWith(color: soft, fontSize: 12)),
          ],
        ),
      ],
    );
  }
}
