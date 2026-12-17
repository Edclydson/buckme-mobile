import 'package:material_ui/material_ui.dart';

import 'buckme_api.dart';
import 'buckme_atm.dart';
import 'buckme_branding.dart';
import 'buckme_card.dart';
import 'buckme_checking.dart';
import 'buckme_format.dart';
import 'buckme_messages.dart';
import 'buckme_mascot.dart';
import 'buckme_motion.dart';
import 'buckme_pending.dart';
import 'buckme_savings.dart';
import 'buckme_sound.dart';
import 'buckme_style.dart';
import 'buckme_transfer.dart';

class BuckMeDashboard extends StatefulWidget {
  const BuckMeDashboard({
    super.key,
    required this.api,
    required this.token,
    required this.onSignOut,
    required this.onExpired,
  });

  final BuckMeApi api;
  final String token;
  final VoidCallback onSignOut;
  final VoidCallback onExpired;

  @override
  State<BuckMeDashboard> createState() => _BuckMeDashboardState();
}

class _BuckMeDashboardState extends State<BuckMeDashboard> {
  (Json, List<Json>)? _overview;
  List<Json> _pending = const [];
  bool _loading = false;
  bool _hideBalances = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<Json?> _refresh() async {
    if (_loading) return _overview?.$1;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final overview = await widget.api.overview(widget.token);
      List<Json> pending = const [];
      try {
        pending = await widget.api.pendingTransactions(widget.token);
      } catch (_) {
        // Optional endpoint for offline/preview mocks.
      }
      if (!mounted) return overview.$1;
      BuckMeBranding.syncFromAccount(overview.$1);
      setState(() {
        _overview = overview;
        _pending = pending;
      });
      return overview.$1;
    } on ApiException catch (error) {
      if (!mounted) return null;
      BuckMeSound.error.play();
      if (error.status == 401) {
        widget.onExpired();
      } else {
        setState(() => _error = error.message);
      }
      return null;
    } catch (error) {
      if (mounted) {
        BuckMeSound.error.play();
        setState(() => _error = connectionMessage(error));
      }
      return null;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openChecking(Json account) {
    BuckMeSound.tap.play();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuckMeCheckingScreen(
          account: account,
          onPaySomeone: () => _openTransfer(account, playSound: false),
          onBuckYourself: () => _openSavings(
            account,
            initialView: SavingsView.amount,
            playSound: false,
          ),
          onViewTransactions: () => _openLedger(playSound: false),
          onOpenAtm: () => _openAtm(account, playSound: false),
        ),
      ),
    );
  }

  void _openPending() {
    BuckMeSound.tap.play();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuckMePendingScreen(
          api: widget.api,
          token: widget.token,
          initialItems: _pending,
          onChanged: () => _refresh(),
        ),
      ),
    );
  }

  void _openTransfer(Json account, {bool playSound = true}) {
    if (playSound) BuckMeSound.tap.play();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuckMeTransferTab(
          api: widget.api,
          token: widget.token,
          account: account,
          onAccountUpdated: _refresh,
        ),
      ),
    );
  }

  void _openSavings(
    Json account, {
    SavingsView initialView = SavingsView.overview,
    bool playSound = true,
  }) {
    if (playSound) BuckMeSound.tap.play();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuckMeSavingsTab(
          api: widget.api,
          token: widget.token,
          account: account,
          initialView: initialView,
          onAccountUpdated: _refresh,
          onOpenLedger: () => _openLedger(playSound: false),
        ),
      ),
    );
  }

  void _openCard(Json account, {bool playSound = true}) {
    if (playSound) BuckMeSound.tap.play();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuckMeCardTab(
          api: widget.api,
          token: widget.token,
          account: account,
        ),
      ),
    );
  }

  void _openLedger({bool playSound = true}) {
    if (playSound) BuckMeSound.tap.play();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _BuckMeLedgerScreen(
          api: widget.api,
          token: widget.token,
          initialEntries: _overview?.$2 ?? const <Json>[],
          onRefresh: _refresh,
        ),
      ),
    );
  }

  void _openAtm(Json account, {bool playSound = true}) {
    if (playSound) BuckMeSound.tap.play();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuckMeAtmScreen(
          api: widget.api,
          token: widget.token,
          account: account,
          onAccountUpdated: _refresh,
        ),
      ),
    );
  }

  void _openPerks(Json account) {
    BuckMeSound.tap.play();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: bmSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _PerksSheet(account: account),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overview = _overview;
    if (overview == null && _loading) {
      return const BuckMeLoading(message: 'Carregando sua conta…');
    }
    final account = overview?.$1;

    final isPremium =
        account != null &&
        checkingCardThemeFor(account['tier'], account['checkingLimit']).premium;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: isPremium
            ? Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xff09080d),
                      Color(0xff24103b),
                      Color(0xff5e1778),
                    ],
                  ),
                  border: Border.all(color: const Color(0x40ffffff)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x423a1256),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const BuckMeGlyph(size: 20, color: Colors.white),
              )
            : const BuckMeGlyph(),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: PopupMenuButton<VoidCallback>(
              tooltip: 'Menu do perfil',
              onOpened: () => BuckMeSound.tap.play(),
              onSelected: (action) => action(),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: widget.onSignOut,
                  child: const Row(
                    children: [
                      Icon(
                        Icons.power_settings_new_rounded,
                        color: bmDanger,
                        size: 20,
                      ),
                      SizedBox(width: 12),
                      Text('Sair'),
                    ],
                  ),
                ),
              ],
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Center(
                  child: _ProfileAvatars(
                    account: account ?? const <String, dynamic>{},
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: _buildBody(account, overview?.$2 ?? const []),
        ),
      ),
    );
  }

  Widget _buildBody(Json? account, List<Json> allEntries) {
    if (account == null) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (_loading) const LinearProgressIndicator(color: bmPurple),
            if (_error case final error?)
              ListTile(
                title: Text(error),
                trailing: TextButton(
                  onPressed: _refresh,
                  child: const Text('Tentar de novo'),
                ),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        key: const ValueKey('tab-home'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_loading) const LinearProgressIndicator(color: bmPurple),
                  if (_error case final error?)
                    ListTile(
                      title: Text(error),
                      trailing: TextButton(
                        onPressed: _refresh,
                        child: const Text('Tentar de novo'),
                      ),
                    ),
                  _CheckingCard(
                    account: account,
                    hidden: _hideBalances,
                    onOpen: () => _openChecking(account),
                    onToggle: () {
                      BuckMeSound.tap.play();
                      setState(() => _hideBalances = !_hideBalances);
                    },
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: _SavingsCard(
                      account: account,
                      hidden: _hideBalances,
                      onOpen: () => _openSavings(account),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _PerksBanner(
                    account: account,
                    onTap: () => _openPerks(account),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            sliver: SliverList.list(
              children: [
                if (_pending.isNotEmpty) ...[
                  _PendingBanner(count: _pending.length, onTap: _openPending),
                  const SizedBox(height: 14),
                ],
                _QuickActionsCard(
                  pocketCash: account['pocketCash'],
                  hidden: _hideBalances,
                  onBuckPix: () => _openTransfer(account),
                  onAtm: () => _openAtm(account),
                  onCard: () => _openCard(account),
                  onLedger: _openLedger,
                ),
                const SizedBox(height: 14),
                _AtmFinderCard(onOpenAtm: () => _openAtm(account)),
                const SizedBox(height: 16),
                const _FaqSection(),
                const SizedBox(height: 16),
                BuckMeEntrance(
                  child: _ActivityCard(
                    entries: allEntries.take(5),
                    showAll: false,
                    onOpenLedger: _openLedger,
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

class _BuckMeLedgerScreen extends StatefulWidget {
  const _BuckMeLedgerScreen({
    required this.api,
    required this.token,
    required this.initialEntries,
    required this.onRefresh,
  });

  final BuckMeApi api;
  final String token;
  final List<Json> initialEntries;
  final Future<Json?> Function() onRefresh;

  @override
  State<_BuckMeLedgerScreen> createState() => _BuckMeLedgerScreenState();
}

class _BuckMeLedgerScreenState extends State<_BuckMeLedgerScreen> {
  static const _filters = [
    ('ALL', 'Todos'),
    ('IN', 'Entradas'),
    ('OUT', 'Saídas'),
    ('SAVINGS', 'Poupança'),
    ('ATM', 'ATM'),
  ];

  late List<Json> _entries = List<Json>.from(widget.initialEntries);
  String _filter = 'ALL';
  bool _loading = false;

  Future<void> _loadFilter(String key, {bool playSound = true}) async {
    if (playSound) BuckMeSound.tap.play();
    setState(() {
      _filter = key;
      _loading = true;
    });
    try {
      if (key == 'ALL') {
        final overview = await widget.api.overview(widget.token);
        if (mounted) setState(() => _entries = overview.$2);
      } else {
        final items = await widget.api.statement(widget.token, filter: key);
        if (mounted) setState(() => _entries = items);
      }
    } catch (_) {
      // Keep current list on transient error.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refresh() async {
    await widget.onRefresh();
    await _loadFilter(_filter, playSound: false);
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
          'Extrato',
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
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              key: const ValueKey('tab-ledger'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(color: bmPurple),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (key, label) in _filters)
                      ChoiceChip(
                        label: Text(label),
                        selected: _filter == key,
                        selectedColor: bmPurpleSoft,
                        onSelected: (_) => _loadFilter(key),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                BuckMeEntrance(
                  child: _ActivityCard(
                    entries: _entries,
                    showAll: true,
                    onOpenLedger: () {},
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

class _PendingBanner extends StatelessWidget {
  const _PendingBanner({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xffb91c24),
          borderRadius: BorderRadius.circular(13),
          boxShadow: const [
            BoxShadow(
              color: Color(0x38b91c24),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 12,
              backgroundColor: const Color(0x38ffffff),
              foregroundColor: Colors.white,
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                count == 1
                    ? '1 transação pendente aguardando'
                    : '$count transações pendentes aguardando',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard({
    required this.pocketCash,
    required this.hidden,
    required this.onBuckPix,
    required this.onAtm,
    required this.onCard,
    required this.onLedger,
  });

  final Object? pocketCash;
  final bool hidden;
  final VoidCallback onBuckPix;
  final VoidCallback onAtm;
  final VoidCallback onCard;
  final VoidCallback onLedger;

  @override
  Widget build(BuildContext context) {
    return BuckMeCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _ActionTile(
                  icon: Icons.swap_horiz_rounded,
                  title: 'BuckPix',
                  subtitle: 'Enviar P2P',
                  onTap: onBuckPix,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ActionTile(
                  icon: Icons.payments_outlined,
                  title: 'Caixa eletrônico',
                  subtitle: hidden
                      ? '•••• no bolso'
                      : '${formatMoney(pocketCash)} no bolso',
                  onTap: onAtm,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _ActionTile(
                  icon: Icons.credit_card_outlined,
                  title: 'Cartão Virtual',
                  subtitle: '3D & CVV',
                  onTap: onCard,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ActionTile(
                  icon: Icons.receipt_long_outlined,
                  title: 'Histórico',
                  subtitle: 'Ver extrato',
                  onTap: onLedger,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: bmBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: bmPurple, size: 20),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: bmMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileAvatars extends StatelessWidget {
  const _ProfileAvatars({required this.account});

  final Json account;

  Widget _portrait({required bool jason}) => Semantics(
    image: true,
    label: jason ? 'Jason Duval' : 'Lucia Caminos',
    child: Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        image: DecorationImage(
          image: const AssetImage('assets/avatars/buckme-profiles-v2.webp'),
          fit: BoxFit.cover,
          alignment: jason ? Alignment.centerLeft : Alignment.centerRight,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tag = account['buckTag'];
    if (tag == 'jason.duval' || tag == 'lucia.caminos') {
      final isJason = tag == 'jason.duval';
      return SizedBox(
        width: 51,
        height: 30,
        child: Stack(
          children: [
            Positioned(right: 0, child: _portrait(jason: !isJason)),
            Positioned(left: 0, child: _portrait(jason: isJason)),
          ],
        ),
      );
    }

    final name = account['fullName'] as String? ?? '';
    return CircleAvatar(
      radius: 15,
      backgroundColor: bmPurple,
      foregroundColor: Colors.white,
      child: Text(name.isEmpty ? 'B' : name.characters.first.toUpperCase()),
    );
  }
}

class _CheckingCard extends StatelessWidget {
  const _CheckingCard({
    required this.account,
    required this.hidden,
    required this.onOpen,
    required this.onToggle,
  });

  final Json account;
  final bool hidden;
  final VoidCallback onOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = checkingCardThemeFor(
      account['tier'],
      account['checkingLimit'],
    );
    final highlight = theme.watermarkHighlight;
    final watermark = highlight == null
        ? BuckMeGlyph(size: 230, color: theme.watermark)
        : ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => RadialGradient(
              center: const Alignment(-.13, -.05),
              radius: .46,
              colors: [highlight, theme.watermark],
            ).createShader(bounds),
            child: const BuckMeGlyph(size: 230, color: Colors.white),
          );
    return GestureDetector(
      onTap: onOpen,
      child: Container(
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
              offset: const Offset(0, 10),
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
                      colors: [theme.sheen!, const Color(0x00ffffff)],
                    ),
                  ),
                ),
              ),
            Positioned(
              left: -52,
              bottom: -56,
              child: IgnorePointer(
                child: Transform.rotate(angle: -.16, child: watermark),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BuckMeWordmark(height: 20, color: theme.foreground),
                          if (theme.premium)
                            const Text(
                              'PREMIUM',
                              style: TextStyle(
                                color: Color(0xb8ffffff),
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.6,
                              ),
                            ),
                        ],
                      ),
                      TextButton(
                        onPressed: onToggle,
                        style: TextButton.styleFrom(
                          foregroundColor: theme.foreground,
                        ),
                        child: Text(hidden ? 'Mostrar' : 'Ocultar'),
                      ),
                    ],
                  ),
                  Text(
                    hidden ? '••••••' : formatMoney(account['checkingBalance']),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: theme.foreground,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.pillBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.pillBorder),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            color: theme.foreground,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Conta Corrente',
                            style: TextStyle(
                              color: theme.foreground,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavingsCard extends StatelessWidget {
  const _SavingsCard({
    required this.account,
    required this.hidden,
    required this.onOpen,
  });

  final Json account;
  final bool hidden;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final tier = account['tier'] as String? ?? 'STARTER';
    final (image, tierBackground) = mascotStyleForTier(tier);
    final background = tier == 'VICE_VIP'
        ? const Color(0xffe9e7ed)
        : tierBackground;
    final balance = account['savingsBalance'] as num;
    final goal = account['nextTierRequiredSavings'] as num?;
    final progress = goal == null || goal <= 0
        ? 1.0
        : (balance / goal).clamp(0.0, 1.0);

    return GestureDetector(
      onTap: onOpen,
      child: BuckMeCard(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: IgnorePointer(
                child: BuckMeMascot(
                  tier: tier,
                  image: image,
                  height: 220,
                  background: background,
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              hidden ? '••••' : formatMoney(balance),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: bmPurple,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: hidden ? 0 : progress,
                minHeight: 7,
                backgroundColor: bmSurfaceSoft,
                color: bmPurple,
                semanticsLabel: 'Progresso da poupança',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hidden
                  ? 'Meta da poupança'
                  : goal == null
                  ? 'Meta máxima atingida'
                  : '${formatMoney((goal - balance).clamp(0, goal))} para a próxima meta',
              textAlign: TextAlign.center,
              style: const TextStyle(color: bmMuted, fontSize: 12),
            ),
            const SizedBox(height: 5),
            OutlinedButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.savings_outlined, size: 18),
              label: const Text('Poupança Familiar'),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                foregroundColor: bmInk,
                backgroundColor: bmSurface,
                side: const BorderSide(color: bmBorder),
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.entries,
    required this.showAll,
    required this.onOpenLedger,
  });

  final Iterable<Json> entries;
  final bool showAll;
  final VoidCallback onOpenLedger;

  @override
  Widget build(BuildContext context) => BuckMeCard(
    soft: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                showAll ? 'Extrato' : 'Atividade recente',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (!showAll)
              TextButton(
                onPressed: onOpenLedger,
                child: const Text('Ver tudo →'),
              ),
          ],
        ),
        if (entries.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Ainda sem movimentações. Seu dinheiro tirou um dia tranquilo.',
              style: TextStyle(color: bmMuted),
            ),
          ),
        for (final entry in entries) ...[
          const Divider(height: 1),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: _ActivityIcon(direction: entry['direction'] as String?),
            title: Text(
              localizedCounterparty(entry['counterpartyName']) ??
                  transactionLabel(entry['type']),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              localizedDescription(entry['description']) ??
                  transactionLabel(entry['type']),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: bmMuted, fontSize: 12),
            ),
            trailing: Text(
              '${entry['direction'] == 'DEBIT'
                  ? '−'
                  : entry['direction'] == 'CREDIT'
                  ? '+'
                  : ''}${formatMoney(entry['amount'], cents: true)}',
              style: TextStyle(
                color: entry['direction'] == 'CREDIT'
                    ? bmSuccess
                    : entry['direction'] == 'DEBIT'
                    ? bmDanger
                    : bmPurple,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _ActivityIcon extends StatelessWidget {
  const _ActivityIcon({required this.direction});

  final String? direction;

  @override
  Widget build(BuildContext context) {
    final (icon, foreground, background) = switch (direction) {
      'CREDIT' => (Icons.south_west, bmSuccess, const Color(0xffe3f8ef)),
      'DEBIT' => (Icons.north_east, bmDanger, const Color(0xfffde8ed)),
      _ => (Icons.swap_horiz, bmPurple, bmPurpleSoft),
    };
    return CircleAvatar(
      radius: 16,
      backgroundColor: background,
      foregroundColor: foreground,
      child: Icon(icon, size: 16),
    );
  }
}

class _PerksBanner extends StatelessWidget {
  const _PerksBanner({required this.account, required this.onTap});

  final Json account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cardTheme = checkingCardThemeFor(
      account['tier'],
      account['checkingLimit'],
    );
    return Material(
      color: bmSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xffded9ea)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: cardTheme.gradient,
                  ),
                  border: cardTheme.border != null
                      ? Border.all(color: cardTheme.border!)
                      : null,
                ),
                child: BuckMeGlyph(size: 14, color: cardTheme.foreground),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Vantagens',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: bmInk,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: bmPurple,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerksSheet extends StatelessWidget {
  const _PerksSheet({required this.account});

  final Json account;

  static const _tiers = [
    (
      code: 'STARTER',
      title: 'Um Buckado Pobre',
      limit: r'Até $15K · Roxo-Magenta',
      desc: 'Conta corrente, BuckPix instantâneo e Poupança família.',
    ),
    (
      code: 'HUSTLER',
      title: 'No Buck do Rolê',
      limit: r'Até $100K · Cartão Prata',
      desc: 'Limite ampliado, cartão metálico prata e mascote com moedas.',
    ),
    (
      code: 'VICE_VIP',
      title: 'Vice VIP',
      limit: r'Até $500K · Cartão Ouro',
      desc: 'Cartão dourado e limite VIP para grandes movimentações.',
    ),
    (
      code: 'PREMIUM_BLACK',
      title: 'BuckMe Black',
      limit: r'Até $2M · Preto Premium',
      desc: 'Cartão Black, tela inicial e ícone do app em tema Premium.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final activeTier = account['tier'] as String? ?? 'STARTER';
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: const Color(0xffd6d1e3),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const Text(
              'Benefícios BuckMe',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: bmInk,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Evolua sua Poupança família para subir de nível e liberar novos cartões e limites.',
              style: TextStyle(fontSize: 13, color: bmMuted),
            ),
            const SizedBox(height: 14),
            for (final tier in _tiers) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tier.code == activeTier ? bmPurpleSoft : bmBackground,
                  borderRadius: BorderRadius.circular(14),
                  border: tier.code == activeTier
                      ? Border.all(color: bmPurple, width: 1.4)
                      : null,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 22,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        gradient: LinearGradient(
                          colors: checkingCardThemeFor(
                            tier.code,
                            null,
                          ).gradient,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${tier.title} · ${tier.limit}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: bmInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tier.desc,
                            style: const TextStyle(
                              fontSize: 12,
                              color: bmMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (tier.code == activeTier)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: bmPurple,
                        size: 20,
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AtmFinderCard extends StatelessWidget {
  const _AtmFinderCard({required this.onOpenAtm});

  final VoidCallback onOpenAtm;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpenAtm,
      child: BuckMeCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const SizedBox(
                  width: 66,
                  height: 64,
                  child: CustomPaint(painter: _AtmHandIllustrationPainter()),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Text(
                      'Localizador de ATM',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: bmInk,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xff9e98b3)),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(
                  children: [
                    Icon(Icons.local_atm_outlined, size: 18, color: bmInk),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Definir destino',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: bmInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AtmHandIllustrationPainter extends CustomPainter {
  const _AtmHandIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final purpleStroke = Paint()
      ..color = bmPurple
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final darkStroke = Paint()
      ..color = bmInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Upright bank card outline in BuckMe purple
    final cardRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(8, 4, 34, 46),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(cardRect, purpleStroke);
    canvas.drawLine(const Offset(16, 4), const Offset(16, 50), purpleStroke);
    canvas.drawCircle(const Offset(32, 15), 4.2, purpleStroke);

    // Clean line-art hand holding/tapping card from lower right
    final handPath = Path()
      ..moveTo(31, 46)
      ..lineTo(31, 28)
      ..arcToPoint(const Offset(37, 28), radius: const Radius.circular(3))
      ..lineTo(37, 36)
      ..arcToPoint(const Offset(43, 36), radius: const Radius.circular(3))
      ..arcToPoint(const Offset(49, 38), radius: const Radius.circular(3))
      ..arcToPoint(const Offset(54, 41), radius: const Radius.circular(3))
      ..lineTo(53, 52)
      ..quadraticBezierTo(52, 60, 44, 61)
      ..lineTo(34, 61)
      ..quadraticBezierTo(28, 60, 27, 53)
      ..lineTo(25, 44)
      ..arcToPoint(const Offset(31, 42), radius: const Radius.circular(3))
      ..close();

    canvas.drawPath(handPath, Paint()..color = bmSurface);
    canvas.drawPath(handPath, darkStroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FaqSection extends StatefulWidget {
  const _FaqSection();

  @override
  State<_FaqSection> createState() => _FaqSectionState();
}

class _FaqSectionState extends State<_FaqSection> {
  int? _openIndex;

  static const _faqs = [
    (
      q: 'Como funcionam os limites?',
      a: r'Seu limite na conta corrente cresce conforme o saldo da Poupança família: $15K (Roxo), $100K (Prata), $500K (Ouro) e $2M (Black Premium). No bolso, o teto é de $20K.',
    ),
    (
      q: 'Quando vou subir de nível?',
      a: r'Ao atingir $10K, $50K e $250K na Poupança família, sua conta sobe de nível na hora, liberando novo cartão, mascote e limite.',
    ),
    (
      q: 'Como transferir pelo BuckPix?',
      a: 'Toque em BuckPix, informe a @bucktag ou e-mail do destinatário, digite o valor e confirme. A transferência cai instantaneamente sem taxas.',
    ),
    (
      q: 'A poupança família fica protegida?',
      a: 'Sim! Com a Trava do Cofre ativada nas configurações da Poupança família, o valor guardado fica protegido contra saques impulsivos.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 2, bottom: 8),
          child: Text(
            'FAQs',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xff463f5e),
            ),
          ),
        ),
        for (var i = 0; i < _faqs.length; i++) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: bmSurface,
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () {
                  BuckMeSound.tap.play();
                  setState(() => _openIndex = _openIndex == i ? null : i);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _openIndex == i
                          ? bmPurple
                          : const Color(0xffded9ea),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _faqs[i].q,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: bmInk,
                              ),
                            ),
                          ),
                          Icon(
                            _openIndex == i
                                ? Icons.keyboard_arrow_down_rounded
                                : Icons.chevron_right_rounded,
                            color: bmPurple,
                            size: 22,
                          ),
                        ],
                      ),
                      if (_openIndex == i) ...[
                        const SizedBox(height: 8),
                        Text(
                          _faqs[i].a,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.38,
                            color: bmMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
