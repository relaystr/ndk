// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get lnbitsWalletOption => 'LNbits';

  @override
  String get lnbitsConnectionInstructions =>
      'Wähle in LNbits die Wallet aus, die du verbinden möchtest, öffne sie, klicke auf API-Dokumentation und kopiere den Admin Key. Füge ihn unten ein:';

  @override
  String get lnbitsAdminKey => 'LNbits Admin Key';

  @override
  String get lnbitsKeyType => 'LNbits-Schlüsseltyp';

  @override
  String get lnbitsInvoiceReadKey => 'LNbits Rechnungs-/Leseschlüssel';

  @override
  String get lnbitsReadOnlyDescription =>
      'Nur-Empfangs-Wallet: Guthaben und Verlauf anzeigen und Rechnungen erstellen. Zahlungen sind deaktiviert.';

  @override
  String get lnbitsUrl => 'LNbits-URL';

  @override
  String get lnbitsCredentialsRequired =>
      'Gib den LNbits Admin Key und die URL ein.';

  @override
  String get lnbitsWalletAdded => 'LNbits-Wallet erfolgreich hinzugefügt';

  @override
  String get walletDetailWalletId => 'Wallet-ID';

  @override
  String get saveBackupToFile => 'Backup in Datei speichern';

  @override
  String get backupSavedToFile => 'Backup in Datei gespeichert';

  @override
  String get restoreFromFile => 'Aus Datei wiederherstellen';

  @override
  String get backupFileReadFailed =>
      'Die ausgewählte Backup-Datei konnte nicht gelesen werden.';

  @override
  String get fetchingWalletConnectionInfo =>
      'Wallet-Verbindungsdaten werden abgerufen…';

  @override
  String get createAccount => 'Konto erstellen';

  @override
  String get newHere => 'Bist du neu hier?';

  @override
  String get nostrAddress => 'Nostr-Adresse';

  @override
  String get publicKey => 'Öffentlicher Schlüssel';

  @override
  String get privateKey => 'Privater Schlüssel (unsicher)';

  @override
  String get browserExtension => 'Browser-Erweiterung';

  @override
  String get connect => 'Verbinden';

  @override
  String get install => 'Installieren';

  @override
  String get logout => 'Abmelden';

  @override
  String get nostrAddressHint => 'name@beispiel.com';

  @override
  String get invalidAddress => 'Ungültige Adresse';

  @override
  String get unableToConnect => 'Verbindung nicht möglich';

  @override
  String get publicKeyHint => 'npub1...';

  @override
  String get privateKeyHint => 'nsec1...';

  @override
  String get newToNostr => 'Neu bei Nostr?';

  @override
  String get getStarted => 'Loslegen';

  @override
  String get bunker => 'Bunker';

  @override
  String get bunkerAuthentication => 'Bunker-Authentifizierung';

  @override
  String tapToOpen(String url) {
    return 'Tippen zum Öffnen: $url';
  }

  @override
  String get showNostrConnectQrcode => 'Nostr-Connect-QR-Code anzeigen';

  @override
  String get loginWithSignerApp => 'Mit Signer-App anmelden';

  @override
  String get nostrConnectUrl => 'Nostr-Connect-URL';

  @override
  String get copy => 'Kopieren';

  @override
  String get addAccount => 'Konto hinzufügen';

  @override
  String get readOnly => 'Nur lesen';

  @override
  String get nsec => 'Nsec';

  @override
  String get extension => 'Erweiterung';

  @override
  String get userMetadata => 'Benutzermetadaten';

  @override
  String get shortTextNote => 'Kurze Textnotiz';

  @override
  String get recommendRelay => 'Relay empfehlen';

  @override
  String get follows => 'Folgt';

  @override
  String get encryptedDirectMessages => 'Verschlüsselte Direktnachrichten';

  @override
  String get eventDeletionRequest => 'Ereignislöschungsanfrage';

  @override
  String get repost => 'Repost';

  @override
  String get reaction => 'Reaktion';

  @override
  String get badgeAward => 'Abzeichen-Vergabe';

  @override
  String get chatMessage => 'Chat-Nachricht';

  @override
  String get groupChatThreadedReply => 'Thread-Antwort im Gruppen-Chat';

  @override
  String get thread => 'Thread';

  @override
  String get groupThreadReply => 'Gruppen-Thread-Antwort';

  @override
  String get seal => 'Siegel';

  @override
  String get directMessage => 'Direktnachricht';

  @override
  String get fileMessage => 'Dateinachricht';

  @override
  String get genericRepost => 'Allgemeiner Repost';

  @override
  String get reactionToWebsite => 'Reaktion auf eine Website';

  @override
  String get picture => 'Bild';

  @override
  String get videoEvent => 'Video-Ereignis';

  @override
  String get shortFormPortraitVideoEvent => 'Kurzform-Hochkant-Video';

  @override
  String get internalReference => 'Interne Referenz';

  @override
  String get externalReference => 'Externe Referenz';

  @override
  String get hardcopyReference => 'Druckreferenz';

  @override
  String get promptReference => 'Prompt-Referenz';

  @override
  String get channelCreation => 'Kanal erstellen';

  @override
  String get channelMetadata => 'Kanal-Metadaten';

  @override
  String get channelMessage => 'Kanal-Nachricht';

  @override
  String get channelHideMessage => 'Kanal-Nachricht ausblenden';

  @override
  String get channelMuteUser => 'Benutzer im Kanal stummschalten';

  @override
  String get requestToVanish => 'Löschanfrage';

  @override
  String get chessPgn => 'Schach (PGN)';

  @override
  String get mlsKeyPackage => 'MLS-Schlüsselpaket';

  @override
  String get mlsWelcome => 'MLS-Willkommen';

  @override
  String get mlsGroupEvent => 'MLS-Gruppenereignis';

  @override
  String get mergeRequests => 'Merge-Anfragen';

  @override
  String get pollResponse => 'Umfrageantwort';

  @override
  String get marketplaceBid => 'Marktplatz-Gebot';

  @override
  String get marketplaceBidConfirmation => 'Marktplatz-Gebotsbestätigung';

  @override
  String get openTimestamps => 'OpenTimestamps';

  @override
  String get giftWrap => 'Geschenkverpackung';

  @override
  String get fileMetadata => 'Datei-Metadaten';

  @override
  String get poll => 'Umfrage';

  @override
  String get comment => 'Kommentar';

  @override
  String get voiceMessage => 'Sprachnachricht';

  @override
  String get voiceMessageComment => 'Kommentar zur Sprachnachricht';

  @override
  String get liveChatMessage => 'Live-Chat-Nachricht';

  @override
  String get codeSnippet => 'Code-Schnipsel';

  @override
  String get gitPatch => 'Git-Patch';

  @override
  String get gitPullRequest => 'Git-Pull-Request';

  @override
  String get gitStatusUpdate => 'Git-Statusaktualisierung';

  @override
  String get gitIssue => 'Git-Issue';

  @override
  String get gitIssueUpdate => 'Git-Issue-Aktualisierung';

  @override
  String get status => 'Status';

  @override
  String get statusUpdate => 'Statusaktualisierung';

  @override
  String get statusDelete => 'Status löschen';

  @override
  String get statusReply => 'Statusantwort';

  @override
  String get problemTracker => 'Problemverfolgung';

  @override
  String get reporting => 'Meldung';

  @override
  String get label => 'Bezeichnung';

  @override
  String get relayReviews => 'Relay-Bewertungen';

  @override
  String get aiEmbeddings => 'KI-Einbettungen / Vektorlisten';

  @override
  String get torrent => 'Torrent';

  @override
  String get torrentComment => 'Torrent-Kommentar';

  @override
  String get coinjoinPool => 'Coinjoin-Pool';

  @override
  String get communityPostApproval => 'Community-Beitragsgenehmigung';

  @override
  String get jobRequest => 'Jobanfrage';

  @override
  String get jobResult => 'Jobergebnis';

  @override
  String get jobFeedback => 'Job-Feedback';

  @override
  String get cashuWalletToken => 'Cashu-Wallet-Token';

  @override
  String get cashuWalletProofs => 'Cashu-Wallet-Nachweise';

  @override
  String get cashuWalletHistory => 'Cashu-Wallet-Verlauf';

  @override
  String get geocacheCreate => 'Geocache erstellen';

  @override
  String get geocacheUpdate => 'Geocache aktualisieren';

  @override
  String get groupControlEvent => 'Gruppensteuerungsereignis';

  @override
  String get zapGoal => 'Zap-Ziel';

  @override
  String get nutzap => 'Nutzap';

  @override
  String get tidalLogin => 'Tidal-Anmeldung';

  @override
  String get zapRequest => 'Zap-Anfrage';

  @override
  String get zap => 'Zap';

  @override
  String get highlights => 'Highlights';

  @override
  String get muteList => 'Stummschaltliste';

  @override
  String get pinList => 'Pinnwandliste';

  @override
  String get relayListMetadata => 'Relay-Listen-Metadaten';

  @override
  String get bookmarkList => 'Lesezeichenliste';

  @override
  String get communitiesList => 'Community-Liste';

  @override
  String get publicChatsList => 'Öffentliche Chatliste';

  @override
  String get blockedRelaysList => 'Gesperrte-Relays-Liste';

  @override
  String get searchRelaysList => 'Such-Relays-Liste';

  @override
  String get userGroups => 'Benutzergruppen';

  @override
  String get favoritesList => 'Favoritenliste';

  @override
  String get privateEventsList => 'Private Ereignisliste';

  @override
  String get interestsList => 'Interessenliste';

  @override
  String get mediaFollowsList => 'Medien-Follows-Liste';

  @override
  String get peopleFollowsList => 'Personen-Follows-Liste';

  @override
  String get userEmojiList => 'Benutzer-Emoji-Liste';

  @override
  String get dmRelayList => 'DM-Relay-Liste';

  @override
  String get keyPackageRelayList => 'Schlüsselpaket-Relay-Liste';

  @override
  String get userServerList => 'Benutzer-Serverliste';

  @override
  String get fileStorageServerList => 'Dateispeicher-Serverliste';

  @override
  String get relayMonitorAnnouncement => 'Relay-Monitor-Ankündigung';

  @override
  String get roomPresence => 'Raum-Anwesenheit';

  @override
  String get proxyAnnouncement => 'Proxy-Ankündigung';

  @override
  String get transportMethodAnnouncement => 'Transportmethoden-Ankündigung';

  @override
  String get walletInfo => 'Wallet-Informationen';

  @override
  String get cashuWalletEvent => 'Cashu-Wallet-Ereignis';

  @override
  String get lightningPubRpc => 'Lightning Pub RPC';

  @override
  String get clientAuthentication => 'Client-Authentifizierung';

  @override
  String get walletRequest => 'Wallet-Anfrage';

  @override
  String get walletResponse => 'Wallet-Antwort';

  @override
  String get nostrConnectEvent => 'Nostr Connect';

  @override
  String get blobsStoredOnMediaservers => 'Blobs auf Medienservern gespeichert';

  @override
  String get httpAuth => 'HTTP-Authentifizierung';

  @override
  String get categorizedPeopleList => 'Kategorisierte Personenliste';

  @override
  String get categorizedBookmarkList => 'Kategorisierte Lesezeichenliste';

  @override
  String get categorizedRelayList => 'Kategorisierte Relay-Liste';

  @override
  String get bookmarkSets => 'Lesezeichen-Sets';

  @override
  String get curationSets => 'Kurations-Sets';

  @override
  String get videoSets => 'Video-Sets';

  @override
  String get kindMuteSets => 'Typ-Stummschalt-Sets';

  @override
  String get profileBadges => 'Profilabzeichen';

  @override
  String get badgeDefinition => 'Abzeichen-Definition';

  @override
  String get interestSets => 'Interessen-Sets';

  @override
  String get createOrUpdateStall => 'Stand erstellen oder aktualisieren';

  @override
  String get createOrUpdateProduct => 'Produkt erstellen oder aktualisieren';

  @override
  String get marketplaceUiUx => 'Marktplatz-Oberfläche';

  @override
  String get productSoldAsAuction => 'Produkt als Auktion verkauft';

  @override
  String get longFormContent => 'Langform-Inhalt';

  @override
  String get draftLongFormContent => 'Entwurf Langform-Inhalt';

  @override
  String get emojiSets => 'Emoji-Sets';

  @override
  String get curatedPublicationItem => 'Kuratierter Publikationseintrag';

  @override
  String get curatedPublicationDraft => 'Entwurf kuratierte Publikation';

  @override
  String get releaseArtifactSets => 'Release-Artefakt-Sets';

  @override
  String get applicationSpecificData => 'Anwendungsspezifische Daten';

  @override
  String get relayDiscovery => 'Relay-Erkennung';

  @override
  String get appCurationSets => 'App-Kurations-Sets';

  @override
  String get liveEvent => 'Live-Ereignis';

  @override
  String get userStatus => 'Benutzerstatus';

  @override
  String get slideSet => 'Folien-Set';

  @override
  String get classifiedListing => 'Kleinanzeige';

  @override
  String get draftClassifiedListing => 'Entwurf Kleinanzeige';

  @override
  String get repositoryAnnouncement => 'Repository-Ankündigung';

  @override
  String get repositoryStateAnnouncement => 'Repository-Statusankündigung';

  @override
  String get wikiArticle => 'Wiki-Artikel';

  @override
  String get redirects => 'Weiterleitungen';

  @override
  String get draftEvent => 'Ereignisentwurf';

  @override
  String get linkSet => 'Link-Set';

  @override
  String get feed => 'Feed';

  @override
  String get dateBasedCalendarEvent => 'Datumsbasiertes Kalenderereignis';

  @override
  String get timeBasedCalendarEvent => 'Zeitbasiertes Kalenderereignis';

  @override
  String get calendar => 'Kalender';

  @override
  String get calendarEventRsvp => 'Kalender-Ereignis-RSVP';

  @override
  String get handlerRecommendation => 'Handler-Empfehlung';

  @override
  String get handlerInformation => 'Handler-Informationen';

  @override
  String get softwareApplication => 'Softwareanwendung';

  @override
  String get videoView => 'Videoansicht';

  @override
  String get communityDefinition => 'Community-Definition';

  @override
  String get geocacheListing => 'Geocache-Eintrag';

  @override
  String get mintAnnouncement => 'Mint-Ankündigung';

  @override
  String get mintQuote => 'Mint-Angebot';

  @override
  String get peerToPeerOrder => 'Peer-to-Peer-Auftrag';

  @override
  String get groupMetadata => 'Gruppen-Metadaten';

  @override
  String get groupAdminMetadata => 'Gruppen-Admin-Metadaten';

  @override
  String get groupMemberMetadata => 'Gruppenmitglieds-Metadaten';

  @override
  String get groupAdminsList => 'Gruppen-Adminliste';

  @override
  String get groupMembersList => 'Gruppenmitgliederliste';

  @override
  String get groupRoles => 'Gruppenrollen';

  @override
  String get groupPermissions => 'Gruppenberechtigungen';

  @override
  String get groupChatMessage => 'Gruppen-Chat-Nachricht';

  @override
  String get groupChatThread => 'Gruppen-Chat-Thread';

  @override
  String get groupPinned => 'Im Gruppe angepinnt';

  @override
  String get starterPacks => 'Starter-Packs';

  @override
  String get mediaStarterPacks => 'Medien-Starter-Packs';

  @override
  String get webBookmarks => 'Web-Lesezeichen';

  @override
  String unknownEventKind(int kind) {
    return 'Ereignistyp $kind';
  }

  @override
  String get walletsTitle => 'Wallets';

  @override
  String get recentActivityTitle => 'Letzte Aktivität';

  @override
  String get addCashuWallet => 'Cashu-Wallet hinzufügen';

  @override
  String get addNwcWallet => 'NWC-Wallet hinzufügen';

  @override
  String get addLnurlWallet => 'LNURL-Wallet hinzufügen';

  @override
  String get addCashuTooltip => 'Cashu-Wallet hinzufügen';

  @override
  String get addNwcTooltip => 'NWC-Wallet hinzufügen';

  @override
  String get addLnurlTooltip => 'LNURL-Wallet hinzufügen';

  @override
  String get addCashuWalletTitle => 'Cashu-Wallet hinzufügen';

  @override
  String get enterMintUrl =>
      'Mint-URL eingeben, um ein Cashu-Wallet hinzuzufügen.';

  @override
  String get mintUrl => 'Mint-URL';

  @override
  String get mintUrlHint => 'https://mint.example.com';

  @override
  String get pleaseEnterMintUrl => 'Bitte eine Mint-URL eingeben';

  @override
  String get cashuWalletAdded => 'Cashu-Wallet erfolgreich hinzugefügt!';

  @override
  String get failedToAddMint =>
      'Mint konnte nicht hinzugefügt werden. Bitte URL prüfen und erneut versuchen.';

  @override
  String get addNwcWalletTitle => 'NWC-Wallet hinzufügen';

  @override
  String get faucet => 'Faucet';

  @override
  String get manual => 'Manuell';

  @override
  String get nwcFaucetDescription =>
      'Test-Wallet mit Sats vom NWC-Faucet erstellen.';

  @override
  String get startingBalance => 'Startguthaben';

  @override
  String get startingBalanceHint => '10000';

  @override
  String get nwcConnectionUri => 'NWC-Verbindungs-URI';

  @override
  String get nwcConnectionUriHint => 'nostr+walletconnect://...';

  @override
  String get nwcWalletAdded => 'NWC-Wallet erfolgreich hinzugefügt!';

  @override
  String nwcFaucetWalletAdded(int balance) {
    return 'NWC-Wallet mit $balance Sats hinzugefügt!';
  }

  @override
  String get invalidFaucetResponse => 'Ungültige Antwort vom Faucet';

  @override
  String get errorCreatingWallet => 'Fehler beim Erstellen des Wallets';

  @override
  String get addLnurlWalletTitle => 'LNURL-Wallet hinzufügen';

  @override
  String get enterLnurlIdentifier =>
      'LNURL-Kennung eingeben (benutzer@domain.com).';

  @override
  String get lnurlIdentifierHint => 'user@example.com';

  @override
  String get pleaseEnterValidIdentifier =>
      'Bitte eine gültige Kennung eingeben (benutzer@domain.com)';

  @override
  String get lnurlWalletAdded => 'LNURL-Wallet erfolgreich hinzugefügt!';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get add => 'Hinzufügen';

  @override
  String get send => 'Senden';

  @override
  String get receive => 'Empfangen';

  @override
  String get setAsDefaultForReceiving => 'Als Standard für Empfang festlegen';

  @override
  String get setAsDefaultForSending => 'Als Standard für Senden festlegen';

  @override
  String get defaultForReceiving => 'Standard für Empfang';

  @override
  String get defaultForSending => 'Standard für Senden';

  @override
  String get defaultWalletForReceivingTooltip =>
      'Diese Wallet ist die Standard-Wallet für den Empfang von Zahlungen.';

  @override
  String get defaultWalletForSendingTooltip =>
      'Diese Wallet ist die Standard-Wallet für das Senden von Zahlungen.';

  @override
  String get sendOptionsTitle => 'Sendeoptionen';

  @override
  String get sendByToken => 'Per Token senden';

  @override
  String get sendByTokenDescription => 'Cashu-Token zum Senden erstellen';

  @override
  String get sendByLightning => 'Per Lightning senden';

  @override
  String get sendByLightningDescription => 'Lightning-Rechnung bezahlen';

  @override
  String get payInvoiceTitle => 'Rechnung bezahlen';

  @override
  String get sendToWallet => 'An Wallet senden';

  @override
  String get sendToWalletDescription =>
      'An eine andere kompatible Wallet übertragen';

  @override
  String get noCompatibleReceivingWallets =>
      'Keine kompatiblen Empfangs-Wallets';

  @override
  String get noCompatibleReceivingWalletsDescription =>
      'Füge eine andere Wallet hinzu oder verbinde sie, die eine von dieser Wallet unterstützte Zahlung empfangen kann.';

  @override
  String get destinationWallet => 'Ziel-Wallet';

  @override
  String walletTransferSubmitted(String walletName) {
    return 'Zahlung an $walletName gesendet';
  }

  @override
  String get invoice => 'Rechnung';

  @override
  String get invoiceHint => 'lnbc...';

  @override
  String get pleaseEnterInvoice => 'Bitte eine Rechnung eingeben';

  @override
  String get invoicePaid => 'Rechnung bezahlt!';

  @override
  String paymentFailed(String message) {
    return 'Zahlung fehlgeschlagen: $message';
  }

  @override
  String get receiveOptionsTitle => 'Empfangsoptionen';

  @override
  String get receiveByToken => 'Per Token empfangen';

  @override
  String get receiveByTokenDescription => 'Cashu-Token empfangen';

  @override
  String get receiveByLightning => 'Per Lightning empfangen';

  @override
  String get receiveByLightningDescription => 'Lightning-Rechnung erstellen';

  @override
  String get receiveByTokenTitle => 'Per Token empfangen';

  @override
  String get token => 'Token';

  @override
  String get tokenHint => 'Token hier einfügen...';

  @override
  String get pleaseEnterToken => 'Bitte einen Token eingeben';

  @override
  String get tokenReceived => 'Token empfangen!';

  @override
  String get createInvoiceTitle => 'Rechnung erstellen';

  @override
  String get amount => 'Betrag';

  @override
  String get amountHint => '100';

  @override
  String get pleaseEnterValidAmount => 'Bitte einen gültigen Betrag eingeben';

  @override
  String get tokenCopiedToClipboard => 'Token in die Zwischenablage kopiert!';

  @override
  String get invoiceCreatedAndCopied => 'Rechnung erstellt und kopiert!';

  @override
  String get invoiceTrackingTitle => 'Lightning-Rechnung';

  @override
  String get invoiceCreatedMessage => 'Rechnung erstellt und kopiert!';

  @override
  String get close => 'Schließen';

  @override
  String get copyAgain => 'Erneut kopieren';

  @override
  String get copied => 'Kopiert!';

  @override
  String get paymentReceived => 'Zahlung empfangen!';

  @override
  String get waitingForPayment => 'Warte auf Zahlung...';

  @override
  String get paid => 'Bezahlt!';

  @override
  String get createToken => 'Token erstellen';

  @override
  String get pay => 'Bezahlen';

  @override
  String get create => 'Erstellen';

  @override
  String get pendingTransactions => 'Ausstehend';

  @override
  String get backupSeedWarning =>
      'Sichere deine Cashu-Wiederherstellungsphrase';

  @override
  String get backupSeedTitle => 'Cashu-Wiederherstellungsphrase sichern';

  @override
  String get backupSeedInstructions =>
      'Schreibe diese Wörter der Reihe nach auf und bewahre sie sicher auf. Sie sind die einzige Möglichkeit, deine Cashu-Gelder wiederherzustellen, falls du dieses Gerät verlierst.';

  @override
  String get backupSeedConfirm =>
      'Ich habe meine Wiederherstellungsphrase aufgeschrieben und sicher aufbewahrt';

  @override
  String get backupSeedDone => 'Ich habe sie gesichert';

  @override
  String get reclaimPendingFunds => 'Ausstehende Gelder einlösen';

  @override
  String get reclaimPendingTitle => 'Ausstehende Gelder einlösen';

  @override
  String get recentTransactions => 'Letzte Transaktionen';

  @override
  String get noRecentTransactions => 'Keine aktuellen Transaktionen';

  @override
  String get noWalletsYet => 'Noch keine Wallets';

  @override
  String get noWalletsAvailable => 'Keine Wallets verfügbar';

  @override
  String get tapToAddWallet => 'Tippe auf +, um eines hinzuzufügen';

  @override
  String get delete => 'Löschen';

  @override
  String error(String message) {
    return 'Fehler: $message';
  }

  @override
  String get unknownWalletType => 'Unbekannt';

  @override
  String get cashuWallet => 'Cashu';

  @override
  String get nwcWallet => 'NWC';

  @override
  String get lnurlWallet => 'LNURL';

  @override
  String get nwcWalletSubtitle => 'NWC-Wallet';

  @override
  String get balance => 'Guthaben';

  @override
  String get sats => 'Sats';

  @override
  String get selected => 'AUSGEWÄHLT';

  @override
  String get receiveOnlyWallet => 'Nur-Empfangs-Wallet';

  @override
  String receiveRange(int min, int max) {
    return 'Empfang: $min – $max Sats';
  }

  @override
  String get limitsUnavailable => 'Limits nicht verfügbar';

  @override
  String get tokenCopied => 'Token kopiert';

  @override
  String get deleteWalletConfirmation => 'Wallet löschen?';

  @override
  String get deleteWalletConfirmationMessage =>
      'Sind Sie sicher, dass Sie dieses Wallet löschen möchten? Diese Aktion kann nicht rückgängig gemacht werden.';

  @override
  String get addWalletTitle => 'Wallet hinzufügen';

  @override
  String get addWalletDescription =>
      'Scanne einen unterstützten Wallet-QR-Code, füge Verbindungsdaten ein oder verbinde dich über eine Wallet-App.';

  @override
  String get scanWalletQrCode => 'Wallet-QR-Code scannen';

  @override
  String get connectWithWallet => 'Mit einer Wallet verbinden';

  @override
  String get chooseWalletApp => 'Wallet-App auswählen';

  @override
  String get oneClickConnect => 'Mit 1 Klick verbinden';

  @override
  String get chooseWallet => 'Wallet auswählen';

  @override
  String get albyWalletOption => 'Alby';

  @override
  String get albyCloudOption => 'Alby Cloud';

  @override
  String get coinosWalletOption => 'Coinos';

  @override
  String get manualNwcConnection => 'Manuelle NWC-Verbindung';

  @override
  String walletConnectionFinishIn(String walletName) {
    return 'Verbindung in $walletName abschließen';
  }

  @override
  String walletConnectionConnecting(String walletName) {
    return '$walletName wird verbunden…';
  }

  @override
  String walletConnectionConnected(String walletName) {
    return '$walletName verbunden';
  }

  @override
  String walletConnectionFailed(String walletName) {
    return '$walletName konnte nicht verbunden werden';
  }

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get walletUnreachable => 'Wallet nicht erreichbar';

  @override
  String get chooseAnotherWallet => 'Andere Wallet auswählen';

  @override
  String get chooseWalletAppDescription =>
      'Eine NWC-Verbindung in einer installierten Wallet genehmigen';

  @override
  String get walletInput => 'Wallet-Adresse oder Verbindung';

  @override
  String get walletInputHint =>
      'NWC, Lightning-/BIP353-Adresse, BOLT12-/BIP321-Angebot oder HTTPS-URL eines Cashu-Mints';

  @override
  String get unsupportedWalletInput =>
      'Dies ist keine unterstützte Wallet-Adresse oder Verbindung.';

  @override
  String get detected => 'Erkannt';

  @override
  String get lightningAddressInputType => 'Lightning- oder BIP353-Adresse';

  @override
  String get manualWalletSetup => 'Manuell einrichten';

  @override
  String get chooseWalletType => 'Wallet-Typ wählen';

  @override
  String get nwcWalletTypeTitle => 'Nostr Wallet Connect';

  @override
  String get nwcWalletTypeSubtitle =>
      'Mit einer entfernten Wallet über NWC verbinden';

  @override
  String get lnurlWalletTypeTitle => 'Lightning-Adresse (LNURL)';

  @override
  String get lnurlWalletTypeSubtitle =>
      'Eine Lightning-Adresse (LNURL) nur zum Empfangen verwenden';

  @override
  String get cashuWalletTypeTitle => 'Cashu';

  @override
  String get chooseCashuMint => 'Cashu-Mint auswählen';

  @override
  String get cashuMintRatingsNotice =>
      'Community-Bewertungen stammen aus signierten Nostr-Rezensionen. Eine hohe Bewertung garantiert nicht, dass ein Mint sicher ist.';

  @override
  String get cashuMintDiscoveryFailed =>
      'Mint-Vorschläge konnten nicht geladen werden.';

  @override
  String get noCashuMintSuggestions =>
      'Keine verfügbaren Mint-Vorschläge gefunden.';

  @override
  String get noRatingsYet => 'Noch keine Bewertungen';

  @override
  String cashuMintRating(String rating, int count) {
    return '★ $rating · $count Bewertungen';
  }

  @override
  String get enterMintUrlManually => 'Mint-URL manuell eingeben';

  @override
  String get cashuWalletTypeSubtitle =>
      'Eine Ecash-Wallet mit einer Cashu-Mint verwenden';

  @override
  String get cashuOption => 'Cashu';

  @override
  String get nwcOption => 'NWC';

  @override
  String get lnurlOption => 'LNURL';

  @override
  String get connectNwcTitle => 'NWC verbinden';

  @override
  String get chooseNwcMethod => 'Verbindungsmethode wählen';

  @override
  String get albyGoOption => 'Alby Go';

  @override
  String get albyGoQrScanInstructions =>
      'Tippe in Alby Go auf „Senden“ und scanne dann diesen QR-Code.';

  @override
  String get allodOption => 'Allod';

  @override
  String get allodQrScanInstructions =>
      'Tippe in Allod auf „Senden“ und scanne dann diesen QR-Code.';

  @override
  String walletAppInfoLink(String walletName, String site) {
    return 'Neu bei $walletName? Node betreiben und App holen auf $site';
  }

  @override
  String get manualOption => 'Manuell';

  @override
  String get faucetOption => 'Faucet';

  @override
  String get invalidNwcQrCode => 'Ungültiger NWC QR-Code';

  @override
  String get scanNwcQrCodeTitle => 'NWC QR-Code scannen';

  @override
  String get cameraNotAvailable => 'Kamera nicht verfügbar';

  @override
  String get scanNwcInstructions =>
      'Scannen Sie den QR-Code aus Ihrer NWC-Wallet-App';

  @override
  String get invalidNwcUri => 'Ungültige NWC-URI';

  @override
  String get paste => 'Einfügen';

  @override
  String get clearInput => 'Eingabe löschen';

  @override
  String get pasteOrEnter => 'Einfügen oder eingeben';

  @override
  String get fromYourProfile => 'Aus deinem Profil';

  @override
  String get orEnterManually => 'Oder manuell eingeben:';

  @override
  String get renameWallet => 'Umbenennen';

  @override
  String get pickColor => 'Farbe auswählen';

  @override
  String get deleteWallet => 'Löschen';

  @override
  String get walletName => 'Wallet-Name';

  @override
  String get walletNameHint => 'Wallet-Namen eingeben';

  @override
  String get save => 'Speichern';

  @override
  String get walletRenamed => 'Wallet umbenannt';

  @override
  String budgetUsedOf(int used, int total) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Budget: $usedString / $totalString';
  }

  @override
  String budgetRenewsIn(int days) {
    return 'Erneuert in $days Tagen';
  }

  @override
  String get budgetDaily => 'Täglich';

  @override
  String get budgetWeekly => 'Wöchentlich';

  @override
  String get budgetMonthly => 'Monatlich';

  @override
  String get budgetYearly => 'Jährlich';

  @override
  String get budgetNever => 'Nie';

  @override
  String get backup => 'Sicherung';

  @override
  String get restore => 'Wiederherstellen';

  @override
  String get cashuBackupTitle => 'Cashu-Sicherung';

  @override
  String get cashuBackupWarning =>
      'Diese Sicherung enthält deine Ecash-Nachweise. Wer sie besitzt, kann das Guthaben ausgeben. Halte sie geheim und bewahre sie sicher auf. Deine Wiederherstellungsphrase wird separat gesichert.';

  @override
  String get generatingBackup => 'Sicherung wird erstellt...';

  @override
  String get copyBackup => 'Sicherung kopieren';

  @override
  String get backupCopiedToClipboard =>
      'Sicherung in die Zwischenablage kopiert';

  @override
  String get cashuRestoreTitle => 'Cashu-Sicherung wiederherstellen';

  @override
  String get backupJson => 'JSON-Sicherung';

  @override
  String get backupJsonHint => 'Füge hier deine JSON-Sicherung ein';

  @override
  String get pleaseEnterBackup => 'Bitte gib eine Sicherung ein';

  @override
  String get restoringBackup => 'Sicherung wird wiederhergestellt...';

  @override
  String appUpdateVersionAvailable(String version) {
    return 'Version $version verfügbar';
  }

  @override
  String get appUpdateLater => 'Später';

  @override
  String get appUpdateView => 'Update anzeigen';

  @override
  String get appUpdateChecking => 'Suche nach Updates…';

  @override
  String get appUpdateCheckFailed => 'Update-Prüfung fehlgeschlagen';

  @override
  String appUpdateInstalled(String version) {
    return 'Installiert: $version';
  }

  @override
  String get appUpdatesTitle => 'App-Updates';

  @override
  String get appUpdateNone => 'Kein Update verfügbar';

  @override
  String appUpdateTitle(String currentVersion, String availableVersion) {
    return 'Update $currentVersion → $availableVersion';
  }

  @override
  String appUpdateSizeMb(String size) {
    return '$size MB';
  }

  @override
  String get appUpdateAllowInstalls =>
      'Installationen aus dieser App zulassen und dann erneut auf „Aktualisieren“ tippen.';

  @override
  String get appUpdateCompleteInstallation =>
      'Installation im Android-Systeminstaller abschließen.';

  @override
  String get appUpdateFailed => 'Update fehlgeschlagen';

  @override
  String get appUpdateCancel => 'Abbrechen';

  @override
  String get appUpdateAction => 'Aktualisieren';

  @override
  String get appUpdateDownload => 'Herunterladen';

  @override
  String get appUpdateUpToDate => 'Du bist auf dem neuesten Stand';

  @override
  String get appUpdateAheadOfPublished => 'Neuer als veröffentlicht';

  @override
  String appUpdateAheadOfPublishedMessage(
    String installedVersion,
    String publishedVersion,
  ) {
    return 'Die installierte Version $installedVersion ist neuer als die zuletzt veröffentlichte Version $publishedVersion. Versionsdetails erscheinen, sobald diese Version veröffentlicht wurde.';
  }

  @override
  String get appUpdateCheckFailedMessage =>
      'Updates konnten nicht geprüft werden.';

  @override
  String appUpdateLatest(String version) {
    return 'Version $version ist die neueste verfügbare Version.';
  }

  @override
  String get appUpdateClose => 'Schließen';

  @override
  String get appUpdateCheckAgain => 'Erneut prüfen';

  @override
  String appUpdateInstalledVersion(String version) {
    return 'Installierte Version $version';
  }

  @override
  String appUpdateInstalledAndAvailable(
    String installedVersion,
    String availableVersion,
  ) {
    return 'Installierte Version $installedVersion. Update $availableVersion verfügbar.';
  }

  @override
  String get appUpdateChangelog => 'Änderungsprotokoll';

  @override
  String get appUpdateReleaseHistory => 'Versionsverlauf';

  @override
  String get appUpdateInstalledBadge => 'Installiert';

  @override
  String get appUpdateAvailableBadge => 'Update verfügbar';

  @override
  String get appUpdateLatestBadge => 'Neueste';

  @override
  String get appUpdateNoReleases =>
      'Es wurden noch keine Versionen veröffentlicht.';

  @override
  String get appUpdateAcrossAllReleases => 'Über alle Versionen hinweg';

  @override
  String get appUpdateReleaseDetails => 'Versionsdetails';

  @override
  String get appUpdateWhatsNew => 'Neuigkeiten';

  @override
  String appUpdatePublishedOn(String date) {
    return 'Veröffentlicht am $date';
  }

  @override
  String appUpdateChannel(String channel) {
    return 'Kanal: $channel';
  }

  @override
  String appUpdateArchitecture(String architecture) {
    return 'Architektur: $architecture';
  }

  @override
  String appUpdateVersionCode(int versionCode) {
    return 'Build $versionCode';
  }

  @override
  String appUpdateReleaseVersion(String version) {
    return 'Version $version';
  }

  @override
  String get appUpdateNoReleaseNotes =>
      'Keine Versionshinweise veröffentlicht.';

  @override
  String get appUpdatePublisher => 'Herausgeber';

  @override
  String get appUpdatePublisherSignatureVerified =>
      'Nostr-Ereignissignatur verifiziert';

  @override
  String get appUpdateCertificateDeclared =>
      'Android-Signaturzertifikat vom Herausgeber angegeben';

  @override
  String appUpdateSource(String host) {
    return 'Downloadquelle: $host';
  }

  @override
  String get appUpdateCommunity => 'Community';

  @override
  String appUpdateZapSummary(int count, int sats) {
    return '$count Zaps · $sats Sats';
  }

  @override
  String get appUpdateSatsBy => 'Sats von';

  @override
  String appUpdateReactionCount(int count) {
    return '$count Reaktionen';
  }

  @override
  String appUpdateCommentCount(int count) {
    return '$count Kommentare';
  }

  @override
  String get appUpdateSocialLoadFailed =>
      'Community-Aktivität konnte nicht geladen werden.';

  @override
  String get appUpdateComments => 'Kommentare';

  @override
  String get appUpdateNoComments => 'Noch keine Kommentare.';

  @override
  String get appUpdateCommentHint => 'Feedback zu dieser Version teilen';

  @override
  String get appUpdatePostComment => 'Kommentar senden';

  @override
  String get appUpdateSignInToComment =>
      'Mit einem Nostr-Konto anmelden, um zu kommentieren.';

  @override
  String get appUpdateTechnicalDetails => 'Technische Details';

  @override
  String get appUpdateViewStatus => 'Update-Status anzeigen';

  @override
  String restoreSuccess(int count) {
    return 'Aus der Sicherung wiederhergestellte Nachweise: $count';
  }

  @override
  String get bolt12Wallet => 'BOLT12-Wallet';

  @override
  String get bolt12WalletSubtitle => 'Wiederverwendbares Lightning-Angebot';

  @override
  String get bolt12PrivateOfferSubtitle =>
      'Privates wiederverwendbares Angebot';

  @override
  String get anyAmount => 'Beliebiger Betrag';

  @override
  String get blindedRoute => 'Verborgene Route';

  @override
  String fromAmountSats(String amount) {
    return 'Ab $amount Sats';
  }

  @override
  String fromAmountMsats(String amount) {
    return 'Ab $amount msats';
  }

  @override
  String fromCurrencyAmount(String amount, String currency) {
    return 'Ab $amount $currency';
  }

  @override
  String bolt12Expires(String date) {
    return 'Läuft am $date ab';
  }

  @override
  String get bolt12WalletTypeTitle => 'BOLT12-Angebot';

  @override
  String get bip353WalletTypeTitle => 'BIP353';

  @override
  String get lnurlProtocol => 'LNURL';

  @override
  String get bolt12WalletTypeSubtitle =>
      'Reine Empfangs-Wallet mit wiederverwendbarem Angebot';

  @override
  String get addBolt12WalletTitle => 'BOLT12-Wallet hinzufügen';

  @override
  String get enterBolt12Input =>
      'Gib ein lno-Angebot, einen bitcoin:?lno=…-URI oder eine BIP353-Adresse ein oder scanne sie.';

  @override
  String get bolt12Input => 'BOLT12-Zahlungsziel';

  @override
  String get bolt12InputHint => 'lno1…, bitcoin:?lno=… oder user@domain.com';

  @override
  String get walletNameOptional => 'Wallet-Name (optional)';

  @override
  String get scanBolt12QrCodeTitle => 'BOLT12-QR-Code scannen';

  @override
  String get invalidBolt12QrCode =>
      'Der QR-Code enthält kein BOLT12-, BIP321- oder BIP353-Zahlungsziel.';

  @override
  String get pleaseEnterBolt12Input =>
      'Bitte gib ein BOLT12-Angebot oder eine BIP353-Adresse ein.';

  @override
  String get bolt12WalletAdded => 'BOLT12-Wallet erfolgreich hinzugefügt!';

  @override
  String get bolt12OfferTitle => 'Mit BOLT12 empfangen';

  @override
  String get bolt12OfferInstructions =>
      'Teile dieses wiederverwendbare Angebot, um eine Lightning-Zahlung zu empfangen.';

  @override
  String get confirm => 'Bestätigen';

  @override
  String get reviewWallet => 'Wallet prüfen';

  @override
  String get confirmWalletTitle => 'Wallet bestätigen';

  @override
  String get confirmWalletDescription =>
      'Prüfe diese Angaben, bevor du die Wallet hinzufügst.';

  @override
  String get walletDetailType => 'Wallet-Typ';

  @override
  String get walletDetailAddress => 'Adresse';

  @override
  String get walletDetailDomain => 'Domain';

  @override
  String get walletDetailUrl => 'URL';

  @override
  String get walletDetailPublicKey => 'Öffentlicher Schlüssel';

  @override
  String get walletDetailRelay => 'Relay';

  @override
  String get walletDetailRelays => 'Relays';

  @override
  String get walletDetailSecret => 'Verbindungsgeheimnis';

  @override
  String get walletSecretHidden =>
      'Vorhanden und aus Sicherheitsgründen ausgeblendet';

  @override
  String get walletDetailDescription => 'Beschreibung';

  @override
  String get walletDetailDetails => 'Details';

  @override
  String get walletDetailIssuer => 'Aussteller';

  @override
  String get walletDetailAmount => 'Betrag';

  @override
  String get walletDetailCurrency => 'Währung';

  @override
  String get walletDetailExpiry => 'Läuft ab';

  @override
  String get walletDetailNodeId => 'Node-ID';

  @override
  String get walletDetailOffer => 'BOLT12-Angebot';

  @override
  String get walletDetailVersion => 'Version';

  @override
  String get walletDetailUnits => 'Unterstützte Einheiten';

  @override
  String get walletDetailContact => 'Kontakt';

  @override
  String get walletDetailTerms => 'Nutzungsbedingungen';

  @override
  String get walletDetailMessage => 'Nachricht';

  @override
  String get walletDetailCommunityRating => 'Community-Bewertung';

  @override
  String get walletDetailCommunityReviews => 'Aktuelle Community-Rezensionen';

  @override
  String get refreshBalance => 'Guthaben aktualisieren';

  @override
  String get balanceRefreshed => 'Guthaben aktualisiert';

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
  String get cashuQuoteRecoveryTitle => 'Mint-Angebot wiederherstellen';

  @override
  String get recoverQuote => 'Angebot wiederherstellen';

  @override
  String get enterQuoteId =>
      'Gib die Mint-Quoten-ID ein, die wiederhergestellt werden soll. Der Lock-Key wird aus deiner Seed-Phrase wiederhergestellt.';

  @override
  String get quoteId => 'Quoten-ID';

  @override
  String get quoteIdHint => 'Füge die Quoten-ID hier ein';

  @override
  String get pleaseEnterQuoteId => 'Bitte eine Quoten-ID eingeben';

  @override
  String get cashuQuoteRecoveryStageFetchingQuote =>
      'Angebot wird vom Mint abgerufen...';

  @override
  String get cashuQuoteRecoveryStageRecoveringKey =>
      'Lock-Key wird aus deiner Seed wiederhergestellt...';

  @override
  String get cashuQuoteRecoveryStageCompletingMint =>
      'Mint wird abgeschlossen...';

  @override
  String cashuQuoteRecoveryKeyRecovered(int counter) {
    return 'Lock-Key wiederhergestellt (Ableitungszähler $counter)';
  }

  @override
  String get cashuQuoteRecoveryCompleted =>
      'Angebot wiederhergestellt und Guthaben deinem Konto hinzugefügt';

  @override
  String get quoteRecoveryFailed => 'Angebotswiederherstellung fehlgeschlagen';

  @override
  String get restoreFundsFromMint => 'Gelder vom Mint wiederherstellen';

  @override
  String get cashuRestoreFundsTitle => 'Gelder vom Mint wiederherstellen';

  @override
  String get cashuRestoreDescription =>
      'Durchsucht den Mint nach Nachweisen, die aus deiner Seed abgeleitet wurden, und stellt sie in dieser Wallet wieder her.';

  @override
  String get startRestore => 'Wiederherstellung starten';

  @override
  String get cashuRestoreStageFetchingKeysets =>
      'Mint-Keysets werden abgerufen...';

  @override
  String get cashuRestoreStageScanning =>
      'Mint wird nach deinen Geldern durchsucht...';

  @override
  String cashuRestoreScanProgress(int keysets, int proofs) {
    return '$keysets Keyset(s) durchsucht · $proofs Nachweis(e) gefunden';
  }

  @override
  String get cashuRestoreStageCompleted => 'Wiederherstellung abgeschlossen';

  @override
  String get cashuRestoreAlsoRestoresQuotes =>
      'Stellt auch ausstehende Mint-Angebote wieder her';

  @override
  String restoredFromMint(int count) {
    return '$count Nachweise vom Mint wiederhergestellt';
  }

  @override
  String get restoreFailed => 'Wiederherstellung fehlgeschlagen';

  @override
  String get restoreFromBackup => 'Aus Backup wiederherstellen';

  @override
  String get cashuRestoreMenuTitle => 'Wiederherstellung und Sicherung';

  @override
  String get cashuSeedPhraseOption => 'Seed-Phrase festlegen';

  @override
  String get cashuSeedPhraseTitle => 'Cashu-Seed-Phrase';

  @override
  String get cashuSeedPhraseWarning =>
      'Diese Seed-Phrase wird von ALLEN Cashu-Wallets gemeinsam genutzt. Sie ist die einzige Möglichkeit, deine Gelder wiederherzustellen, wenn du dieses Gerät verlierst. Wenn du sie änderst, wird die Seed ersetzt, mit der für jede Cashu-Wallet Schlüssel abgeleitet werden; Gelder, die unter der vorherigen Seed empfangen wurden, können dann nicht mehr automatisch gefunden werden.';

  @override
  String get cashuSeedPhraseInstructions =>
      'Gib die Wiederherstellungsphrase ein, die du verwenden möchtest (12, 15, 18, 21 oder 24 Wörter). Ändere die Seed nur, wenn du Wallets aus einer bereits gesicherten Phrase wiederherstellst.';

  @override
  String get cashuSeedPhraseLabel => 'Seed-Phrase';

  @override
  String get cashuSeedPhraseHint => 'Füge hier deine Seed-Phrase ein';

  @override
  String get cashuSeedPhraseConfirmChange =>
      'Ich verstehe, dass dies die Seed für alle Cashu-Wallets ändert';

  @override
  String get cashuSeedPhraseInvalid =>
      'Das sieht nicht wie eine gültige Seed-Phrase aus. Überprüfe, dass alle Wörter richtig geschrieben und in der richtigen Reihenfolge sind.';

  @override
  String get cashuSeedPhraseUpdated =>
      'Seed-Phrase aktualisiert. Sie gilt jetzt für alle Cashu-Wallets. Sichere die neue Phrase.';

  @override
  String get cashuSeedPhraseUpdateFailed =>
      'Die Seed-Phrase konnte nicht aktualisiert werden';
}
