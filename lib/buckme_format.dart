import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final _dollars = NumberFormat.currency(
  locale: 'pt_BR',
  symbol: r'$',
  decimalDigits: 0,
  customPattern: '¤#,##0',
);
final _dollarsWithCents = NumberFormat.currency(
  locale: 'pt_BR',
  symbol: r'$',
  decimalDigits: 2,
  customPattern: '¤#,##0.00',
);

String formatMoney(Object? amount, {bool cents = false}) =>
    amount is num ? (cents ? _dollarsWithCents : _dollars).format(amount) : '—';

String formatCompactMoney(Object? amount) {
  if (amount is! num) return '—';
  if (amount >= 1000000) return '\$${(amount / 1000000).round()}M';
  if (amount >= 1000) return '\$${(amount / 1000).round()}K';
  return '\$${amount.round()}';
}

(String image, Color background) mascotStyleForTier(Object? tier) =>
    switch (tier) {
      'HUSTLER' => ('hustler.jpg', const Color(0xffeae4f2)),
      'VICE_VIP' => ('vice_vip.jpg', const Color(0xffe7decf)),
      'PREMIUM_BLACK' => ('premium_black.jpg', const Color(0xffece4cd)),
      _ => ('starter_cutout.png', const Color(0xffc4beb7)),
    };

String satiricalRankForTier(Object? tier) => switch (tier) {
  'PREMIUM_BLACK' => 'BuckMe Black',
  'VICE_VIP' => 'Vice VIP',
  'HUSTLER' => 'No Buck do Rolê',
  _ => 'Um Buckado Pobre',
};

class CheckingCardTheme {
  const CheckingCardTheme({
    required this.gradient,
    required this.foreground,
    required this.watermark,
    required this.pillBackground,
    required this.pillBorder,
    required this.shadow,
    required this.border,
    this.sheen,
    this.watermarkHighlight,
    this.premium = false,
  });

  final List<Color> gradient;
  final Color foreground;
  final Color watermark;
  final Color pillBackground;
  final Color pillBorder;
  final Color shadow;
  final Color? border;
  final Color? sheen;
  final Color? watermarkHighlight;
  final bool premium;
}

/// Maps the Checking Account card color to the GTA VI tier / checking limit:
/// - Up to $15k (STARTER): BuckMe purple-magenta
/// - Up to $100k (HUSTLER): Brushed metallic silver
/// - Up to $500k (VICE_VIP): Brushed metallic gold
/// - Up to $2M (PREMIUM_BLACK): Matte black with PREMIUM tag
CheckingCardTheme checkingCardThemeFor(Object? tier, Object? checkingLimit) {
  final limit = checkingLimit is num ? checkingLimit.toDouble() : null;
  final resolved = switch (tier) {
    'PREMIUM_BLACK' => 'PREMIUM_BLACK',
    'VICE_VIP' => 'VICE_VIP',
    'HUSTLER' => 'HUSTLER',
    'STARTER' => 'STARTER',
    _ =>
      limit == null
          ? 'STARTER'
          : limit > 500000
          ? 'PREMIUM_BLACK'
          : limit > 100000
          ? 'VICE_VIP'
          : limit > 15000
          ? 'HUSTLER'
          : 'STARTER',
  };

  return switch (resolved) {
    'PREMIUM_BLACK' => const CheckingCardTheme(
      gradient: [Color(0xff1b1b20), Color(0xff0d0d11), Color(0xff070709)],
      foreground: Colors.white,
      watermark: Color(0x1fffffff),
      pillBackground: Color(0x14ffffff),
      pillBorder: Color(0x73ffffff),
      shadow: Color(0x66000000),
      border: Color(0x26ffffff),
      sheen: Color(0x30ffffff),
      premium: true,
    ),
    'VICE_VIP' => const CheckingCardTheme(
      gradient: [Color(0xff55380d), Color(0xff77500f), Color(0xff2d1c09)],
      foreground: Colors.white,
      watermark: Color(0x37743908),
      watermarkHighlight: Color(0xd9ffdc80),
      pillBackground: Color(0x24602e00),
      pillBorder: Color(0x77ffe8af),
      shadow: Color(0x52644213),
      border: Color(0x55d7ae65),
      sheen: Color(0x2be6b351),
    ),
    'HUSTLER' => const CheckingCardTheme(
      gradient: [Color(0xffeef2f8), Color(0xffcbd3e1), Color(0xff98a3b7)],
      foreground: Color(0xff1f2536),
      watermark: Color(0x1c1f2536),
      pillBackground: Color(0x3dffffff),
      pillBorder: Color(0x571f2536),
      shadow: Color(0x47525e76),
      border: Color(0x70ffffff),
      sheen: Color(0x52ffffff),
    ),
    _ => const CheckingCardTheme(
      gradient: [Color(0xff542ed6), Color(0xff7436e8), Color(0xffab3ce9)],
      foreground: Colors.white,
      watermark: Color(0x29ffffff),
      pillBackground: Color(0x18ffffff),
      pillBorder: Color(0x70ffffff),
      shadow: Color(0x475b32d6),
      border: null,
    ),
  };
}
