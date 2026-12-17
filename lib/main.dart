import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'buckme_api.dart';
import 'buckme_branding.dart';
import 'buckme_dashboard.dart';
import 'buckme_motion.dart';
import 'buckme_session.dart';
import 'buckme_sound.dart';
import 'buckme_style.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await BuckMeBranding.load();
  runApp(const BuckMeApp());
}

class BuckMeApp extends StatelessWidget {
  const BuckMeApp({super.key, this.createApi = BuckMeApi.new});

  final BuckMeApi Function(String) createApi;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BuckMe',
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buckMeTheme(),
      home: BuckMeSplash(child: _SessionScreen(createApi: createApi)),
    );
  }
}

class _SessionScreen extends StatefulWidget {
  const _SessionScreen({required this.createApi});

  final BuckMeApi Function(String) createApi;

  @override
  State<_SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<_SessionScreen> {
  final _form = GlobalKey<FormState>();
  final _server = TextEditingController(
    text: const String.fromEnvironment('BUCKME_API_URL'),
  );
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _sessions = BuckMeSessionStore();
  BuckMeApi? _api;
  String? _token;
  String? _error;
  bool _submitting = false;
  bool _restoring = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final saved = await _sessions.read();
    if (!mounted) return;
    if (saved != null) {
      try {
        _api = widget.createApi(saved.address);
        _server.text = saved.address;
        _token = saved.token;
      } on FormatException {
        await _sessions.clear();
      }
    }
    if (mounted) setState(() => _restoring = false);
  }

  @override
  void dispose() {
    _server.dispose();
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_submitting) return;
    if (!_form.currentState!.validate()) {
      BuckMeSound.error.play();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final api = widget.createApi(_server.text);
      final token = await api.signIn(_identifier.text.trim(), _password.text);
      if (!mounted) return;
      await _sessions.save(address: api.base.toString(), token: token);
      if (!mounted) return;
      BuckMeSound.tap.play();
      _password.clear();
      setState(() {
        _api = api;
        _token = token;
      });
    } catch (error) {
      if (!mounted) return;
      BuckMeSound.error.play();
      setState(() {
        _error = error is FormatException
            ? error.message
            : connectionMessage(error);
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _signOut({bool expired = false}) async {
    if (_token == null) return;
    if (!expired) BuckMeSound.tap.play();
    BuckMeBranding.reset();
    final removal = _sessions.clear();
    setState(() {
      _api = null;
      _token = null;
      _error = expired ? 'A sessão expirou. Entre novamente.' : null;
    });
    final removed = await removal;
    if (!removed && !expired && mounted && _token == null) {
      setState(
        () =>
            _error = 'Não foi possível remover a sessão salva neste aparelho.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) {
      return const BuckMeLoading(message: 'Carregando sua sessão…');
    }
    if (_submitting) return const BuckMeLoading(message: 'Entrando no BuckMe…');
    final api = _api;
    final token = _token;
    if (api != null && token != null) {
      return BuckMeDashboard(
        api: api,
        token: token,
        onSignOut: _signOut,
        onExpired: () => _signOut(expired: true),
      );
    }

    return BuckMeBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape: const Border(),
          systemOverlayStyle: SystemUiOverlayStyle.light,
          title: const BuckMeGlyph(color: Colors.white),
          toolbarHeight: 48,
          actions: [
            IconButton(
              onPressed: _editServer,
              tooltip: 'Endereço da API',
              icon: const Icon(Icons.settings_ethernet_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x575b32d6),
                              blurRadius: 24,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/brand/badge.png',
                          width: 72,
                          height: 72,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const BuckMeWordmark(white: true),
                    const SizedBox(height: 8),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 18),
                      child: Text(
                        'Um banco que entende você. O jurídico pediu para a gente parar por aí.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 18),
                    BuckMeCard(
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _identifier,
                              decoration: const InputDecoration(
                                labelText: 'E-mail ou BuckTag',
                                hintText: '@bucktag',
                              ),
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Informe seu e-mail ou BuckTag.'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _password,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Senha',
                              ),
                              onFieldSubmitted: (_) => _signIn(),
                              validator: (value) =>
                                  value == null || value.isEmpty
                                  ? 'Informe sua senha.'
                                  : null,
                            ),
                            if (_error case final error?) ...[
                              const SizedBox(height: 12),
                              BuckMeEntrance(
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    error,
                                    style: const TextStyle(color: bmDanger),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: bmGradient,
                                borderRadius: BorderRadius.circular(13),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x475b32d6),
                                    blurRadius: 20,
                                    offset: Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: FilledButton(
                                onPressed: _signIn,
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  disabledBackgroundColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  disabledForegroundColor: Colors.white70,
                                  minimumSize: const Size.fromHeight(48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                                child: const Text('Entrar'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editServer() async {
    BuckMeSound.tap.play();
    var address = _server.text;
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Endereço da API'),
        content: TextFormField(
          initialValue: address,
          onChanged: (value) => address = value,
          decoration: const InputDecoration(
            hintText: 'http://192.168.1.70:8089',
            labelText: 'URL na rede local',
          ),
          keyboardType: TextInputType.url,
          autocorrect: false,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, address.trim()),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (mounted && selected != null) {
      _server.text = selected;
      setState(() => _error = null);
    }
  }
}
