import 'package:sixpos/core/utils/password_policy.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';

class SixoAppAuthMobileScaffold extends StatefulWidget {
  const SixoAppAuthMobileScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.body,
    this.onBack,
    this.backSemanticLabel,
    this.featureLabels = const <String>[],
    this.compactHeader = false,
    this.minimumSurfaceHeight = 0,
  });

  final String title;
  final String subtitle;
  final Widget body;
  final VoidCallback? onBack;
  final String? backSemanticLabel;
  final List<String> featureLabels;
  final bool compactHeader;
  final double minimumSurfaceHeight;

  @override
  State<SixoAppAuthMobileScaffold> createState() =>
      _SixoAppAuthMobileScaffoldState();
}

class _SixoAppAuthMobileScaffoldState extends State<SixoAppAuthMobileScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientController;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final MediaQueryData mediaQuery = MediaQuery.of(context);
    final bool reduceMotion =
        mediaQuery.disableAnimations || mediaQuery.accessibleNavigation;
    if (reduceMotion == _reduceMotion) return;

    _reduceMotion = reduceMotion;
    if (_reduceMotion) {
      _ambientController
        ..stop()
        ..value = 0.38;
    } else if (!_ambientController.isAnimating) {
      _ambientController.repeat();
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: SixMobilePalette.brandNavyDeep,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: SixMobilePalette.brandNavyDeep,
        resizeToAvoidBottomInset: true,
        body: AnimatedBuilder(
          animation: _ambientController,
          builder: (BuildContext context, Widget? child) {
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -0.58),
                      radius: 1.18,
                      colors: <Color>[
                        SixMobilePalette.brandNavyBright,
                        SixMobilePalette.brandNavy,
                        SixMobilePalette.brandNavyDeep,
                      ],
                      stops: <double>[0, 0.50, 1],
                    ),
                  ),
                ),
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _SixoAppAuthBackgroundPainter(
                      progress: _ambientController.value,
                      reduceMotion: _reduceMotion,
                    ),
                  ),
                ),
                child!,
              ],
            );
          },
          child: SafeArea(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final MediaQueryData mediaQuery = MediaQuery.of(context);
                final bool keyboardVisible = mediaQuery.viewInsets.bottom > 0;
                final bool short = constraints.maxHeight < 690;
                final double horizontalPadding = 20;

                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: keyboardVisible ? 0 : constraints.maxHeight,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _SixoAppAuthTopBar(
                          onBack: widget.onBack,
                          backSemanticLabel: widget.backSemanticLabel,
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            widget.compactHeader || short ? 2 : 12,
                            horizontalPadding,
                            widget.compactHeader ? 18 : 26,
                          ),
                          child: _SixoAppAuthHero(
                            title: widget.title,
                            subtitle: widget.subtitle,
                            compact: widget.compactHeader || short,
                            featureLabels: widget.featureLabels,
                          ),
                        ),
                        SizedBox(height: keyboardVisible || short ? 10 : 24),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: widget.minimumSurfaceHeight,
                          ),
                          child: _SixoAppAuthSurface(child: widget.body),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SixoAppAuthTopBar extends StatelessWidget {
  const _SixoAppAuthTopBar({
    required this.onBack,
    required this.backSemanticLabel,
  });

  final VoidCallback? onBack;
  final String? backSemanticLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: onBack == null ? 24 : 52,
      child:
          onBack == null
              ? const SizedBox.shrink()
              : Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: IconButton(
                    tooltip: backSemanticLabel,
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    color: SixMobilePalette.onPrimary,
                    iconSize: 20,
                    style: IconButton.styleFrom(
                      backgroundColor: SixMobilePalette.onPrimary.withValues(
                        alpha: 0.08,
                      ),
                      side: BorderSide(
                        color: SixMobilePalette.onPrimary.withValues(
                          alpha: 0.12,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
    );
  }
}

class _SixoAppAuthHero extends StatelessWidget {
  const _SixoAppAuthHero({
    required this.title,
    required this.subtitle,
    required this.compact,
    required this.featureLabels,
  });

  final String title;
  final String subtitle;
  final bool compact;
  final List<String> featureLabels;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        SixoAppAuthLogo(compact: compact),
        SizedBox(height: compact ? 18 : 26),
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: SixMobilePalette.onPrimary,
            fontSize: compact ? 26 : 32,
            height: 1.08,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Text(
            subtitle,
            maxLines: compact ? 2 : 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: SixMobilePalette.brandSupportingText,
              fontSize: 14,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (featureLabels.isNotEmpty) ...<Widget>[
          SizedBox(height: compact ? 16 : 22),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: featureLabels
                .map((String label) => _SixoAppAuthFeaturePill(label: label))
                .toList(growable: false),
          ),
        ],
      ],
    );
  }
}

