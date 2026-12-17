import 'package:material_ui/material_ui.dart';

import 'buckme_api.dart';
import 'buckme_celebration.dart';
import 'buckme_format.dart';
import 'buckme_messages.dart';
import 'buckme_sound.dart';
import 'buckme_motion.dart';
import 'buckme_style.dart';

class BuckMePendingScreen extends StatefulWidget {
  const BuckMePendingScreen({
    super.key,
    required this.api,
    required this.token,
    required this.initialItems,
    required this.onChanged,
  });

  final BuckMeApi api;
  final String token;
  final List<Json> initialItems;
  final VoidCallback onChanged;

  @override
  State<BuckMePendingScreen> createState() => _BuckMePendingScreenState();
}

class _BuckMePendingScreenState extends State<BuckMePendingScreen> {
  late List<Json> _items = List<Json>.from(widget.initialItems);
  String? _selectedId;
  String? _busyId;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (_items.isNotEmpty) {
      _selectedId = _items.first['id']?.toString();
    }
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    try {
      final fresh = await widget.api.pendingTransactions(widget.token);
      if (!mounted) return;
      setState(() {
        _items = fresh;
        if (_items.isNotEmpty &&
            !_items.any((e) => e['id']?.toString() == _selectedId)) {
          _selectedId = _items.first['id']?.toString();
        }
      });
    } catch (_) {
      // keep existing items on transient error
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _claim(Json item) async {
    final id = item['id'].toString();
    setState(() => _busyId = id);
    try {
      final res = await widget.api.claimPending(widget.token, id);
      if (!mounted) return;
      BuckMeSound.fromCue(res['sfxCue'] as String?).play();
      setState(() {
        _items.removeWhere((e) => e['id'].toString() == id);
        _selectedId = _items.isEmpty ? null : _items.first['id'].toString();
      });
      widget.onChanged();
      await showBuckMeTransferSuccess(
        context,
        subtitle: 'Recebido de ${item['senderName'] ?? 'BuckMe'}!',
        amount: item['amount'] as num?,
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
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _decline(Json item) async {
    final id = item['id'].toString();
    setState(() => _busyId = id);
    try {
      await widget.api.declinePending(widget.token, id);
      if (!mounted) return;
      BuckMeSound.tap.play();
      setState(() {
        _items.removeWhere((e) => e['id'].toString() == id);
        _selectedId = _items.isEmpty ? null : _items.first['id'].toString();
      });
      widget.onChanged();
    } catch (err) {
      if (!mounted) return;
      BuckMeSound.error.play();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(connectionMessage(err))));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Color _parseColor(String? hex) {
    if (hex == null || hex.length != 7 || !hex.startsWith('#')) return bmPurple;
    final val = int.tryParse(hex.substring(1), radix: 16);
    return val == null ? bmPurple : Color(0xff000000 | val);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffdedbe6),
      appBar: AppBar(
        toolbarHeight: 48,
        backgroundColor: const Color(0xffb91c24),
        foregroundColor: Colors.white,
        centerTitle: true,
        shape: const Border(),
        title: const Text(
          'Transação pendente',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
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
      body: _loading && _items.isEmpty
          ? const BuckMeLoading(message: 'Carregando suas pendências…')
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 2, bottom: 10),
                    child: Text(
                      'Pendentes',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xff464156),
                      ),
                    ),
                  ),
                  if (_items.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xfff5f3f9),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        children: [
                          Text(
                            'Tudo em dia!',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: bmInk,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Nenhuma transação pendente no momento.',
                            style: TextStyle(color: bmMuted, fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final item in _items) ...[
                      _PendingCard(
                        item: item,
                        avatarColor: _parseColor(
                          item['senderAvatarColor'] as String?,
                        ),
                        selected: _selectedId == item['id'].toString(),
                        busy: _busyId == item['id'].toString(),
                        onSelect: () {
                          BuckMeSound.tap.play();
                          setState(() => _selectedId = item['id'].toString());
                        },
                        onClaim: () => _claim(item),
                        onDecline: () => _decline(item),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({
    required this.item,
    required this.avatarColor,
    required this.selected,
    required this.busy,
    required this.onSelect,
    required this.onClaim,
    required this.onDecline,
  });

  final Json item;
  final Color avatarColor;
  final bool selected;
  final bool busy;
  final VoidCallback onSelect;
  final VoidCallback onClaim;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final sender = (item['senderName'] ?? 'BuckMe').toString();
    final desc = localizedDescription(item['description']) ?? '';
    return GestureDetector(
      onTap: onSelect,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? Colors.white : const Color(0xfff5f3f9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xff29223d) : Colors.transparent,
            width: 2,
          ),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x1f20183a),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: avatarColor,
                  foregroundColor: Colors.white,
                  child: Text(
                    sender.isEmpty
                        ? 'B'
                        : sender.characters.first.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  sender,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xff2d283d),
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, color: Color(0xffe3dfee)),
            ),
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  color: Color(0xff532cc8),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  '+ ${formatMoney(item['amount'])}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xff4f29c8),
                  ),
                ),
              ],
            ),
            if (selected) ...[
              const SizedBox(height: 12),
              if (desc.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    desc,
                    style: const TextStyle(fontSize: 12, color: bmMuted),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: busy ? null : onClaim,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xff4f29c8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(busy ? 'Resgatando…' : 'Aceitar na conta'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: busy ? null : onDecline,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xffb91c24),
                      side: const BorderSide(color: Color(0xffd5cee6)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Recusar'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
