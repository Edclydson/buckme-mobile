import 'package:buckme/buckme_branding.dart';
import 'package:buckme/buckme_format.dart';
import 'package:buckme/buckme_savings.dart';
import 'package:buckme/buckme_transfer.dart';
import 'package:buckme/buckme_messages.dart';

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'package:buckme/buckme_dashboard.dart';
import 'package:buckme/buckme_mascot.dart';
import 'package:buckme/buckme_motion.dart';
import 'package:flutter/services.dart';
import 'package:buckme/buckme_style.dart';
import 'package:material_ui/material_ui.dart';
import 'package:buckme/main.dart';
import 'package:buckme/buckme_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const sessionChannel = MethodChannel('buckme/session');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUp(
    () => messenger.setMockMethodCallHandler(sessionChannel, (_) async => null),
  );
  tearDown(() => messenger.setMockMethodCallHandler(sessionChannel, null));

  testWidgets('shows the Portuguese sign-in form', (tester) async {
    final capture = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(key: capture, child: const BuckMeApp()),
    );
    final splash = find.byKey(const ValueKey('buckme-splash'));
    expect(splash, findsOneWidget);
    final glyph = find.descendant(
      of: splash,
      matching: find.byKey(const ValueKey('startup-glyph')),
    );
    final wordmark = find.descendant(
      of: splash,
      matching: find.byKey(const ValueKey('startup-wordmark')),
    );
    expect(glyph, findsOneWidget);
    expect(wordmark, findsOneWidget);
    final regions = [tester.getRect(glyph), tester.getRect(wordmark)];
    final boundary =
        capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final frame = await boundary.toImage();
      try {
        final pixels = (await frame.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        for (final region in regions) {
          var whitePixels = 0;
          for (var y = region.top.ceil(); y < region.bottom.floor(); y++) {
            for (var x = region.left.ceil(); x < region.right.floor(); x++) {
              final i = (y * frame.width + x) * 4;
              if (pixels.getUint8(i) > 240 &&
                  pixels.getUint8(i + 1) > 240 &&
                  pixels.getUint8(i + 2) > 240) {
                whitePixels++;
              }
            }
          }
          expect(whitePixels, greaterThan(100));
        }
      } finally {
        frame.dispose();
      }
    });
    await tester.tap(find.byKey(const ValueKey('buckme-splash')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('buckme-splash')), findsNothing);
    final loginBackdrop = find.byType(BuckMeBackdrop);
    expect(loginBackdrop, findsOneWidget);
    final loginScaffold = find.descendant(
      of: loginBackdrop,
      matching: find.byType(Scaffold),
    );
    expect(
      tester.widget<Scaffold>(loginScaffold).backgroundColor,
      Colors.transparent,
    );

    expect(find.bySemanticsLabel('BuckMe'), findsOneWidget);
    expect(find.byTooltip('Endereço da API'), findsNothing);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('E-mail ou BuckTag'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });

  testWidgets('keeps the branded loading layout within a short viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(560, 280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(home: BuckMeLoading(message: 'Carregando sua conta…')),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('startup-glyph'))).height,
      lessThan(148),
    );
    expect(find.text('Carregando sua conta…'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final succeeds in [true, false]) {
    testWidgets(
      'shows branded sign-in loading and restores the screen (success: $succeeds)',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final api = _DeferredLoginApi();
        await tester.pumpWidget(BuckMeApp(createApi: (_) => api));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, 'jason.duval');
        await tester.enterText(
          find.byType(TextFormField).last,
          'test-password',
        );
        await tester.tap(find.text('Entrar'));
        await tester.pump();

        expect(find.text('Entrando no BuckMe…'), findsOneWidget);
        expect(find.bySemanticsLabel('BuckMe'), findsOneWidget);
        expect(find.text('Entrar'), findsNothing);

        if (succeeds) {
          api.login.complete('test-token');
          await tester.pump();
          await tester.pump();
          expect(find.text('Carregando sua conta…'), findsOneWidget);
          api.accountLoaded.complete();
          await tester.pumpAndSettle();
          expect(find.text('Carregando sua conta…'), findsNothing);
          expect(find.text(r'$4.250'), findsOneWidget);
        } else {
          api.login.completeError(const ApiException(401));
          await tester.pumpAndSettle();
          expect(find.text('Entrando no BuckMe…'), findsNothing);
          expect(
            find.text('Acesso negado. Confira seu login e sua senha.'),
            findsOneWidget,
          );
          expect(find.text('Entrar'), findsOneWidget);
        }
      },
    );
  }

  for (final expires in [false, true]) {
    testWidgets(
      'restores a saved session and clears it on logout or expiry (expiry: $expires)',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        const channel = MethodChannel('buckme/session');
        Map<String, String>? saved;
        messenger.setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'read':
              return saved;
            case 'save':
              saved = Map<String, String>.from(call.arguments as Map);
            case 'clear':
              saved = null;
          }
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

        final api = _StoredSessionApi();
        await tester.pumpWidget(BuckMeApp(createApi: (_) => api));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, 'jason.duval');
        await tester.enterText(
          find.byType(TextFormField).last,
          'test-password',
        );
        await tester.tap(find.text('Entrar'));
        await tester.pumpAndSettle();
        expect(api.signIns, 1);
        expect(saved, {'address': api.base.toString(), 'token': 'saved-token'});

        await tester.pumpWidget(const SizedBox());
        api.expired = expires;
        await tester.pumpWidget(
          BuckMeApp(
            createApi: (address) {
              expect(address, api.base.toString());
              return api;
            },
          ),
        );
        await tester.pumpAndSettle();
        expect(api.signIns, 1);

        if (expires) {
          expect(
            find.text('A sessão expirou. Entre novamente.'),
            findsOneWidget,
          );
        } else {
          expect(find.byType(BuckMeDashboard), findsOneWidget);
          expect(find.text('Sair'), findsNothing);
          await tester.tap(find.byTooltip('Menu do perfil'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Sair'));
          await tester.pumpAndSettle();
        }
        expect(saved, isNull);
        expect(find.text('Entrar'), findsOneWidget);
      },
    );
  }

  testWidgets('shows the dashboard on a narrow device', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buckMeTheme(),
        home: BuckMeDashboard(
          api: _PreviewApi(),
          token: 'test',
          onSignOut: () {},
          onExpired: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final appBarLogo = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(BuckMeGlyph),
    );
    expect(find.byType(NavigationBar), findsNothing);
    expect(appBarLogo, findsOneWidget);
    expect(find.text(r'$4.250'), findsOneWidget);
    final savingsButton = find.widgetWithText(
      OutlinedButton,
      'Poupança Familiar',
    );
    expect(savingsButton, findsOneWidget);
    final mascotStage = find.byType(BuckMeMascot);
    final starterImage = find.descendant(
      of: mascotStage,
      matching: find.byType(Image),
    );
    expect(tester.getSize(mascotStage).height, greaterThan(204));
    expect(tester.getSize(starterImage).height, 112);
    expect(tester.getCenter(starterImage), tester.getCenter(mascotStage));
    expect(find.text('Vantagens').hitTestable(), findsOneWidget);
    expect(find.text('BuckPix').hitTestable(), findsNothing);
    expect(
      find.text('1 transação pendente aguardando').hitTestable(),
      findsNothing,
    );
    await tester.tap(find.text('Ocultar'));
    await tester.pumpAndSettle();
    expect(find.text(r'$4.250'), findsNothing);
    final perks = find.text('Vantagens');
    final quickActions = find.text('BuckPix');
    await tester.scrollUntilVisible(quickActions, 180);
    expect(
      tester.getTopLeft(perks).dy,
      lessThan(tester.getTopLeft(quickActions).dy),
    );
    await tester.scrollUntilVisible(find.text('Histórico'), 200);
    await tester.ensureVisible(find.text('Histórico'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Histórico'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Extrato')),
      findsOneWidget,
    );
    expect(find.byTooltip('Voltar'), findsOneWidget);
    expect(appBarLogo, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'navigates across internal screens using top-left back arrow without a bottom bar',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buckMeTheme(),
          home: BuckMeDashboard(
            api: _PreviewApi(),
            token: 'test',
            onSignOut: () {},
            onExpired: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final appBarLogo = find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(BuckMeGlyph),
      );

      // Home has BuckMe logo in AppBar and no bottom NavigationBar
      expect(find.byType(NavigationBar), findsNothing);
      expect(appBarLogo, findsOneWidget);

      // Pending banner opens crimson Pending Transaction screen with back chevron
      final pending = find.text('1 transação pendente aguardando');
      await tester.scrollUntilVisible(pending, 220);
      await tester.ensureVisible(pending);
      await tester.pumpAndSettle();
      expect(find.text('1 transação pendente aguardando'), findsOneWidget);
      await tester.tap(find.text('1 transação pendente aguardando'));
      await tester.pumpAndSettle();
      expect(find.text('Transação pendente'), findsOneWidget);
      expect(find.text('Randy'), findsOneWidget);
      expect(appBarLogo, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      expect(appBarLogo, findsOneWidget);

      // Checking Account -> Buck Yourself -> Valor -> back to Poupança família -> back to Home
      await tester.scrollUntilVisible(find.text('Conta Corrente'), -220);
      await tester.ensureVisible(find.text('Conta Corrente'));
      await tester.pumpAndSettle();
      expect(find.text(r'Limite $15.000'), findsNothing);
      expect(find.text(r'Limite $15K'), findsNothing);
      await tester.tap(find.text('Conta Corrente'));
      await tester.pumpAndSettle();
      expect(find.text(r'Limite $15.000'), findsOneWidget);
      expect(find.text('Pagar alguém'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Buck Yourself'));
      await tester.pumpAndSettle();
      expect(find.text('Valor'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      expect(find.text('Poupança família'), findsOneWidget);
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      expect(appBarLogo, findsOneWidget);

      // BuckPix and Cartão open from Home quick actions with back chevron
      await tester.scrollUntilVisible(find.text('BuckPix'), 200);
      await tester.tap(find.text('BuckPix'));
      await tester.pumpAndSettle();
      expect(find.text('Enviar BuckPix agora'), findsOneWidget);
      expect(find.byTooltip('Voltar'), findsOneWidget);
      expect(appBarLogo, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Cartão Virtual'), 200);
      await tester.tap(find.text('Cartão Virtual'));
      await tester.pumpAndSettle();
      expect(find.text('▭ Cartão Virtual'), findsOneWidget);
      expect(find.byTooltip('Voltar'), findsOneWidget);
      expect(appBarLogo, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('gold uses the same single coin mascot as silver', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    for (final tier in ['HUSTLER', 'VICE_VIP']) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BuckMeMascot(
              tier: tier,
              image: 'vice_vip.jpg',
              background: bmSurfaceSoft,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('coin-mascot')), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    }
  });

  testWidgets('plays the mascot landing and tap sounds', (tester) async {
    const channel = MethodChannel('buckme/sfx');
    final calls = <Object?>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => calls.add(call.arguments),
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BuckMeMascot(
            tier: 'STARTER',
            image: 'starter_cutout.png',
            background: bmSurfaceSoft,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(calls, ['thud']);
    await tester.pump(const Duration(milliseconds: 450));
    await tester.tap(find.byType(BuckMeMascot));
    await tester.pump();
    expect(calls, ['thud', 'tap']);
    await tester.pump(const Duration(milliseconds: 370));
    expect(calls, ['thud', 'tap', 'thud']);
  });

  test('localizes API errors and generated account messages', () {
    expect(
      const ApiException(422, code: 'INSUFFICIENT_FUNDS').message,
      startsWith('Saldo insuficiente na conta corrente.'),
    );
    expect(
      const ApiException(404, code: 'RECIPIENT_NOT_FOUND').message,
      contains('Destinatário não encontrado'),
    );
    expect(
      const ApiException(500, code: 'UNKNOWN').message,
      startsWith('Não foi possível concluir a operação.'),
    );
    expect(localizedDescription('BuckPix transfer'), 'Transferência BuckPix');
    expect(
      localizedDescription('High-roller bonus (requires Tier 2+)'),
      'Bônus de figurão (a partir do nível 2)',
    );
    expect(localizedDescription('Lunch with Lucia'), 'Lunch with Lucia');
    expect(
      localizedTierLabel('Chapter 1 · Starter'),
      'Capítulo 1 · Um Buckado Pobre',
    );
  });

  for (final isSavings in [false, true]) {
    testWidgets('requires confirmation before sending (savings: $isSavings)', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      tester.view.physicalSize = const Size(390, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = _ConfirmationApi();
      final (account, _) = await api.overview('test');
      account['savingsLocked'] = true;
      await tester.pumpWidget(
        MaterialApp(
          theme: buckMeTheme(),
          home: isSavings
              ? BuckMeSavingsTab(
                  api: api,
                  token: 'test',
                  account: account,
                  initialView: SavingsView.amount,
                  onAccountUpdated: () async => account,
                  onOpenLedger: () {},
                )
              : BuckMeTransferTab(
                  api: api,
                  token: 'test',
                  account: account,
                  onAccountUpdated: () async => account,
                ),
        ),
      );
      await tester.pumpAndSettle();
      if (!isSavings) {
        await tester.enterText(find.byType(TextField).at(0), '@lucia.caminos');
        await tester.enterText(find.byType(TextField).at(1), '100');
      }
      final send = find
          .text(isSavings ? 'Buck Yourself' : 'Enviar BuckPix agora')
          .last;
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pumpAndSettle();

      final sheet = find.byType(BottomSheet);
      expect(
        find.text(isSavings ? 'Confirmar Buck Yourself' : 'Confirmar BuckPix'),
        findsOneWidget,
      );
      expect(
        find.text(
          isSavings ? 'Para: Poupança Familiar' : 'Para: @lucia.caminos',
        ),
        findsOneWidget,
      );
      expect(find.text(r'$100,00'), findsOneWidget);
      if (isSavings) {
        expect(
          find.textContaining('Sua poupança está trancada.'),
          findsOneWidget,
        );
      }
      expect(api.sent, isEmpty);
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Cancelar')),
      );
      await tester.pumpAndSettle();
      expect(api.sent, isEmpty);

      await tester.tap(send);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Confirmar')),
      );
      await tester.pumpAndSettle();
      expect(api.sent, [
        isSavings ? ('poupança', 100.0) : ('@lucia.caminos', 100.0),
      ]);
    });
  }

  testWidgets('steps savings deposit amount strictly by 100 increments', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final api = _PreviewApi();
    final (account, _) = await api.overview('test');
    await tester.pumpWidget(
      MaterialApp(
        theme: buckMeTheme(),
        home: BuckMeSavingsTab(
          api: api,
          token: 'test',
          account: account,
          initialView: SavingsView.amount,
          onAccountUpdated: () async => account,
          onOpenLedger: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('100'), findsOneWidget);
    expect(find.text('Mínimo'), findsOneWidget);

    await tester.tap(find.byTooltip(r'Aumentar $100'));
    await tester.pumpAndSettle();
    expect(find.text('200'), findsOneWidget);
    expect(find.text(r'± $100'), findsOneWidget);

    await tester.tap(find.byTooltip(r'Aumentar $100'));
    await tester.pumpAndSettle();
    expect(find.text('300'), findsOneWidget);

    await tester.tap(find.byTooltip(r'Diminuir $100'));
    await tester.pumpAndSettle();
    expect(find.text('200'), findsOneWidget);
  });

  test('maps checking card colors to GTA VI account tiers', () {
    final starter = checkingCardThemeFor('STARTER', 15000);
    final silver = checkingCardThemeFor('HUSTLER', 100000);
    final gold = checkingCardThemeFor('VICE_VIP', 500000);
    final black = checkingCardThemeFor('PREMIUM_BLACK', 2000000);

    expect(starter.gradient.first, const Color(0xff542ed6));
    expect(starter.premium, isFalse);
    expect(silver.gradient.first, const Color(0xffeef2f8));
    expect(silver.premium, isFalse);
    expect(gold.foreground, Colors.white);
    expect(gold.watermarkHighlight, isNotNull);
    for (final color in gold.gradient) {
      expect(1.05 / (color.computeLuminance() + .05), greaterThan(4.5));
    }
    expect(silver.watermarkHighlight, isNull);
    expect(gold.premium, isFalse);
    expect(black.gradient.first, const Color(0xff1b1b20));
    expect(black.premium, isTrue);
  });

  testWidgets(
    'switches startup splash and native icon branding for PREMIUM_BLACK tier',
    (tester) async {
      const channel = MethodChannel('buckme/branding');
      final calls = <(String, Object?)>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add((call.method, call.arguments));
        return null;
      });
      addTearDown(() async {
        await BuckMeBranding.setPremium(false);
        messenger.setMockMethodCallHandler(channel, null);
      });

      await BuckMeBranding.syncFromAccount({
        'tier': 'PREMIUM_BLACK',
        'checkingLimit': 2000000,
      });
      expect(BuckMeBranding.isPremium.value, isTrue);
      expect(calls.last, ('setPremium', true));

      await tester.pumpWidget(
        const MaterialApp(home: BuckMeLoading(message: 'Carregando…')),
      );
      expect(find.text('PREMIUM'), findsOneWidget);

      await BuckMeBranding.reset();
      await tester.pump();
      expect(BuckMeBranding.isPremium.value, isFalse);
      expect(find.text('PREMIUM'), findsNothing);
    },
  );

  test('formats dollars with Brazilian digit separators', () {
    expect(formatMoney(104070), r'$104.070');
    expect(formatMoney(104070.25, cents: true), r'$104.070,25');
  });

  test('restricts cleartext connections to private IPv4 addresses', () {
    expect(BuckMeApi('http://192.168.1.70:8089').base.port, 8089);
    expect(() => BuckMeApi('http://8.8.8.8:8089'), throwsFormatException);
    expect(
      () => BuckMeApi('http://192.168.1.70@8.8.8.8'),
      throwsFormatException,
    );
  });
}

class _PreviewApi extends BuckMeApi {
  _PreviewApi() : super('http://192.168.1.70:8089');

  @override
  Future<(Json, List<Json>)> overview(String token) async => (
    {
      'fullName': 'Jason Duval',
      'buckTag': 'jason.duval',
      'tier': 'STARTER',
      'checkingBalance': 4250,
      'checkingLimit': 15000,
      'savingsBalance': 6500,
      'nextTierRequiredSavings': 10000,
      'pocketCash': 3400,
    },
    <Json>[],
  );

  @override
  Future<List<Json>> pendingTransactions(String token) async => [
    {
      'id': 'p-1',
      'senderName': 'Randy',
      'senderTag': 'randy.vc',
      'senderAvatarColor': '#5B32D6',
      'amount': 10000,
      'description': 'Vice Docks delivery cut',
      'status': 'PENDING',
    },
  ];

  @override
  Future<Json> virtualCard(String token) async => {
    'id': 'c-1',
    'holderName': 'JASON DUVAL',
    'cardNumber': '4690 8821 4409 3051',
    'maskedNumber': '4690 •••• •••• 3051',
    'cvv': '619',
    'expiryMonth': 8,
    'expiryYear': 2030,
    'spendingLimit': 7500,
    'frozen': false,
    'blackCard': false,
  };
}

class _DeferredLoginApi extends _PreviewApi {
  final login = Completer<String>();
  final accountLoaded = Completer<void>();

  @override
  Future<String> signIn(String identifier, String password) => login.future;

  @override
  Future<(Json, List<Json>)> overview(String token) async {
    await accountLoaded.future;
    return super.overview(token);
  }
}

class _StoredSessionApi extends _PreviewApi {
  int signIns = 0;
  bool expired = false;

  @override
  Future<String> signIn(String identifier, String password) async {
    signIns++;
    return 'saved-token';
  }

  @override
  Future<(Json, List<Json>)> overview(String token) {
    expect(token, 'saved-token');
    if (expired) return Future.error(const ApiException(401));
    return super.overview(token);
  }
}

class _ConfirmationApi extends _PreviewApi {
  final sent = <(String, double)>[];

  @override
  Future<Json> buckYourself(String token, double amount) async {
    sent.add(('poupança', amount));
    throw const ApiException(422, code: 'INSUFFICIENT_FUNDS');
  }

  @override
  Future<Json> transferBuckPix(
    String token, {
    required String recipient,
    required double amount,
    String description = '',
  }) async {
    sent.add((recipient, amount));
    throw const ApiException(422, code: 'INSUFFICIENT_FUNDS');
  }
}