class SixoAppAuthLogo extends StatefulWidget {
  const SixoAppAuthLogo({
    super.key,
    this.compact = true,
    this.textColor = SixMobilePalette.onPrimary,
  });

  final bool compact;
  final Color textColor;

  @override
  State<SixoAppAuthLogo> createState() => _SixoAppAuthLogoState();
}

class _SixoAppAuthLogoState extends State<SixoAppAuthLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final media = MediaQuery.of(context);
    _reduceMotion = media.disableAnimations || media.accessibleNavigation;
    if (_reduceMotion) {
      _animation.stop();
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Semantics(
          image: true,
          label: 'SixoApp',
          child: AnimatedBuilder(
            animation: _animation,
            builder: (BuildContext context, Widget? child) {
              final double progress = _animation.value;
              return Transform.scale(
                scale:
                    _reduceMotion
                        ? 1
                        : 1 + math.sin(progress * math.pi * 2) * 0.008,
                child: _SixoAppAuthSymbol(
                  size: widget.compact ? 72 : 108,
                  progress: progress,
                  reduceMotion: _reduceMotion,
                ),
              );
            },
          ),
        ),
        SizedBox(height: widget.compact ? 8 : 12),
        Text(
          'SixoApp',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: widget.textColor,
            fontSize: 22,
            height: 1,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
      ],
    );
  }
}

class _SixoAppAuthSymbol extends StatelessWidget {
  const _SixoAppAuthSymbol({
    required this.size,
    required this.progress,
    required this.reduceMotion,
  });

  final double size;
  final double progress;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: <Color>[
                  SixMobilePalette.brandCyan.withValues(alpha: 0.20),
                  Colors.transparent,
                ],
                stops: const <double>[0, 0.74],
              ),
            ),
          ),
          Image.asset(
            'assets/images/sixoapp_splash_symbol.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
          if (!reduceMotion)
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (Rect bounds) {
                final double center = -1.45 + progress * 2.9;
                return LinearGradient(
                  begin: Alignment(center - 0.45, -1),
                  end: Alignment(center + 0.45, 1),
                  colors: const <Color>[
                    Colors.transparent,
                    Color(0xD9FFFFFF),
                    Colors.transparent,
                  ],
                  stops: const <double>[0.36, 0.5, 0.64],
                ).createShader(bounds);
              },
              child: Image.asset(
                'assets/images/sixoapp_splash_symbol.png',
                fit: BoxFit.contain,
              ),
            ),
        ],
      ),
    );
  }
}

class _SixoAppAuthFeaturePill extends StatelessWidget {
  const _SixoAppAuthFeaturePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: SixMobilePalette.onPrimary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: SixMobilePalette.brandCyan.withValues(alpha: 0.22),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: SixMobilePalette.brandSupportingText,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SixoAppAuthSurface extends StatelessWidget {
  const _SixoAppAuthSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(
          top: BorderSide(
            color: SixMobilePalette.brandCyan.withValues(alpha: 0.16),
          ),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 34,
            offset: const Offset(0, -12),
          ),
        ],
      ),
      child: child,
    );
  }
}

class SixoAppAuthField extends StatelessWidget {
  const SixoAppAuthField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.suffix,
    this.obscure = false,
    this.newPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.autofillHints,
    this.enableSuggestions = true,
    this.autocorrect = true,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final Widget? suffix;
  final bool obscure;
  final bool newPassword;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final bool enableSuggestions;
  final bool autocorrect;

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    final field = TextField(
      inputFormatters: newPassword ? [newPasswordFormatter(context)] : [LimiteEntrada(keyboardType == TextInputType.emailAddress ? LimiteEntrada.email : LimiteEntrada.senha)],
      controller: controller,
      focusNode: focusNode,
      obscureText: obscure,
      keyboardType: newPassword ? TextInputType.number : keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      autofillHints: autofillHints,
      enableSuggestions: enableSuggestions,
      autocorrect: autocorrect,
      cursorColor: SixMobilePalette.brandBlue,
      style: TextStyle(
        color: colors.titleText,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: colors.mutedText, size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: colors.softSurface,
        labelStyle: TextStyle(
          color: colors.mutedText,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: const TextStyle(
          color: SixMobilePalette.brandBlue,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: TextStyle(color: colors.mutedText, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: SixMobilePalette.brandBlue,
            width: 1.5,
          ),
        ),
      ),
    );
    return newPassword ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [field, PasswordPolicyHint(controller: controller)]) : field;
  }
}

