import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'buckme_api.dart';
import 'buckme_celebration.dart';
import 'buckme_confirmation.dart';
import 'buckme_format.dart';
import 'buckme_mascot.dart';
import 'buckme_sound.dart';
import 'buckme_style.dart';

enum SavingsView { overview, amount, settings }

class BuckMeSavingsTab extends StatefulWidget {
  const BuckMeSavingsTab({
    super.key,
    required this.api,
    required this.token,
    required this.account,
    required this.initialView,
    required this.onAccountUpdated,
    required this.onOpenLedger,
  });

  final BuckMeApi api;
  final String token;
  final Json account;
  final SavingsView initialView;
  final Future<Json?> Function() onAccountUpdated;
  final VoidCallback onOpenLedger;

  @override
  State<BuckMeSavingsTab> createState() => _BuckMeSavingsTabState();
}

class _BuckMeSavingsTabState extends State<BuckMeSavingsTab> {
  late Json _account = widget.account;
  late SavingsView _view = widget.initialView;
  final _amountCtrl = TextEditingController();
  final _withdrawCtrl = TextEditingController();

  bool _loading = false;
  bool _confirming = false;
  Timer? _storyTimer;
  String? _storyTier;

  static const _tierOrder = ['STARTER', 'HUSTLER', 'VICE_VIP', 'PREMIUM_BLACK'];
  static const _tiers = [
    (
      code: 'STARTER',
      name: 'Um Buckado Pobre',
      cap: r'$15.000',
      req: 0,
      reqLabel: r'$0',
    ),
    (
      code: 'HUSTLER',
      name: 'No Buck do Rolê',
      cap: r'$100.000',
      req: 10000,
      reqLabel: r'$10.000',
    ),
    (
      code: 'VICE_VIP',
      name: 'Vice VIP',
      cap: r'$500.000',
      req: 50000,
      reqLabel: r'$50.000',
    ),
    (
      code: 'PREMIUM_BLACK',
      name: 'BuckMe Black',
      cap: r'$2.000.000',
      req: 250000,
      reqLabel: r'$250.000',
    ),
  ];

  static const _stepSize = 100;

  @override
  void initState() {
    super.initState();
    _initDefaultAmount();
  }

