import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../theme/colors.dart';

/// Reusable Resemble brand logo matching the Figma design (node 59:51).
class ResembleLogo extends StatelessWidget {
  final double height;
  final bool showWordmark;

  const ResembleLogo({super.key, this.height = 28, this.showWordmark = true});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mark = SvgPicture.asset(
      'assets/images/resemble_r_gradient.svg',
      height: height,
      fit: BoxFit.contain,
      semanticsLabel: 'Resemble Logo',
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (isDark)
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) =>
                context.appPalette.logoGradient.createShader(bounds),
            child: mark,
          )
        else
          mark,
        if (showWordmark) ...[
          SizedBox(width: height * 0.28),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) =>
                context.appPalette.logoGradient.createShader(bounds),
            child: Text(
              'Resemble',
              style: TextStyle(
                fontSize: height * 0.88,
                fontWeight: FontWeight.w700,
                fontFamily: 'Inter',
                color: context.appPalette.textLight,
                letterSpacing: -0.9,
                height: 1.0,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
