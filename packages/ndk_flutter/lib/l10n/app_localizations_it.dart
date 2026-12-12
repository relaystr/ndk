// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get lnbitsWalletOption => 'LNbits';

  @override
  String get lnbitsConnectionInstructions =>
      'In LNbits, scegli il portafoglio da collegare, aprilo, fai clic su Documentazione API e copia la chiave amministratore. Incollala qui sotto:';

  @override
  String get lnbitsAdminKey => 'Chiave amministratore LNbits';

  @override
  String get lnbitsKeyType => 'Tipo di chiave LNbits';

  @override
  String get lnbitsInvoiceReadKey => 'Chiave fatture/lettura LNbits';

  @override
  String get lnbitsReadOnlyDescription =>
      'Portafoglio di sola ricezione: visualizza saldo e cronologia e crea fatture. L’invio di pagamenti è disabilitato.';

  @override
  String get lnbitsUrl => 'URL LNbits';

  @override
  String get lnbitsCredentialsRequired =>
      'Inserisci la chiave amministratore e l’URL LNbits.';

  @override
  String get lnbitsWalletAdded => 'Portafoglio LNbits aggiunto';

  @override
  String get walletDetailWalletId => 'ID portafoglio';

  @override
  String get saveBackupToFile => 'Salva backup su file';

  @override
  String get backupSavedToFile => 'Backup salvato su file';

  @override
  String get restoreFromFile => 'Ripristina da file';

  @override
  String get backupFileReadFailed =>
      'Impossibile leggere il file di backup selezionato.';

  @override
  String get fetchingWalletConnectionInfo =>
      'Recupero delle informazioni di connessione del portafoglio…';

  @override
  String get createAccount => 'Crea il tuo account';

  @override
  String get newHere => 'Sei nuovo qui?';

  @override
  String get nostrAddress => 'Indirizzo Nostr';

  @override
  String get publicKey => 'Chiave pubblica';

  @override
  String get privateKey => 'Chiave privata (non sicura)';

  @override
  String get browserExtension => 'Estensione del browser';

  @override
  String get connect => 'Connetti';

  @override
  String get install => 'Installa';

  @override
  String get logout => 'Esci';

  @override
  String get nostrAddressHint => 'nome@esempio.com';

  @override
  String get invalidAddress => 'Indirizzo non valido';

  @override
  String get unableToConnect => 'Impossibile connettersi';

  @override
  String get publicKeyHint => 'npub1...';

  @override
  String get privateKeyHint => 'nsec1...';

  @override
  String get newToNostr => 'Nuovo su Nostr?';

  @override
  String get getStarted => 'Inizia';

  @override
  String get bunker => 'Bunker';

  @override
  String get bunkerAuthentication => 'Autenticazione Bunker';

  @override
  String tapToOpen(String url) {
    return 'Tocca per aprire: $url';
  }

  @override
  String get showNostrConnectQrcode => 'Mostra QR code Nostr Connect';

  @override
  String get loginWithSignerApp => 'Accedi con app di firma';

  @override
  String get nostrConnectUrl => 'URL Nostr Connect';

  @override
  String get copy => 'Copia';

  @override
  String get addAccount => 'Aggiungi account';

  @override
  String get readOnly => 'Sola lettura';

  @override
  String get nsec => 'Nsec';

  @override
  String get extension => 'Estensione';

  @override
  String get userMetadata => 'Metadati utente';

  @override
  String get shortTextNote => 'Nota di testo breve';

  @override
  String get recommendRelay => 'Relay consigliato';

  @override
  String get follows => 'Seguiti';

  @override
  String get encryptedDirectMessages => 'Messaggi diretti cifrati';

  @override
  String get eventDeletionRequest => 'Richiesta di eliminazione evento';

  @override
  String get repost => 'Ricondivisione';

  @override
  String get reaction => 'Reazione';

  @override
  String get badgeAward => 'Assegnazione badge';

  @override
  String get chatMessage => 'Messaggio in chat';

  @override
  String get groupChatThreadedReply =>
      'Risposta in thread nella chat di gruppo';

  @override
  String get thread => 'Thread';

  @override
  String get groupThreadReply => 'Risposta nel thread di gruppo';

  @override
  String get seal => 'Sigillo';

  @override
  String get directMessage => 'Messaggio diretto';

  @override
  String get fileMessage => 'Messaggio con file';

  @override
  String get genericRepost => 'Ricondivisione generica';

  @override
  String get reactionToWebsite => 'Reazione a un sito web';

  @override
  String get picture => 'Immagine';

  @override
  String get videoEvent => 'Evento video';

  @override
  String get shortFormPortraitVideoEvent => 'Video verticale in formato breve';

  @override
  String get internalReference => 'Riferimento interno';

  @override
  String get externalReference => 'Riferimento esterno';

  @override
  String get hardcopyReference => 'Riferimento cartaceo';

  @override
  String get promptReference => 'Riferimento prompt';

  @override
  String get channelCreation => 'Creazione canale';

  @override
  String get channelMetadata => 'Metadati canale';

  @override
  String get channelMessage => 'Messaggio nel canale';

  @override
  String get channelHideMessage => 'Nascondi messaggio nel canale';

  @override
  String get channelMuteUser => 'Silenzia utente nel canale';

  @override
  String get requestToVanish => 'Richiesta di scomparsa';

  @override
  String get chessPgn => 'Scacchi (PGN)';

  @override
  String get mlsKeyPackage => 'Pacchetto chiavi MLS';

  @override
  String get mlsWelcome => 'Benvenuto MLS';

  @override
  String get mlsGroupEvent => 'Evento gruppo MLS';

  @override
  String get mergeRequests => 'Richieste di unione';

  @override
  String get pollResponse => 'Risposta al sondaggio';

  @override
  String get marketplaceBid => 'Offerta nel marketplace';

  @override
  String get marketplaceBidConfirmation => 'Conferma offerta nel marketplace';

  @override
  String get openTimestamps => 'OpenTimestamps';

  @override
  String get giftWrap => 'Confezione regalo';

  @override
  String get fileMetadata => 'Metadati file';

  @override
  String get poll => 'Sondaggio';

  @override
  String get comment => 'Commento';

  @override
  String get voiceMessage => 'Messaggio vocale';

  @override
  String get voiceMessageComment => 'Commento al messaggio vocale';

  @override
  String get liveChatMessage => 'Messaggio nella chat in diretta';

  @override
  String get codeSnippet => 'Frammento di codice';

  @override
  String get gitPatch => 'Patch Git';

  @override
  String get gitPullRequest => 'Pull Request Git';

  @override
  String get gitStatusUpdate => 'Aggiornamento stato Git';

  @override
  String get gitIssue => 'Issue Git';

  @override
  String get gitIssueUpdate => 'Aggiornamento issue Git';

  @override
  String get status => 'Stato';

  @override
  String get statusUpdate => 'Aggiornamento stato';

  @override
  String get statusDelete => 'Eliminazione stato';

  @override
  String get statusReply => 'Risposta allo stato';

  @override
  String get problemTracker => 'Tracker problemi';

  @override
  String get reporting => 'Segnalazione';

  @override
  String get label => 'Etichetta';

  @override
  String get relayReviews => 'Recensioni relay';

  @override
  String get aiEmbeddings => 'Embedding AI / Liste vettoriali';

  @override
  String get torrent => 'Torrent';

  @override
  String get torrentComment => 'Commento torrent';

  @override
  String get coinjoinPool => 'Pool Coinjoin';

  @override
  String get communityPostApproval => 'Approvazione post della community';

  @override
  String get jobRequest => 'Richiesta di lavoro';

  @override
  String get jobResult => 'Risultato lavoro';

  @override
  String get jobFeedback => 'Feedback sul lavoro';

  @override
  String get cashuWalletToken => 'Token portafoglio Cashu';

  @override
  String get cashuWalletProofs => 'Prove portafoglio Cashu';

  @override
  String get cashuWalletHistory => 'Cronologia portafoglio Cashu';

  @override
  String get geocacheCreate => 'Crea geocache';

  @override
  String get geocacheUpdate => 'Aggiornamento geocache';

  @override
  String get groupControlEvent => 'Evento di controllo gruppo';

  @override
  String get zapGoal => 'Obiettivo Zap';

  @override
  String get nutzap => 'Nutzap';

  @override
  String get tidalLogin => 'Accesso Tidal';

  @override
  String get zapRequest => 'Richiesta Zap';

  @override
  String get zap => 'Zap';

  @override
  String get highlights => 'In evidenza';

  @override
  String get muteList => 'Lista silenziati';

  @override
  String get pinList => 'Lista elementi fissati';

  @override
  String get relayListMetadata => 'Metadati lista relay';

  @override
  String get bookmarkList => 'Lista segnalibri';

  @override
  String get communitiesList => 'Lista community';

  @override
  String get publicChatsList => 'Lista chat pubbliche';

  @override
  String get blockedRelaysList => 'Lista relay bloccati';

  @override
  String get searchRelaysList => 'Lista relay di ricerca';

  @override
  String get userGroups => 'Gruppi utente';

  @override
  String get favoritesList => 'Lista preferiti';

  @override
  String get privateEventsList => 'Lista eventi privati';

  @override
  String get interestsList => 'Lista interessi';

  @override
  String get mediaFollowsList => 'Lista media seguiti';

  @override
  String get peopleFollowsList => 'Lista persone seguite';

  @override
  String get userEmojiList => 'Lista emoji utente';

  @override
  String get dmRelayList => 'Lista relay DM';

  @override
  String get keyPackageRelayList => 'Lista relay pacchetti chiavi';

  @override
  String get userServerList => 'Lista server utente';

  @override
  String get fileStorageServerList => 'Lista server di archiviazione file';

  @override
  String get relayMonitorAnnouncement => 'Annuncio monitor relay';

  @override
  String get roomPresence => 'Presenza nella stanza';

  @override
  String get proxyAnnouncement => 'Annuncio proxy';

  @override
  String get transportMethodAnnouncement => 'Annuncio metodo di trasporto';

  @override
  String get walletInfo => 'Informazioni portafoglio';

  @override
  String get cashuWalletEvent => 'Evento portafoglio Cashu';

  @override
  String get lightningPubRpc => 'Lightning Pub RPC';

  @override
  String get clientAuthentication => 'Autenticazione client';

  @override
  String get walletRequest => 'Richiesta portafoglio';

  @override
  String get walletResponse => 'Risposta portafoglio';

  @override
  String get nostrConnectEvent => 'Nostr Connect';

  @override
  String get blobsStoredOnMediaservers => 'Blob archiviati sui media server';

  @override
  String get httpAuth => 'Autenticazione HTTP';

  @override
  String get categorizedPeopleList => 'Lista persone categorizzata';

  @override
  String get categorizedBookmarkList => 'Lista segnalibri categorizzata';

  @override
  String get categorizedRelayList => 'Lista relay categorizzata';

  @override
  String get bookmarkSets => 'Raccolte segnalibri';

  @override
  String get curationSets => 'Raccolte curate';

  @override
  String get videoSets => 'Raccolte video';

  @override
  String get kindMuteSets => 'Raccolte silenziamento tipo';

  @override
  String get profileBadges => 'Badge profilo';

  @override
  String get badgeDefinition => 'Definizione badge';

  @override
  String get interestSets => 'Raccolte interessi';

  @override
  String get createOrUpdateStall => 'Crea o aggiorna il banco';

  @override
  String get createOrUpdateProduct => 'Crea o aggiorna il prodotto';

  @override
  String get marketplaceUiUx => 'Interfaccia marketplace';

  @override
  String get productSoldAsAuction => 'Prodotto venduto all\'asta';

  @override
  String get longFormContent => 'Contenuto lungo';

  @override
  String get draftLongFormContent => 'Bozza contenuto lungo';

  @override
  String get emojiSets => 'Raccolte emoji';

  @override
  String get curatedPublicationItem => 'Elemento pubblicazione curata';

  @override
  String get curatedPublicationDraft => 'Bozza pubblicazione curata';

  @override
  String get releaseArtifactSets => 'Raccolte artefatti di rilascio';

  @override
  String get applicationSpecificData => 'Dati specifici dell\'applicazione';

  @override
  String get relayDiscovery => 'Scoperta relay';

  @override
  String get appCurationSets => 'Raccolte curate delle app';

  @override
  String get liveEvent => 'Evento in diretta';

  @override
  String get userStatus => 'Stato utente';

  @override
  String get slideSet => 'Raccolta slide';

  @override
  String get classifiedListing => 'Annuncio classificato';

  @override
  String get draftClassifiedListing => 'Bozza annuncio classificato';

  @override
  String get repositoryAnnouncement => 'Annuncio repository';

  @override
  String get repositoryStateAnnouncement => 'Annuncio stato repository';

  @override
  String get wikiArticle => 'Articolo Wiki';

  @override
  String get redirects => 'Reindirizzamenti';

  @override
  String get draftEvent => 'Bozza evento';

  @override
  String get linkSet => 'Raccolta link';

  @override
  String get feed => 'Feed';

  @override
  String get dateBasedCalendarEvent => 'Evento calendario (data)';

  @override
  String get timeBasedCalendarEvent => 'Evento calendario (orario)';

  @override
  String get calendar => 'Calendario';

  @override
  String get calendarEventRsvp => 'RSVP evento calendario';

  @override
  String get handlerRecommendation => 'Raccomandazione handler';

  @override
  String get handlerInformation => 'Informazioni handler';

  @override
  String get softwareApplication => 'Applicazione software';

  @override
  String get videoView => 'Visualizzazione video';

  @override
  String get communityDefinition => 'Definizione community';

  @override
  String get geocacheListing => 'Inserzione geocache';

  @override
  String get mintAnnouncement => 'Annuncio zecca';

  @override
  String get mintQuote => 'Preventivo zecca';

  @override
  String get peerToPeerOrder => 'Ordine peer-to-peer';

  @override
  String get groupMetadata => 'Metadati gruppo';

  @override
  String get groupAdminMetadata => 'Metadati admin gruppo';

  @override
  String get groupMemberMetadata => 'Metadati membro gruppo';

  @override
  String get groupAdminsList => 'Lista admin gruppo';

  @override
  String get groupMembersList => 'Lista membri gruppo';

  @override
  String get groupRoles => 'Ruoli del gruppo';

  @override
  String get groupPermissions => 'Permessi del gruppo';

  @override
  String get groupChatMessage => 'Messaggio chat di gruppo';

  @override
  String get groupChatThread => 'Thread chat di gruppo';

  @override
  String get groupPinned => 'Fissato nel gruppo';

  @override
  String get starterPacks => 'Pack iniziali';

  @override
  String get mediaStarterPacks => 'Pack iniziali media';

  @override
  String get webBookmarks => 'Segnalibri web';

  @override
  String unknownEventKind(int kind) {
    return 'Tipo evento $kind';
  }

  @override
  String get walletsTitle => 'Portafogli';

  @override
  String get recentActivityTitle => 'Attività recente';

  @override
  String get addCashuWallet => 'Aggiungi portafoglio Cashu';

  @override
  String get addNwcWallet => 'Aggiungi portafoglio NWC';

  @override
  String get addLnurlWallet => 'Aggiungi portafoglio LNURL';

  @override
  String get addCashuTooltip => 'Aggiungi portafoglio Cashu';

  @override
  String get addNwcTooltip => 'Aggiungi portafoglio NWC';

  @override
  String get addLnurlTooltip => 'Aggiungi portafoglio LNURL';

  @override
  String get addCashuWalletTitle => 'Aggiungi portafoglio Cashu';

  @override
  String get enterMintUrl =>
      'Inserisci l\'URL della zecca per aggiungere un portafoglio Cashu.';

  @override
  String get mintUrl => 'URL zecca';

  @override
  String get mintUrlHint => 'https://mint.example.com';

  @override
  String get pleaseEnterMintUrl => 'Inserisci un URL della zecca';

  @override
  String get cashuWalletAdded => 'Portafoglio Cashu aggiunto con successo!';

  @override
  String get failedToAddMint =>
      'Impossibile aggiungere la zecca. Controlla l\'URL e riprova.';

  @override
  String get addNwcWalletTitle => 'Aggiungi portafoglio NWC';

  @override
  String get faucet => 'Faucet';

  @override
  String get manual => 'Manuale';

  @override
  String get nwcFaucetDescription =>
      'Crea un portafoglio di test con sats dal faucet NWC.';

  @override
  String get startingBalance => 'Saldo iniziale';

  @override
  String get startingBalanceHint => '10000';

  @override
  String get nwcConnectionUri => 'URI connessione NWC';

  @override
  String get nwcConnectionUriHint => 'nostr+walletconnect://...';

  @override
  String get nwcWalletAdded => 'Portafoglio NWC aggiunto con successo!';

  @override
  String nwcFaucetWalletAdded(int balance) {
    return 'Portafoglio NWC aggiunto con $balance sats!';
  }

  @override
  String get invalidFaucetResponse => 'Risposta non valida dal faucet';

  @override
  String get errorCreatingWallet =>
      'Errore durante la creazione del portafoglio';

  @override
  String get addLnurlWalletTitle => 'Aggiungi portafoglio LNURL';

  @override
  String get enterLnurlIdentifier =>
      'Inserisci il tuo identificatore LNURL (utente@dominio.com).';

  @override
  String get lnurlIdentifierHint => 'user@example.com';

  @override
  String get pleaseEnterValidIdentifier =>
      'Inserisci un identificatore valido (utente@dominio.com)';

  @override
  String get lnurlWalletAdded => 'Portafoglio LNURL aggiunto con successo!';

  @override
  String get cancel => 'Annulla';

  @override
  String get add => 'Aggiungi';

  @override
  String get send => 'Invia';

  @override
  String get receive => 'Ricevi';

  @override
  String get setAsDefaultForReceiving =>
      'Imposta come predefinito per ricevere';

  @override
  String get setAsDefaultForSending => 'Imposta come predefinito per inviare';

  @override
  String get defaultForReceiving => 'Predefinito per ricevere';

  @override
  String get defaultForSending => 'Predefinito per inviare';

  @override
  String get defaultWalletForReceivingTooltip =>
      'Questo portafoglio e il predefinito per ricevere pagamenti.';

  @override
  String get defaultWalletForSendingTooltip =>
      'Questo portafoglio e il predefinito per inviare pagamenti.';

  @override
  String get sendOptionsTitle => 'Opzioni di invio';

  @override
  String get sendByToken => 'Invia con token';

  @override
  String get sendByTokenDescription => 'Crea un token Cashu da inviare';

  @override
  String get sendByLightning => 'Invia tramite Lightning';

  @override
  String get sendByLightningDescription => 'Paga una fattura Lightning';

  @override
  String get payInvoiceTitle => 'Paga fattura';

  @override
  String get sendToWallet => 'Invia a un portafoglio';

  @override
  String get sendToWalletDescription =>
      'Trasferisci a un altro portafoglio compatibile';

  @override
  String get noCompatibleReceivingWallets =>
      'Nessun portafoglio di ricezione compatibile';

  @override
  String get noCompatibleReceivingWalletsDescription =>
      'Aggiungi o collega un altro portafoglio che possa ricevere un pagamento supportato da questo portafoglio.';

  @override
  String get destinationWallet => 'Portafoglio di destinazione';

  @override
  String walletTransferSubmitted(String walletName) {
    return 'Pagamento inviato a $walletName';
  }

  @override
  String get invoice => 'Fattura';

  @override
  String get invoiceHint => 'lnbc...';

  @override
  String get pleaseEnterInvoice => 'Inserisci una fattura';

  @override
  String get invoicePaid => 'Fattura pagata!';

  @override
  String paymentFailed(String message) {
    return 'Pagamento fallito: $message';
  }

  @override
  String get receiveOptionsTitle => 'Opzioni di ricezione';

  @override
  String get receiveByToken => 'Ricevi con token';

  @override
  String get receiveByTokenDescription => 'Ricevi un token Cashu';

  @override
  String get receiveByLightning => 'Ricevi tramite Lightning';

  @override
  String get receiveByLightningDescription => 'Crea una fattura Lightning';

  @override
  String get receiveByTokenTitle => 'Ricevi con token';

  @override
  String get token => 'Token';

  @override
  String get tokenHint => 'Incolla il token qui...';

  @override
  String get pleaseEnterToken => 'Inserisci un token';

  @override
  String get tokenReceived => 'Token ricevuto!';

  @override
  String get createInvoiceTitle => 'Crea fattura';

  @override
  String get amount => 'Importo';

  @override
  String get amountHint => '100';

  @override
  String get pleaseEnterValidAmount => 'Inserisci un importo valido';

  @override
  String get tokenCopiedToClipboard => 'Token copiato negli appunti!';

  @override
  String get invoiceCreatedAndCopied => 'Fattura creata e copiata!';

  @override
  String get invoiceTrackingTitle => 'Fattura Lightning';

  @override
  String get invoiceCreatedMessage => 'Fattura creata e copiata!';

  @override
  String get close => 'Chiudi';

  @override
  String get copyAgain => 'Copia di nuovo';

  @override
  String get copied => 'Copiato!';

  @override
  String get paymentReceived => 'Pagamento ricevuto!';

  @override
  String get waitingForPayment => 'In attesa del pagamento...';

  @override
  String get paid => 'Pagato!';

  @override
  String get createToken => 'Crea token';

  @override
  String get pay => 'Paga';

  @override
  String get create => 'Crea';

  @override
  String get pendingTransactions => 'In sospeso';

  @override
  String get backupSeedWarning =>
      'Esegui il backup della frase di recupero cashu';

  @override
  String get backupSeedTitle => 'Backup della frase di recupero cashu';

  @override
  String get backupSeedInstructions =>
      'Annota queste parole in ordine e conservale in un luogo sicuro. Sono l\'unico modo per recuperare i tuoi fondi cashu se perdi questo dispositivo.';

  @override
  String get backupSeedConfirm =>
      'Ho annotato la mia frase di recupero e l\'ho conservata in modo sicuro';

  @override
  String get backupSeedDone => 'Ho fatto il backup';

  @override
  String get reclaimPendingFunds => 'Recupera fondi in sospeso';

  @override
  String get reclaimPendingTitle => 'Recupera fondi in sospeso';

  @override
  String get recentTransactions => 'Transazioni recenti';

  @override
  String get noRecentTransactions => 'Nessuna transazione recente';

  @override
  String get noWalletsYet => 'Nessun portafoglio';

  @override
  String get noWalletsAvailable => 'Nessun portafoglio disponibile';

  @override
  String get tapToAddWallet => 'Tocca + per aggiungerne uno';

  @override
  String get delete => 'Elimina';

  @override
  String error(String message) {
    return 'Errore: $message';
  }

  @override
  String get unknownWalletType => 'Sconosciuto';

  @override
  String get cashuWallet => 'Cashu';

  @override
  String get nwcWallet => 'NWC';

  @override
  String get lnurlWallet => 'LNURL';

  @override
  String get nwcWalletSubtitle => 'Portafoglio NWC';

  @override
  String get balance => 'Saldo';

  @override
  String get sats => 'sats';

  @override
  String get selected => 'SELEZIONATO';

  @override
  String get receiveOnlyWallet => 'Portafoglio solo ricezione';

  @override
  String receiveRange(int min, int max) {
    return 'Ricezione: $min - $max sats';
  }

  @override
  String get limitsUnavailable => 'Limiti non disponibili';

  @override
  String get tokenCopied => 'Token copiato';

  @override
  String get deleteWalletConfirmation => 'Eliminare Portafoglio?';

  @override
  String get deleteWalletConfirmationMessage =>
      'Sei sicuro di voler eliminare questo portafoglio? Questa azione non può essere annullata.';

  @override
  String get addWalletTitle => 'Aggiungi Portafoglio';

  @override
  String get addWalletDescription =>
      'Scansiona un codice QR di un portafoglio supportato, incolla i dati o connettiti tramite un\'app portafoglio.';

  @override
  String get scanWalletQrCode => 'Scansiona QR del portafoglio';

  @override
  String get connectWithWallet => 'Connetti un portafoglio';

  @override
  String get chooseWalletApp => 'Scegli app portafoglio';

  @override
  String get oneClickConnect => 'Connessione in 1 clic';

  @override
  String get chooseWallet => 'Scegli portafoglio';

  @override
  String get albyWalletOption => 'Alby';

  @override
  String get albyCloudOption => 'Alby Cloud';

  @override
  String get coinosWalletOption => 'Coinos';

  @override
  String get manualNwcConnection => 'Connessione NWC manuale';

  @override
  String walletConnectionFinishIn(String walletName) {
    return 'Completa la connessione in $walletName';
  }

  @override
  String walletConnectionConnecting(String walletName) {
    return 'Connessione a $walletName…';
  }

  @override
  String walletConnectionConnected(String walletName) {
    return '$walletName connesso';
  }

  @override
  String walletConnectionFailed(String walletName) {
    return 'Impossibile connettere $walletName';
  }

  @override
  String get retry => 'Riprova';

  @override
  String get walletUnreachable => 'Portafoglio non raggiungibile';

  @override
  String get chooseAnotherWallet => 'Scegli un altro portafoglio';

  @override
  String get chooseWalletAppDescription =>
      'Approva una connessione NWC in un portafoglio installato';

  @override
  String get walletInput => 'Indirizzo o connessione del portafoglio';

  @override
  String get walletInputHint =>
      'NWC, indirizzo Lightning/BIP353, offerta BOLT12/BIP321 o URL HTTPS di un mint Cashu';

  @override
  String get unsupportedWalletInput =>
      'Questo indirizzo o connessione del portafoglio non è supportato.';

  @override
  String get detected => 'Rilevato';

  @override
  String get lightningAddressInputType => 'Indirizzo Lightning o BIP353';

  @override
  String get manualWalletSetup => 'Configura manualmente';

  @override
  String get chooseWalletType => 'Scegli il tipo di portafoglio';

  @override
  String get nwcWalletTypeTitle => 'Nostr Wallet Connect';

  @override
  String get nwcWalletTypeSubtitle => 'Connetti un portafoglio remoto con NWC';

  @override
  String get lnurlWalletTypeTitle => 'Indirizzo Lightning (LNURL)';

  @override
  String get lnurlWalletTypeSubtitle =>
      'Usa un indirizzo Lightning (LNURL) solo per ricevere';

  @override
  String get cashuWalletTypeTitle => 'Cashu';

  @override
  String get chooseCashuMint => 'Scegli mint Cashu';

  @override
  String get cashuMintRatingsNotice =>
      'Le valutazioni della community provengono da recensioni Nostr firmate. Una valutazione alta non garantisce che un mint sia sicuro.';

  @override
  String get cashuMintDiscoveryFailed =>
      'Impossibile caricare i suggerimenti dei mint.';

  @override
  String get noCashuMintSuggestions =>
      'Nessun suggerimento di mint disponibile.';

  @override
  String get noRatingsYet => 'Ancora nessuna valutazione';

  @override
  String cashuMintRating(String rating, int count) {
    return '★ $rating · $count recensioni';
  }

  @override
  String get enterMintUrlManually => 'Inserisci manualmente l\'URL del mint';

  @override
  String get cashuWalletTypeSubtitle =>
      'Usa un portafoglio ecash basato su una mint Cashu';

  @override
  String get cashuOption => 'Cashu';

  @override
  String get nwcOption => 'NWC';

  @override
  String get lnurlOption => 'LNURL';

  @override
  String get connectNwcTitle => 'Connetti NWC';

  @override
  String get chooseNwcMethod => 'Scegli il metodo di connessione';

  @override
  String get albyGoOption => 'Alby Go';

  @override
  String get albyGoQrScanInstructions =>
      'In Alby Go, tocca “Invia”, quindi scansiona questo codice QR.';

  @override
  String get allodOption => 'Allod';

  @override
  String get allodQrScanInstructions =>
      'In Allod, tocca “Invia”, quindi scansiona questo codice QR.';

  @override
  String walletAppInfoLink(String walletName, String site) {
    return 'Nuovo su $walletName? Avvia un nodo e scarica l\'app su $site';
  }

  @override
  String get manualOption => 'Manuale';

  @override
  String get faucetOption => 'Faucet';

  @override
  String get invalidNwcQrCode => 'Codice QR NWC non valido';

  @override
  String get scanNwcQrCodeTitle => 'Scansiona codice QR NWC';

  @override
  String get cameraNotAvailable => 'Fotocamera non disponibile';

  @override
  String get scanNwcInstructions =>
      'Scansiona il codice QR dalla tua app di portafoglio NWC';

  @override
  String get invalidNwcUri => 'URI NWC non valido';

  @override
  String get paste => 'Incolla';

  @override
  String get clearInput => 'Cancella testo';

  @override
  String get pasteOrEnter => 'Incolla o digita';

  @override
  String get fromYourProfile => 'Dal tuo profilo';

  @override
  String get orEnterManually => 'Oppure inserisci manualmente:';

  @override
  String get renameWallet => 'Rinomina';

  @override
  String get pickColor => 'Scegli colore';

  @override
  String get deleteWallet => 'Elimina';

  @override
  String get walletName => 'Nome del portafoglio';

  @override
  String get walletNameHint => 'Inserisci il nome del portafoglio';

  @override
  String get save => 'Salva';

  @override
  String get walletRenamed => 'Portafoglio rinominato';

  @override
  String budgetUsedOf(int used, int total) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Bilancio: $usedString / $totalString';
  }

  @override
  String budgetRenewsIn(int days) {
    return 'Si rinnova in $days giorni';
  }

  @override
  String get budgetDaily => 'Giornaliero';

  @override
  String get budgetWeekly => 'Settimanale';

  @override
  String get budgetMonthly => 'Mensile';

  @override
  String get budgetYearly => 'Annuale';

  @override
  String get budgetNever => 'Mai';

  @override
  String get backup => 'Copia di sicurezza';

  @override
  String get restore => 'Ripristina';

  @override
  String get cashuBackupTitle => 'Copia di sicurezza Cashu';

  @override
  String get cashuBackupWarning =>
      'Questa copia contiene le prove ecash, che consentono a chi le possiede di spendere i fondi. Mantienila privata e conservala in un luogo sicuro. La frase di recupero viene salvata separatamente.';

  @override
  String get generatingBackup => 'Creazione della copia di sicurezza...';

  @override
  String get copyBackup => 'Copia il backup';

  @override
  String get backupCopiedToClipboard =>
      'Copia di sicurezza copiata negli appunti';

  @override
  String get cashuRestoreTitle => 'Ripristina copia di sicurezza Cashu';

  @override
  String get backupJson => 'Copia di sicurezza JSON';

  @override
  String get backupJsonHint => 'Incolla qui la copia di sicurezza JSON';

  @override
  String get pleaseEnterBackup => 'Inserisci una copia di sicurezza';

  @override
  String get restoringBackup => 'Ripristino della copia di sicurezza...';

  @override
  String appUpdateVersionAvailable(String version) {
    return 'Versione $version disponibile';
  }

  @override
  String get appUpdateLater => 'Più tardi';

  @override
  String get appUpdateView => 'Visualizza aggiornamento';

  @override
  String get appUpdateChecking => 'Ricerca aggiornamenti…';

  @override
  String get appUpdateCheckFailed => 'Ricerca aggiornamenti non riuscita';

  @override
  String appUpdateInstalled(String version) {
    return 'Installata: $version';
  }

  @override
  String get appUpdatesTitle => 'Aggiornamenti app';

  @override
  String get appUpdateNone => 'Nessun aggiornamento disponibile';

  @override
  String appUpdateTitle(String currentVersion, String availableVersion) {
    return 'Aggiorna $currentVersion → $availableVersion';
  }

  @override
  String appUpdateSizeMb(String size) {
    return '$size MB';
  }

  @override
  String get appUpdateAllowInstalls =>
      'Consenti installazioni da questa app, quindi tocca di nuovo Aggiorna.';

  @override
  String get appUpdateCompleteInstallation =>
      'Completa l’installazione nel programma di installazione Android.';

  @override
  String get appUpdateFailed => 'Aggiornamento non riuscito';

  @override
  String get appUpdateCancel => 'Annulla';

  @override
  String get appUpdateAction => 'Aggiorna';

  @override
  String get appUpdateDownload => 'Scarica';

  @override
  String get appUpdateUpToDate => 'L’app è aggiornata';

  @override
  String get appUpdateAheadOfPublished =>
      'Più recente della versione pubblicata';

  @override
  String appUpdateAheadOfPublishedMessage(
    String installedVersion,
    String publishedVersion,
  ) {
    return 'La versione installata $installedVersion è più recente dell’ultima versione pubblicata $publishedVersion. I dettagli appariranno quando questa versione verrà pubblicata.';
  }

  @override
  String get appUpdateCheckFailedMessage =>
      'Impossibile verificare gli aggiornamenti.';

  @override
  String appUpdateLatest(String version) {
    return 'La versione $version è la più recente disponibile.';
  }

  @override
  String get appUpdateClose => 'Chiudi';

  @override
  String get appUpdateCheckAgain => 'Controlla di nuovo';

  @override
  String appUpdateInstalledVersion(String version) {
    return 'Versione installata $version';
  }

  @override
  String appUpdateInstalledAndAvailable(
    String installedVersion,
    String availableVersion,
  ) {
    return 'Versione installata $installedVersion. Aggiornamento $availableVersion disponibile.';
  }

  @override
  String get appUpdateChangelog => 'Registro modifiche';

  @override
  String get appUpdateReleaseHistory => 'Cronologia delle versioni';

  @override
  String get appUpdateInstalledBadge => 'Installata';

  @override
  String get appUpdateAvailableBadge => 'Aggiornamento disponibile';

  @override
  String get appUpdateLatestBadge => 'Più recente';

  @override
  String get appUpdateNoReleases =>
      'Non è stata ancora pubblicata alcuna versione.';

  @override
  String get appUpdateAcrossAllReleases => 'In tutte le versioni';

  @override
  String get appUpdateReleaseDetails => 'Dettagli versione';

  @override
  String get appUpdateWhatsNew => 'Novità';

  @override
  String appUpdatePublishedOn(String date) {
    return 'Pubblicato il $date';
  }

  @override
  String appUpdateChannel(String channel) {
    return 'Canale: $channel';
  }

  @override
  String appUpdateArchitecture(String architecture) {
    return 'Architettura: $architecture';
  }

  @override
  String appUpdateVersionCode(int versionCode) {
    return 'Build $versionCode';
  }

  @override
  String appUpdateReleaseVersion(String version) {
    return 'Versione $version';
  }

  @override
  String get appUpdateNoReleaseNotes => 'Nessuna nota di versione pubblicata.';

  @override
  String get appUpdatePublisher => 'Editore';

  @override
  String get appUpdatePublisherSignatureVerified =>
      'Firma dell’evento Nostr verificata';

  @override
  String get appUpdateCertificateDeclared =>
      'Certificato di firma Android dichiarato dall’editore';

  @override
  String appUpdateSource(String host) {
    return 'Fonte download: $host';
  }

  @override
  String get appUpdateCommunity => 'Comunità';

  @override
  String appUpdateZapSummary(int count, int sats) {
    return '$count zap · $sats sat';
  }

  @override
  String get appUpdateSatsBy => 'sat da';

  @override
  String appUpdateReactionCount(int count) {
    return '$count reazioni';
  }

  @override
  String appUpdateCommentCount(int count) {
    return '$count commenti';
  }

  @override
  String get appUpdateSocialLoadFailed =>
      'Impossibile caricare l’attività della comunità.';

  @override
  String get appUpdateComments => 'Commenti';

  @override
  String get appUpdateNoComments => 'Ancora nessun commento.';

  @override
  String get appUpdateCommentHint => 'Condividi un commento su questa versione';

  @override
  String get appUpdatePostComment => 'Pubblica commento';

  @override
  String get appUpdateSignInToComment =>
      'Accedi con un account Nostr per commentare.';

  @override
  String get appUpdateTechnicalDetails => 'Dettagli tecnici';

  @override
  String get appUpdateViewStatus => 'Visualizza stato aggiornamento';

  @override
  String restoreSuccess(int count) {
    return 'Prove ripristinate dalla copia di sicurezza: $count';
  }

  @override
  String get bolt12Wallet => 'Portafoglio BOLT12';

  @override
  String get bolt12WalletSubtitle => 'Offerta Lightning riutilizzabile';

  @override
  String get bolt12PrivateOfferSubtitle => 'Offerta privata riutilizzabile';

  @override
  String get anyAmount => 'Qualsiasi importo';

  @override
  String get blindedRoute => 'Percorso nascosto';

  @override
  String fromAmountSats(String amount) {
    return 'Da $amount sat';
  }

  @override
  String fromAmountMsats(String amount) {
    return 'Da $amount msat';
  }

  @override
  String fromCurrencyAmount(String amount, String currency) {
    return 'Da $amount $currency';
  }

  @override
  String bolt12Expires(String date) {
    return 'Scade il $date';
  }

  @override
  String get bolt12WalletTypeTitle => 'Offerta BOLT12';

  @override
  String get bip353WalletTypeTitle => 'BIP353';

  @override
  String get lnurlProtocol => 'LNURL';

  @override
  String get bolt12WalletTypeSubtitle =>
      'Portafoglio di sola ricezione con offerta riutilizzabile';

  @override
  String get addBolt12WalletTitle => 'Aggiungi portafoglio BOLT12';

  @override
  String get enterBolt12Input =>
      'Inserisci o scansiona un\'offerta lno, un URI bitcoin:?lno=… o un indirizzo BIP353.';

  @override
  String get bolt12Input => 'Destinazione di pagamento BOLT12';

  @override
  String get bolt12InputHint => 'lno1…, bitcoin:?lno=… o utente@dominio.com';

  @override
  String get walletNameOptional => 'Nome del portafoglio (facoltativo)';

  @override
  String get scanBolt12QrCodeTitle => 'Scansiona codice QR BOLT12';

  @override
  String get invalidBolt12QrCode =>
      'Il codice QR non contiene una destinazione di pagamento BOLT12, BIP321 o BIP353.';

  @override
  String get pleaseEnterBolt12Input =>
      'Inserisci un\'offerta BOLT12 o un indirizzo BIP353.';

  @override
  String get bolt12WalletAdded => 'Portafoglio BOLT12 aggiunto!';

  @override
  String get bolt12OfferTitle => 'Ricevi con BOLT12';

  @override
  String get bolt12OfferInstructions =>
      'Condividi questa offerta riutilizzabile per ricevere un pagamento Lightning.';

  @override
  String get confirm => 'Conferma';

  @override
  String get reviewWallet => 'Controlla portafoglio';

  @override
  String get confirmWalletTitle => 'Conferma portafoglio';

  @override
  String get confirmWalletDescription =>
      'Controlla questi dati prima di aggiungere il portafoglio.';

  @override
  String get walletDetailType => 'Tipo di portafoglio';

  @override
  String get walletDetailAddress => 'Indirizzo';

  @override
  String get walletDetailDomain => 'Dominio';

  @override
  String get walletDetailUrl => 'URL';

  @override
  String get walletDetailPublicKey => 'Chiave pubblica';

  @override
  String get walletDetailRelay => 'Relay';

  @override
  String get walletDetailRelays => 'Relay';

  @override
  String get walletDetailSecret => 'Segreto di connessione';

  @override
  String get walletSecretHidden => 'Presente e nascosto per sicurezza';

  @override
  String get walletDetailDescription => 'Descrizione';

  @override
  String get walletDetailDetails => 'Dettagli';

  @override
  String get walletDetailIssuer => 'Emittente';

  @override
  String get walletDetailAmount => 'Importo';

  @override
  String get walletDetailCurrency => 'Valuta';

  @override
  String get walletDetailExpiry => 'Scadenza';

  @override
  String get walletDetailNodeId => 'ID nodo';

  @override
  String get walletDetailOffer => 'Offerta BOLT12';

  @override
  String get walletDetailVersion => 'Versione';

  @override
  String get walletDetailUnits => 'Unità supportate';

  @override
  String get walletDetailContact => 'Contatto';

  @override
  String get walletDetailTerms => 'Termini di servizio';

  @override
  String get walletDetailMessage => 'Messaggio';

  @override
  String get walletDetailCommunityRating => 'Valutazione della community';

  @override
  String get walletDetailCommunityReviews =>
      'Recensioni recenti della community';

  @override
  String get refreshBalance => 'Aggiorna saldo';

  @override
  String get balanceRefreshed => 'Saldo aggiornato';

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
  String get cashuQuoteRecoveryTitle => 'Recupero preventivo mint';

  @override
  String get recoverQuote => 'Recupera preventivo';

  @override
  String get enterQuoteId =>
      'Inserisci l\'ID del preventivo mint da recuperare. La chiave di blocco viene recuperata dalla tua frase seed.';

  @override
  String get quoteId => 'ID preventivo';

  @override
  String get quoteIdHint => 'Incolla qui l\'ID del preventivo';

  @override
  String get pleaseEnterQuoteId => 'Inserisci un ID preventivo';

  @override
  String get cashuQuoteRecoveryStageFetchingQuote =>
      'Recupero del preventivo dal mint...';

  @override
  String get cashuQuoteRecoveryStageRecoveringKey =>
      'Recupero della chiave di blocco dalla frase seed...';

  @override
  String get cashuQuoteRecoveryStageCompletingMint =>
      'Completamento del mint...';

  @override
  String cashuQuoteRecoveryKeyRecovered(int counter) {
    return 'Chiave di blocco recuperata (contatore di derivazione $counter)';
  }

  @override
  String get cashuQuoteRecoveryCompleted =>
      'Preventivo recuperato e fondi aggiunti al tuo saldo';

  @override
  String get quoteRecoveryFailed => 'Recupero del preventivo non riuscito';

  @override
  String get restoreFundsFromMint => 'Ripristina fondi dal mint';

  @override
  String get cashuRestoreFundsTitle => 'Ripristina fondi dal mint';

  @override
  String get cashuRestoreDescription =>
      'Scansiona il mint alla ricerca di prove derivate dalla tua frase seed e le ripristina in questo portafoglio.';

  @override
  String get startRestore => 'Avvia ripristino';

  @override
  String get cashuRestoreStageFetchingKeysets =>
      'Recupero dei keyset del mint...';

  @override
  String get cashuRestoreStageScanning =>
      'Scansione del mint alla ricerca dei tuoi fondi...';

  @override
  String cashuRestoreScanProgress(int keysets, int proofs) {
    return 'Scansionati $keysets keyset · trovate $proofs prove';
  }

  @override
  String get cashuRestoreStageCompleted => 'Ripristino completato';

  @override
  String get cashuRestoreAlsoRestoresQuotes =>
      'Recupera anche i preventivi mint in sospeso';

  @override
  String restoredFromMint(int count) {
    return 'Ripristinate $count prove dal mint';
  }

  @override
  String get restoreFailed => 'Ripristino non riuscito';

  @override
  String get restoreFromBackup => 'Ripristina da backup';

  @override
  String get cashuRestoreMenuTitle => 'Ripristino e copia di sicurezza';

  @override
  String get cashuSeedPhraseOption => 'Imposta la frase seed';

  @override
  String get cashuSeedPhraseTitle => 'Frase seed Cashu';

  @override
  String get cashuSeedPhraseWarning =>
      'Questa frase seed è condivisa da TUTTI i portafogli Cashu. È l\'unico modo per recuperare i tuoi fondi dopo aver perso questo dispositivo. Modificarla sostituisce la seed usata per derivare le chiavi di ogni portafoglio Cashu, quindi i fondi ricevuti con la seed precedente non potranno più essere trovati automaticamente.';

  @override
  String get cashuSeedPhraseInstructions =>
      'Inserisci la frase di recupero che vuoi usare (12, 15, 18, 21 o 24 parole). Cambia la seed solo quando ripristini portafogli da una frase che hai già salvato.';

  @override
  String get cashuSeedPhraseLabel => 'Frase seed';

  @override
  String get cashuSeedPhraseHint => 'Incolla qui la tua frase seed';

  @override
  String get cashuSeedPhraseConfirmChange =>
      'Capisco che questo cambia la seed per tutti i portafogli Cashu';

  @override
  String get cashuSeedPhraseInvalid =>
      'Non sembra una frase seed valida. Controlla che tutte le parole siano scritte correttamente e nell\'ordine giusto.';

  @override
  String get cashuSeedPhraseUpdated =>
      'Frase seed aggiornata. Ora si applica a tutti i portafogli Cashu. Crea una copia di sicurezza della nuova frase.';

  @override
  String get cashuSeedPhraseUpdateFailed =>
      'Impossibile aggiornare la frase seed';
}