  @override
  void didUpdateWidget(BuckMeSavingsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialView != widget.initialView) {
      _stopStory();
      setState(() => _view = widget.initialView);
      if (widget.initialView == SavingsView.amount) {
        _initDefaultAmount();
      }
    }
  }

  @override
  void dispose() {
    _stopStory();
    _amountCtrl.dispose();
    _withdrawCtrl.dispose();
    super.dispose();
  }

  double get _checking =>
      (_account['checkingBalance'] as num?)?.toDouble() ?? 0;
  double get _savings => (_account['savingsBalance'] as num?)?.toDouble() ?? 0;
  double? get _nextGoal =>
      (_account['nextTierRequiredSavings'] as num?)?.toDouble();
  bool get _locked => _account['savingsLocked'] == true;
  double get _enteredAmount =>
      double.tryParse(_amountCtrl.text.replaceAll(',', '.')) ?? 0;

  int get _maxAmount => _checking.floor().clamp(0, 1 << 30);
  int get _minAmount => _maxAmount < _stepSize ? _maxAmount : _stepSize;

  void _initDefaultAmount() {
    _amountCtrl.text = _minAmount.toString();
  }

  void _stepAmount(int delta) {
    final minVal = _minAmount;
    final maxVal = _maxAmount;
    final current = _enteredAmount.floor();
    final next = (current + delta * _stepSize).clamp(minVal, maxVal);
    if (next == current) return;
    BuckMeSound.step.play();
    setState(() {
      _amountCtrl.text = next.toString();
    });
  }

  String get _stepLabel {
    final cur = _enteredAmount.floor();
    if (_maxAmount <= 0) return r'$0';
    if (cur <= _minAmount) return 'Mínimo';
    if (cur >= _maxAmount) return 'Máximo';
    return r'± $100';
  }

  void _toggleStory() {
    if (_storyTimer != null) {
      _stopStory();
      BuckMeSound.tap.play();
      setState(() {});
      return;
    }
    var idx = 0;
    BuckMeSound.step.play();
    setState(() => _storyTier = _tierOrder[idx]);
    _storyTimer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      idx++;
      if (idx >= _tierOrder.length) {
        _stopStory();
        if (mounted) setState(() {});
        return;
      }
      if (!mounted) return;
      BuckMeSound.fromCue(
        idx == _tierOrder.length - 1 ? 'buck_yourself' : 'step',
      ).play();
      setState(() => _storyTier = _tierOrder[idx]);
    });
  }

  void _stopStory() {
    _storyTimer?.cancel();
    _storyTimer = null;
    _storyTier = null;
  }

  Future<void> _buckYourself() async {
    if (_loading || _confirming) return;
    final amount = _enteredAmount;
    if (!amount.isFinite || amount < .01 || amount > _checking) return;

    _confirming = true;
    final bool confirmed;
    try {
      confirmed = await confirmBuckMeTransfer(
        context,
        title: 'Confirmar Buck Yourself',
        recipient: 'Poupança Familiar',
        amount: amount,
        message: _locked
            ? 'Sua poupança está trancada. Para sacar esse valor depois, você precisará destrancá-la.'
            : 'Este valor vai sair da sua conta corrente e entrar na Poupança Familiar.',
      );
    } finally {
      _confirming = false;
    }
    if (!mounted || !confirmed) return;
    setState(() => _loading = true);
    try {
      final res = await widget.api.buckYourself(widget.token, amount);
      if (!mounted) return;
      BuckMeSound.fromCue(
        res['sfxCue'] as String?,
        fallback: BuckMeSound.buckYourself,
      ).play();
      final updated = await widget.onAccountUpdated();
      if (mounted && updated != null) setState(() => _account = updated);
      if (!mounted) return;
      setState(() => _view = SavingsView.overview);
      await showBuckMeTransferSuccess(
        context,
        subtitle: res['tierUpgraded'] == true
            ? 'Novo nível desbloqueado!'
            : 'Dinheiro transferido!',
        amount: amount,
      );
    } catch (err) {
      if (!mounted) return;
      BuckMeSound.error.play();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(connectionMessage(err)),
          backgroundColor: bmDanger,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleLock(bool locked) async {
    BuckMeSound.tap.play();
    try {
      await widget.api.updateSavingsLock(widget.token, locked);
      final updated = await widget.onAccountUpdated();
      if (mounted && updated != null) setState(() => _account = updated);
    } catch (err) {
      if (!mounted) return;
      BuckMeSound.error.play();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(connectionMessage(err))));
    }
  }

  Future<void> _withdraw() async {
    final amount =
        double.tryParse(_withdrawCtrl.text.replaceAll(',', '.')) ?? 0;
    if (amount <= 0) return;
    setState(() => _loading = true);
    try {
      await widget.api.withdrawSavings(widget.token, amount);
      if (!mounted) return;
      BuckMeSound.deposit.play();
      _withdrawCtrl.clear();
      final updated = await widget.onAccountUpdated();
      if (mounted && updated != null) setState(() => _account = updated);
      if (!mounted) return;
      await showBuckMeTransferSuccess(
        context,
        subtitle: 'Saque da Poupança família concluído!',
        amount: amount,
      );
    } catch (err) {
      if (!mounted) return;
      BuckMeSound.error.play();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(connectionMessage(err)),
          backgroundColor: bmDanger,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _handleBack() {
    _stopStory();
    BuckMeSound.tap.play();
    if (_view != SavingsView.overview) {
      setState(() => _view = SavingsView.overview);
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (_view) {
      SavingsView.overview => 'Poupança família',
      SavingsView.amount => 'Valor',
      SavingsView.settings => 'Cofre & Metas',
    };
    final body = switch (_view) {
      SavingsView.overview => _buildOverview(),
      SavingsView.amount => _buildAmount(),
      SavingsView.settings => _buildSettings(),
    };
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        backgroundColor: const Color(0xfff5f3fa),
        foregroundColor: const Color(0xff4824c2),
        centerTitle: true,
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xff4824c2),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 28),
          tooltip: 'Voltar',
          onPressed: _handleBack,
        ),
        actions: [
          if (_view != SavingsView.settings)
            IconButton(
              onPressed: () {
                _stopStory();
                BuckMeSound.tap.play();
                setState(() => _view = SavingsView.settings);
              },
              icon: const Icon(Icons.settings_outlined, color: bmPurple),
              tooltip: 'Cofre e metas',
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: body,
        ),
      ),
    );
  }

  Widget _buildOverview() {
    final displayedTier =
        _storyTier ?? (_account['tier'] as String? ?? 'STARTER');
    final (image, bg) = mascotStyleForTier(displayedTier);
    final goal = _nextGoal;
    final rem = goal == null ? 0.0 : (goal - _savings).clamp(0.0, goal);
    final progress = goal == null || goal <= 0
        ? 1.0
        : (_savings / goal).clamp(0.0, 1.0);

    return ColoredBox(
      color: bg,
      child: Column(
        children: [
          // Mascot stage + story preview pill
          Stack(
            children: [
              BuckMeMascot(
                key: ValueKey('sav-$displayedTier'),
                tier: displayedTier,
                image: image,
                background: bg,
              ),
              Positioned(
                right: 12,
                bottom: 8,
                child: FilledButton.tonal(
                  onPressed: _toggleStory,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xb022183e),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    _storyTimer != null ? '■ Parar' : '▶ Ver evolução',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          // Self-contained rounded progress card with breathing room above the bottom action sheet
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
                decoration: BoxDecoration(
                  color: const Color(0xfff7f6fb),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12281a56),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatMoney(_savings),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: bmPurple,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(0xff7d5ad4),
                          width: 1.4,
                        ),
                      ),
                      child: Text(
                        satiricalRankForTier(displayedTier),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xff3d335c),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _tiers.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          _LockBadge(
                            unlocked: i == 0
                                ? _savings >= 5000
                                : _savings >= _tiers[i].req,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    FractionallySizedBox(
                      widthFactor: 0.78,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          backgroundColor: const Color(0xffded9ec),
                          color: bmPurple,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      rem > 0
                          ? '${formatMoney(rem)} para a próxima meta'
                          : 'Meta máxima atingida · BuckMe Black',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: bmMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Bottom action sheet rising from bottom edge
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            decoration: const BoxDecoration(
              color: Color(0xfff8f7fc),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x16281a56),
                  blurRadius: 18,
                  offset: Offset(0, -6),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xffd6d1e3),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      _stopStory();
                      BuckMeSound.tap.play();
                      _initDefaultAmount();
                      setState(() => _view = SavingsView.amount);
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
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          gradient: const LinearGradient(
                            colors: [Color(0xff592cd4), Color(0xff6f35e6)],
                          ),
                        ),
                        child: const Text(
                          'Transferência',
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
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () {
                      _stopStory();
                      BuckMeSound.tap.play();
                      widget.onOpenLedger();
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: bmInk,
                      side: const BorderSide(color: Color(0xffdbd6e8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text(
                      'Ver transações',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmount() {
    final projectedChecking = _checking - _enteredAmount;
    final projectedSavings =
        _savings + (_enteredAmount > 0 ? _enteredAmount : 0);
    final goal = _nextGoal;
    final currentPct = goal == null || goal <= 0
        ? 1.0
        : (_savings / goal).clamp(0.0, 1.0);
    final totalPct = goal == null || goal <= 0
        ? 1.0
        : (projectedSavings / goal).clamp(0.0, 1.0);
    final goalReached = goal == null || projectedSavings >= goal;

    return ColoredBox(
      color: const Color(0xffe2dcf0),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                // Amount card + stepper
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
                  decoration: BoxDecoration(
                    color: const Color(0xfff8f7fc),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              const Text(
                                r'$',
                                style: TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xff4b25c8),
                                ),
                              ),
                              const SizedBox(width: 2),
                              IntrinsicWidth(
                                child: TextField(
                                  controller: _amountCtrl,
                                  textAlign: TextAlign.left,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  onChanged: (_) => setState(() {}),
                                  style: const TextStyle(
                                    fontSize: 38,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xff4b25c8),
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xffe4dff0)),
                      Row(
                        children: [
                          IconButton(
                            onPressed: _enteredAmount.floor() > _minAmount
                                ? () => _stepAmount(-1)
                                : null,
                            tooltip: r'Diminuir $100',
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: Text(
                              _stepLabel,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: bmMuted,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _enteredAmount.floor() < _maxAmount
                                ? () => _stepAmount(1)
                                : null,
                            tooltip: r'Aumentar $100',
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Live preview card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xfff8f7fc),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Builder(
                            builder: (_) {
                              final cardTheme = checkingCardThemeFor(
                                _account['tier'],
                                _account['checkingLimit'],
                              );
                              return Container(
                                width: 44,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(7),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: cardTheme.gradient,
                                  ),
                                  border: cardTheme.border != null
                                      ? Border.all(color: cardTheme.border!)
                                      : null,
                                ),
                                child: Text(
                                  'b',
                                  style: TextStyle(
                                    color: cardTheme.foreground,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Conta corrente',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xff3a344f),
                                ),
                              ),
                              Text(
                                formatMoney(projectedChecking),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: projectedChecking < 0
                                      ? bmDanger
                                      : bmInk,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Divider(
                                height: 1,
                                color: Color(0xffe1dce9),
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: bmMuted,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(color: bmPurple, width: 1.5),
                            ),
                            child: const Icon(
                              Icons.savings_outlined,
                              color: bmPurple,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Poupança família',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xff3a344f),
                                ),
                              ),
                              Text(
                                formatMoney(projectedSavings),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: bmInk,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          SizedBox(
                            width: 44,
                            child: Center(
                              child: CircleAvatar(
                                radius: 10,
                                backgroundColor: goalReached
                                    ? bmPurple
                                    : const Color(0xffdcd6ee),
                                foregroundColor: Colors.white,
                                child: const Icon(Icons.check, size: 13),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            goal == null
                                ? 'Meta máxima · BuckMe Black'
                                : 'Meta ${formatCompactMoney(goal)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: bmPurple,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Dual-tone progress bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: SizedBox(
                          height: 7,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final w = constraints.maxWidth;
                              return Stack(
                                children: [
                                  Container(color: const Color(0xffe2dcef)),
                                  Container(
                                    width: w * totalPct,
                                    color: const Color(0xff9f7ff0),
                                  ),
                                  Container(
                                    width: w * currentPct,
                                    color: bmPurple,
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Action sheet
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            decoration: const BoxDecoration(
              color: Color(0xfff8f7fc),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 56,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xffd2cce0),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap:
                      (_loading || _enteredAmount <= 0 || projectedChecking < 0)
                      ? null
                      : _buckYourself,
                  child: Opacity(
                    opacity:
                        (_loading ||
                            _enteredAmount <= 0 ||
                            projectedChecking < 0)
                        ? 0.45
                        : 1,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: const Color(0xff4b25c8),
                          width: 2,
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          color: const Color(0xff4b25c8),
                        ),
                        child: Text(
                          _loading ? 'Transferindo...' : 'Buck Yourself',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    BuckMeSound.tap.play();
                    setState(() => _view = SavingsView.overview);
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: bmInk,
                    side: const BorderSide(color: Color(0xffdbd6e8)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettings() {
    final currentTier = _account['tier'] as String? ?? 'STARTER';
    return ColoredBox(
      color: const Color(0xffe2dcf0),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                BuckMeCard(
                  soft: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Trava de Proteção do Cofre',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _locked
                                      ? 'Modo GTA VI: Poupança travada contra gastos impulsivos.'
                                      : 'Destravado: Saque de emergência liberado.',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: bmMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => _toggleLock(!_locked),
                            child: Text(_locked ? 'Destravar' : 'Travar'),
                          ),
                        ],
                      ),
                      if (!_locked) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _withdrawCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Valor para sacar',
                                  prefixText: r'$ ',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: _loading ? null : _withdraw,
                              style: FilledButton.styleFrom(
                                backgroundColor: bmDanger,
                                minimumSize: const Size(84, 52),
                              ),
                              child: const Text('Sacar'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                BuckMeCard(
                  soft: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Metas da Poupança Família',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      for (final t in _tiers) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: currentTier == t.code
                                ? bmPurpleSoft
                                : bmBackground,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: currentTier == t.code
                                  ? bmPurple
                                  : bmBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      'Limite ${t.cap} · Meta ${t.reqLabel}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: bmMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                currentTier == t.code
                                    ? 'ATIVO'
                                    : (_savings >= t.req ? '✓' : '🔒'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: bmPurple,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LockBadge extends StatelessWidget {
  const _LockBadge({required this.unlocked});

  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: unlocked ? bmPurple : Colors.white,
        border: Border.all(
          color: unlocked ? bmPurple : const Color(0xff9672e0),
          width: 1.5,
        ),
      ),
      child: Icon(
        unlocked ? Icons.check_rounded : Icons.lock_outline_rounded,
        size: 16,
        color: unlocked ? Colors.white : const Color(0xff7c4fd6),
      ),
    );
  }
}
