// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get lnbitsWalletOption => 'LNbits';

  @override
  String get lnbitsConnectionInstructions =>
      'No LNbits, escolha a carteira que pretende ligar, abra-a, clique em Documentação da API e copie a chave de administrador. Cole-a abaixo:';

  @override
  String get lnbitsAdminKey => 'Chave de administrador LNbits';

  @override
  String get lnbitsKeyType => 'Tipo de chave LNbits';

  @override
  String get lnbitsInvoiceReadKey => 'Chave de fatura/leitura LNbits';

  @override
  String get lnbitsReadOnlyDescription =>
      'Carteira apenas para receber: consulte saldo e histórico e crie faturas. O envio de pagamentos está desativado.';

  @override
  String get lnbitsUrl => 'URL do LNbits';

  @override
  String get lnbitsCredentialsRequired =>
      'Introduza a chave de administrador e o URL do LNbits.';

  @override
  String get lnbitsWalletAdded => 'Carteira LNbits adicionada';

  @override
  String get walletDetailWalletId => 'ID da carteira';

  @override
  String get saveBackupToFile => 'Guardar cópia num ficheiro';

  @override
  String get backupSavedToFile => 'Cópia guardada num ficheiro';

  @override
  String get restoreFromFile => 'Restaurar de um ficheiro';

  @override
  String get backupFileReadFailed =>
      'Não foi possível ler o ficheiro de cópia selecionado.';

  @override
  String get fetchingWalletConnectionInfo =>
      'A obter informações de ligação da carteira…';

  @override
  String get createAccount => 'Criar a sua conta';

  @override
  String get newHere => 'É novo aqui?';

  @override
  String get nostrAddress => 'Endereço Nostr';

  @override
  String get publicKey => 'Chave pública';

  @override
  String get privateKey => 'Chave privada (insegura)';

  @override
  String get browserExtension => 'Extensão do navegador';

  @override
  String get connect => 'Ligar';

  @override
  String get install => 'Instalar';

  @override
  String get logout => 'Terminar sessão';

  @override
  String get nostrAddressHint => 'nome@exemplo.com';

  @override
  String get invalidAddress => 'Endereço inválido';

  @override
  String get unableToConnect => 'Não foi possível estabelecer ligação';

  @override
  String get publicKeyHint => 'npub1...';

  @override
  String get privateKeyHint => 'nsec1...';

  @override
  String get newToNostr => 'Novo no Nostr?';

  @override
  String get getStarted => 'Começar';

  @override
  String get bunker => 'Bunker';

  @override
  String get bunkerAuthentication => 'Autenticação Bunker';

  @override
  String tapToOpen(String url) {
    return 'Toque para abrir: $url';
  }

  @override
  String get showNostrConnectQrcode => 'Mostrar código QR do Nostr Connect';

  @override
  String get loginWithSignerApp => 'Iniciar sessão com app de assinatura';

  @override
  String get nostrConnectUrl => 'URL de ligação Nostr';

  @override
  String get copy => 'Copiar';

  @override
  String get addAccount => 'Adicionar conta';

  @override
  String get readOnly => 'Só de leitura';

  @override
  String get nsec => 'Nsec';

  @override
  String get extension => 'Extensão';

  @override
  String get userMetadata => 'Metadados do utilizador';

  @override
  String get shortTextNote => 'Nota de texto curta';

  @override
  String get recommendRelay => 'Recomendar relay';

  @override
  String get follows => 'Seguidos';

  @override
  String get encryptedDirectMessages => 'Mensagens diretas cifradas';

  @override
  String get eventDeletionRequest => 'Pedido de eliminação de evento';

  @override
  String get repost => 'Republicação';

  @override
  String get reaction => 'Reação';

  @override
  String get badgeAward => 'Atribuição de badge';

  @override
  String get chatMessage => 'Mensagem de chat';

  @override
  String get groupChatThreadedReply => 'Resposta em fio de chat de grupo';

  @override
  String get thread => 'Fio';

  @override
  String get groupThreadReply => 'Resposta em fio de grupo';

  @override
  String get seal => 'Selo';

  @override
  String get directMessage => 'Mensagem direta';

  @override
  String get fileMessage => 'Mensagem de ficheiro';

  @override
  String get genericRepost => 'Republicação genérica';

  @override
  String get reactionToWebsite => 'Reação a um site';

  @override
  String get picture => 'Imagem';

  @override
  String get videoEvent => 'Evento de vídeo';

  @override
  String get shortFormPortraitVideoEvent => 'Evento de vídeo vertical curto';

  @override
  String get internalReference => 'Referência interna';

  @override
  String get externalReference => 'Referência externa';

  @override
  String get hardcopyReference => 'Referência em papel';

  @override
  String get promptReference => 'Referência de prompt';

  @override
  String get channelCreation => 'Criação de canal';

  @override
  String get channelMetadata => 'Metadados do canal';

  @override
  String get channelMessage => 'Mensagem do canal';

  @override
  String get channelHideMessage => 'Ocultar mensagem do canal';

  @override
  String get channelMuteUser => 'Silenciar utilizador do canal';

  @override
  String get requestToVanish => 'Pedido para desaparecer';

  @override
  String get chessPgn => 'Xadrez (PGN)';

  @override
  String get mlsKeyPackage => 'Pacote de chaves MLS';

  @override
  String get mlsWelcome => 'Boas-vindas MLS';

  @override
  String get mlsGroupEvent => 'Evento de grupo MLS';

  @override
  String get mergeRequests => 'Pedidos de merge';

  @override
  String get pollResponse => 'Resposta a sondagem';

  @override
  String get marketplaceBid => 'Licitação do marketplace';

  @override
  String get marketplaceBidConfirmation =>
      'Confirmação de licitação do marketplace';

  @override
  String get openTimestamps => 'OpenTimestamps';

  @override
  String get giftWrap => 'Embrulho de presente';

  @override
  String get fileMetadata => 'Metadados do ficheiro';

  @override
  String get poll => 'Sondagem';

  @override
  String get comment => 'Comentário';

  @override
  String get voiceMessage => 'Mensagem de voz';

  @override
  String get voiceMessageComment => 'Comentário de mensagem de voz';

  @override
  String get liveChatMessage => 'Mensagem de chat em direto';

  @override
  String get codeSnippet => 'Excerto de código';

  @override
  String get gitPatch => 'Patch Git';

  @override
  String get gitPullRequest => 'Pull request Git';

  @override
  String get gitStatusUpdate => 'Atualização de estado Git';

  @override
  String get gitIssue => 'Issue Git';

  @override
  String get gitIssueUpdate => 'Atualização de issue Git';

  @override
  String get status => 'Estado';

  @override
  String get statusUpdate => 'Atualização de estado';

  @override
  String get statusDelete => 'Eliminação de estado';

  @override
  String get statusReply => 'Resposta de estado';

  @override
  String get problemTracker => 'Rastreador de problemas';

  @override
  String get reporting => 'Denúncia';

  @override
  String get label => 'Etiqueta';

  @override
  String get relayReviews => 'Avaliações de relays';

  @override
  String get aiEmbeddings => 'Embeddings de IA / Listas vetoriais';

  @override
  String get torrent => 'Torrent';

  @override
  String get torrentComment => 'Comentário de torrent';

  @override
  String get coinjoinPool => 'Pool Coinjoin';

  @override
  String get communityPostApproval => 'Aprovação de publicação da comunidade';

  @override
  String get jobRequest => 'Pedido de trabalho';

  @override
  String get jobResult => 'Resultado de trabalho';

  @override
  String get jobFeedback => 'Feedback de trabalho';

  @override
  String get cashuWalletToken => 'Token da carteira Cashu';

  @override
  String get cashuWalletProofs => 'Provas da carteira Cashu';

  @override
  String get cashuWalletHistory => 'Histórico da carteira Cashu';

  @override
  String get geocacheCreate => 'Criar geocache';

  @override
  String get geocacheUpdate => 'Atualizar geocache';

  @override
  String get groupControlEvent => 'Evento de controlo de grupo';

  @override
  String get zapGoal => 'Objetivo de Zap';

  @override
  String get nutzap => 'Nutzap';

  @override
  String get tidalLogin => 'Início de sessão Tidal';

  @override
  String get zapRequest => 'Pedido de Zap';

  @override
  String get zap => 'Zap';

  @override
  String get highlights => 'Destaques';

  @override
  String get muteList => 'Lista de silenciados';

  @override
  String get pinList => 'Lista de fixados';

  @override
  String get relayListMetadata => 'Metadados da lista de relays';

  @override
  String get bookmarkList => 'Lista de favoritos';

  @override
  String get communitiesList => 'Lista de comunidades';

  @override
  String get publicChatsList => 'Lista de chats públicos';

  @override
  String get blockedRelaysList => 'Lista de relays bloqueados';

  @override
  String get searchRelaysList => 'Lista de relays de pesquisa';

  @override
  String get userGroups => 'Grupos de utilizadores';

  @override
  String get favoritesList => 'Lista de favoritos';

  @override
  String get privateEventsList => 'Lista de eventos privados';

  @override
  String get interestsList => 'Lista de interesses';

  @override
  String get mediaFollowsList => 'Lista de media seguidos';

  @override
  String get peopleFollowsList => 'Lista de pessoas seguidas';

  @override
  String get userEmojiList => 'Lista de emojis do utilizador';

  @override
  String get dmRelayList => 'Lista de relays de DM';

  @override
  String get keyPackageRelayList => 'Lista de relays KeyPackage';

  @override
  String get userServerList => 'Lista de servidores do utilizador';

  @override
  String get fileStorageServerList =>
      'Lista de servidores de armazenamento de ficheiros';

  @override
  String get relayMonitorAnnouncement => 'Anúncio de monitor de relay';

  @override
  String get roomPresence => 'Presença na sala';

  @override
  String get proxyAnnouncement => 'Anúncio de proxy';

  @override
  String get transportMethodAnnouncement => 'Anúncio de método de transporte';

  @override
  String get walletInfo => 'Informações da carteira';

  @override
  String get cashuWalletEvent => 'Evento de carteira Cashu';

  @override
  String get lightningPubRpc => 'RPC Lightning Pub';

  @override
  String get clientAuthentication => 'Autenticação do cliente';

  @override
  String get walletRequest => 'Pedido de carteira';

  @override
  String get walletResponse => 'Resposta da carteira';

  @override
  String get nostrConnectEvent => 'Nostr Connect';

  @override
  String get blobsStoredOnMediaservers =>
      'Blobs armazenados em servidores de media';

  @override
  String get httpAuth => 'Autenticação HTTP';

  @override
  String get categorizedPeopleList => 'Lista de pessoas categorizada';

  @override
  String get categorizedBookmarkList => 'Lista de favoritos categorizada';

  @override
  String get categorizedRelayList => 'Lista de relays categorizada';

  @override
  String get bookmarkSets => 'Conjuntos de favoritos';

  @override
  String get curationSets => 'Conjuntos de curadoria';

  @override
  String get videoSets => 'Conjuntos de vídeos';

  @override
  String get kindMuteSets => 'Conjuntos de kinds silenciados';

  @override
  String get profileBadges => 'Badges de perfil';

  @override
  String get badgeDefinition => 'Definição de badge';

  @override
  String get interestSets => 'Conjuntos de interesses';

  @override
  String get createOrUpdateStall => 'Criar ou atualizar banca';

  @override
  String get createOrUpdateProduct => 'Criar ou atualizar produto';

  @override
  String get marketplaceUiUx => 'UI/UX do marketplace';

  @override
  String get productSoldAsAuction => 'Produto vendido em leilão';

  @override
  String get longFormContent => 'Conteúdo longo';

  @override
  String get draftLongFormContent => 'Rascunho de conteúdo longo';

  @override
  String get emojiSets => 'Conjuntos de emojis';

  @override
  String get curatedPublicationItem => 'Item de publicação curada';

  @override
  String get curatedPublicationDraft => 'Rascunho de publicação curada';

  @override
  String get releaseArtifactSets => 'Conjuntos de artefactos de release';

  @override
  String get applicationSpecificData => 'Dados específicos da aplicação';

  @override
  String get relayDiscovery => 'Descoberta de relays';

  @override
  String get appCurationSets => 'Conjuntos de curadoria de apps';

  @override
  String get liveEvent => 'Evento em direto';

  @override
  String get userStatus => 'Estado do utilizador';

  @override
  String get slideSet => 'Conjunto de diapositivos';

  @override
  String get classifiedListing => 'Anúncio classificado';

  @override
  String get draftClassifiedListing => 'Rascunho de anúncio classificado';

  @override
  String get repositoryAnnouncement => 'Anúncio de repositório';

  @override
  String get repositoryStateAnnouncement => 'Anúncio de estado do repositório';

  @override
  String get wikiArticle => 'Artigo wiki';

  @override
  String get redirects => 'Redirecionamentos';

  @override
  String get draftEvent => 'Evento de rascunho';

  @override
  String get linkSet => 'Conjunto de links';

  @override
  String get feed => 'Feed';

  @override
  String get dateBasedCalendarEvent => 'Evento de calendário por data';

  @override
  String get timeBasedCalendarEvent => 'Evento de calendário por hora';

  @override
  String get calendar => 'Calendário';

  @override
  String get calendarEventRsvp => 'RSVP de evento de calendário';

  @override
  String get handlerRecommendation => 'Recomendação de handler';

  @override
  String get handlerInformation => 'Informações do handler';

  @override
  String get softwareApplication => 'Aplicação de software';

  @override
  String get videoView => 'Visualização de vídeo';

  @override
  String get communityDefinition => 'Definição de comunidade';

  @override
  String get geocacheListing => 'Listagem de geocache';

  @override
  String get mintAnnouncement => 'Anúncio de mint';

  @override
  String get mintQuote => 'Cotação de mint';

  @override
  String get peerToPeerOrder => 'Ordem peer-to-peer';

  @override
  String get groupMetadata => 'Metadados do grupo';

  @override
  String get groupAdminMetadata => 'Metadados do admin do grupo';

  @override
  String get groupMemberMetadata => 'Metadados do membro do grupo';

  @override
  String get groupAdminsList => 'Lista de admins do grupo';

  @override
  String get groupMembersList => 'Lista de membros do grupo';

  @override
  String get groupRoles => 'Funções do grupo';

  @override
  String get groupPermissions => 'Permissões do grupo';

  @override
  String get groupChatMessage => 'Mensagem de chat do grupo';

  @override
  String get groupChatThread => 'Fio de chat do grupo';

  @override
  String get groupPinned => 'Fixado do grupo';

  @override
  String get starterPacks => 'Pacotes iniciais';

  @override
  String get mediaStarterPacks => 'Pacotes iniciais de media';

  @override
  String get webBookmarks => 'Favoritos da Web';

  @override
  String unknownEventKind(int kind) {
    return 'Tipo de evento $kind';
  }

  @override
  String get walletsTitle => 'Carteiras';

  @override
  String get recentActivityTitle => 'Atividade recente';

  @override
  String get addCashuWallet => 'Adicionar carteira Cashu';

  @override
  String get addNwcWallet => 'Adicionar carteira NWC';

  @override
  String get addLnurlWallet => 'Adicionar carteira LNURL';

  @override
  String get addCashuTooltip => 'Adicionar carteira Cashu';

  @override
  String get addNwcTooltip => 'Adicionar carteira NWC';

  @override
  String get addLnurlTooltip => 'Adicionar carteira LNURL';

  @override
  String get addCashuWalletTitle => 'Adicionar carteira Cashu';

  @override
  String get enterMintUrl =>
      'Introduza o URL da mint para adicionar uma carteira Cashu.';

  @override
  String get mintUrl => 'URL da mint';

  @override
  String get mintUrlHint => 'https://mint.exemplo.com';

  @override
  String get pleaseEnterMintUrl => 'Introduza um URL da mint';

  @override
  String get cashuWalletAdded => 'Carteira Cashu adicionada com sucesso!';

  @override
  String get failedToAddMint =>
      'Falha ao adicionar a mint. Verifique o URL e tente novamente.';

  @override
  String get addNwcWalletTitle => 'Adicionar carteira NWC';

  @override
  String get faucet => 'Faucet';

  @override
  String get manual => 'Manual';

  @override
  String get nwcFaucetDescription =>
      'Crie uma carteira de teste com sats do faucet NWC.';

  @override
  String get startingBalance => 'Saldo inicial';

  @override
  String get startingBalanceHint => '10000';

  @override
  String get nwcConnectionUri => 'URI de ligação NWC';

  @override
  String get nwcConnectionUriHint => 'nostr+walletconnect://...';

  @override
  String get nwcWalletAdded => 'Carteira NWC adicionada com sucesso!';

  @override
  String nwcFaucetWalletAdded(int balance) {
    return 'Carteira faucet NWC adicionada com $balance sats!';
  }

  @override
  String get invalidFaucetResponse => 'Resposta inválida do faucet';

  @override
  String get errorCreatingWallet => 'Erro ao criar carteira';

  @override
  String get addLnurlWalletTitle => 'Adicionar carteira LNURL';

  @override
  String get enterLnurlIdentifier =>
      'Introduza o seu identificador LNURL (utilizador@dominio.com).';

  @override
  String get lnurlIdentifierHint => 'utilizador@exemplo.com';

  @override
  String get pleaseEnterValidIdentifier =>
      'Introduza um identificador válido (utilizador@dominio.com)';

  @override
  String get lnurlWalletAdded => 'Carteira LNURL adicionada com sucesso!';

  @override
  String get cancel => 'Cancelar';

  @override
  String get add => 'Adicionar';

  @override
  String get send => 'Enviar';

  @override
  String get receive => 'Receber';

  @override
  String get setAsDefaultForReceiving =>
      'Definir como predefinida para receber';

  @override
  String get setAsDefaultForSending => 'Definir como predefinida para enviar';

  @override
  String get defaultForReceiving => 'Predefinida para receber';

  @override
  String get defaultForSending => 'Predefinida para enviar';

  @override
  String get defaultWalletForReceivingTooltip =>
      'Esta carteira é a predefinida para receber pagamentos.';

  @override
  String get defaultWalletForSendingTooltip =>
      'Esta carteira é a predefinida para enviar pagamentos.';

  @override
  String get sendOptionsTitle => 'Opções de envio';

  @override
  String get sendByToken => 'Enviar por token';

  @override
  String get sendByTokenDescription => 'Criar um token Cashu para enviar';

  @override
  String get sendByLightning => 'Enviar por Lightning';

  @override
  String get sendByLightningDescription => 'Pagar uma fatura Lightning';

  @override
  String get payInvoiceTitle => 'Pagar fatura';

  @override
  String get sendToWallet => 'Enviar para uma carteira';

  @override
  String get sendToWalletDescription =>
      'Transferir para outra carteira compatível';

  @override
  String get noCompatibleReceivingWallets =>
      'Nenhuma carteira de receção compatível';

  @override
  String get noCompatibleReceivingWalletsDescription =>
      'Adicione ou ligue outra carteira que possa receber um pagamento suportado por esta carteira.';

  @override
  String get destinationWallet => 'Carteira de destino';

  @override
  String walletTransferSubmitted(String walletName) {
    return 'Pagamento enviado para $walletName';
  }

  @override
  String get invoice => 'Fatura';

  @override
  String get invoiceHint => 'lnbc...';

  @override
  String get pleaseEnterInvoice => 'Introduza uma fatura';

  @override
  String get invoicePaid => 'Fatura paga!';

  @override
  String paymentFailed(String message) {
    return 'Pagamento falhou: $message';
  }

  @override
  String get receiveOptionsTitle => 'Opções de receção';

  @override
  String get receiveByToken => 'Receber por token';

  @override
  String get receiveByTokenDescription => 'Receber um token Cashu';

  @override
  String get receiveByLightning => 'Receber por Lightning';

  @override
  String get receiveByLightningDescription => 'Criar uma fatura Lightning';

  @override
  String get receiveByTokenTitle => 'Receber por token';

  @override
  String get token => 'Token';

  @override
  String get tokenHint => 'Cole o token aqui...';

  @override
  String get pleaseEnterToken => 'Introduza um token';

  @override
  String get tokenReceived => 'Token recebido!';

  @override
  String get createInvoiceTitle => 'Criar fatura';

  @override
  String get amount => 'Montante';

  @override
  String get amountHint => '100';

  @override
  String get pleaseEnterValidAmount => 'Introduza um montante válido';

  @override
  String get tokenCopiedToClipboard =>
      'Token copiado para a área de transferência!';

  @override
  String get invoiceCreatedAndCopied => 'Fatura criada e copiada!';

  @override
  String get invoiceTrackingTitle => 'Fatura Lightning';

  @override
  String get invoiceCreatedMessage => 'Fatura criada e copiada!';

  @override
  String get close => 'Fechar';

  @override
  String get copyAgain => 'Copiar novamente';

  @override
  String get copied => 'Copiado!';

  @override
  String get paymentReceived => 'Pagamento recebido!';

  @override
  String get waitingForPayment => 'A aguardar pagamento...';

  @override
  String get paid => 'Pago!';

  @override
  String get createToken => 'Criar token';

  @override
  String get pay => 'Pagar';

  @override
  String get create => 'Criar';

  @override
  String get pendingTransactions => 'Pendentes';

  @override
  String get backupSeedWarning =>
      'Faça backup da sua frase de recuperação cashu';

  @override
  String get backupSeedTitle => 'Backup da frase de recuperação cashu';

  @override
  String get backupSeedInstructions =>
      'Anote estas palavras em ordem e guarde-as em um lugar seguro. Elas são a única forma de recuperar seus fundos cashu se você perder este dispositivo.';

  @override
  String get backupSeedConfirm =>
      'Anotei minha frase de recuperação e a guardei com segurança';

  @override
  String get backupSeedDone => 'Já fiz o backup';

  @override
  String get reclaimPendingFunds => 'Recuperar fundos pendentes';

  @override
  String get reclaimPendingTitle => 'Recuperar fundos pendentes';

  @override
  String get recentTransactions => 'Transações recentes';

  @override
  String get noRecentTransactions => 'Sem transações recentes';

  @override
  String get noWalletsYet => 'Ainda não existem carteiras';

  @override
  String get noWalletsAvailable => 'Não existem carteiras disponíveis';

  @override
  String get tapToAddWallet => 'Toque em + para adicionar uma';

  @override
  String get delete => 'Eliminar';

  @override
  String error(String message) {
    return 'Erro: $message';
  }

  @override
  String get unknownWalletType => 'Desconhecido';

  @override
  String get cashuWallet => 'Cashu';

  @override
  String get nwcWallet => 'NWC';

  @override
  String get lnurlWallet => 'LNURL';

  @override
  String get nwcWalletSubtitle => 'Carteira NWC';

  @override
  String get balance => 'Saldo';

  @override
  String get sats => 'sats';

  @override
  String get selected => 'SELECIONADO';

  @override
  String get receiveOnlyWallet => 'Carteira apenas para receber';

  @override
  String receiveRange(int min, int max) {
    return 'Receber: $min - $max sats';
  }

  @override
  String get limitsUnavailable => 'Limites indisponíveis';

  @override
  String get tokenCopied => 'Token copiado';

  @override
  String get deleteWalletConfirmation => 'Eliminar carteira?';

  @override
  String get deleteWalletConfirmationMessage =>
      'Tem a certeza de que pretende eliminar esta carteira? Esta ação não pode ser anulada.';

  @override
  String get addWalletTitle => 'Adicionar carteira';

  @override
  String get addWalletDescription =>
      'Digitalize o código QR de uma carteira compatível, cole os dados ou ligue através de uma aplicação de carteira.';

  @override
  String get scanWalletQrCode => 'Digitalizar QR da carteira';

  @override
  String get connectWithWallet => 'Ligar a uma carteira';

  @override
  String get chooseWalletApp => 'Escolher aplicação de carteira';

  @override
  String get oneClickConnect => 'Ligação com 1 clique';

  @override
  String get chooseWallet => 'Escolher carteira';

  @override
  String get albyWalletOption => 'Alby';

  @override
  String get albyCloudOption => 'Alby Cloud';

  @override
  String get coinosWalletOption => 'Coinos';

  @override
  String get manualNwcConnection => 'Ligação NWC manual';

  @override
  String walletConnectionFinishIn(String walletName) {
    return 'Conclua a ligação em $walletName';
  }

  @override
  String walletConnectionConnecting(String walletName) {
    return 'A ligar a $walletName…';
  }

  @override
  String walletConnectionConnected(String walletName) {
    return '$walletName ligada';
  }

  @override
  String walletConnectionFailed(String walletName) {
    return 'Não foi possível ligar a $walletName';
  }

  @override
  String get retry => 'Tentar novamente';

  @override
  String get walletUnreachable => 'Carteira inacessível';

  @override
  String get chooseAnotherWallet => 'Escolher outra carteira';

  @override
  String get chooseWalletAppDescription =>
      'Aprove uma ligação NWC numa carteira instalada';

  @override
  String get walletInput => 'Endereço ou ligação da carteira';

  @override
  String get walletInputHint =>
      'NWC, endereço Lightning/BIP353, oferta BOLT12/BIP321 ou URL HTTPS de um mint Cashu';

  @override
  String get unsupportedWalletInput =>
      'Este endereço ou ligação de carteira não é compatível.';

  @override
  String get detected => 'Detetado';

  @override
  String get lightningAddressInputType => 'Endereço Lightning ou BIP353';

  @override
  String get manualWalletSetup => 'Configurar manualmente';

  @override
  String get chooseWalletType => 'Escolha o tipo de carteira';

  @override
  String get nwcWalletTypeTitle => 'Nostr Wallet Connect';

  @override
  String get nwcWalletTypeSubtitle => 'Ligar a uma carteira remota com NWC';

  @override
  String get lnurlWalletTypeTitle => 'Endereço Lightning (LNURL)';

  @override
  String get lnurlWalletTypeSubtitle =>
      'Use um endereço Lightning (LNURL) apenas para receber';

  @override
  String get cashuWalletTypeTitle => 'Cashu';

  @override
  String get chooseCashuMint => 'Escolher mint Cashu';

  @override
  String get cashuMintRatingsNotice =>
      'As avaliações da comunidade provêm de análises Nostr assinadas. Uma avaliação alta não garante que um mint seja seguro.';

  @override
  String get cashuMintDiscoveryFailed =>
      'Não foi possível carregar sugestões de mints.';

  @override
  String get noCashuMintSuggestions =>
      'Não foram encontradas sugestões de mints disponíveis.';

  @override
  String get noRatingsYet => 'Ainda sem avaliações';

  @override
  String cashuMintRating(String rating, int count) {
    return '★ $rating · $count avaliações';
  }

  @override
  String get enterMintUrlManually => 'Introduzir URL do mint manualmente';

  @override
  String get cashuWalletTypeSubtitle =>
      'Use uma carteira ecash suportada por uma mint Cashu';

  @override
  String get cashuOption => 'Cashu';

  @override
  String get nwcOption => 'NWC';

  @override
  String get lnurlOption => 'LNURL';

  @override
  String get connectNwcTitle => 'Ligar NWC';

  @override
  String get chooseNwcMethod => 'Escolha o método de ligação';

  @override
  String get albyGoOption => 'Alby Go';

  @override
  String get albyGoQrScanInstructions =>
      'No Alby Go, toque em «Enviar» e depois leia este código QR.';

  @override
  String get allodOption => 'Allod';

  @override
  String get allodQrScanInstructions =>
      'No Allod, toque em «Enviar» e depois leia este código QR.';

  @override
  String walletAppInfoLink(String walletName, String site) {
    return 'Novo no $walletName? Execute um nó e obtenha a app em $site';
  }

  @override
  String get manualOption => 'Manual';

  @override
  String get faucetOption => 'Faucet';

  @override
  String get invalidNwcQrCode => 'Código QR NWC inválido';

  @override
  String get scanNwcQrCodeTitle => 'Ler código QR NWC';

  @override
  String get cameraNotAvailable => 'Câmara não disponível';

  @override
  String get scanNwcInstructions =>
      'Leia o código QR da sua app de carteira NWC';

  @override
  String get invalidNwcUri => 'URI NWC inválido';

  @override
  String get paste => 'Colar';

  @override
  String get clearInput => 'Limpar entrada';

  @override
  String get pasteOrEnter => 'Colar ou digitar';

  @override
  String get fromYourProfile => 'Do seu perfil';

  @override
  String get orEnterManually => 'Ou introduza manualmente:';

  @override
  String get renameWallet => 'Renomear';

  @override
  String get pickColor => 'Escolher cor';

  @override
  String get deleteWallet => 'Eliminar';

  @override
  String get walletName => 'Nome da carteira';

  @override
  String get walletNameHint => 'Introduza o nome da carteira';

  @override
  String get save => 'Guardar';

  @override
  String get walletRenamed => 'Carteira renomeada';

  @override
  String budgetUsedOf(int used, int total) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Orçamento: $usedString / $totalString';
  }

  @override
  String budgetRenewsIn(int days) {
    return 'Renova em $days dias';
  }

  @override
  String get budgetDaily => 'Diário';

  @override
  String get budgetWeekly => 'Semanal';

  @override
  String get budgetMonthly => 'Mensal';

  @override
  String get budgetYearly => 'Anual';

  @override
  String get budgetNever => 'Nunca';

  @override
  String get backup => 'Cópia de segurança';

  @override
  String get restore => 'Restaurar';

  @override
  String get cashuBackupTitle => 'Cópia de segurança Cashu';

  @override
  String get cashuBackupWarning =>
      'Esta cópia contém as suas provas ecash, que permitem a quem as possui gastar os fundos. Mantenha-a privada e guarde-a num local seguro. A frase de recuperação é guardada separadamente.';

  @override
  String get generatingBackup => 'A criar cópia de segurança...';

  @override
  String get copyBackup => 'Copiar cópia de segurança';

  @override
  String get backupCopiedToClipboard =>
      'Cópia de segurança copiada para a área de transferência';

  @override
  String get cashuRestoreTitle => 'Restaurar cópia de segurança Cashu';

  @override
  String get backupJson => 'Cópia de segurança JSON';

  @override
  String get backupJsonHint => 'Cole aqui a cópia de segurança JSON';

  @override
  String get pleaseEnterBackup => 'Introduza uma cópia de segurança';

  @override
  String get restoringBackup => 'A restaurar cópia de segurança...';

  @override
  String appUpdateVersionAvailable(String version) {
    return 'Versão $version disponível';
  }

  @override
  String get appUpdateLater => 'Mais tarde';

  @override
  String get appUpdateView => 'Ver atualização';

  @override
  String get appUpdateChecking => 'A procurar atualizações…';

  @override
  String get appUpdateCheckFailed => 'Falha ao procurar atualizações';

  @override
  String appUpdateInstalled(String version) {
    return 'Instalada: $version';
  }

  @override
  String get appUpdatesTitle => 'Atualizações da aplicação';

  @override
  String get appUpdateNone => 'Nenhuma atualização disponível';

  @override
  String appUpdateTitle(String currentVersion, String availableVersion) {
    return 'Atualizar $currentVersion → $availableVersion';
  }

  @override
  String appUpdateSizeMb(String size) {
    return '$size MB';
  }

  @override
  String get appUpdateAllowInstalls =>
      'Permita instalações desta aplicação e toque novamente em Atualizar.';

  @override
  String get appUpdateCompleteInstallation =>
      'Conclua a instalação no instalador do sistema Android.';

  @override
  String get appUpdateFailed => 'Falha na atualização';

  @override
  String get appUpdateCancel => 'Cancelar';

  @override
  String get appUpdateAction => 'Atualizar';

  @override
  String get appUpdateDownload => 'Baixar';

  @override
  String get appUpdateUpToDate => 'A aplicação está atualizada';

  @override
  String get appUpdateAheadOfPublished =>
      'Mais recente do que a versão publicada';

  @override
  String appUpdateAheadOfPublishedMessage(
    String installedVersion,
    String publishedVersion,
  ) {
    return 'A versão instalada $installedVersion é mais recente do que a última versão publicada $publishedVersion. Os detalhes aparecerão quando esta versão for publicada.';
  }

  @override
  String get appUpdateCheckFailedMessage =>
      'Não foi possível procurar atualizações.';

  @override
  String appUpdateLatest(String version) {
    return 'A versão $version é a mais recente disponível.';
  }

  @override
  String get appUpdateClose => 'Fechar';

  @override
  String get appUpdateCheckAgain => 'Verificar novamente';

  @override
  String appUpdateInstalledVersion(String version) {
    return 'Versão instalada $version';
  }

  @override
  String appUpdateInstalledAndAvailable(
    String installedVersion,
    String availableVersion,
  ) {
    return 'Versão instalada $installedVersion. Atualização $availableVersion disponível.';
  }

  @override
  String get appUpdateChangelog => 'Registo de alterações';

  @override
  String get appUpdateReleaseHistory => 'Histórico de versões';

  @override
  String get appUpdateInstalledBadge => 'Instalada';

  @override
  String get appUpdateAvailableBadge => 'Atualização disponível';

  @override
  String get appUpdateLatestBadge => 'Mais recente';

  @override
  String get appUpdateNoReleases => 'Ainda não foi publicada nenhuma versão.';

  @override
  String get appUpdateAcrossAllReleases => 'Em todas as versões';

  @override
  String get appUpdateReleaseDetails => 'Detalhes da versão';

  @override
  String get appUpdateWhatsNew => 'Novidades';

  @override
  String appUpdatePublishedOn(String date) {
    return 'Publicado em $date';
  }

  @override
  String appUpdateChannel(String channel) {
    return 'Canal: $channel';
  }

  @override
  String appUpdateArchitecture(String architecture) {
    return 'Arquitetura: $architecture';
  }

  @override
  String appUpdateVersionCode(int versionCode) {
    return 'Compilação $versionCode';
  }

  @override
  String appUpdateReleaseVersion(String version) {
    return 'Versão $version';
  }

  @override
  String get appUpdateNoReleaseNotes => 'Não foram publicadas notas da versão.';

  @override
  String get appUpdatePublisher => 'Editor';

  @override
  String get appUpdatePublisherSignatureVerified =>
      'Assinatura do evento Nostr verificada';

  @override
  String get appUpdateCertificateDeclared =>
      'Certificado de assinatura Android declarado pelo editor';

  @override
  String appUpdateSource(String host) {
    return 'Fonte da transferência: $host';
  }

  @override
  String get appUpdateCommunity => 'Comunidade';

  @override
  String appUpdateZapSummary(int count, int sats) {
    return '$count zaps · $sats sats';
  }

  @override
  String get appUpdateSatsBy => 'sats por';

  @override
  String appUpdateReactionCount(int count) {
    return '$count reações';
  }

  @override
  String appUpdateCommentCount(int count) {
    return '$count comentários';
  }

  @override
  String get appUpdateSocialLoadFailed =>
      'Não foi possível carregar a atividade da comunidade.';

  @override
  String get appUpdateComments => 'Comentários';

  @override
  String get appUpdateNoComments => 'Ainda não há comentários.';

  @override
  String get appUpdateCommentHint => 'Partilhe a sua opinião sobre esta versão';

  @override
  String get appUpdatePostComment => 'Publicar comentário';

  @override
  String get appUpdateSignInToComment =>
      'Inicie sessão com uma conta Nostr para comentar.';

  @override
  String get appUpdateTechnicalDetails => 'Detalhes técnicos';

  @override
  String get appUpdateViewStatus => 'Ver estado da atualização';

  @override
  String restoreSuccess(int count) {
    return 'Provas restauradas da cópia de segurança: $count';
  }

  @override
  String get bolt12Wallet => 'Carteira BOLT12';

  @override
  String get bolt12WalletSubtitle => 'Oferta Lightning reutilizável';

  @override
  String get bolt12PrivateOfferSubtitle => 'Oferta privada reutilizável';

  @override
  String get anyAmount => 'Qualquer montante';

  @override
  String get blindedRoute => 'Rota oculta';

  @override
  String fromAmountSats(String amount) {
    return 'A partir de $amount sats';
  }

  @override
  String fromAmountMsats(String amount) {
    return 'A partir de $amount msats';
  }

  @override
  String fromCurrencyAmount(String amount, String currency) {
    return 'A partir de $amount $currency';
  }

  @override
  String bolt12Expires(String date) {
    return 'Expira em $date';
  }

  @override
  String get bolt12WalletTypeTitle => 'Oferta BOLT12';

  @override
  String get bip353WalletTypeTitle => 'BIP353';

  @override
  String get lnurlProtocol => 'LNURL';

  @override
  String get bolt12WalletTypeSubtitle =>
      'Carteira apenas de receção com oferta reutilizável';

  @override
  String get addBolt12WalletTitle => 'Adicionar carteira BOLT12';

  @override
  String get enterBolt12Input =>
      'Introduza ou digitalize uma oferta lno, um URI bitcoin:?lno=… ou um endereço BIP353.';

  @override
  String get bolt12Input => 'Destino de pagamento BOLT12';

  @override
  String get bolt12InputHint =>
      'lno1…, bitcoin:?lno=… ou utilizador@dominio.com';

  @override
  String get walletNameOptional => 'Nome da carteira (opcional)';

  @override
  String get scanBolt12QrCodeTitle => 'Digitalizar código QR BOLT12';

  @override
  String get invalidBolt12QrCode =>
      'O código QR não contém um destino de pagamento BOLT12, BIP321 ou BIP353.';

  @override
  String get pleaseEnterBolt12Input =>
      'Introduza uma oferta BOLT12 ou um endereço BIP353.';

  @override
  String get bolt12WalletAdded => 'Carteira BOLT12 adicionada!';

  @override
  String get bolt12OfferTitle => 'Receber com BOLT12';

  @override
  String get bolt12OfferInstructions =>
      'Partilhe esta oferta reutilizável para receber um pagamento Lightning.';

  @override
  String get confirm => 'Confirmar';

  @override
  String get reviewWallet => 'Rever carteira';

  @override
  String get confirmWalletTitle => 'Confirmar carteira';

  @override
  String get confirmWalletDescription =>
      'Reveja estes dados antes de adicionar a carteira.';

  @override
  String get walletDetailType => 'Tipo de carteira';

  @override
  String get walletDetailAddress => 'Endereço';

  @override
  String get walletDetailDomain => 'Domínio';

  @override
  String get walletDetailUrl => 'URL';

  @override
  String get walletDetailPublicKey => 'Chave pública';

  @override
  String get walletDetailRelay => 'Relay';

  @override
  String get walletDetailRelays => 'Relays';

  @override
  String get walletDetailSecret => 'Segredo da ligação';

  @override
  String get walletSecretHidden => 'Presente e oculto por segurança';

  @override
  String get walletDetailDescription => 'Descrição';

  @override
  String get walletDetailDetails => 'Detalhes';

  @override
  String get walletDetailIssuer => 'Emissor';

  @override
  String get walletDetailAmount => 'Montante';

  @override
  String get walletDetailCurrency => 'Moeda';

  @override
  String get walletDetailExpiry => 'Expira';

  @override
  String get walletDetailNodeId => 'ID do nó';

  @override
  String get walletDetailOffer => 'Oferta BOLT12';

  @override
  String get walletDetailVersion => 'Versão';

  @override
  String get walletDetailUnits => 'Unidades suportadas';

  @override
  String get walletDetailContact => 'Contacto';

  @override
  String get walletDetailTerms => 'Termos de serviço';

  @override
  String get walletDetailMessage => 'Mensagem';

  @override
  String get walletDetailCommunityRating => 'Avaliação da comunidade';

  @override
  String get walletDetailCommunityReviews =>
      'Avaliações recentes da comunidade';

  @override
  String get refreshBalance => 'Atualizar saldo';

  @override
  String get balanceRefreshed => 'Saldo atualizado';

  @override
  String get motdTitle => 'Message of the day';

  @override
  String get motdAdminTitleLabel => 'Title (optional)';

  @override
  String get motdAdminTitleHint => 'Leave empty to use the default title';

  @override
  String get motdOpenLinkButton => 'Learn more';

  @override
  String get motdAdminTitle => 'Message of the Day';

  @override
  String get motdAdminMessageLabel => 'Message';

  @override
  String get motdAdminMessageHint => 'Enter the message to display';

  @override
  String get motdAdminUrlLabel => 'Link (optional)';

  @override
  String get motdAdminVersionLabel => 'Minimum version (optional)';

  @override
  String get motdAdminCreate => 'Publish';

  @override
  String get motdAdminUpdate => 'Update';

  @override
  String get motdAdminLoggedInRequired =>
      'Log in to manage the message of the day.';

  @override
  String get motdAdminMustBeAuthor =>
      'You must be logged in as the message author to manage it.';
  String get cashuQuoteRecoveryTitle => 'Recuperar Cotação da Mint';

  @override
  String get recoverQuote => 'Recuperar cotação';

  @override
  String get enterQuoteId =>
      'Introduza o ID da cotação da mint a recuperar. A chave de bloqueio é recuperada a partir da sua frase semente.';

  @override
  String get quoteId => 'ID da cotação';

  @override
  String get quoteIdHint => 'Cole o ID da cotação aqui';

  @override
  String get pleaseEnterQuoteId => 'Por favor, introduza um ID de cotação';

  @override
  String get cashuQuoteRecoveryStageFetchingQuote =>
      'A obter cotação da mint...';

  @override
  String get cashuQuoteRecoveryStageRecoveringKey =>
      'A recuperar chave de bloqueio da sua semente...';

  @override
  String get cashuQuoteRecoveryStageCompletingMint => 'A completar mint...';

  @override
  String cashuQuoteRecoveryKeyRecovered(int counter) {
    return 'Chave de bloqueio recuperada (contador de derivação $counter)';
  }

  @override
  String get cashuQuoteRecoveryCompleted =>
      'Cotação recuperada e fundos adicionados ao seu saldo';

  @override
  String get quoteRecoveryFailed => 'Falha na recuperação da cotação';

  @override
  String get restoreFundsFromMint => 'Restaurar fundos da mint';

  @override
  String get cashuRestoreFundsTitle => 'Restaurar Fundos da Mint';

  @override
  String get cashuRestoreDescription =>
      'Procura a mint por provas derivadas da sua semente e restaura-as para esta carteira.';

  @override
  String get startRestore => 'Iniciar restauração';

  @override
  String get cashuRestoreStageFetchingKeysets =>
      'A obter conjuntos de chaves da mint...';

  @override
  String get cashuRestoreStageScanning =>
      'A procurar os seus fundos na mint...';

  @override
  String cashuRestoreScanProgress(int keysets, int proofs) {
    return 'Verificados $keysets conjunto(s) de chaves · $proofs prova(s) encontrada(s)';
  }

  @override
  String get cashuRestoreStageCompleted => 'Restauração concluída';

  @override
  String get cashuRestoreAlsoRestoresQuotes =>
      'Também recupera cotações pendentes da mint';

  @override
  String restoredFromMint(int count) {
    return 'Restauradas $count provas da mint';
  }

  @override
  String get restoreFailed => 'Falha na restauração';

  @override
  String get restoreFromBackup => 'Restaurar a partir de backup';

  @override
  String get cashuRestoreMenuTitle => 'Restaurar e backup';

  @override
  String get cashuSeedPhraseOption => 'Definir frase semente';

  @override
  String get cashuSeedPhraseTitle => 'Frase semente Cashu';

  @override
  String get cashuSeedPhraseWarning =>
      'Esta frase semente é partilhada por TODAS as carteiras Cashu. É a única forma de recuperar os seus fundos depois de perder este dispositivo. Alterá-la substitui a semente utilizada para derivar as chaves de todas as carteiras Cashu, pelo que os fundos recebidos com a semente anterior deixarão de ser encontrados automaticamente.';

  @override
  String get cashuSeedPhraseInstructions =>
      'Introduza a frase de recuperação que pretende utilizar (12, 15, 18, 21 ou 24 palavras). Altere a semente apenas quando restaurar carteiras a partir de uma frase que já guardou.';

  @override
  String get cashuSeedPhraseLabel => 'Frase semente';

  @override
  String get cashuSeedPhraseHint => 'Cole aqui a sua frase semente';

  @override
  String get cashuSeedPhraseConfirmChange =>
      'Entendo que isto altera a semente de todas as carteiras Cashu';

  @override
  String get cashuSeedPhraseInvalid =>
      'Isso não parece uma frase semente válida. Verifique se todas as palavras estão escritas corretamente e na ordem certa.';

  @override
  String get cashuSeedPhraseUpdated =>
      'Frase semente atualizada. Passa a aplicar-se a todas as carteiras Cashu. Faça uma cópia de segurança da nova frase.';

  @override
  String get cashuSeedPhraseUpdateFailed =>
      'Não foi possível atualizar a frase semente';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class AppLocalizationsPtBr extends AppLocalizationsPt {
  AppLocalizationsPtBr() : super('pt_BR');

  @override
  String get lnbitsWalletOption => 'LNbits';

  @override
  String get lnbitsConnectionInstructions =>
      'No LNbits, escolha a carteira que deseja conectar, abra-a, clique em Documentação da API e copie a chave de administrador. Cole-a abaixo:';

  @override
  String get lnbitsAdminKey => 'Chave de administrador LNbits';

  @override
  String get lnbitsKeyType => 'Tipo de chave LNbits';

  @override
  String get lnbitsInvoiceReadKey => 'Chave de fatura/leitura LNbits';

  @override
  String get lnbitsReadOnlyDescription =>
      'Carteira somente para receber: consulte saldo e histórico e crie faturas. O envio de pagamentos está desativado.';

  @override
  String get lnbitsUrl => 'URL do LNbits';

  @override
  String get lnbitsCredentialsRequired =>
      'Insira a chave de administrador e a URL do LNbits.';

  @override
  String get lnbitsWalletAdded => 'Carteira LNbits adicionada';

  @override
  String get walletDetailWalletId => 'ID da carteira';

  @override
  String get saveBackupToFile => 'Salvar backup em arquivo';

  @override
  String get backupSavedToFile => 'Backup salvo em arquivo';

  @override
  String get restoreFromFile => 'Restaurar de arquivo';

  @override
  String get backupFileReadFailed =>
      'Não foi possível ler o arquivo de backup selecionado.';

  @override
  String get fetchingWalletConnectionInfo =>
      'Obtendo informações de conexão da carteira…';

  @override
  String get createAccount => 'Criar sua conta';

  @override
  String get newHere => 'Você é novo aqui?';

  @override
  String get nostrAddress => 'Endereço Nostr';

  @override
  String get publicKey => 'Chave pública';

  @override
  String get privateKey => 'Chave privada (insegura)';

  @override
  String get browserExtension => 'Extensão do navegador';

  @override
  String get connect => 'Conectar';

  @override
  String get install => 'Instalar';

  @override
  String get logout => 'Sair';

  @override
  String get nostrAddressHint => 'nome@exemplo.com';

  @override
  String get invalidAddress => 'Endereço inválido';

  @override
  String get unableToConnect => 'Não foi possível conectar';

  @override
  String get publicKeyHint => 'npub1...';

  @override
  String get privateKeyHint => 'nsec1...';

  @override
  String get newToNostr => 'Novo no Nostr?';

  @override
  String get getStarted => 'Começar';

  @override
  String get bunker => 'Bunker';

  @override
  String get bunkerAuthentication => 'Autenticação Bunker';

  @override
  String tapToOpen(String url) {
    return 'Toque para abrir: $url';
  }

  @override
  String get showNostrConnectQrcode => 'Mostrar QR code de conexão Nostr';

  @override
  String get loginWithSignerApp => 'Entrar com app de assinatura';

  @override
  String get nostrConnectUrl => 'URL de conexão Nostr';

  @override
  String get copy => 'Copiar';

  @override
  String get addAccount => 'Adicionar conta';

  @override
  String get readOnly => 'Somente leitura';

  @override
  String get nsec => 'Nsec';

  @override
  String get extension => 'Extensão';

  @override
  String get userMetadata => 'Metadados do usuário';

  @override
  String get shortTextNote => 'Nota de texto curta';

  @override
  String get recommendRelay => 'Recomendar relay';

  @override
  String get follows => 'Seguindo';

  @override
  String get encryptedDirectMessages => 'Mensagens diretas criptografadas';

  @override
  String get eventDeletionRequest => 'Solicitação de exclusão de evento';

  @override
  String get repost => 'Repostar';

  @override
  String get reaction => 'Reação';

  @override
  String get badgeAward => 'Concessão de badge';

  @override
  String get chatMessage => 'Mensagem de chat';

  @override
  String get groupChatThreadedReply => 'Resposta em thread de chat em grupo';

  @override
  String get thread => 'Thread';

  @override
  String get groupThreadReply => 'Resposta em thread de grupo';

  @override
  String get seal => 'Selo';

  @override
  String get directMessage => 'Mensagem direta';

  @override
  String get fileMessage => 'Mensagem de arquivo';

  @override
  String get genericRepost => 'Repostagem genérica';

  @override
  String get reactionToWebsite => 'Reação a um site';

  @override
  String get picture => 'Imagem';

  @override
  String get videoEvent => 'Evento de vídeo';

  @override
  String get shortFormPortraitVideoEvent => 'Evento de vídeo vertical curto';

  @override
  String get internalReference => 'Referência interna';

  @override
  String get externalReference => 'Referência externa';

  @override
  String get hardcopyReference => 'Referência em papel';

  @override
  String get promptReference => 'Referência de prompt';

  @override
  String get channelCreation => 'Criação de canal';

  @override
  String get channelMetadata => 'Metadados do canal';

  @override
  String get channelMessage => 'Mensagem do canal';

  @override
  String get channelHideMessage => 'Ocultar mensagem do canal';

  @override
  String get channelMuteUser => 'Silenciar usuário do canal';

  @override
  String get requestToVanish => 'Solicitação para desaparecer';

  @override
  String get chessPgn => 'Xadrez (PGN)';

  @override
  String get mlsKeyPackage => 'MLS KeyPackage';

  @override
  String get mlsWelcome => 'MLS Welcome';

  @override
  String get mlsGroupEvent => 'MLS Group Event';

  @override
  String get mergeRequests => 'Solicitações de merge';

  @override
  String get pollResponse => 'Resposta de enquete';

  @override
  String get marketplaceBid => 'Lance do marketplace';

  @override
  String get marketplaceBidConfirmation =>
      'Confirmação de lance do marketplace';

  @override
  String get openTimestamps => 'OpenTimestamps';

  @override
  String get giftWrap => 'Embalagem de presente';

  @override
  String get fileMetadata => 'Metadados do arquivo';

  @override
  String get poll => 'Enquete';

  @override
  String get comment => 'Comentário';

  @override
  String get voiceMessage => 'Mensagem de voz';

  @override
  String get voiceMessageComment => 'Comentário de mensagem de voz';

  @override
  String get liveChatMessage => 'Mensagem de chat ao vivo';

  @override
  String get codeSnippet => 'Trecho de código';

  @override
  String get gitPatch => 'Patch do Git';

  @override
  String get gitPullRequest => 'Pull request do Git';

  @override
  String get gitStatusUpdate => 'Atualização de status do Git';

  @override
  String get gitIssue => 'Issue do Git';

  @override
  String get gitIssueUpdate => 'Atualização de issue do Git';

  @override
  String get status => 'Status';

  @override
  String get statusUpdate => 'Atualização de status';

  @override
  String get statusDelete => 'Exclusão de status';

  @override
  String get statusReply => 'Resposta de status';

  @override
  String get problemTracker => 'Rastreador de problemas';

  @override
  String get reporting => 'Denúncia';

  @override
  String get label => 'Rótulo';

  @override
  String get relayReviews => 'Avaliações de relays';

  @override
  String get aiEmbeddings => 'Embeddings de IA / Listas vetoriais';

  @override
  String get torrent => 'Torrent';

  @override
  String get torrentComment => 'Comentário de torrent';

  @override
  String get coinjoinPool => 'Pool Coinjoin';

  @override
  String get communityPostApproval => 'Aprovação de post da comunidade';

  @override
  String get jobRequest => 'Solicitação de trabalho';

  @override
  String get jobResult => 'Resultado de trabalho';

  @override
  String get jobFeedback => 'Feedback de trabalho';

  @override
  String get cashuWalletToken => 'Token da carteira Cashu';

  @override
  String get cashuWalletProofs => 'Provas da carteira Cashu';

  @override
  String get cashuWalletHistory => 'Histórico da carteira Cashu';

  @override
  String get geocacheCreate => 'Criar geocache';

  @override
  String get geocacheUpdate => 'Atualizar geocache';

  @override
  String get groupControlEvent => 'Evento de controle de grupo';

  @override
  String get zapGoal => 'Meta de Zap';

  @override
  String get nutzap => 'Nutzap';

  @override
  String get tidalLogin => 'Login Tidal';

  @override
  String get zapRequest => 'Solicitação de Zap';

  @override
  String get zap => 'Zap';

  @override
  String get highlights => 'Destaques';

  @override
  String get muteList => 'Lista de silenciados';

  @override
  String get pinList => 'Lista de fixados';

  @override
  String get relayListMetadata => 'Metadados da lista de relays';

  @override
  String get bookmarkList => 'Lista de favoritos';

  @override
  String get communitiesList => 'Lista de comunidades';

  @override
  String get publicChatsList => 'Lista de chats públicos';

  @override
  String get blockedRelaysList => 'Lista de relays bloqueados';

  @override
  String get searchRelaysList => 'Lista de relays de busca';

  @override
  String get userGroups => 'Grupos de usuários';

  @override
  String get favoritesList => 'Lista de favoritos';

  @override
  String get privateEventsList => 'Lista de eventos privados';

  @override
  String get interestsList => 'Lista de interesses';

  @override
  String get mediaFollowsList => 'Lista de mídia seguida';

  @override
  String get peopleFollowsList => 'Lista de pessoas seguidas';

  @override
  String get userEmojiList => 'Lista de emojis do usuário';

  @override
  String get dmRelayList => 'Lista de relays de DM';

  @override
  String get keyPackageRelayList => 'Lista de relays KeyPackage';

  @override
  String get userServerList => 'Lista de servidores do usuário';

  @override
  String get fileStorageServerList =>
      'Lista de servidores de armazenamento de arquivos';

  @override
  String get relayMonitorAnnouncement => 'Anúncio de monitor de relay';

  @override
  String get roomPresence => 'Presença na sala';

  @override
  String get proxyAnnouncement => 'Anúncio de proxy';

  @override
  String get transportMethodAnnouncement => 'Anúncio de método de transporte';

  @override
  String get walletInfo => 'Informações da carteira';

  @override
  String get cashuWalletEvent => 'Evento de carteira Cashu';

  @override
  String get lightningPubRpc => 'RPC Lightning Pub';

  @override
  String get clientAuthentication => 'Autenticação do cliente';

  @override
  String get walletRequest => 'Solicitação de carteira';

  @override
  String get walletResponse => 'Resposta da carteira';

  @override
  String get nostrConnectEvent => 'Nostr Connect';

  @override
  String get blobsStoredOnMediaservers =>
      'Blobs armazenados em servidores de mídia';

  @override
  String get httpAuth => 'Autenticação HTTP';

  @override
  String get categorizedPeopleList => 'Lista de pessoas categorizada';

  @override
  String get categorizedBookmarkList => 'Lista de favoritos categorizada';

  @override
  String get categorizedRelayList => 'Lista de relays categorizada';

  @override
  String get bookmarkSets => 'Conjuntos de favoritos';

  @override
  String get curationSets => 'Conjuntos de curadoria';

  @override
  String get videoSets => 'Conjuntos de vídeos';

  @override
  String get kindMuteSets => 'Conjuntos de kinds silenciados';

  @override
  String get profileBadges => 'Badges de perfil';

  @override
  String get badgeDefinition => 'Definição de badge';

  @override
  String get interestSets => 'Conjuntos de interesses';

  @override
  String get createOrUpdateStall => 'Criar ou atualizar banca';

  @override
  String get createOrUpdateProduct => 'Criar ou atualizar produto';

  @override
  String get marketplaceUiUx => 'UI/UX do marketplace';

  @override
  String get productSoldAsAuction => 'Produto vendido em leilão';

  @override
  String get longFormContent => 'Conteúdo longo';

  @override
  String get draftLongFormContent => 'Rascunho de conteúdo longo';

  @override
  String get emojiSets => 'Conjuntos de emojis';

  @override
  String get curatedPublicationItem => 'Item de publicação curada';

  @override
  String get curatedPublicationDraft => 'Rascunho de publicação curada';

  @override
  String get releaseArtifactSets => 'Conjuntos de artefatos de release';

  @override
  String get applicationSpecificData => 'Dados específicos do aplicativo';

  @override
  String get relayDiscovery => 'Descoberta de relays';

  @override
  String get appCurationSets => 'Conjuntos de curadoria de apps';

  @override
  String get liveEvent => 'Evento ao vivo';

  @override
  String get userStatus => 'Status do usuário';

  @override
  String get slideSet => 'Conjunto de slides';

  @override
  String get classifiedListing => 'Anúncio classificado';

  @override
  String get draftClassifiedListing => 'Rascunho de anúncio classificado';

  @override
  String get repositoryAnnouncement => 'Anúncio de repositório';

  @override
  String get repositoryStateAnnouncement => 'Anúncio de estado do repositório';

  @override
  String get wikiArticle => 'Artigo wiki';

  @override
  String get redirects => 'Redirecionamentos';

  @override
  String get draftEvent => 'Evento de rascunho';

  @override
  String get linkSet => 'Conjunto de links';

  @override
  String get feed => 'Feed';

  @override
  String get dateBasedCalendarEvent => 'Evento de calendário por data';

  @override
  String get timeBasedCalendarEvent => 'Evento de calendário por hora';

  @override
  String get calendar => 'Calendário';

  @override
  String get calendarEventRsvp => 'RSVP de evento de calendário';

  @override
  String get handlerRecommendation => 'Recomendação de handler';

  @override
  String get handlerInformation => 'Informações do handler';

  @override
  String get softwareApplication => 'Aplicativo de software';

  @override
  String get videoView => 'Visualização de vídeo';

  @override
  String get communityDefinition => 'Definição de comunidade';

  @override
  String get geocacheListing => 'Listagem de geocache';

  @override
  String get mintAnnouncement => 'Anúncio de mint';

  @override
  String get mintQuote => 'Cotação de mint';

  @override
  String get peerToPeerOrder => 'Ordem peer-to-peer';

  @override
  String get groupMetadata => 'Metadados do grupo';

  @override
  String get groupAdminMetadata => 'Metadados do admin do grupo';

  @override
  String get groupMemberMetadata => 'Metadados do membro do grupo';

  @override
  String get groupAdminsList => 'Lista de admins do grupo';

  @override
  String get groupMembersList => 'Lista de membros do grupo';

  @override
  String get groupRoles => 'Funções do grupo';

  @override
  String get groupPermissions => 'Permissões do grupo';

  @override
  String get groupChatMessage => 'Mensagem de chat do grupo';

  @override
  String get groupChatThread => 'Thread de chat do grupo';

  @override
  String get groupPinned => 'Fixado do grupo';

  @override
  String get starterPacks => 'Pacotes iniciais';

  @override
  String get mediaStarterPacks => 'Pacotes iniciais de mídia';

  @override
  String get webBookmarks => 'Favoritos da Web';

  @override
  String unknownEventKind(int kind) {
    return 'Tipo de evento $kind';
  }

  @override
  String get walletsTitle => 'Carteiras';

  @override
  String get recentActivityTitle => 'Atividade recente';

  @override
  String get addCashuWallet => 'Adicionar carteira Cashu';

  @override
  String get addNwcWallet => 'Adicionar carteira NWC';

  @override
  String get addLnurlWallet => 'Adicionar carteira LNURL';

  @override
  String get addCashuTooltip => 'Adicionar carteira Cashu';

  @override
  String get addNwcTooltip => 'Adicionar carteira NWC';

  @override
  String get addLnurlTooltip => 'Adicionar carteira LNURL';

  @override
  String get addCashuWalletTitle => 'Adicionar carteira Cashu';

  @override
  String get enterMintUrl =>
      'Digite a URL da mint para adicionar uma carteira Cashu.';

  @override
  String get mintUrl => 'URL da mint';

  @override
  String get mintUrlHint => 'https://mint.exemplo.com';

  @override
  String get pleaseEnterMintUrl => 'Por favor, digite uma URL da mint';

  @override
  String get cashuWalletAdded => 'Carteira Cashu adicionada com sucesso!';

  @override
  String get failedToAddMint =>
      'Falha ao adicionar a mint. Verifique a URL e tente novamente.';

  @override
  String get addNwcWalletTitle => 'Adicionar carteira NWC';

  @override
  String get faucet => 'Faucet';

  @override
  String get manual => 'Manual';

  @override
  String get nwcFaucetDescription =>
      'Crie uma carteira de teste com sats do faucet NWC.';

  @override
  String get startingBalance => 'Saldo inicial';

  @override
  String get startingBalanceHint => '10000';

  @override
  String get nwcConnectionUri => 'URI de conexão NWC';

  @override
  String get nwcConnectionUriHint => 'nostr+walletconnect://...';

  @override
  String get nwcWalletAdded => 'Carteira NWC adicionada com sucesso!';

  @override
  String nwcFaucetWalletAdded(int balance) {
    return 'Carteira faucet NWC adicionada com $balance sats!';
  }

  @override
  String get invalidFaucetResponse => 'Resposta inválida do faucet';

  @override
  String get errorCreatingWallet => 'Erro ao criar carteira';

  @override
  String get addLnurlWalletTitle => 'Adicionar carteira LNURL';

  @override
  String get enterLnurlIdentifier =>
      'Digite seu identificador LNURL (usuario@dominio.com).';

  @override
  String get lnurlIdentifierHint => 'usuario@exemplo.com';

  @override
  String get pleaseEnterValidIdentifier =>
      'Por favor, digite um identificador válido (usuario@dominio.com)';

  @override
  String get lnurlWalletAdded => 'Carteira LNURL adicionada com sucesso!';

  @override
  String get cancel => 'Cancelar';

  @override
  String get add => 'Adicionar';

  @override
  String get send => 'Enviar';

  @override
  String get receive => 'Receber';

  @override
  String get setAsDefaultForReceiving => 'Definir como padrão para receber';

  @override
  String get setAsDefaultForSending => 'Definir como padrão para enviar';

  @override
  String get defaultForReceiving => 'Padrão para receber';

  @override
  String get defaultForSending => 'Padrão para enviar';

  @override
  String get defaultWalletForReceivingTooltip =>
      'Esta carteira é a padrão para receber pagamentos.';

  @override
  String get defaultWalletForSendingTooltip =>
      'Esta carteira é a padrão para enviar pagamentos.';

  @override
  String get sendOptionsTitle => 'Opções de envio';

  @override
  String get sendByToken => 'Enviar por token';

  @override
  String get sendByTokenDescription => 'Criar um token Cashu para enviar';

  @override
  String get sendByLightning => 'Enviar por Lightning';

  @override
  String get sendByLightningDescription => 'Pagar uma fatura Lightning';

  @override
  String get payInvoiceTitle => 'Pagar fatura';

  @override
  String get sendToWallet => 'Enviar para uma carteira';

  @override
  String get sendToWalletDescription =>
      'Transferir para outra carteira compatível';

  @override
  String get noCompatibleReceivingWallets =>
      'Nenhuma carteira de recebimento compatível';

  @override
  String get noCompatibleReceivingWalletsDescription =>
      'Adicione ou conecte outra carteira que possa receber um pagamento compatível com esta carteira.';

  @override
  String get destinationWallet => 'Carteira de destino';

  @override
  String walletTransferSubmitted(String walletName) {
    return 'Pagamento enviado para $walletName';
  }

  @override
  String get invoice => 'Fatura';

  @override
  String get invoiceHint => 'lnbc...';

  @override
  String get pleaseEnterInvoice => 'Por favor, digite uma fatura';

  @override
  String get invoicePaid => 'Fatura paga!';

  @override
  String paymentFailed(String message) {
    return 'Pagamento falhou: $message';
  }

  @override
  String get receiveOptionsTitle => 'Opções de recebimento';

  @override
  String get receiveByToken => 'Receber por token';

  @override
  String get receiveByTokenDescription => 'Receber um token Cashu';

  @override
  String get receiveByLightning => 'Receber por Lightning';

  @override
  String get receiveByLightningDescription => 'Criar uma fatura Lightning';

  @override
  String get receiveByTokenTitle => 'Receber por token';

  @override
  String get token => 'Token';

  @override
  String get tokenHint => 'Cole o token aqui...';

  @override
  String get pleaseEnterToken => 'Por favor, digite um token';

  @override
  String get tokenReceived => 'Token recebido!';

  @override
  String get createInvoiceTitle => 'Criar fatura';

  @override
  String get amount => 'Valor';

  @override
  String get amountHint => '100';

  @override
  String get pleaseEnterValidAmount => 'Por favor, digite um valor válido';

  @override
  String get tokenCopiedToClipboard =>
      'Token copiado para a área de transferência!';

  @override
  String get invoiceCreatedAndCopied => 'Fatura criada e copiada!';

  @override
  String get invoiceTrackingTitle => 'Fatura Lightning';

  @override
  String get invoiceCreatedMessage => 'Fatura criada e copiada!';

  @override
  String get close => 'Fechar';

  @override
  String get copyAgain => 'Copiar novamente';

  @override
  String get copied => 'Copiado!';

  @override
  String get paymentReceived => 'Pagamento recebido!';

  @override
  String get waitingForPayment => 'Aguardando pagamento...';

  @override
  String get paid => 'Pago!';

  @override
  String get createToken => 'Criar token';

  @override
  String get pay => 'Pagar';

  @override
  String get create => 'Criar';

  @override
  String get pendingTransactions => 'Pendentes';

  @override
  String get backupSeedWarning =>
      'Faça backup da sua frase de recuperação cashu';

  @override
  String get backupSeedTitle => 'Backup da frase de recuperação cashu';

  @override
  String get backupSeedInstructions =>
      'Anote estas palavras em ordem e guarde-as em um lugar seguro. Elas são a única forma de recuperar seus fundos cashu se você perder este dispositivo.';

  @override
  String get backupSeedConfirm =>
      'Anotei minha frase de recuperação e a guardei com segurança';

  @override
  String get backupSeedDone => 'Já fiz o backup';

  @override
  String get reclaimPendingFunds => 'Recuperar fundos pendentes';

  @override
  String get reclaimPendingTitle => 'Recuperar fundos pendentes';

  @override
  String get recentTransactions => 'Transações recentes';

  @override
  String get noRecentTransactions => 'Nenhuma transação recente';

  @override
  String get noWalletsYet => 'Nenhuma carteira ainda';

  @override
  String get noWalletsAvailable => 'Nenhuma carteira disponível';

  @override
  String get tapToAddWallet => 'Toque em + para adicionar uma';

  @override
  String get delete => 'Excluir';

  @override
  String error(String message) {
    return 'Erro: $message';
  }

  @override
  String get unknownWalletType => 'Desconhecido';

  @override
  String get cashuWallet => 'Cashu';

  @override
  String get nwcWallet => 'NWC';

  @override
  String get lnurlWallet => 'LNURL';

  @override
  String get nwcWalletSubtitle => 'Carteira NWC';

  @override
  String get balance => 'Saldo';

  @override
  String get sats => 'sats';

  @override
  String get selected => 'SELECIONADO';

  @override
  String get receiveOnlyWallet => 'Carteira somente para receber';

  @override
  String receiveRange(int min, int max) {
    return 'Receber: $min - $max sats';
  }

  @override
  String get limitsUnavailable => 'Limites indisponíveis';

  @override
  String get tokenCopied => 'Token copiado';

  @override
  String get deleteWalletConfirmation => 'Excluir carteira?';

  @override
  String get deleteWalletConfirmationMessage =>
      'Tem certeza de que deseja excluir esta carteira? Esta ação não pode ser desfeita.';

  @override
  String get addWalletTitle => 'Adicionar carteira';

  @override
  String get addWalletDescription =>
      'Escaneie o código QR de uma carteira compatível, cole os dados ou conecte por um aplicativo de carteira.';

  @override
  String get scanWalletQrCode => 'Escanear QR da carteira';

  @override
  String get connectWithWallet => 'Conectar com uma carteira';

  @override
  String get chooseWalletApp => 'Escolher aplicativo de carteira';

  @override
  String get oneClickConnect => 'Conexão com 1 clique';

  @override
  String get chooseWallet => 'Escolher carteira';

  @override
  String get albyWalletOption => 'Alby';

  @override
  String get albyCloudOption => 'Alby Cloud';

  @override
  String get coinosWalletOption => 'Coinos';

  @override
  String get manualNwcConnection => 'Conexão NWC manual';

  @override
  String walletConnectionFinishIn(String walletName) {
    return 'Conclua a conexão em $walletName';
  }

  @override
  String walletConnectionConnecting(String walletName) {
    return 'Conectando a $walletName…';
  }

  @override
  String walletConnectionConnected(String walletName) {
    return '$walletName conectada';
  }

  @override
  String walletConnectionFailed(String walletName) {
    return 'Não foi possível conectar a $walletName';
  }

  @override
  String get retry => 'Tentar novamente';

  @override
  String get walletUnreachable => 'Carteira inacessível';

  @override
  String get chooseAnotherWallet => 'Escolher outra carteira';

  @override
  String get chooseWalletAppDescription =>
      'Aprove uma conexão NWC em uma carteira instalada';

  @override
  String get walletInput => 'Endereço ou conexão da carteira';

  @override
  String get walletInputHint =>
      'NWC, endereço Lightning/BIP353, oferta BOLT12/BIP321 ou URL HTTPS de um mint Cashu';

  @override
  String get unsupportedWalletInput =>
      'Este endereço ou conexão de carteira não é compatível.';

  @override
  String get detected => 'Detectado';

  @override
  String get lightningAddressInputType => 'Endereço Lightning ou BIP353';

  @override
  String get manualWalletSetup => 'Configurar manualmente';

  @override
  String get chooseWalletType => 'Escolha o tipo de carteira';

  @override
  String get nwcWalletTypeTitle => 'Nostr Wallet Connect';

  @override
  String get nwcWalletTypeSubtitle => 'Conectar a uma carteira remota com NWC';

  @override
  String get lnurlWalletTypeTitle => 'Endereço Lightning (LNURL)';

  @override
  String get lnurlWalletTypeSubtitle =>
      'Use um endereço Lightning (LNURL) apenas para receber';

  @override
  String get cashuWalletTypeTitle => 'Cashu';

  @override
  String get chooseCashuMint => 'Escolher mint Cashu';

  @override
  String get cashuMintRatingsNotice =>
      'As avaliações da comunidade vêm de análises Nostr assinadas. Uma avaliação alta não garante que um mint seja seguro.';

  @override
  String get cashuMintDiscoveryFailed =>
      'Não foi possível carregar sugestões de mints.';

  @override
  String get noCashuMintSuggestions =>
      'Nenhuma sugestão de mint disponível foi encontrada.';

  @override
  String get noRatingsYet => 'Ainda sem avaliações';

  @override
  String cashuMintRating(String rating, int count) {
    return '★ $rating · $count avaliações';
  }

  @override
  String get enterMintUrlManually => 'Inserir URL do mint manualmente';

  @override
  String get cashuWalletTypeSubtitle =>
      'Use uma carteira ecash com suporte de uma mint Cashu';

  @override
  String get cashuOption => 'Cashu';

  @override
  String get nwcOption => 'NWC';

  @override
  String get lnurlOption => 'LNURL';

  @override
  String get connectNwcTitle => 'Conectar NWC';

  @override
  String get chooseNwcMethod => 'Escolha o método de conexão';

  @override
  String get albyGoOption => 'Alby Go';

  @override
  String get albyGoQrScanInstructions =>
      'No Alby Go, toque em “Enviar” e escaneie este código QR.';

  @override
  String get allodOption => 'Allod';

  @override
  String get allodQrScanInstructions =>
      'No Allod, toque em “Enviar” e depois escaneie este código QR.';

  @override
  String walletAppInfoLink(String walletName, String site) {
    return 'Novo no $walletName? Rode um nó e baixe o app em $site';
  }

  @override
  String get manualOption => 'Manual';

  @override
  String get faucetOption => 'Faucet';

  @override
  String get invalidNwcQrCode => 'QR code NWC inválido';

  @override
  String get scanNwcQrCodeTitle => 'Escanear QR Code NWC';

  @override
  String get cameraNotAvailable => 'Câmera não disponível';

  @override
  String get scanNwcInstructions =>
      'Escaneie o QR code do seu app de carteira NWC';

  @override
  String get invalidNwcUri => 'URI NWC inválido';

  @override
  String get paste => 'Colar';

  @override
  String get clearInput => 'Limpar entrada';

  @override
  String get pasteOrEnter => 'Colar ou digitar';

  @override
  String get fromYourProfile => 'Do seu perfil';

  @override
  String get orEnterManually => 'Ou digite manualmente:';

  @override
  String get renameWallet => 'Renomear';

  @override
  String get pickColor => 'Escolher cor';

  @override
  String get deleteWallet => 'Excluir';

  @override
  String get walletName => 'Nome da carteira';

  @override
  String get walletNameHint => 'Digite o nome da carteira';

  @override
  String get save => 'Salvar';

  @override
  String get walletRenamed => 'Carteira renomeada';

  @override
  String budgetUsedOf(int used, int total) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Orçamento: $usedString / $totalString';
  }

  @override
  String budgetRenewsIn(int days) {
    return 'Renova em $days dias';
  }

  @override
  String get budgetDaily => 'Diário';

  @override
  String get budgetWeekly => 'Semanal';

  @override
  String get budgetMonthly => 'Mensal';

  @override
  String get budgetYearly => 'Anual';

  @override
  String get budgetNever => 'Nunca';

  @override
  String get backup => 'Backup';

  @override
  String get restore => 'Restaurar';

  @override
  String get cashuBackupTitle => 'Backup Cashu';

  @override
  String get cashuBackupWarning =>
      'Este backup contém suas provas ecash, que permitem a quem as possui gastar os fundos. Mantenha-o privado e guarde-o em um local seguro. A frase de recuperação é salva separadamente.';

  @override
  String get generatingBackup => 'Gerando backup...';

  @override
  String get copyBackup => 'Copiar backup';

  @override
  String get backupCopiedToClipboard =>
      'Backup copiado para a área de transferência';

  @override
  String get cashuRestoreTitle => 'Restaurar backup Cashu';

  @override
  String get backupJson => 'Backup JSON';

  @override
  String get backupJsonHint => 'Cole seu backup JSON aqui';

  @override
  String get pleaseEnterBackup => 'Insira um backup';

  @override
  String get restoringBackup => 'Restaurando backup...';

  @override
  String appUpdateVersionAvailable(String version) {
    return 'Versão $version disponível';
  }

  @override
  String get appUpdateLater => 'Mais tarde';

  @override
  String get appUpdateView => 'Ver atualização';

  @override
  String get appUpdateChecking => 'Procurando atualizações…';

  @override
  String get appUpdateCheckFailed => 'Falha ao procurar atualizações';

  @override
  String appUpdateInstalled(String version) {
    return 'Instalada: $version';
  }

  @override
  String get appUpdatesTitle => 'Atualizações do aplicativo';

  @override
  String get appUpdateNone => 'Nenhuma atualização disponível';

  @override
  String appUpdateTitle(String currentVersion, String availableVersion) {
    return 'Atualizar $currentVersion → $availableVersion';
  }

  @override
  String appUpdateSizeMb(String size) {
    return '$size MB';
  }

  @override
  String get appUpdateAllowInstalls =>
      'Permita instalações deste aplicativo e toque novamente em Atualizar.';

  @override
  String get appUpdateCompleteInstallation =>
      'Conclua a instalação no instalador do sistema Android.';

  @override
  String get appUpdateFailed => 'Falha na atualização';

  @override
  String get appUpdateCancel => 'Cancelar';

  @override
  String get appUpdateAction => 'Atualizar';

  @override
  String get appUpdateDownload => 'Baixar';

  @override
  String get appUpdateUpToDate => 'O aplicativo está atualizado';

  @override
  String get appUpdateAheadOfPublished => 'Mais recente que a versão publicada';

  @override
  String appUpdateAheadOfPublishedMessage(
    String installedVersion,
    String publishedVersion,
  ) {
    return 'A versão instalada $installedVersion é mais recente que a última versão publicada $publishedVersion. Os detalhes aparecerão quando esta versão for publicada.';
  }

  @override
  String get appUpdateCheckFailedMessage =>
      'Não foi possível procurar atualizações.';

  @override
  String appUpdateLatest(String version) {
    return 'A versão $version é a mais recente disponível.';
  }

  @override
  String get appUpdateClose => 'Fechar';

  @override
  String get appUpdateCheckAgain => 'Verificar novamente';

  @override
  String appUpdateInstalledVersion(String version) {
    return 'Versão instalada $version';
  }

  @override
  String appUpdateInstalledAndAvailable(
    String installedVersion,
    String availableVersion,
  ) {
    return 'Versão instalada $installedVersion. Atualização $availableVersion disponível.';
  }

  @override
  String get appUpdateChangelog => 'Registro de alterações';

  @override
  String get appUpdateReleaseHistory => 'Histórico de versões';

  @override
  String get appUpdateInstalledBadge => 'Instalada';

  @override
  String get appUpdateAvailableBadge => 'Atualização disponível';

  @override
  String get appUpdateLatestBadge => 'Mais recente';

  @override
  String get appUpdateNoReleases => 'Nenhuma versão foi publicada ainda.';

  @override
  String get appUpdateAcrossAllReleases => 'Em todas as versões';

  @override
  String get appUpdateReleaseDetails => 'Detalhes da versão';

  @override
  String get appUpdateWhatsNew => 'Novidades';

  @override
  String appUpdatePublishedOn(String date) {
    return 'Publicado em $date';
  }

  @override
  String appUpdateChannel(String channel) {
    return 'Canal: $channel';
  }

  @override
  String appUpdateArchitecture(String architecture) {
    return 'Arquitetura: $architecture';
  }

  @override
  String appUpdateVersionCode(int versionCode) {
    return 'Compilação $versionCode';
  }

  @override
  String appUpdateReleaseVersion(String version) {
    return 'Versão $version';
  }

  @override
  String get appUpdateNoReleaseNotes => 'Nenhuma nota de versão foi publicada.';

  @override
  String get appUpdatePublisher => 'Publicador';

  @override
  String get appUpdatePublisherSignatureVerified =>
      'Assinatura do evento Nostr verificada';

  @override
  String get appUpdateCertificateDeclared =>
      'Certificado de assinatura Android declarado pelo publicador';

  @override
  String appUpdateSource(String host) {
    return 'Fonte do download: $host';
  }

  @override
  String get appUpdateCommunity => 'Comunidade';

  @override
  String appUpdateZapSummary(int count, int sats) {
    return '$count zaps · $sats sats';
  }

  @override
  String get appUpdateSatsBy => 'sats por';

  @override
  String appUpdateReactionCount(int count) {
    return '$count reações';
  }

  @override
  String appUpdateCommentCount(int count) {
    return '$count comentários';
  }

  @override
  String get appUpdateSocialLoadFailed =>
      'Não foi possível carregar a atividade da comunidade.';

  @override
  String get appUpdateComments => 'Comentários';

  @override
  String get appUpdateNoComments => 'Ainda não há comentários.';

  @override
  String get appUpdateCommentHint =>
      'Compartilhe sua opinião sobre esta versão';

  @override
  String get appUpdatePostComment => 'Publicar comentário';

  @override
  String get appUpdateSignInToComment =>
      'Entre com uma conta Nostr para comentar.';

  @override
  String get appUpdateTechnicalDetails => 'Detalhes técnicos';

  @override
  String get appUpdateViewStatus => 'Ver status da atualização';

  @override
  String restoreSuccess(int count) {
    return 'Provas restauradas do backup: $count';
  }

  @override
  String get bolt12Wallet => 'Carteira BOLT12';

  @override
  String get bolt12WalletSubtitle => 'Oferta Lightning reutilizável';

  @override
  String get bolt12PrivateOfferSubtitle => 'Oferta privada reutilizável';

  @override
  String get anyAmount => 'Qualquer valor';

  @override
  String get blindedRoute => 'Rota oculta';

  @override
  String fromAmountSats(String amount) {
    return 'A partir de $amount sats';
  }

  @override
  String fromAmountMsats(String amount) {
    return 'A partir de $amount msats';
  }

  @override
  String fromCurrencyAmount(String amount, String currency) {
    return 'A partir de $amount $currency';
  }

  @override
  String bolt12Expires(String date) {
    return 'Expira em $date';
  }

  @override
  String get bolt12WalletTypeTitle => 'Oferta BOLT12';

  @override
  String get bip353WalletTypeTitle => 'BIP353';

  @override
  String get lnurlProtocol => 'LNURL';

  @override
  String get bolt12WalletTypeSubtitle =>
      'Carteira apenas de recebimento com oferta reutilizável';

  @override
  String get addBolt12WalletTitle => 'Adicionar carteira BOLT12';

  @override
  String get enterBolt12Input =>
      'Insira ou escaneie uma oferta lno, um URI bitcoin:?lno=… ou um endereço BIP353.';

  @override
  String get bolt12Input => 'Destino de pagamento BOLT12';

  @override
  String get bolt12InputHint => 'lno1…, bitcoin:?lno=… ou usuario@dominio.com';

  @override
  String get walletNameOptional => 'Nome da carteira (opcional)';

  @override
  String get scanBolt12QrCodeTitle => 'Escanear código QR BOLT12';

  @override
  String get invalidBolt12QrCode =>
      'O código QR não contém um destino de pagamento BOLT12, BIP321 ou BIP353.';

  @override
  String get pleaseEnterBolt12Input =>
      'Insira uma oferta BOLT12 ou um endereço BIP353.';

  @override
  String get bolt12WalletAdded => 'Carteira BOLT12 adicionada!';

  @override
  String get bolt12OfferTitle => 'Receber com BOLT12';

  @override
  String get bolt12OfferInstructions =>
      'Compartilhe esta oferta reutilizável para receber um pagamento Lightning.';

  @override
  String get confirm => 'Confirmar';

  @override
  String get reviewWallet => 'Revisar carteira';

  @override
  String get confirmWalletTitle => 'Confirmar carteira';

  @override
  String get confirmWalletDescription =>
      'Revise estes dados antes de adicionar a carteira.';

  @override
  String get walletDetailType => 'Tipo de carteira';

  @override
  String get walletDetailAddress => 'Endereço';

  @override
  String get walletDetailDomain => 'Domínio';

  @override
  String get walletDetailUrl => 'URL';

  @override
  String get walletDetailPublicKey => 'Chave pública';

  @override
  String get walletDetailRelay => 'Relay';

  @override
  String get walletDetailRelays => 'Relays';

  @override
  String get walletDetailSecret => 'Segredo da conexão';

  @override
  String get walletSecretHidden => 'Presente e oculto por segurança';

  @override
  String get walletDetailDescription => 'Descrição';

  @override
  String get walletDetailDetails => 'Detalhes';

  @override
  String get walletDetailIssuer => 'Emissor';

  @override
  String get walletDetailAmount => 'Valor';

  @override
  String get walletDetailCurrency => 'Moeda';

  @override
  String get walletDetailExpiry => 'Expira';

  @override
  String get walletDetailNodeId => 'ID do nó';

  @override
  String get walletDetailOffer => 'Oferta BOLT12';

  @override
  String get walletDetailVersion => 'Versão';

  @override
  String get walletDetailUnits => 'Unidades compatíveis';

  @override
  String get walletDetailContact => 'Contato';

  @override
  String get walletDetailTerms => 'Termos de serviço';

  @override
  String get walletDetailMessage => 'Mensagem';

  @override
  String get walletDetailCommunityRating => 'Avaliação da comunidade';

  @override
  String get walletDetailCommunityReviews =>
      'Avaliações recentes da comunidade';

  @override
  String get refreshBalance => 'Atualizar saldo';

  @override
  String get balanceRefreshed => 'Saldo atualizado';

  @override
  String get cashuQuoteRecoveryTitle => 'Recuperar Cotação da Mint';

  @override
  String get recoverQuote => 'Recuperar cotação';

  @override
  String get enterQuoteId =>
      'Insira o ID da cotação da mint para recuperar. A chave de bloqueio é recuperada a partir da sua frase semente.';

  @override
  String get quoteId => 'ID da cotação';

  @override
  String get quoteIdHint => 'Cole o ID da cotação aqui';

  @override
  String get pleaseEnterQuoteId => 'Por favor, insira um ID de cotação';

  @override
  String get cashuQuoteRecoveryStageFetchingQuote =>
      'Buscando cotação da mint...';

  @override
  String get cashuQuoteRecoveryStageRecoveringKey =>
      'Recuperando chave de bloqueio da sua semente...';

  @override
  String get cashuQuoteRecoveryStageCompletingMint => 'Concluindo mint...';

  @override
  String cashuQuoteRecoveryKeyRecovered(int counter) {
    return 'Chave de bloqueio recuperada (contador de derivação $counter)';
  }

  @override
  String get cashuQuoteRecoveryCompleted =>
      'Cotação recuperada e fundos adicionados ao seu saldo';

  @override
  String get quoteRecoveryFailed => 'Falha ao recuperar cotação';

  @override
  String get restoreFundsFromMint => 'Restaurar fundos da mint';

  @override
  String get cashuRestoreFundsTitle => 'Restaurar Fundos da Mint';

  @override
  String get cashuRestoreDescription =>
      'Verifica a mint em busca de provas derivadas da sua semente e as restaura nesta carteira.';

  @override
  String get startRestore => 'Iniciar restauração';

  @override
  String get cashuRestoreStageFetchingKeysets => 'Buscando keysets da mint...';

  @override
  String get cashuRestoreStageScanning =>
      'Verificando mint em busca dos seus fundos...';

  @override
  String cashuRestoreScanProgress(int keysets, int proofs) {
    return 'Verificados $keysets keyset(s) · $proofs prova(s) encontrada(s)';
  }

  @override
  String get cashuRestoreStageCompleted => 'Restauração concluída';

  @override
  String get cashuRestoreAlsoRestoresQuotes =>
      'Também recupera cotações de mint pendentes';

  @override
  String restoredFromMint(int count) {
    return 'Restauradas $count provas da mint';
  }

  @override
  String get restoreFailed => 'Falha na restauração';

  @override
  String get restoreFromBackup => 'Restaurar a partir de backup';

  @override
  String get cashuRestoreMenuTitle => 'Restaurar e backup';

  @override
  String get cashuSeedPhraseOption => 'Definir frase semente';

  @override
  String get cashuSeedPhraseTitle => 'Frase semente Cashu';

  @override
  String get cashuSeedPhraseWarning =>
      'Esta frase semente é compartilhada por TODAS as carteiras Cashu. É a única forma de recuperar seus fundos depois de perder este dispositivo. Alterá-la substitui a semente usada para derivar as chaves de todas as carteiras Cashu, portanto os fundos recebidos sob a semente anterior não poderão mais ser encontrados automaticamente.';

  @override
  String get cashuSeedPhraseInstructions =>
      'Insira a frase de recuperação que deseja usar (12, 15, 18, 21 ou 24 palavras). Altere a semente apenas ao restaurar carteiras a partir de uma frase que você já salvou.';

  @override
  String get cashuSeedPhraseLabel => 'Frase semente';

  @override
  String get cashuSeedPhraseHint => 'Cole sua frase semente aqui';

  @override
  String get cashuSeedPhraseConfirmChange =>
      'Entendo que isso altera a semente de todas as carteiras Cashu';

  @override
  String get cashuSeedPhraseInvalid =>
      'Isso não parece uma frase semente válida. Verifique se todas as palavras estão escritas corretamente e na ordem certa.';

  @override
  String get cashuSeedPhraseUpdated =>
      'Frase semente atualizada. Agora ela se aplica a todas as carteiras Cashu. Faça backup da nova frase.';

  @override
  String get cashuSeedPhraseUpdateFailed =>
      'Não foi possível atualizar a frase semente';
}
