import 'package:material_ui/material_ui.dart';

import 'buckme_api.dart';
import 'buckme_celebration.dart';
import 'buckme_format.dart';
import 'buckme_sound.dart';
import 'buckme_style.dart';

class BuckMeAtmScreen extends StatefulWidget {
  const BuckMeAtmScreen({
    super.key,
    required this.api,
    required this.token,
    required this.account,
    required this.onAccountUpdated,
  });

  final BuckMeApi api;
  final String token;
  final Json account;
  final Future<Json?> Function() onAccountUpdated;

  @override
  State<BuckMeAtmScreen> createState() => _BuckMeAtmScreenState();
}

class _BuckMeAtmScreenState extends State<BuckMeAtmScreen> {
  late Json _account = widget.account;
  final _amountCtrl = TextEditingController();
  bool _isDeposit = true;
  bool _loading = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  double get _pocket => (_account['pocketCash'] as num?)?.toDouble() ?? 0;
  double get _pocketCap =>
      (_account['pocketCashLimit'] as num?)?.toDouble() ?? 20000;
  double get _checking =>
      (_account['checkingBalance'] as num?)?.toDouble() ?? 0;
  double get _checkingCap =>
      (_account['checkingLimit'] as num?)?.toDouble() ?? 15000;

  void _addAmount(double val) {
    BuckMeSound.step.play();
    final cur = double.tryParse(_amountCtrl.text.replaceAll(',', '.')) ?? 0;
    _amountCtrl.text = (cur + val).toStringAsFixed(0);
  }

  void _setMax() {
    BuckMeSound.step.play();
    final maxVal = _isDeposit
        ? (_checkingCap - _checking).clamp(0.0, _pocket)
        : (_pocketCap - _pocket).clamp(0.0, _checking);
    _amountCtrl.text = maxVal.floor().toString();
  }

  Future<void> _execute() async {
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '.')) ?? 0;
    if (amount <= 0) return;
    setState(() => _loading = true);
    try {
      final res = _isDeposit
          ? await widget.api.atmDeposit(widget.token, amount)
          : await widget.api.atmWithdraw(widget.token, amount);
      if (!mounted) return;
      BuckMeSound.fromCue(res['sfxCue'] as String?).play();
      _amountCtrl.clear();
      final updated = await widget.onAccountUpdated();
      if (mounted && updated != null) setState(() => _account = updated);
      if (!mounted) return;
      await showBuckMeTransferSuccess(
        context,
        subtitle: _isDeposit
            ? 'Depósito ATM concluído!'
            : 'Saque ATM concluído!',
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

  Future<void> _claimPayout(double amount) async {
    try {
      await widget.api.claimStreetPayout(widget.token, amount);
      if (!mounted) return;
      BuckMeSound.deposit.play();
      final updated = await widget.onAccountUpdated();
      if (mounted && updated != null) setState(() => _account = updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('+${formatMoney(amount)} adicionado ao bolso!')),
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
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        backgroundColor: const Color(0xfff5f3fa),
        foregroundColor: const Color(0xff4824c2),
        centerTitle: true,
        title: const Text(
          'Leonida ATM',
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: BuckMeCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'NO BOLSO',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: bmMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatMoney(_pocket, cents: true),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Limite ${formatMoney(_pocketCap)}',
                        style: const TextStyle(fontSize: 11, color: bmMuted),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: BuckMeCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CONTA CORRENTE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: bmMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatMoney(_checking, cents: true),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: bmPurple,
                        ),
                      ),
                      Text(
                        'Limite ${formatMoney(_checkingCap)}',
                        style: const TextStyle(fontSize: 11, color: bmMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Depositar')),
              ButtonSegment(value: false, label: Text('Sacar')),
            ],
            selected: {_isDeposit},
            onSelectionChanged: (sel) {
              BuckMeSound.tap.play();
              setState(() {
                _isDeposit = sel.first;
                _amountCtrl.clear();
              });
            },
          ),
          const SizedBox(height: 14),
          BuckMeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: bmPurple,
                  ),
                  decoration: InputDecoration(
                    labelText: _isDeposit
                        ? 'Bolso → Conta corrente'
                        : 'Conta corrente → Bolso',
                    prefixText: r'$ ',
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      label: const Text(r'+$500'),
                      onPressed: () => _addAmount(500),
                    ),
                    ActionChip(
                      label: const Text(r'+$2.000'),
                      onPressed: () => _addAmount(2000),
                    ),
                    ActionChip(label: const Text('Máximo'), onPressed: _setMax),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _loading ? null : _execute,
                  style: FilledButton.styleFrom(
                    backgroundColor: bmPurple,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(
                    _isDeposit ? 'Depositar no ATM' : 'Sacar para o bolso',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: bmPurpleSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: bmBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🌴 Simulador de Pagamento em Leonida',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: bmPurple,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Receba dinheiro vivo direto no bolso para testar subir de nível até o BuckMe Black.',
                  style: TextStyle(fontSize: 12, color: bmMuted),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => _claimPayout(2500),
                      child: const Text(r'+$2.500'),
                    ),
                    OutlinedButton(
                      onPressed: () => _claimPayout(5000),
                      child: const Text(r'+$5.000'),
                    ),
                    FilledButton(
                      onPressed: () => _claimPayout(10000),
                      style: FilledButton.styleFrom(backgroundColor: bmPurple),
                      child: const Text(r'+$10.000'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