class SixoAppAuthPrimaryButton extends StatelessWidget {
  const SixoAppAuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        gradient: const LinearGradient(
          colors: <Color>[
            SixMobilePalette.brandCyan,
            SixMobilePalette.brandBlue,
          ],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: SixMobilePalette.brandBlue.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: SixMobilePalette.onPrimary,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
        child:
            isLoading
                ? const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(
                    color: SixMobilePalette.onPrimary,
                    strokeWidth: 2.4,
                  ),
                )
                : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (icon != null) ...<Widget>[
                      Icon(icon, size: 19),
                      const SizedBox(width: 9),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
      ),
    );
  }
}

class SixoAppAuthSecondaryButton extends StatelessWidget {
  const SixoAppAuthSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: colors.softSurface,
          foregroundColor: colors.titleText,
          side: BorderSide(color: colors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (leading != null) ...<Widget>[
              leading!,
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SixoAppAuthDivider extends StatelessWidget {
  const SixoAppAuthDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Row(
      children: <Widget>[
        Expanded(child: Divider(color: colors.border)),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.mutedText,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Expanded(child: Divider(color: colors.border)),
      ],
    );
  }
}

class _SixoAppAuthBackgroundPainter extends CustomPainter {
  const _SixoAppAuthBackgroundPainter({
    required this.progress,
    required this.reduceMotion,
  });

  final double progress;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final double phase = reduceMotion ? 0.38 : progress;
    final Paint arcPaint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = SixMobilePalette.brandBlue.withValues(alpha: 0.13);

    final Path upperArc =
        Path()
          ..moveTo(-size.width * 0.18, size.height * 0.28)
          ..quadraticBezierTo(
            size.width * 0.42,
            -size.height * 0.12,
            size.width * 1.12,
            size.height * 0.18,
          );
    canvas.drawPath(upperArc, arcPaint);

    for (int index = 0; index < 4; index++) {
      final double y = size.height * (0.52 + index * 0.035);
      final double amplitude = size.height * (0.020 + index * 0.004);
      final double drift = math.sin((phase + index * 0.17) * math.pi * 2) * 7;
      final Path wave =
          Path()
            ..moveTo(-size.width * 0.10, y + drift)
            ..cubicTo(
              size.width * 0.18,
              y - amplitude,
              size.width * 0.34,
              y + amplitude,
              size.width * 0.53,
              y,
            )
            ..cubicTo(
              size.width * 0.72,
              y - amplitude,
              size.width * 0.84,
              y + amplitude,
              size.width * 1.10,
              y - amplitude * 0.35,
            );
      canvas.drawPath(
        wave,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = index == 0 ? 1.1 : 0.7
          ..color = SixMobilePalette.brandCyan.withValues(
            alpha: index == 0 ? 0.22 : 0.09,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SixoAppAuthBackgroundPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.reduceMotion != reduceMotion;
  }
}

class SixoAppAuthSurface extends StatelessWidget {
  const SixoAppAuthSurface({super.key, required this.body, this.onBack});

  final Widget body;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = context.sixMobileColors;
    final background = dark ? SixMobilePalette.brandNavyDeep : colors.background;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: background,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: background,
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topRight,
              radius: 1.2,
              colors: [dark ? SixMobilePalette.brandNavyBright : colors.softAccentSurface, background],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                if (onBack != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 12),
                      child: BackButton(onPressed: onBack),
                    ),
                  ),
                Expanded(
                  child: Align(
                    alignment: onBack == null
                        ? Alignment.center
                        : const Alignment(0, -0.18),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: body,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SixoAppGoogleGlyph extends StatelessWidget {
  const SixoAppGoogleGlyph({super.key});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
        <path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>
        <path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>
        <path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.28-3.14.76-4.59l-7.98-6.19A23.86 23.86 0 0 0 0 24c0 3.87.93 7.52 2.56 10.78l7.97-6.19z"/>
        <path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.91-5.8l-7.73-6c-2.15 1.45-4.92 2.3-8.18 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>
      </svg>''',
      width: 20,
      height: 20,
      excludeFromSemantics: true,
    );
  }
}

