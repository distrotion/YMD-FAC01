import 'package:flutter/material.dart';

/// The Yamato Denki logo on a badge of the image's own background grey, so the picture has
/// no visible edge.
class ComBrandLogo extends StatelessWidget {
  const ComBrandLogo({Key? key, this.height = 40}) : super(key: key);
  final double height;

  /// Background colour baked into assets/images/logo_tpk.png.
  static const Color _imageBackground = Color(0xFFF1F1F1);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: EdgeInsets.symmetric(horizontal: height * 0.18, vertical: height * 0.08),
      decoration: BoxDecoration(
        color: _imageBackground,
        borderRadius: BorderRadius.circular(height * 0.18),
      ),
      child: Image.asset('assets/images/logo_tpk.png', fit: BoxFit.contain),
    );
  }
}
