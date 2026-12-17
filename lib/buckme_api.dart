import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'buckme_messages.dart';

typedef Json = Map<String, dynamic>;

class ApiException implements Exception {
  const ApiException(this.status, {this.code});
  final int status;
  final String? code;

  String get message =>
      apiErrorMessages[code] ??
      switch (status) {
        400 || 422 => 'Confira os dados da operação e tente de novo.',
        401 => 'Acesso negado. Confira seu login e sua senha.',
        403 => 'Você não tem permissão para realizar essa operação.',
        404 => 'Não encontramos o que você procurava.',
        409 =>
          'A operação está em conflito com os dados atuais. Atualize a tela.',
        429 => 'Foram muitas tentativas. Aguarde um momento e tente de novo.',
        _ => 'Não foi possível concluir a operação. Confira suas movimentações antes de tentar de novo.',
      };
}

class BuckMeApi {
  BuckMeApi(String address) : base = _parseAddress(address);

  final Uri base;
  static const _timeout = Duration(seconds: 8);
  static const _signInResponseTimeout = Duration(seconds: 75);
  static final _rng = Random.secure();

  static Uri _parseAddress(String address) {
    final uri = Uri.tryParse(address.trim());
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw const FormatException('Informe a URL da API, incluindo a porta.');
    }

