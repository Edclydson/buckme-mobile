import 'package:material_ui/material_ui.dart';

import 'buckme_api.dart';
import 'buckme_celebration.dart';
import 'buckme_confirmation.dart';
import 'buckme_format.dart';
import 'buckme_messages.dart';
import 'buckme_sound.dart';
import 'buckme_style.dart';

class BuckMeTransferTab extends StatefulWidget {
  const BuckMeTransferTab({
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
  State<BuckMeTransferTab> createState() => _BuckMeTransferTabState();
}

class _BuckMeTransferTabState extends State<BuckMeTransferTab> {
  late Json _account = widget.account;
  final _recipientCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _memoCtrl = TextEditingController();

  Json? _found;
  Json? _receipt;
  bool _loading = false;
  bool _confirming = false;

  static const _presets = [100, 500, 1000, 5000];

  @override
  void dispose() {
    _recipientCtrl.dispose();
    _amountCtrl.dispose();
    _memoCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    final q = _recipientCtrl.text.trim();
    if (q.isEmpty) {
      setState(() => _found = null);
      return;
    }
    try {
      final res = await widget.api.lookupRecipient(widget.token, q);
      if (mounted) setState(() => _found = res);
    } catch (_) {
      if (mounted) setState(() => _found = null);
    }
  }

  void _pickTag(String tag) {
    BuckMeSound.tap.play();
    _recipientCtrl.text = '@$tag';
    _lookup();
  }

  void _addPreset(int value) {
    BuckMeSound.step.play();
    final current = double.tryParse(_amountCtrl.text.replaceAll(',', '.')) ?? 0;
    _amountCtrl.text = (current + value).toStringAsFixed(0);
  }

  Future<void> _send() async {
    if (_loading || _confirming) return;
    final recipient = _recipientCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '.')) ?? 0;
    final description = _memoCtrl.text.trim();
    if (recipient.isEmpty || !amount.isFinite || amount < .01) {
      BuckMeSound.error.play();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe o destinatário e um valor válido.'),
        ),
      );
      return;
    }

    _confirming = true;
    final bool confirmed;
    try {
      confirmed = await confirmBuckMeTransfer(
        context,
        title: 'Confirmar BuckPix',
        recipient: recipient,
        amount: amount,
        message: 'Confira o valor e o destinatário antes de enviar.',
      );
    } finally {
      _confirming = false;
    }
    if (!mounted || !confirmed) return;

    setState(() => _loading = true);
    try {
      final res = await widget.api.transferBuckPix(
        widget.token,
        recipient: recipient,
        amount: amount,
        description: description,
      );
      if (!mounted) return;
      final tx = res['transaction'] as Json;
      BuckMeSound.fromCue(
        res['sfxCue'] as String?,
        fallback: BuckMeSound.transfer,
      ).play();
      setState(() {
        _receipt = tx;
        _amountCtrl.clear();
        _memoCtrl.clear();
      });
      final updated = await widget.onAccountUpdated();
      if (mounted && updated != null) setState(() => _account = updated);
      if (!mounted) return;
      await showBuckMeTransferSuccess(
        context,
        subtitle:
            'Dinheiro transferido para @${tx['counterpartyTag'] ?? recipient}',
        amount: tx['amount'] as num?,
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

  @override
  Widget build(BuildContext context) {
    final found = _found;
    final receipt = _receipt;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        backgroundColor: const Color(0xfff5f3fa),
        foregroundColor: const Color(0xff4824c2),
        centerTitle: true,
        title: const Text(
          'BuckPix',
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
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                '⇄ BuckPix',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Transferência instantânea em Leonida. Zero burocracia.',
                style: TextStyle(color: bmMuted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              BuckMeCard(
                soft: true,
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Conta corrente',
                        style: TextStyle(
                          color: bmMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      formatMoney(_account['checkingBalance'], cents: true),
                      style: const TextStyle(
                        color: bmPurple,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              BuckMeCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _recipientCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Destinatário',
                              hintText: '@lucia.caminos',
                            ),
                            onSubmitted: (_) => _lookup(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _lookup,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(64, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: const Text('Buscar'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          label: const Text('@lucia.caminos'),
                          onPressed: () => _pickTag('lucia.caminos'),
                        ),
                        ActionChip(
                          label: const Text('@jason.duval'),
                          onPressed: () => _pickTag('jason.duval'),
                        ),
                      ],
                    ),
                    if (found != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: bmPurpleSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.verified_rounded, color: bmPurple),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (found['fullName'] ?? '').toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    [
                                      '@${found['buckTag']}',
                                      ?localizedTierLabel(found['tierLabel']),
                                    ].join(' · '),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: bmMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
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
                      decoration: const InputDecoration(
                        labelText: 'Valor (USD)',
                        prefixText: r'$ ',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final preset in _presets)
                          ActionChip(
                            label: Text('+${formatMoney(preset)}'),
                            onPressed: () => _addPreset(preset),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _memoCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Descrição (opcional)',
                        hintText: 'Gasolina, tacos ou divisão do rolê...',
                      ),
                    ),
                    const SizedBox(height: 16),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: bmGradient,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: FilledButton(
                        onPressed: _loading ? null : _send,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          disabledBackgroundColor: Colors.transparent,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: Text(
                          _loading
                              ? 'Enviando BuckPix...'
                              : 'Enviar BuckPix agora',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (receipt != null) ...[
                const SizedBox(height: 14),
                BuckMeCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        '✓ BUCKPIX ENVIADO',
                        style: TextStyle(
                          color: bmSuccess,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatMoney(receipt['amount'], cents: true),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: bmPurple,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Para: ${receipt['counterpartyName']} (@${receipt['counterpartyTag']})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (localizedDescription(receipt['description'])
                          case final note?)
                        Text(
                          'Nota: $note',
                          style: const TextStyle(color: bmMuted, fontSize: 13),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        'Saldo após: ${formatMoney(receipt['balanceAfter'], cents: true)}',
                        style: const TextStyle(color: bmMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
