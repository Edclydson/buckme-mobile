import 'package:material_ui/material_ui.dart';

import 'buckme_api.dart';
import 'buckme_format.dart';
import 'buckme_sound.dart';
import 'buckme_style.dart';

class BuckMeCheckingScreen extends StatelessWidget {
  const BuckMeCheckingScreen({
    super.key,
    required this.account,
    required this.onPaySomeone,
    required this.onBuckYourself,
    required this.onViewTransactions,
    required this.onOpenAtm,
  });

  final Json account;
  final VoidCallback onPaySomeone;
  final VoidCallback onBuckYourself;
  final VoidCallback onViewTransactions;
  final VoidCallback onOpenAtm;

  @override
  Widget build(BuildContext context) {
    final theme = checkingCardThemeFor(
      account['tier'],
      account['checkingLimit'],
    );
    return Scaffold(
      backgroundColor: const Color(0xffe2dcf0),
      appBar: AppBar(
        toolbarHeight: 48,
        backgroundColor: const Color(0xfff5f3fa),
        foregroundColor: const Color(0xff4824c2),
        centerTitle: true,
        title: const Text(
          'Conta Corrente',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xff4824c2),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 28),
          tooltip: 'Voltar',
          onPressed: () {
            BuckMeSound.tap.play();
            Navigator.of(context).pop();
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: theme.gradient,
                      ),
                      border: theme.border != null
                          ? Border.all(color: theme.border!)
                          : null,
                      boxShadow: [
                        BoxShadow(
                          color: theme.shadow,
                          blurRadius: 26,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        if (theme.sheen != null)
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: const Alignment(-0.55, -0.45),
                                  radius: 0.95,
                                  colors: [
                                    theme.sheen!,
                                    const Color(0x00ffffff),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          top: -10,
                          left: -6,
                          child: BuckMeGlyph(size: 156, color: theme.watermark),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: BuckMeWordmark(
                                  height: 22,
                                  color: theme.foreground,
                                ),
                              ),
                              if (theme.premium)
                                const Padding(
                                  padding: EdgeInsets.only(top: 3),
                                  child: Text(
                                    'PREMIUM',
                                    style: TextStyle(
                                      color: Color(0xb8ffffff),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 3.2,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 14),
                              Text(
                                formatMoney(account['checkingBalance']),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  color: theme.foreground,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.8,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: theme.pillBorder),
                                  color: theme.pillBackground,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.credit_card_outlined,
                                      color: theme.foreground,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Limite ${formatMoney(account['checkingLimit'])}',
                                      style: TextStyle(
                                        color: theme.foreground,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Conta ${account['accountNumber'] ?? ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xff635c7a),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '@${account['buckTag'] ?? ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xff635c7a),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Authentic Bottom Action Sheet matching GTA VI Checking Account
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xfff8f7fc),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x14281a56),
                  blurRadius: 22,
                  offset: Offset(0, -6),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 56,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xffd2cce0),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    // Double-bordered primary CTA
                    GestureDetector(
                      onTap: () {
                        BuckMeSound.tap.play();
                        Navigator.of(context).pop();
                        onPaySomeone();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: const Color(0xff592cd4),
                            width: 2,
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            gradient: const LinearGradient(
                              colors: [Color(0xff592cd4), Color(0xff7035e6)],
                            ),
                          ),
                          child: const Text(
                            'Pagar alguém',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    _SheetActionButton(
                      label: 'Buck Yourself',
                      onTap: () {
                        BuckMeSound.tap.play();
                        Navigator.of(context).pop();
                        onBuckYourself();
                      },
                    ),
                    const SizedBox(height: 9),
                    _SheetActionButton(
                      label: 'Ver transações',
                      onTap: () {
                        BuckMeSound.tap.play();
                        Navigator.of(context).pop();
                        onViewTransactions();
                      },
                    ),
                    const SizedBox(height: 9),
                    _SheetActionButton(
                      label:
                          'Caixa eletrônico · ${formatMoney(account['pocketCash'])} no bolso',
                      subtle: true,
                      onTap: () {
                        BuckMeSound.tap.play();
                        Navigator.of(context).pop();
                        onOpenAtm();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetActionButton extends StatelessWidget {
  const _SheetActionButton({
    required this.label,
    required this.onTap,
    this.subtle = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: subtle ? const Color(0xfff4f2fa) : Colors.white,
        foregroundColor: subtle ? bmMuted : const Color(0xff201b30),
        side: const BorderSide(color: Color(0xffdbd6e8)),
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: subtle ? 13 : 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
