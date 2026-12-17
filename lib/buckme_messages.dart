const apiErrorMessages = <String, String>{
  'INVALID_CREDENTIALS': 'Acesso negado. Confira seu login e sua senha.',
  'SESSION_EXPIRED': 'A sessão expirou. Entre novamente.',
  'VALIDATION_ERROR': 'Confira os dados informados e tente de novo.',
  'INVALID_AMOUNT': 'Informe um valor acima de zero.',
  'EMAIL_IN_USE': 'Este e-mail já está cadastrado. Tente entrar na conta.',
  'BUCKTAG_TAKEN': 'Este BuckTag já está em uso. Escolha outro.',
  'ACCOUNT_NOT_FOUND': 'Conta não encontrada. Entre novamente e tente de novo.',
  'CARD_NOT_FOUND': 'Cartão virtual não encontrado. Atualize a tela.',
  'RECIPIENT_NOT_FOUND':
      'Destinatário não encontrado. Confira o BuckTag ou e-mail.',
  'SELF_TRANSFER':
      'Essa conta é sua. Use Buck Yourself para guardar dinheiro na poupança.',
  'INSUFFICIENT_FUNDS': 'Saldo insuficiente na conta corrente. Seu otimismo foi aprovado. O dinheiro, não.',
  'INSUFFICIENT_SAVINGS': 'O cofre não tem saldo para esse saque. Seu eu do futuro está julgando em silêncio.',
  'INSUFFICIENT_POCKET_CASH': 'Falta dinheiro no bolso para esse depósito. Fiapo tem uma cotação péssima.',
  'SAVINGS_LOCKED':
      'Destranque a poupança antes de sacar. Seu eu de ontem foi convincente.',
  'CHECKING_LIMIT_EXCEEDED':
      'A operação ultrapassa o limite da sua conta corrente.',
  'RECIPIENT_LIMIT_EXCEEDED':
      'O BuckPix ultrapassaria o limite da conta de destino.',
  'POCKET_LIMIT_EXCEEDED':
      'Bolsos cheios. Deposite dinheiro no caixa primeiro.',
  'PAYOUT_TOO_HIGH': r'O máximo por pagamento de rua é US$ 15 mil.',
  'CARD_LIMIT_EXCEEDS_TIER':
      'Escolha um limite de cartão dentro do teto da sua conta.',
  'PENDING_NOT_FOUND':
      'Pagamento indisponível. Atualize a lista de pendências.',
  'ALREADY_RESOLVED':
      'Esse pagamento já foi resolvido. Déjà-vu não paga duas vezes.',
};

String? localizedTierLabel(Object? label) => switch (label) {
  'Chapter 1 · Starter' => 'Capítulo 1 · Um Buckado Pobre',
  'Chapter 2 · Hustler' => 'Capítulo 2 · No Buck do Rolê',
  'Chapter 3 · Vice VIP' => 'Capítulo 3 · Vice VIP',
  'Chapter 4 · BuckMe Black' => 'Capítulo 4 · BuckMe Black',
  String text when text.isNotEmpty => text,
  _ => null,
};

String transactionLabel(Object? type) => switch (type) {
  'BUCKPIX_SENT' => 'BuckPix enviado',
  'BUCKPIX_RECEIVED' => 'BuckPix recebido',
  'BUCK_YOURSELF' => 'Buck Yourself',
  'SAVINGS_WITHDRAW' => 'Saque da poupança',
  'ATM_DEPOSIT' => 'Depósito no caixa eletrônico',
  'ATM_WITHDRAW' => 'Saque no caixa eletrônico',
  'WELCOME_BONUS' => 'Bônus de boas-vindas',
  _ => 'Movimentação',
};

// Translate known system and demo text on display while preserving stored notes.
String? localizedDescription(Object? value) => switch (value) {
  'BuckPix transfer' => 'Transferência BuckPix',
  'Buck Yourself · Family Savings deposit' =>
    'Buck Yourself · Depósito na poupança',
  'Emergency withdrawal from Family Savings' =>
    'Saque de emergência da poupança',
  'Cash deposited from pocket via ATM' =>
    'Dinheiro do bolso depositado no caixa eletrônico',
  'Cash withdrawn to pocket via ATM' => 'Dinheiro sacado no caixa eletrônico',
  'Claimed pending BuckMe payout' => 'Pagamento pendente aceito',
  "Fleeca rejected you. We didn't. Welcome to BuckMe!" =>
    'O Fleeca te recusou. A gente abriu a conta. Bem-vindo ao BuckMe!',
  'Fleeca said no. BuckMe said yes.' =>
    'O Fleeca disse não. O BuckMe disse sim.',
  'Cash deposited after Key Lento job' =>
    'Depósito em dinheiro após o trabalho em Key Lento',
  'Stashed for Chapter 2 Hustler upgrade' =>
    'Dinheiro guardado para subir ao capítulo 2',
  'RydeMe & gas split' => 'Rateio do RydeMe e da gasolina',
  'Vice Docks delivery cut' => 'Parte da entrega nas docas de Vice',
  'High-roller bonus (requires Tier 2+)' =>
    'Bônus de figurão (a partir do nível 2)',
  'Leonida Keys salvage' => 'Resgate de carga nas ilhas de Leonida',
  'Quick courier payout' => 'Pagamento por entrega rápida',
  'Starfish Island split' => 'Divisão da parte de Starfish Island',
  String text when text.trim().isNotEmpty => text,
  _ => null,
};

String? localizedCounterparty(Object? value) => switch (value) {
  'BuckMe Welcome Perk' => 'Bônus de boas-vindas BuckMe',
  'Family Savings Vault' => 'Cofre da Poupança Familiar',
  'Leonida ATM #407' => 'Caixa eletrônico de Leonida #407',
  'Leonida ATM #102' => 'Caixa eletrônico de Leonida #102',
  String text when text.trim().isNotEmpty => text,
  _ => null,
};
