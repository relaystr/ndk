// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get lnbitsWalletOption => 'LNbits';

  @override
  String get lnbitsConnectionInstructions =>
      'En LNbits, elige la cartera que quieres conectar, ábrela, pulsa Documentación de API y copia la clave de administrador. Pégala abajo:';

  @override
  String get lnbitsAdminKey => 'Clave de administrador de LNbits';

  @override
  String get lnbitsKeyType => 'Tipo de clave de LNbits';

  @override
  String get lnbitsInvoiceReadKey => 'Clave de facturación/lectura de LNbits';

  @override
  String get lnbitsReadOnlyDescription =>
      'Cartera solo para recibir: permite ver el saldo y el historial y crear facturas. Los pagos están desactivados.';

  @override
  String get lnbitsUrl => 'URL de LNbits';

  @override
  String get lnbitsCredentialsRequired =>
      'Introduce la clave de administrador y la URL de LNbits.';

  @override
  String get lnbitsWalletAdded => 'Cartera LNbits añadida correctamente';

  @override
  String get walletDetailWalletId => 'ID de cartera';

  @override
  String get saveBackupToFile => 'Guardar copia en un archivo';

  @override
  String get backupSavedToFile => 'Copia guardada en un archivo';

  @override
  String get restoreFromFile => 'Restaurar desde un archivo';

  @override
  String get backupFileReadFailed =>
      'No se pudo leer el archivo de copia seleccionado.';

  @override
  String get fetchingWalletConnectionInfo =>
      'Obteniendo información de conexión de la cartera…';

  @override
  String get createAccount => 'Crear tu cuenta';

  @override
  String get newHere => '¿Eres nuevo aquí?';

  @override
  String get nostrAddress => 'Dirección Nostr';

  @override
  String get publicKey => 'Clave pública';

  @override
  String get privateKey => 'Clave privada (inseguro)';

  @override
  String get browserExtension => 'Extensión del navegador';

  @override
  String get connect => 'Conectar';

  @override
  String get install => 'Instalar';

  @override
  String get logout => 'Cerrar sesión';

  @override
  String get nostrAddressHint => 'nombre@ejemplo.com';

  @override
  String get invalidAddress => 'Dirección inválida';

  @override
  String get unableToConnect => 'No se puede conectar';

  @override
  String get publicKeyHint => 'npub1...';

  @override
  String get privateKeyHint => 'nsec1...';

  @override
  String get newToNostr => '¿Nuevo en Nostr?';

  @override
  String get getStarted => 'Comenzar';

  @override
  String get bunker => 'Bunker';

  @override
  String get bunkerAuthentication => 'Autenticación Bunker';

  @override
  String tapToOpen(String url) {
    return 'Toca para abrir: $url';
  }

  @override
  String get showNostrConnectQrcode => 'Mostrar código QR de nostr connect';

  @override
  String get loginWithSignerApp => 'Iniciar sesión con app de firma';

  @override
  String get nostrConnectUrl => 'URL de conexión Nostr';

  @override
  String get copy => 'Copiar';

  @override
  String get addAccount => 'Añadir cuenta';

  @override
  String get readOnly => 'Solo lectura';

  @override
  String get nsec => 'Nsec';

  @override
  String get extension => 'Extensión';

  @override
  String get userMetadata => 'Metadatos de usuario';

  @override
  String get shortTextNote => 'Nota corta';

  @override
  String get recommendRelay => 'Recomendar relay';

  @override
  String get follows => 'Seguidos';

  @override
  String get encryptedDirectMessages => 'Mensajes directos cifrados';

  @override
  String get eventDeletionRequest => 'Solicitud de eliminación';

  @override
  String get repost => 'Republicación';

  @override
  String get reaction => 'Reacción';

  @override
  String get badgeAward => 'Premio de insignia';

  @override
  String get chatMessage => 'Mensaje de chat';

  @override
  String get groupChatThreadedReply => 'Respuesta en hilo de grupo';

  @override
  String get thread => 'Hilo';

  @override
  String get groupThreadReply => 'Respuesta de hilo de grupo';

  @override
  String get seal => 'Sello';

  @override
  String get directMessage => 'Mensaje directo';

  @override
  String get fileMessage => 'Mensaje de archivo';

  @override
  String get genericRepost => 'Republicación genérica';

  @override
  String get reactionToWebsite => 'Reacción a sitio web';

  @override
  String get picture => 'Imagen';

  @override
  String get videoEvent => 'Evento de vídeo';

  @override
  String get shortFormPortraitVideoEvent => 'Vídeo vertical corto';

  @override
  String get internalReference => 'Referencia interna';

  @override
  String get externalReference => 'Referencia externa';

  @override
  String get hardcopyReference => 'Referencia impresa';

  @override
  String get promptReference => 'Referencia de prompt';

  @override
  String get channelCreation => 'Creación de canal';

  @override
  String get channelMetadata => 'Metadatos de canal';

  @override
  String get channelMessage => 'Mensaje de canal';

  @override
  String get channelHideMessage => 'Ocultar mensaje de canal';

  @override
  String get channelMuteUser => 'Silenciar usuario de canal';

  @override
  String get requestToVanish => 'Solicitud de desaparición';

  @override
  String get chessPgn => 'Ajedrez (PGN)';

  @override
  String get mlsKeyPackage => 'Paquete de claves MLS';

  @override
  String get mlsWelcome => 'Bienvenida MLS';

  @override
  String get mlsGroupEvent => 'Evento de grupo MLS';

  @override
  String get mergeRequests => 'Solicitudes de fusión';

  @override
  String get pollResponse => 'Respuesta de encuesta';

  @override
  String get marketplaceBid => 'Oferta de mercado';

  @override
  String get marketplaceBidConfirmation => 'Confirmación de oferta';

  @override
  String get openTimestamps => 'OpenTimestamps';

  @override
  String get giftWrap => 'Envoltorio de regalo';

  @override
  String get fileMetadata => 'Metadatos de archivo';

  @override
  String get poll => 'Encuesta';

  @override
  String get comment => 'Comentario';

  @override
  String get voiceMessage => 'Mensaje de voz';

  @override
  String get voiceMessageComment => 'Comentario de voz';

  @override
  String get liveChatMessage => 'Mensaje de chat en vivo';

  @override
  String get codeSnippet => 'Fragmento de código';

  @override
  String get gitPatch => 'Parche Git';

  @override
  String get gitPullRequest => 'Pull Request Git';

  @override
  String get gitStatusUpdate => 'Actualización de estado Git';

  @override
  String get gitIssue => 'Issue Git';

  @override
  String get gitIssueUpdate => 'Actualización de issue Git';

  @override
  String get status => 'Estado';

  @override
  String get statusUpdate => 'Actualización de estado';

  @override
  String get statusDelete => 'Eliminación de estado';

  @override
  String get statusReply => 'Respuesta de estado';

  @override
  String get problemTracker => 'Rastreador de problemas';

  @override
  String get reporting => 'Reporte';

  @override
  String get label => 'Etiqueta';

  @override
  String get relayReviews => 'Reseñas de relays';

  @override
  String get aiEmbeddings => 'Embeddings IA / Listas vectoriales';

  @override
  String get torrent => 'Torrent';

  @override
  String get torrentComment => 'Comentario de torrent';

  @override
  String get coinjoinPool => 'Pool Coinjoin';

  @override
  String get communityPostApproval => 'Aprobación de post comunitario';

  @override
  String get jobRequest => 'Solicitud de trabajo';

  @override
  String get jobResult => 'Resultado de trabajo';

  @override
  String get jobFeedback => 'Retroalimentación de trabajo';

  @override
  String get cashuWalletToken => 'Token de cartera Cashu';

  @override
  String get cashuWalletProofs => 'Pruebas de cartera Cashu';

  @override
  String get cashuWalletHistory => 'Historial de cartera Cashu';

  @override
  String get geocacheCreate => 'Crear geocaché';

  @override
  String get geocacheUpdate => 'Actualizar geocaché';

  @override
  String get groupControlEvent => 'Evento de control de grupo';

  @override
  String get zapGoal => 'Objetivo de Zap';

  @override
  String get nutzap => 'Nutzap';

  @override
  String get tidalLogin => 'Inicio de sesión Tidal';

  @override
  String get zapRequest => 'Solicitud de Zap';

  @override
  String get zap => 'Zap';

  @override
  String get highlights => 'Destacados';

  @override
  String get muteList => 'Lista de silenciados';

  @override
  String get pinList => 'Lista fijada';

  @override
  String get relayListMetadata => 'Metadatos de lista de relays';

  @override
  String get bookmarkList => 'Lista de marcadores';

  @override
  String get communitiesList => 'Lista de comunidades';

  @override
  String get publicChatsList => 'Lista de chats públicos';

  @override
  String get blockedRelaysList => 'Lista de relays bloqueados';

  @override
  String get searchRelaysList => 'Lista de relays de búsqueda';

  @override
  String get userGroups => 'Grupos de usuario';

  @override
  String get favoritesList => 'Lista de favoritos';

  @override
  String get privateEventsList => 'Lista de eventos privados';

  @override
  String get interestsList => 'Lista de intereses';

  @override
  String get mediaFollowsList => 'Lista de medios seguidos';

  @override
  String get peopleFollowsList => 'Lista de personas seguidas';

  @override
  String get userEmojiList => 'Lista de emojis de usuario';

  @override
  String get dmRelayList => 'Lista de relays de DM';

  @override
  String get keyPackageRelayList => 'Lista de relays KeyPackage';

  @override
  String get userServerList => 'Lista de servidores de usuario';

  @override
  String get fileStorageServerList => 'Lista de servidores de almacenamiento';

  @override
  String get relayMonitorAnnouncement => 'Anuncio de monitor de relay';

  @override
  String get roomPresence => 'Presencia en sala';

  @override
  String get proxyAnnouncement => 'Anuncio de proxy';

  @override
  String get transportMethodAnnouncement => 'Anuncio de método de transporte';

  @override
  String get walletInfo => 'Info de cartera';

  @override
  String get cashuWalletEvent => 'Evento de cartera Cashu';

  @override
  String get lightningPubRpc => 'RPC Lightning Pub';

  @override
  String get clientAuthentication => 'Autenticación de cliente';

  @override
  String get walletRequest => 'Solicitud de cartera';

  @override
  String get walletResponse => 'Respuesta de cartera';

  @override
  String get nostrConnectEvent => 'Nostr Connect';

  @override
  String get blobsStoredOnMediaservers => 'Blobs en servidores de medios';

  @override
  String get httpAuth => 'Autenticación HTTP';

  @override
  String get categorizedPeopleList => 'Lista de personas categorizada';

  @override
  String get categorizedBookmarkList => 'Lista de marcadores categorizada';

  @override
  String get categorizedRelayList => 'Lista de relays categorizada';

  @override
  String get bookmarkSets => 'Conjuntos de marcadores';

  @override
  String get curationSets => 'Conjuntos de curación';

  @override
  String get videoSets => 'Conjuntos de vídeos';

  @override
  String get kindMuteSets => 'Conjuntos de kinds silenciados';

  @override
  String get profileBadges => 'Insignias de perfil';

  @override
  String get badgeDefinition => 'Definición de insignia';

  @override
  String get interestSets => 'Conjuntos de intereses';

  @override
  String get createOrUpdateStall => 'Crear o actualizar puesto';

  @override
  String get createOrUpdateProduct => 'Crear o actualizar producto';

  @override
  String get marketplaceUiUx => 'Interfaz de mercado';

  @override
  String get productSoldAsAuction => 'Producto vendido en subasta';

  @override
  String get longFormContent => 'Contenido de formato largo';

  @override
  String get draftLongFormContent => 'Borrador de contenido largo';

  @override
  String get emojiSets => 'Conjuntos de emojis';

  @override
  String get curatedPublicationItem => 'Elemento de publicación curada';

  @override
  String get curatedPublicationDraft => 'Borrador de publicación curada';

  @override
  String get releaseArtifactSets => 'Conjuntos de artefactos de release';

  @override
  String get applicationSpecificData => 'Datos específicos de aplicación';

  @override
  String get relayDiscovery => 'Descubrimiento de relay';

  @override
  String get appCurationSets => 'Conjuntos de curación de apps';

  @override
  String get liveEvent => 'Evento en vivo';

  @override
  String get userStatus => 'Estado de usuario';

  @override
  String get slideSet => 'Conjunto de diapositivas';

  @override
  String get classifiedListing => 'Anuncio clasificado';

  @override
  String get draftClassifiedListing => 'Borrador de anuncio clasificado';

  @override
  String get repositoryAnnouncement => 'Anuncio de repositorio';

  @override
  String get repositoryStateAnnouncement => 'Anuncio de estado de repositorio';

  @override
  String get wikiArticle => 'Artículo wiki';

  @override
  String get redirects => 'Redirecciones';

  @override
  String get draftEvent => 'Borrador de evento';

  @override
  String get linkSet => 'Conjunto de enlaces';

  @override
  String get feed => 'Feed';

  @override
  String get dateBasedCalendarEvent => 'Evento de calendario por fecha';

  @override
  String get timeBasedCalendarEvent => 'Evento de calendario por hora';

  @override
  String get calendar => 'Calendario';

  @override
  String get calendarEventRsvp => 'RSVP de evento de calendario';

  @override
  String get handlerRecommendation => 'Recomendación de manejador';

  @override
  String get handlerInformation => 'Información de manejador';

  @override
  String get softwareApplication => 'Aplicación de software';

  @override
  String get videoView => 'Vista de vídeo';

  @override
  String get communityDefinition => 'Definición de comunidad';

  @override
  String get geocacheListing => 'Listado de geocaché';

  @override
  String get mintAnnouncement => 'Anuncio de mint';

  @override
  String get mintQuote => 'Cotización de mint';

  @override
  String get peerToPeerOrder => 'Orden peer-to-peer';

  @override
  String get groupMetadata => 'Metadatos de grupo';

  @override
  String get groupAdminMetadata => 'Metadatos de admin de grupo';

  @override
  String get groupMemberMetadata => 'Metadatos de miembro de grupo';

  @override
  String get groupAdminsList => 'Lista de admins de grupo';

  @override
  String get groupMembersList => 'Lista de miembros de grupo';

  @override
  String get groupRoles => 'Roles de grupo';

  @override
  String get groupPermissions => 'Permisos de grupo';

  @override
  String get groupChatMessage => 'Mensaje de chat de grupo';

  @override
  String get groupChatThread => 'Hilo de chat de grupo';

  @override
  String get groupPinned => 'Fijado de grupo';

  @override
  String get starterPacks => 'Packs de inicio';

  @override
  String get mediaStarterPacks => 'Packs de medios de inicio';

  @override
  String get webBookmarks => 'Marcadores web';

  @override
  String unknownEventKind(int kind) {
    return 'Tipo de evento $kind';
  }

  @override
  String get walletsTitle => 'Carteras';

  @override
  String get recentActivityTitle => 'Actividad Reciente';

  @override
  String get addCashuWallet => 'Agregar Cartera Cashu';

  @override
  String get addNwcWallet => 'Agregar Cartera NWC';

  @override
  String get addLnurlWallet => 'Agregar Cartera LNURL';

  @override
  String get addCashuTooltip => 'Agregar Cartera Cashu';

  @override
  String get addNwcTooltip => 'Agregar Cartera NWC';

  @override
  String get addLnurlTooltip => 'Agregar Cartera LNURL';

  @override
  String get addCashuWalletTitle => 'Agregar Cartera Cashu';

  @override
  String get enterMintUrl =>
      'Ingrese la URL del mint para agregar una cartera Cashu.';

  @override
  String get mintUrl => 'URL del Mint';

  @override
  String get mintUrlHint => 'https://mint.ejemplo.com';

  @override
  String get pleaseEnterMintUrl => 'Por favor ingrese una URL del mint';

  @override
  String get cashuWalletAdded => '¡Cartera Cashu agregada exitosamente!';

  @override
  String get failedToAddMint =>
      'Error al agregar el mint. Por favor verifique la URL e intente de nuevo.';

  @override
  String get addNwcWalletTitle => 'Agregar Cartera NWC';

  @override
  String get faucet => 'Grifo';

  @override
  String get manual => 'Manual';

  @override
  String get nwcFaucetDescription =>
      'Cree una cartera de prueba con sats del grifo NWC.';

  @override
  String get startingBalance => 'Saldo Inicial';

  @override
  String get startingBalanceHint => '10000';

  @override
  String get nwcConnectionUri => 'URI de Conexión NWC';

  @override
  String get nwcConnectionUriHint => 'nostr+walletconnect://...';

  @override
  String get nwcWalletAdded => '¡Cartera NWC agregada exitosamente!';

  @override
  String nwcFaucetWalletAdded(int balance) {
    return '¡Cartera de grifo NWC agregada con $balance sats!';
  }

  @override
  String get invalidFaucetResponse => 'Respuesta inválida del grifo';

  @override
  String get errorCreatingWallet => 'Error al crear la cartera';

  @override
  String get addLnurlWalletTitle => 'Agregar Cartera LNURL';

  @override
  String get enterLnurlIdentifier =>
      'Ingrese su identificador LNURL (usuario@dominio.com).';

  @override
  String get lnurlIdentifierHint => 'usuario@ejemplo.com';

  @override
  String get pleaseEnterValidIdentifier =>
      'Por favor ingrese un identificador válido (usuario@dominio.com)';

  @override
  String get lnurlWalletAdded => '¡Cartera LNURL agregada exitosamente!';

  @override
  String get cancel => 'Cancelar';

  @override
  String get add => 'Agregar';

  @override
  String get send => 'Enviar';

  @override
  String get receive => 'Recibir';

  @override
  String get setAsDefaultForReceiving =>
      'Establecer como predeterminada para recibir';

  @override
  String get setAsDefaultForSending =>
      'Establecer como predeterminada para enviar';

  @override
  String get defaultForReceiving => 'Predeterminada para recibir';

  @override
  String get defaultForSending => 'Predeterminada para enviar';

  @override
  String get defaultWalletForReceivingTooltip =>
      'Esta cartera es la predeterminada para recibir pagos.';

  @override
  String get defaultWalletForSendingTooltip =>
      'Esta cartera es la predeterminada para enviar pagos.';

  @override
  String get sendOptionsTitle => 'Opciones de Envío';

  @override
  String get sendByToken => 'Enviar por Token';

  @override
  String get sendByTokenDescription => 'Crear un token Cashu para enviar';

  @override
  String get sendByLightning => 'Enviar por Lightning';

  @override
  String get sendByLightningDescription => 'Pagar una factura Lightning';

  @override
  String get payInvoiceTitle => 'Pagar Factura';

  @override
  String get sendToWallet => 'Enviar a una cartera';

  @override
  String get sendToWalletDescription => 'Transferir a otra cartera compatible';

  @override
  String get noCompatibleReceivingWallets =>
      'No hay carteras receptoras compatibles';

  @override
  String get noCompatibleReceivingWalletsDescription =>
      'Añade o conecta otra cartera que pueda recibir un pago compatible con esta cartera.';

  @override
  String get destinationWallet => 'Cartera de destino';

  @override
  String walletTransferSubmitted(String walletName) {
    return 'Pago enviado a $walletName';
  }

  @override
  String get invoice => 'Factura';

  @override
  String get invoiceHint => 'lnbc...';

  @override
  String get pleaseEnterInvoice => 'Por favor ingrese una factura';

  @override
  String get invoicePaid => '¡Factura pagada!';

  @override
  String paymentFailed(String message) {
    return 'Pago fallido: $message';
  }

  @override
  String get receiveOptionsTitle => 'Opciones de Recepción';

  @override
  String get receiveByToken => 'Recibir por Token';

  @override
  String get receiveByTokenDescription => 'Recibir un token Cashu';

  @override
  String get receiveByLightning => 'Recibir por Lightning';

  @override
  String get receiveByLightningDescription => 'Crear una factura Lightning';

  @override
  String get receiveByTokenTitle => 'Recibir por Token';

  @override
  String get token => 'Token';

  @override
  String get tokenHint => 'Pegue el token aquí...';

  @override
  String get pleaseEnterToken => 'Por favor ingrese un token';

  @override
  String get tokenReceived => '¡Token recibido!';

  @override
  String get createInvoiceTitle => 'Crear Factura';

  @override
  String get amount => 'Monto';

  @override
  String get amountHint => '100';

  @override
  String get pleaseEnterValidAmount => 'Por favor ingrese un monto válido';

  @override
  String get tokenCopiedToClipboard => '¡Token copiado al portapapeles!';

  @override
  String get invoiceCreatedAndCopied => '¡Factura creada y copiada!';

  @override
  String get invoiceTrackingTitle => 'Factura Lightning';

  @override
  String get invoiceCreatedMessage => '¡Factura creada y copiada!';

  @override
  String get close => 'Cerrar';

  @override
  String get copyAgain => 'Copiar de Nuevo';

  @override
  String get copied => '¡Copiado!';

  @override
  String get paymentReceived => '¡Pago recibido!';

  @override
  String get waitingForPayment => 'Esperando el pago...';

  @override
  String get paid => '¡Pagado!';

  @override
  String get createToken => 'Crear Token';

  @override
  String get pay => 'Pagar';

  @override
  String get create => 'Crear';

  @override
  String get pendingTransactions => 'Pendientes';

  @override
  String get backupSeedWarning =>
      'Haz una copia de tu frase de recuperación cashu';

  @override
  String get backupSeedTitle => 'Copia de la frase de recuperación cashu';

  @override
  String get backupSeedInstructions =>
      'Escribe estas palabras en orden y guárdalas en un lugar seguro. Son la única forma de recuperar tus fondos cashu si pierdes este dispositivo.';

  @override
  String get backupSeedConfirm =>
      'He anotado mi frase de recuperación y la he guardado de forma segura';

  @override
  String get backupSeedDone => 'Ya hice la copia';

  @override
  String get reclaimPendingFunds => 'Recuperar fondos pendientes';

  @override
  String get reclaimPendingTitle => 'Recuperar fondos pendientes';

  @override
  String get recentTransactions => 'Transacciones Recientes';

  @override
  String get noRecentTransactions => 'No hay transacciones recientes';

  @override
  String get noWalletsYet => 'No hay carteras aún';

  @override
  String get noWalletsAvailable => 'No hay carteras disponibles';

  @override
  String get tapToAddWallet => 'Toque + para agregar una';

  @override
  String get delete => 'Eliminar';

  @override
  String error(String message) {
    return 'Error: $message';
  }

  @override
  String get unknownWalletType => 'Desconocido';

  @override
  String get cashuWallet => 'Cashu';

  @override
  String get nwcWallet => 'NWC';

  @override
  String get lnurlWallet => 'LNURL';

  @override
  String get nwcWalletSubtitle => 'Cartera NWC';

  @override
  String get balance => 'Saldo';

  @override
  String get sats => 'sats';

  @override
  String get selected => 'SELECCIONADA';

  @override
  String get receiveOnlyWallet => 'Cartera solo para recibir';

  @override
  String receiveRange(int min, int max) {
    return 'Recibir: $min - $max sats';
  }

  @override
  String get limitsUnavailable => 'Límites no disponibles';

  @override
  String get tokenCopied => 'Token copiado';

  @override
  String get deleteWalletConfirmation => '¿Eliminar Cartera?';

  @override
  String get deleteWalletConfirmationMessage =>
      '¿Está seguro de que desea eliminar esta cartera? Esta acción no se puede deshacer.';

  @override
  String get addWalletTitle => 'Añadir Cartera';

  @override
  String get addWalletDescription =>
      'Escanea un código QR de cartera compatible, pega sus datos o conéctate mediante una aplicación de cartera.';

  @override
  String get scanWalletQrCode => 'Escanear QR de cartera';

  @override
  String get connectWithWallet => 'Conectar con una cartera';

  @override
  String get chooseWalletApp => 'Elegir aplicación de cartera';

  @override
  String get oneClickConnect => 'Conectar con 1 clic';

  @override
  String get chooseWallet => 'Elegir cartera';

  @override
  String get albyWalletOption => 'Alby';

  @override
  String get albyCloudOption => 'Alby Cloud';

  @override
  String get coinosWalletOption => 'Coinos';

  @override
  String get manualNwcConnection => 'Conexión NWC manual';

  @override
  String walletConnectionFinishIn(String walletName) {
    return 'Finaliza la conexión en $walletName';
  }

  @override
  String walletConnectionConnecting(String walletName) {
    return 'Conectando $walletName…';
  }

  @override
  String walletConnectionConnected(String walletName) {
    return '$walletName conectada';
  }

  @override
  String walletConnectionFailed(String walletName) {
    return 'No se pudo conectar $walletName';
  }

  @override
  String get retry => 'Reintentar';

  @override
  String get walletUnreachable => 'Cartera inaccesible';

  @override
  String get chooseAnotherWallet => 'Elegir otra cartera';

  @override
  String get chooseWalletAppDescription =>
      'Aprueba una conexión NWC en una cartera instalada';

  @override
  String get walletInput => 'Dirección o conexión de cartera';

  @override
  String get walletInputHint =>
      'NWC, dirección Lightning/BIP353, oferta BOLT12/BIP321 o URL HTTPS de un mint Cashu';

  @override
  String get unsupportedWalletInput =>
      'Esta dirección o conexión de cartera no es compatible.';

  @override
  String get detected => 'Detectado';

  @override
  String get lightningAddressInputType => 'Dirección Lightning o BIP353';

  @override
  String get manualWalletSetup => 'Configurar manualmente';

  @override
  String get chooseWalletType => 'Elegir tipo de cartera';

  @override
  String get nwcWalletTypeTitle => 'Nostr Wallet Connect';

  @override
  String get nwcWalletTypeSubtitle => 'Conectarse a una cartera remota con NWC';

  @override
  String get lnurlWalletTypeTitle => 'Direccion Lightning (LNURL)';

  @override
  String get lnurlWalletTypeSubtitle =>
      'Usar una direccion Lightning (LNURL) solo para recibir';

  @override
  String get cashuWalletTypeTitle => 'Cashu';

  @override
  String get chooseCashuMint => 'Elegir mint Cashu';

  @override
  String get cashuMintRatingsNotice =>
      'Las valoraciones de la comunidad proceden de reseñas Nostr firmadas. Una valoración alta no garantiza que un mint sea seguro.';

  @override
  String get cashuMintDiscoveryFailed =>
      'No se pudieron cargar las sugerencias de mints.';

  @override
  String get noCashuMintSuggestions =>
      'No se encontraron sugerencias de mints disponibles.';

  @override
  String get noRatingsYet => 'Aún sin valoraciones';

  @override
  String cashuMintRating(String rating, int count) {
    return '★ $rating · $count reseñas';
  }

  @override
  String get enterMintUrlManually => 'Introducir URL del mint manualmente';

  @override
  String get cashuWalletTypeSubtitle =>
      'Usar una cartera ecash respaldada por una mint de Cashu';

  @override
  String get cashuOption => 'Cashu';

  @override
  String get nwcOption => 'NWC';

  @override
  String get lnurlOption => 'LNURL';

  @override
  String get connectNwcTitle => 'Conectar NWC';

  @override
  String get chooseNwcMethod => 'Elegir método de conexión';

  @override
  String get albyGoOption => 'Alby Go';

  @override
  String get albyGoQrScanInstructions =>
      'En Alby Go, toca «Enviar» y luego escanea este código QR.';

  @override
  String get allodOption => 'Allod';

  @override
  String get allodQrScanInstructions =>
      'En Allod, toca «Enviar» y luego escanea este código QR.';

  @override
  String walletAppInfoLink(String walletName, String site) {
    return '¿Nuevo en $walletName? Ejecuta un nodo y descarga la app en $site';
  }

  @override
  String get manualOption => 'Manual';

  @override
  String get faucetOption => 'Faucet';

  @override
  String get invalidNwcQrCode => 'Código QR NWC inválido';

  @override
  String get scanNwcQrCodeTitle => 'Escanear código QR NWC';

  @override
  String get cameraNotAvailable => 'Cámara no disponible';

  @override
  String get scanNwcInstructions =>
      'Escanee el código QR de su aplicación de billetera NWC';

  @override
  String get invalidNwcUri => 'URI NWC inválida';

  @override
  String get paste => 'Pegar';

  @override
  String get clearInput => 'Borrar entrada';

  @override
  String get pasteOrEnter => 'Pegar o escribir';

  @override
  String get fromYourProfile => 'De tu perfil';

  @override
  String get orEnterManually => 'O ingresa manualmente:';

  @override
  String get renameWallet => 'Renombrar';

  @override
  String get pickColor => 'Elegir color';

  @override
  String get deleteWallet => 'Eliminar';

  @override
  String get walletName => 'Nombre de la cartera';

  @override
  String get walletNameHint => 'Ingrese el nombre de la cartera';

  @override
  String get save => 'Guardar';

  @override
  String get walletRenamed => 'Cartera renombrada';

  @override
  String budgetUsedOf(int used, int total) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Presupuesto: $usedString / $totalString';
  }

  @override
  String budgetRenewsIn(int days) {
    return 'Se renueva en $days días';
  }

  @override
  String get budgetDaily => 'Diario';

  @override
  String get budgetWeekly => 'Semanal';

  @override
  String get budgetMonthly => 'Mensual';

  @override
  String get budgetYearly => 'Anual';

  @override
  String get budgetNever => 'Nunca';

  @override
  String get backup => 'Copia de seguridad';

  @override
  String get restore => 'Restaurar';

  @override
  String get cashuBackupTitle => 'Copia de seguridad de Cashu';

  @override
  String get cashuBackupWarning =>
      'Esta copia contiene tus pruebas ecash, que permiten a quien las posea gastar los fondos. Mantenla privada y guárdala en un lugar seguro. La frase de recuperación se guarda por separado.';

  @override
  String get generatingBackup => 'Creando copia de seguridad...';

  @override
  String get copyBackup => 'Copiar copia de seguridad';

  @override
  String get backupCopiedToClipboard =>
      'Copia de seguridad copiada al portapapeles';

  @override
  String get cashuRestoreTitle => 'Restaurar copia de seguridad de Cashu';

  @override
  String get backupJson => 'Copia de seguridad JSON';

  @override
  String get backupJsonHint => 'Pega aquí tu copia de seguridad JSON';

  @override
  String get pleaseEnterBackup => 'Introduce una copia de seguridad';

  @override
  String get restoringBackup => 'Restaurando copia de seguridad...';

  @override
  String appUpdateVersionAvailable(String version) {
    return 'Versión $version disponible';
  }

  @override
  String get appUpdateLater => 'Más tarde';

  @override
  String get appUpdateView => 'Ver actualización';

  @override
  String get appUpdateChecking => 'Buscando actualizaciones…';

  @override
  String get appUpdateCheckFailed => 'Error al buscar actualizaciones';

  @override
  String appUpdateInstalled(String version) {
    return 'Instalada: $version';
  }

  @override
  String get appUpdatesTitle => 'Actualizaciones de la app';

  @override
  String get appUpdateNone => 'No hay actualizaciones disponibles';

  @override
  String appUpdateTitle(String currentVersion, String availableVersion) {
    return 'Actualizar $currentVersion → $availableVersion';
  }

  @override
  String appUpdateSizeMb(String size) {
    return '$size MB';
  }

  @override
  String get appUpdateAllowInstalls =>
      'Permite instalaciones desde esta app y vuelve a pulsar Actualizar.';

  @override
  String get appUpdateCompleteInstallation =>
      'Completa la instalación en el instalador del sistema Android.';

  @override
  String get appUpdateFailed => 'Error de actualización';

  @override
  String get appUpdateCancel => 'Cancelar';

  @override
  String get appUpdateAction => 'Actualizar';

  @override
  String get appUpdateDownload => 'Descargar';

  @override
  String get appUpdateUpToDate => 'Todo está actualizado';

  @override
  String get appUpdateAheadOfPublished => 'Más reciente que la publicada';

  @override
  String appUpdateAheadOfPublishedMessage(
    String installedVersion,
    String publishedVersion,
  ) {
    return 'La versión instalada $installedVersion es más reciente que la última versión publicada $publishedVersion. Los detalles aparecerán cuando se publique esta versión.';
  }

  @override
  String get appUpdateCheckFailedMessage =>
      'No se pudieron buscar actualizaciones.';

  @override
  String appUpdateLatest(String version) {
    return 'La versión $version es la última disponible.';
  }

  @override
  String get appUpdateClose => 'Cerrar';

  @override
  String get appUpdateCheckAgain => 'Buscar de nuevo';

  @override
  String appUpdateInstalledVersion(String version) {
    return 'Versión instalada $version';
  }

  @override
  String appUpdateInstalledAndAvailable(
    String installedVersion,
    String availableVersion,
  ) {
    return 'Versión instalada $installedVersion. Actualización $availableVersion disponible.';
  }

  @override
  String get appUpdateChangelog => 'Registro de cambios';

  @override
  String get appUpdateReleaseHistory => 'Historial de versiones';

  @override
  String get appUpdateInstalledBadge => 'Instalada';

  @override
  String get appUpdateAvailableBadge => 'Actualización disponible';

  @override
  String get appUpdateLatestBadge => 'Más reciente';

  @override
  String get appUpdateNoReleases => 'Aún no se ha publicado ninguna versión.';

  @override
  String get appUpdateAcrossAllReleases => 'En todas las versiones';

  @override
  String get appUpdateReleaseDetails => 'Detalles de la versión';

  @override
  String get appUpdateWhatsNew => 'Novedades';

  @override
  String appUpdatePublishedOn(String date) {
    return 'Publicado el $date';
  }

  @override
  String appUpdateChannel(String channel) {
    return 'Canal: $channel';
  }

  @override
  String appUpdateArchitecture(String architecture) {
    return 'Arquitectura: $architecture';
  }

  @override
  String appUpdateVersionCode(int versionCode) {
    return 'Compilación $versionCode';
  }

  @override
  String appUpdateReleaseVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get appUpdateNoReleaseNotes => 'No se publicaron notas de la versión.';

  @override
  String get appUpdatePublisher => 'Editor';

  @override
  String get appUpdatePublisherSignatureVerified =>
      'Firma del evento Nostr verificada';

  @override
  String get appUpdateCertificateDeclared =>
      'Certificado de firma de Android declarado por el editor';

  @override
  String appUpdateSource(String host) {
    return 'Fuente de descarga: $host';
  }

  @override
  String get appUpdateCommunity => 'Comunidad';

  @override
  String appUpdateZapSummary(int count, int sats) {
    return '$count zaps · $sats sats';
  }

  @override
  String get appUpdateSatsBy => 'sats de';

  @override
  String appUpdateReactionCount(int count) {
    return '$count reacciones';
  }

  @override
  String appUpdateCommentCount(int count) {
    return '$count comentarios';
  }

  @override
  String get appUpdateSocialLoadFailed =>
      'No se pudo cargar la actividad de la comunidad.';

  @override
  String get appUpdateComments => 'Comentarios';

  @override
  String get appUpdateNoComments => 'Aún no hay comentarios.';

  @override
  String get appUpdateCommentHint => 'Comparte tu opinión sobre esta versión';

  @override
  String get appUpdatePostComment => 'Publicar comentario';

  @override
  String get appUpdateSignInToComment =>
      'Inicia sesión con una cuenta Nostr para comentar.';

  @override
  String get appUpdateTechnicalDetails => 'Detalles técnicos';

  @override
  String get appUpdateViewStatus => 'Ver estado de actualización';

  @override
  String restoreSuccess(int count) {
    return 'Pruebas restauradas de la copia de seguridad: $count';
  }

  @override
  String get bolt12Wallet => 'Cartera BOLT12';

  @override
  String get bolt12WalletSubtitle => 'Oferta Lightning reutilizable';

  @override
  String get bolt12PrivateOfferSubtitle => 'Oferta privada reutilizable';

  @override
  String get anyAmount => 'Cualquier importe';

  @override
  String get blindedRoute => 'Ruta oculta';

  @override
  String fromAmountSats(String amount) {
    return 'Desde $amount sats';
  }

  @override
  String fromAmountMsats(String amount) {
    return 'Desde $amount msats';
  }

  @override
  String fromCurrencyAmount(String amount, String currency) {
    return 'Desde $amount $currency';
  }

  @override
  String bolt12Expires(String date) {
    return 'Caduca el $date';
  }

  @override
  String get bolt12WalletTypeTitle => 'Oferta BOLT12';

  @override
  String get bip353WalletTypeTitle => 'BIP353';

  @override
  String get lnurlProtocol => 'LNURL';

  @override
  String get bolt12WalletTypeSubtitle =>
      'Cartera solo de recepción con una oferta reutilizable';

  @override
  String get addBolt12WalletTitle => 'Añadir cartera BOLT12';

  @override
  String get enterBolt12Input =>
      'Introduce o escanea una oferta lno, un URI bitcoin:?lno=… o una dirección BIP353.';

  @override
  String get bolt12Input => 'Destino de pago BOLT12';

  @override
  String get bolt12InputHint => 'lno1…, bitcoin:?lno=… o usuario@dominio.com';

  @override
  String get walletNameOptional => 'Nombre de la cartera (opcional)';

  @override
  String get scanBolt12QrCodeTitle => 'Escanear código QR BOLT12';

  @override
  String get invalidBolt12QrCode =>
      'El código QR no contiene un destino de pago BOLT12, BIP321 o BIP353.';

  @override
  String get pleaseEnterBolt12Input =>
      'Introduce una oferta BOLT12 o una dirección BIP353.';

  @override
  String get bolt12WalletAdded => '¡Cartera BOLT12 añadida correctamente!';

  @override
  String get bolt12OfferTitle => 'Recibir con BOLT12';

  @override
  String get bolt12OfferInstructions =>
      'Comparte esta oferta reutilizable para recibir un pago Lightning.';

  @override
  String get confirm => 'Confirmar';

  @override
  String get reviewWallet => 'Revisar cartera';

  @override
  String get confirmWalletTitle => 'Confirmar cartera';

  @override
  String get confirmWalletDescription =>
      'Revisa estos datos antes de añadir la cartera.';

  @override
  String get walletDetailType => 'Tipo de cartera';

  @override
  String get walletDetailAddress => 'Dirección';

  @override
  String get walletDetailDomain => 'Dominio';

  @override
  String get walletDetailUrl => 'URL';

  @override
  String get walletDetailPublicKey => 'Clave pública';

  @override
  String get walletDetailRelay => 'Relay';

  @override
  String get walletDetailRelays => 'Relays';

  @override
  String get walletDetailSecret => 'Secreto de conexión';

  @override
  String get walletSecretHidden => 'Presente y oculto por seguridad';

  @override
  String get walletDetailDescription => 'Descripción';

  @override
  String get walletDetailDetails => 'Detalles';

  @override
  String get walletDetailIssuer => 'Emisor';

  @override
  String get walletDetailAmount => 'Importe';

  @override
  String get walletDetailCurrency => 'Moneda';

  @override
  String get walletDetailExpiry => 'Caduca';

  @override
  String get walletDetailNodeId => 'ID del nodo';

  @override
  String get walletDetailOffer => 'Oferta BOLT12';

  @override
  String get walletDetailVersion => 'Versión';

  @override
  String get walletDetailUnits => 'Unidades compatibles';

  @override
  String get walletDetailContact => 'Contacto';

  @override
  String get walletDetailTerms => 'Términos del servicio';

  @override
  String get walletDetailMessage => 'Mensaje';

  @override
  String get walletDetailCommunityRating => 'Valoración de la comunidad';

  @override
  String get walletDetailCommunityReviews =>
      'Reseñas recientes de la comunidad';

  @override
  String get refreshBalance => 'Actualizar saldo';

  @override
  String get balanceRefreshed => 'Saldo actualizado';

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
  String get cashuQuoteRecoveryTitle => 'Recuperar cotización de acuñación';

  @override
  String get recoverQuote => 'Recuperar cotización';

  @override
  String get enterQuoteId =>
      'Ingresa el ID de la cotización de acuñación a recuperar. La clave de bloqueo se recupera desde tu frase semilla.';

  @override
  String get quoteId => 'ID de cotización';

  @override
  String get quoteIdHint => 'Pega el ID de la cotización aquí';

  @override
  String get pleaseEnterQuoteId => 'Por favor, ingresa un ID de cotización';

  @override
  String get cashuQuoteRecoveryStageFetchingQuote =>
      'Obteniendo cotización de la acuñadora...';

  @override
  String get cashuQuoteRecoveryStageRecoveringKey =>
      'Recuperando clave de bloqueo desde tu semilla...';

  @override
  String get cashuQuoteRecoveryStageCompletingMint =>
      'Completando acuñación...';

  @override
  String cashuQuoteRecoveryKeyRecovered(int counter) {
    return 'Clave de bloqueo recuperada (contador de derivación $counter)';
  }

  @override
  String get cashuQuoteRecoveryCompleted =>
      'Cotización recuperada y fondos agregados a tu saldo';

  @override
  String get quoteRecoveryFailed => 'Error al recuperar la cotización';

  @override
  String get restoreFundsFromMint => 'Restaurar fondos desde la acuñadora';

  @override
  String get cashuRestoreFundsTitle => 'Restaurar fondos desde la acuñadora';

  @override
  String get cashuRestoreDescription =>
      'Busca comprobantes derivados de tu semilla en la acuñadora y los restaura en esta cartera.';

  @override
  String get startRestore => 'Iniciar restauración';

  @override
  String get cashuRestoreStageFetchingKeysets =>
      'Obteniendo conjuntos de claves de la acuñadora...';

  @override
  String get cashuRestoreStageScanning =>
      'Escaneando la acuñadora en busca de tus fondos...';

  @override
  String cashuRestoreScanProgress(int keysets, int proofs) {
    String _temp0 = intl.Intl.pluralLogic(
      keysets,
      locale: localeName,
      other: 'Se escanearon $keysets conjuntos de claves',
      one: 'Se escaneó 1 conjunto de claves',
      zero: 'No se escanearon conjuntos de claves',
    );
    String _temp1 = intl.Intl.pluralLogic(
      proofs,
      locale: localeName,
      other: 'Se encontraron $proofs comprobantes',
      one: 'Se encontró 1 comprobante',
      zero: 'No se encontraron comprobantes',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get cashuRestoreStageCompleted => 'Restauración completa';

  @override
  String get cashuRestoreAlsoRestoresQuotes =>
      'También recupera cotizaciones de acuñación pendientes';

  @override
  String restoredFromMint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se restauraron $count comprobantes',
      one: 'Se restauró 1 comprobante',
      zero: 'No se restauraron comprobantes',
    );
    return '$_temp0 desde la acuñadora';
  }

  @override
  String get restoreFailed => 'Error en la restauración';

  @override
  String get restoreFromBackup => 'Restaurar desde copia de seguridad';

  @override
  String get cashuRestoreMenuTitle => 'Restaurar y copia de seguridad';

  @override
  String get cashuSeedPhraseOption => 'Establecer frase semilla';

  @override
  String get cashuSeedPhraseTitle => 'Frase semilla de Cashu';

  @override
  String get cashuSeedPhraseWarning =>
      'Esta frase semilla es compartida por TODAS las carteras Cashu. Es la única forma de recuperar tus fondos si pierdes este dispositivo. Cambiarla reemplaza la semilla utilizada para derivar las claves de cada cartera Cashu, por lo que los fondos recibidos con la semilla anterior ya no se podrán encontrar automáticamente.';

  @override
  String get cashuSeedPhraseInstructions =>
      'Ingresa la frase de recuperación que quieras usar (12, 15, 18, 21 o 24 palabras). Cambia la semilla solo al restaurar carteras desde una frase que ya hayas guardado.';

  @override
  String get cashuSeedPhraseLabel => 'Frase semilla';

  @override
  String get cashuSeedPhraseHint => 'Pega aquí tu frase semilla';

  @override
  String get cashuSeedPhraseConfirmChange =>
      'Entiendo que esto cambia la semilla de todas las carteras Cashu';

  @override
  String get cashuSeedPhraseInvalid =>
      'Eso no parece una frase semilla válida. Comprueba que todas las palabras estén escritas correctamente y en el orden correcto.';

  @override
  String get cashuSeedPhraseUpdated =>
      'Frase semilla actualizada. Ahora se aplica a todas las carteras Cashu. Haz una copia de seguridad de la nueva frase.';

  @override
  String get cashuSeedPhraseUpdateFailed =>
      'No se pudo actualizar la frase semilla';
}
