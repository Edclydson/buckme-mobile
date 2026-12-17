import 'package:material_ui/material_ui.dart';

const bmBackground = Color(0xffefecf6);
const bmSurface = Color(0xfffaf9fd);
const bmSurfaceSoft = Color(0xffefedf8);
const bmPurple = Color(0xff5b32d6);
const bmPurpleBright = Color(0xffa33be8);
const bmPurpleSoft = Color(0xffede7fc);
const bmInk = Color(0xff1e1a2e);
const bmMuted = Color(0xff6c6680);
const bmBorder = Color(0xffdcd8ea);
const bmLine = Color(0xff362f4d);
const bmSuccess = Color(0xff168456);
const bmDanger = Color(0xffb82448);

const bmGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [bmPurple, bmPurpleBright],
);

ThemeData buckMeTheme() {
  OutlineInputBorder inputBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(13),
    borderSide: BorderSide(color: color, width: 1.5),
  );

  return ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: bmPurple).copyWith(
      primary: bmPurple,
      error: bmDanger,
      surface: bmSurface,
      onSurface: bmInk,
    ),
    scaffoldBackgroundColor: bmBackground,
    dividerColor: bmBorder,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: bmBackground,
      enabledBorder: inputBorder(const Color(0xffc2bcd6)),
      disabledBorder: inputBorder(bmBorder),
      focusedBorder: inputBorder(bmPurple),
      errorBorder: inputBorder(bmDanger),
      focusedErrorBorder: inputBorder(bmDanger),
      labelStyle: const TextStyle(color: bmMuted),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: bmSurface,
      surfaceTintColor: Colors.transparent,
      foregroundColor: bmInk,
      shape: Border(bottom: BorderSide(color: bmBorder)),
    ),
  );
}

class BuckMeCard extends StatelessWidget {
  const BuckMeCard({
    super.key,
    required this.child,
    this.soft = false,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final bool soft;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: bmSurface,
      borderRadius: BorderRadius.circular(18),
      border: soft ? Border.all(color: bmBorder, width: 1) : null,
      boxShadow: const [
        BoxShadow(
          color: Color(0x0d2b1d52),
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

class BuckMeWordmark extends StatelessWidget {
  const BuckMeWordmark({
    super.key,
    this.height = 36,
    this.white = false,
    this.color,
  });

  static const asset = AssetImage('assets/brand/wordmark.png');

  final double height;
  final bool white;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? (white ? Colors.white : null);
    return Image(
      image: asset,
      height: height,
      fit: BoxFit.contain,
      color: tint,
      semanticLabel: 'BuckMe',
      errorBuilder: (_, _, _) => Text(
        'buckme',
        style: TextStyle(
          color: tint ?? bmPurple,
          fontWeight: FontWeight.w800,
          fontSize: height * .75,
        ),
      ),
    );
  }
}

class BuckMeGlyph extends StatelessWidget {
  const BuckMeGlyph({super.key, this.size = 30, this.color});

  static const asset = AssetImage('assets/brand/glyph.png');

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Image(
    image: asset,
    width: size,
    height: size,
    color: color,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => SizedBox.square(
      dimension: size,
      child: Center(
        child: Text(
          'b',
          style: TextStyle(
            color: color ?? bmPurple,
            fontWeight: FontWeight.w800,
            fontSize: size * .65,
          ),
        ),
      ),
    ),
  );
}
