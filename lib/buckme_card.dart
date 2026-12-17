import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'buckme_api.dart';
import 'buckme_format.dart';
import 'buckme_sound.dart';
import 'buckme_motion.dart';
import 'buckme_style.dart';

class BuckMeCardTab extends StatefulWidget {
  const BuckMeCardTab({
    super.key,
    required this.api,
    required this.token,
    required this.account,
  });

  final BuckMeApi api;
  final String token;
  final Json account;

  @override
  State<BuckMeCardTab> createState() => _BuckMeCardTabState();
}

class _BuckMeCardTabState extends State<BuckMeCardTab> {
  Json? _card;
  bool _loading = true;
  bool _flipped = false;
  bool _revealed = false;
  double _limitDraft = 5000;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final card = await widget.api.virtualCard(widget.token);
      if (!mounted) return;
      setState(() {
        _card = card;
        _limitDraft = (card['spendingLimit'] as num?)?.toDouble() ?? 5000;
      });
    } catch (err) {
      if (mounted) setState(() => _error = connectionMessage(err));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFreeze() async {
    final card = _card;
    if (card == null) return;
    final nextFrozen = card['frozen'] != true;
    try {
      final updated = await widget.api.setCardFrozen(widget.token, nextFrozen);
      if (!mounted) return;
      (nextFrozen ? BuckMeSound.error : BuckMeSound.deposit).play();
      setState(() => _card = updated);
    } catch (err) {
      if (!mounted) return;
      BuckMeSound.error.play();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(connectionMessage(err))));
    }
  }

  Future<void> _rotateCvv() async {
    try {
      final updated = await widget.api.rotateCardCvv(widget.token);
      if (!mounted) return;
      BuckMeSound.tap.play();
      setState(() {
        _card = updated;
        _flipped = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Novo CVV dinâmico gerado!')),
      );
    } catch (err) {
      if (!mounted) return;
      BuckMeSound.error.play();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(connectionMessage(err))));
    }
  }

  Future<void> _saveLimit() async {
    try {
      final updated = await widget.api.updateCardLimit(
        widget.token,
        _limitDraft,
      );
      if (!mounted) return;
      BuckMeSound.deposit.play();
      setState(() => _card = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Limite atualizado para ${formatMoney(_limitDraft)}.'),
        ),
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
          'Cartão virtual',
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
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const BuckMeLoading(message: 'Carregando seu cartão…');
    }
    final card = _card;
    if (card == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error ?? 'Cartão virtual indisponível.'),
            const SizedBox(height: 10),
            FilledButton(onPressed: _load, child: const Text('Tentar de novo')),
          ],
        ),
      );
    }

    final black = card['blackCard'] == true;
    final frozen = card['frozen'] == true;
    final maxCap =
        (widget.account['checkingLimit'] as num?)?.toDouble() ?? 15000;
    final sliderMax = maxCap < 500 ? 500.0 : maxCap;
    final sliderVal = _limitDraft.clamp(500.0, sliderMax);
    final expMonth = (card['expiryMonth'] as num? ?? 1).toString().padLeft(
      2,
      '0',
    );
    final expYear = ((card['expiryYear'] as num? ?? 2030) % 100)
        .toString()
        .padLeft(2, '0');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          '▭ Cartão Virtual',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Toque no cartão para virar e ver o CVV dinâmico.',
          style: TextStyle(color: bmMuted, fontSize: 13),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () {
            BuckMeSound.tap.play();
            setState(() => _flipped = !_flipped);
          },
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: _flipped ? math.pi : 0),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, angle, _) {
              final isBack = angle > math.pi / 2;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(angle),
                child: isBack
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: _CardBack(
                          black: black,
                          cvv: (card['cvv'] ?? '000').toString(),
                        ),
                      )
                    : _CardFront(
                        black: black,
                        frozen: frozen,
                        number: _revealed
                            ? (card['cardNumber'] ?? '').toString()
                            : (card['maskedNumber'] ?? '').toString(),
                        holder: (card['holderName'] ?? '').toString(),
                        expiry: '$expMonth/$expYear',
                      ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 2.8,
          children: [
            OutlinedButton(
              onPressed: () {
                BuckMeSound.tap.play();
                setState(() => _revealed = !_revealed);
              },
              child: Text(_revealed ? 'Ocultar número' : 'Revelar número'),
            ),
            OutlinedButton(
              onPressed: () {
                BuckMeSound.tap.play();
                final pan = (card['cardNumber'] ?? '').toString().replaceAll(
                  ' ',
                  '',
                );
                Clipboard.setData(ClipboardData(text: pan));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Número do cartão copiado!')),
                );
              },
              child: const Text('Copiar número'),
            ),
            OutlinedButton(
              onPressed: _rotateCvv,
              child: const Text('Gerar novo CVV'),
            ),
            FilledButton(
              onPressed: _toggleFreeze,
              style: FilledButton.styleFrom(
                backgroundColor: frozen ? bmPurple : bmDanger,
              ),
              child: Text(frozen ? 'Descongelar' : 'Congelar'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        BuckMeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Limite mensal do cartão',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    formatMoney(sliderVal),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: bmPurple,
                    ),
                  ),
                ],
              ),
              Slider(
                value: sliderVal,
                min: 500,
                max: sliderMax,
                divisions: ((sliderMax - 500) / 500).round().clamp(1, 200),
                activeColor: bmPurple,
                onChanged: (v) => setState(() => _limitDraft = v),
              ),
              FilledButton(
                onPressed: _saveLimit,
                style: FilledButton.styleFrom(backgroundColor: bmPurple),
                child: const Text('Salvar limite'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CardFront extends StatelessWidget {
  const _CardFront({
    required this.black,
    required this.frozen,
    required this.number,
    required this.holder,
    required this.expiry,
  });

  final bool black;
  final bool frozen;
  final String number;
  final String holder;
  final String expiry;

  @override
  Widget build(BuildContext context) {
    final fg = black ? const Color(0xfff5c451) : Colors.white;
    return Container(
      height: 205,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: black
              ? const [Color(0xff13111c), Color(0xff2b2439), Color(0xff0c0a12)]
              : const [Color(0xff542ed6), Color(0xff7436e8), Color(0xffab3ce9)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x475b32d6),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    BuckMeWordmark(height: 20, white: !black),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x2effffff),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        black ? '★ BLACK' : 'DÉBITO',
                        style: TextStyle(
                          color: fg,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 40,
                    height: 28,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      gradient: const LinearGradient(
                        colors: [Color(0xfff7df9c), Color(0xffc99d3b)],
                      ),
                    ),
                  ),
                ),
                Text(
                  number,
                  style: TextStyle(
                    color: fg,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TITULAR',
                          style: TextStyle(
                            color: fg.withValues(alpha: 0.72),
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          holder,
                          style: TextStyle(
                            color: fg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'VALIDADE',
                          style: TextStyle(
                            color: fg.withValues(alpha: 0.72),
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          expiry,
                          style: TextStyle(
                            color: fg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (frozen)
            Container(
              color: const Color(0xa619142d),
              alignment: Alignment.center,
              child: const Text(
                '❄️ CONGELADO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CardBack extends StatelessWidget {
  const _CardBack({required this.black, required this.cvv});

  final bool black;
  final String cvv;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 205,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: black
              ? const [Color(0xff13111c), Color(0xff2b2439)]
              : const [Color(0xff3c2294), Color(0xff25155e)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 22),
          Container(height: 40, color: const Color(0xff140f24)),
          const SizedBox(height: 20),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0x24ffffff),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'CVV DINÂMICO',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  cvv,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Emitido por buckme Financial · Leonida, VC',
              style: TextStyle(color: Colors.white60, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