    if (uri.scheme == 'http') {
      final ip = InternetAddress.tryParse(uri.host);
      if (ip == null || ip.type != InternetAddressType.IPv4) {
        throw const FormatException('Para HTTP, informe o IP privado da API.');
      }
      final [a, b, _, _] = ip.rawAddress;
      if (!(a == 10 ||
          a == 172 && b >= 16 && b <= 31 ||
          a == 192 && b == 168)) {
        throw const FormatException(
          'HTTP está disponível para IPs da rede local.',
        );
      }
    }
    return uri;
  }

  Future<String> signIn(String identifier, String password) async {
    final response = await _requestJson(
      'POST',
      '/api/auth/login',
      body: {'identifier': identifier, 'password': password},
      responseTimeout: _signInResponseTimeout,
    );
    return response['token'] as String;
  }

  Future<(Json, List<Json>)> overview(String token) async {
    final results = await Future.wait<dynamic>([
      _requestJson('GET', '/api/account/me', token: token),
      _requestJson(
        'GET',
        '/api/transactions',
        token: token,
        query: {'size': '25'},
      ),
    ]);
    final account = results[0] as Json;
    final statement = results[1] as Json;
    return (account, (statement['items'] as List<dynamic>).cast<Json>());
  }

  Future<List<Json>> statement(
    String token, {
    String filter = 'ALL',
    int size = 40,
  }) async {
    final res = await _requestJson(
      'GET',
      '/api/transactions',
      token: token,
      query: {'filter': filter, 'size': '$size'},
    );
    return (res['items'] as List<dynamic>).cast<Json>();
  }

  Future<List<Json>> pendingTransactions(String token) async {
    final raw = await _requestRaw(
      'GET',
      '/api/transactions/pending',
      token: token,
    );
    if (raw is List) return raw.cast<Json>();
    return const [];
  }

  Future<Json> claimPending(String token, String id) =>
      _requestJson('POST', '/api/transactions/pending/$id/claim', token: token);

  Future<void> declinePending(String token, String id) async {
    await _requestRaw(
      'POST',
      '/api/transactions/pending/$id/decline',
      token: token,
    );
  }

  Future<Json> lookupRecipient(String token, String query) => _requestJson(
    'GET',
    '/api/account/lookup',
    token: token,
    query: {'q': query},
  );

  Future<Json> transferBuckPix(
    String token, {
    required String recipient,
    required double amount,
    String description = '',
  }) => _requestJson(
    'POST',
    '/api/transactions/buckpix',
    token: token,
    idempotent: true,
    body: {
      'recipient': recipient,
      'amount': amount,
      'description': description,
    },
  );

  Future<Json> buckYourself(String token, double amount) => _requestJson(
    'POST',
    '/api/transactions/buck-yourself',
    token: token,
    idempotent: true,
    body: {'amount': amount},
  );

  Future<Json> withdrawSavings(String token, double amount) => _requestJson(
    'POST',
    '/api/transactions/savings/withdraw',
    token: token,
    idempotent: true,
    body: {'amount': amount},
  );

  Future<Json> updateSavingsLock(String token, bool locked) => _requestJson(
    'PATCH',
    '/api/account/savings-lock',
    token: token,
    body: {'locked': locked},
  );

  Future<Json> atmDeposit(String token, double amount) => _requestJson(
    'POST',
    '/api/transactions/atm/deposit',
    token: token,
    idempotent: true,
    body: {'amount': amount},
  );

  Future<Json> atmWithdraw(String token, double amount) => _requestJson(
    'POST',
    '/api/transactions/atm/withdraw',
    token: token,
    idempotent: true,
    body: {'amount': amount},
  );

  Future<Json> claimStreetPayout(String token, double amount) => _requestJson(
    'POST',
    '/api/transactions/atm/payout',
    token: token,
    body: {'amount': amount},
  );

  Future<Json> virtualCard(String token) =>
      _requestJson('GET', '/api/card', token: token);

  Future<Json> setCardFrozen(String token, bool frozen) => _requestJson(
    'PATCH',
    '/api/card/freeze',
    token: token,
    body: {'frozen': frozen},
  );

  Future<Json> updateCardLimit(String token, double spendingLimit) =>
      _requestJson(
        'PATCH',
        '/api/card/limit',
        token: token,
        body: {'spendingLimit': spendingLimit},
      );

  Future<Json> rotateCardCvv(String token) =>
      _requestJson('POST', '/api/card/rotate-cvv', token: token);

  Future<Json> _requestJson(
    String method,
    String path, {
    Json? body,
    String? token,
    Map<String, String>? query,
    bool idempotent = false,
    Duration responseTimeout = _timeout,
  }) async {
    final decoded = await _requestRaw(
      method,
      path,
      body: body,
      token: token,
      query: query,
      idempotent: idempotent,
      responseTimeout: responseTimeout,
    );
    return decoded as Json;
  }

  Future<Object?> _requestRaw(
    String method,
    String path, {
    Json? body,
    String? token,
    Map<String, String>? query,
    bool idempotent = false,
    Duration responseTimeout = _timeout,
  }) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final uri = base.replace(path: path, queryParameters: query);
      final request = await client.openUrl(method, uri).timeout(_timeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (idempotent) {
        final key =
            'mob-${DateTime.now().microsecondsSinceEpoch}-${_rng.nextInt(1 << 30)}';
        request.headers.set('Idempotency-Key', key);
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(responseTimeout);
      final text = await utf8.decoder.bind(response).join().timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        String? code;
        try {
          final parsed = jsonDecode(text);
          if (parsed is Map && parsed['errorCode'] is String) {
            code = parsed['errorCode'] as String;
          }
        } on FormatException {
          // Proxy and server errors may have an empty or non-JSON body.
        }
        if (code == null && response.statusCode == 401 && token != null) {
          code = 'SESSION_EXPIRED';
        }
        throw ApiException(response.statusCode, code: code);
      }
      if (text.trim().isEmpty) return null;
      return jsonDecode(text);
    } finally {
      client.close(force: true);
    }
  }
}

String connectionMessage(Object error) => switch (error) {
  ApiException() => error.message,
  TimeoutException() =>
    'O BuckMe demorou para responder. Tente novamente em instantes.',
  SocketException() =>
    'Sem conexão com o BuckMe. Confira sua conexão com a internet.',
  _ => 'O BuckMe não conseguiu carregar os dados. Tente novamente.',
};
