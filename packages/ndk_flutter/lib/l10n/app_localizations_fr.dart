// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get lnbitsWalletOption => 'LNbits';

  @override
  String get lnbitsConnectionInstructions =>
      'Dans LNbits, choisissez le portefeuille à connecter, ouvrez-le, cliquez sur Documentation API et copiez la clé administrateur. Collez-la ci-dessous :';

  @override
  String get lnbitsAdminKey => 'Clé administrateur LNbits';

  @override
  String get lnbitsKeyType => 'Type de clé LNbits';

  @override
  String get lnbitsInvoiceReadKey => 'Clé de facturation/lecture LNbits';

  @override
  String get lnbitsReadOnlyDescription =>
      'Portefeuille de réception uniquement : consultez le solde et l’historique et créez des factures. L’envoi est désactivé.';

  @override
  String get lnbitsUrl => 'URL LNbits';

  @override
  String get lnbitsCredentialsRequired =>
      'Saisissez la clé administrateur et l’URL LNbits.';

  @override
  String get lnbitsWalletAdded => 'Portefeuille LNbits ajouté';

  @override
  String get walletDetailWalletId => 'Identifiant du portefeuille';

  @override
  String get saveBackupToFile => 'Enregistrer la sauvegarde dans un fichier';

  @override
  String get backupSavedToFile => 'Sauvegarde enregistrée dans un fichier';

  @override
  String get restoreFromFile => 'Restaurer depuis un fichier';

  @override
  String get backupFileReadFailed =>
      'Impossible de lire le fichier de sauvegarde sélectionné.';

  @override
  String get fetchingWalletConnectionInfo =>
      'Récupération des informations de connexion du portefeuille…';

  @override
  String get createAccount => 'Créer votre compte';

  @override
  String get newHere => 'Êtes-vous nouveau ici?';

  @override
  String get nostrAddress => 'Adresse Nostr';

  @override
  String get publicKey => 'Clé publique';

  @override
  String get privateKey => 'Clé privée (non sécurisé)';

  @override
  String get browserExtension => 'Extension de navigateur';

  @override
  String get connect => 'Se connecter';

  @override
  String get install => 'Installer';

  @override
  String get logout => 'Se déconnecter';

  @override
  String get nostrAddressHint => 'nom@exemple.com';

  @override
  String get invalidAddress => 'Adresse invalide';

  @override
  String get unableToConnect => 'Impossible de se connecter';

  @override
  String get publicKeyHint => 'npub1...';

  @override
  String get privateKeyHint => 'nsec1...';

  @override
  String get newToNostr => 'Nouveau sur Nostr?';

  @override
  String get getStarted => 'Commencer';

  @override
  String get bunker => 'Bunker';

  @override
  String get bunkerAuthentication => 'Authentification Bunker';

  @override
  String tapToOpen(String url) {
    return 'Appuyez pour ouvrir: $url';
  }

  @override
  String get showNostrConnectQrcode => 'Afficher le code QR nostr connect';

  @override
  String get loginWithSignerApp => 'Se connecter avec une app de signature';

  @override
  String get nostrConnectUrl => 'URL de connexion Nostr';

  @override
  String get copy => 'Copier';

  @override
  String get addAccount => 'Ajouter un compte';

  @override
  String get readOnly => 'Lecture seule';

  @override
  String get nsec => 'Nsec';

  @override
  String get extension => 'Extension';

  @override
  String get userMetadata => 'Métadonnées utilisateur';

  @override
  String get shortTextNote => 'Note courte';

  @override
  String get recommendRelay => 'Recommander un relais';

  @override
  String get follows => 'Abonnements';

  @override
  String get encryptedDirectMessages => 'Messages directs chiffrés';

  @override
  String get eventDeletionRequest => 'Demande de suppression';

  @override
  String get repost => 'Republication';

  @override
  String get reaction => 'Réaction';

  @override
  String get badgeAward => 'Attribution de badge';

  @override
  String get chatMessage => 'Message de chat';

  @override
  String get groupChatThreadedReply => 'Réponse en fil de groupe';

  @override
  String get thread => 'Fil de discussion';

  @override
  String get groupThreadReply => 'Réponse de fil de groupe';

  @override
  String get seal => 'Sceau';

  @override
  String get directMessage => 'Message direct';

  @override
  String get fileMessage => 'Message fichier';

  @override
  String get genericRepost => 'Republication générique';

  @override
  String get reactionToWebsite => 'Réaction à un site web';

  @override
  String get picture => 'Image';

  @override
  String get videoEvent => 'Événement vidéo';

  @override
  String get shortFormPortraitVideoEvent => 'Vidéo portrait courte';

  @override
  String get internalReference => 'Référence interne';

  @override
  String get externalReference => 'Référence externe';

  @override
  String get hardcopyReference => 'Référence papier';

  @override
  String get promptReference => 'Référence de prompt';

  @override
  String get channelCreation => 'Création de canal';

  @override
  String get channelMetadata => 'Métadonnées de canal';

  @override
  String get channelMessage => 'Message de canal';

  @override
  String get channelHideMessage => 'Masquer message de canal';

  @override
  String get channelMuteUser => 'Rendre muet utilisateur';

  @override
  String get requestToVanish => 'Demande de disparition';

  @override
  String get chessPgn => 'Échecs (PGN)';

  @override
  String get mlsKeyPackage => 'Package de clés MLS';

  @override
  String get mlsWelcome => 'Bienvenue MLS';

  @override
  String get mlsGroupEvent => 'Événement de groupe MLS';

  @override
  String get mergeRequests => 'Demandes de fusion';

  @override
  String get pollResponse => 'Réponse au sondage';

  @override
  String get marketplaceBid => 'Offre de marché';

  @override
  String get marketplaceBidConfirmation => 'Confirmation d\'offre';

  @override
  String get openTimestamps => 'OpenTimestamps';

  @override
  String get giftWrap => 'Emballage cadeau';

  @override
  String get fileMetadata => 'Métadonnées de fichier';

  @override
  String get poll => 'Sondage';

  @override
  String get comment => 'Commentaire';

  @override
  String get voiceMessage => 'Message vocal';

  @override
  String get voiceMessageComment => 'Commentaire vocal';

  @override
  String get liveChatMessage => 'Message de chat en direct';

  @override
  String get codeSnippet => 'Extrait de code';

  @override
  String get gitPatch => 'Patch Git';

  @override
  String get gitPullRequest => 'Pull Request Git';

  @override
  String get gitStatusUpdate => 'Mise à jour de statut Git';

  @override
  String get gitIssue => 'Issue Git';

  @override
  String get gitIssueUpdate => 'Mise à jour d\'issue Git';

  @override
  String get status => 'Statut';

  @override
  String get statusUpdate => 'Mise à jour de statut';

  @override
  String get statusDelete => 'Suppression de statut';

  @override
  String get statusReply => 'Réponse de statut';

  @override
  String get problemTracker => 'Suivi de problèmes';

  @override
  String get reporting => 'Signalement';

  @override
  String get label => 'Étiquette';

  @override
  String get relayReviews => 'Avis sur les relais';

  @override
  String get aiEmbeddings => 'Embeddings IA / Listes vectorielles';

  @override
  String get torrent => 'Torrent';

  @override
  String get torrentComment => 'Commentaire torrent';

  @override
  String get coinjoinPool => 'Pool Coinjoin';

  @override
  String get communityPostApproval => 'Approbation de post communautaire';

  @override
  String get jobRequest => 'Demande de travail';

  @override
  String get jobResult => 'Résultat de travail';

  @override
  String get jobFeedback => 'Retour sur travail';

  @override
  String get cashuWalletToken => 'Token portefeuille Cashu';

  @override
  String get cashuWalletProofs => 'Preuves portefeuille Cashu';

  @override
  String get cashuWalletHistory => 'Historique portefeuille Cashu';

  @override
  String get geocacheCreate => 'Création de géocache';

  @override
  String get geocacheUpdate => 'Mise à jour de géocache';

  @override
  String get groupControlEvent => 'Événement de contrôle de groupe';

  @override
  String get zapGoal => 'Objectif de Zap';

  @override
  String get nutzap => 'Nutzap';

  @override
  String get tidalLogin => 'Connexion Tidal';

  @override
  String get zapRequest => 'Demande de Zap';

  @override
  String get zap => 'Zap';

  @override
  String get highlights => 'Surlignages';

  @override
  String get muteList => 'Liste de sourdine';

  @override
  String get pinList => 'Liste épinglée';

  @override
  String get relayListMetadata => 'Métadonnées liste de relais';

  @override
  String get bookmarkList => 'Liste de favoris';

  @override
  String get communitiesList => 'Liste des communautés';

  @override
  String get publicChatsList => 'Liste des chats publics';

  @override
  String get blockedRelaysList => 'Liste des relais bloqués';

  @override
  String get searchRelaysList => 'Liste des relais de recherche';

  @override
  String get userGroups => 'Groupes utilisateur';

  @override
  String get favoritesList => 'Liste des favoris';

  @override
  String get privateEventsList => 'Liste des événements privés';

  @override
  String get interestsList => 'Liste des intérêts';

  @override
  String get mediaFollowsList => 'Liste des médias suivis';

  @override
  String get peopleFollowsList => 'Liste des personnes suivies';

  @override
  String get userEmojiList => 'Liste d\'émojis utilisateur';

  @override
  String get dmRelayList => 'Liste de relais DM';

  @override
  String get keyPackageRelayList => 'Liste de relais KeyPackage';

  @override
  String get userServerList => 'Liste de serveurs utilisateur';

  @override
  String get fileStorageServerList => 'Liste de serveurs de stockage';

  @override
  String get relayMonitorAnnouncement => 'Annonce de moniteur de relais';

  @override
  String get roomPresence => 'Présence dans la salle';

  @override
  String get proxyAnnouncement => 'Annonce de proxy';

  @override
  String get transportMethodAnnouncement => 'Annonce de méthode de transport';

  @override
  String get walletInfo => 'Info portefeuille';

  @override
  String get cashuWalletEvent => 'Événement portefeuille Cashu';

  @override
  String get lightningPubRpc => 'RPC Lightning Pub';

  @override
  String get clientAuthentication => 'Authentification client';

  @override
  String get walletRequest => 'Demande de portefeuille';

  @override
  String get walletResponse => 'Réponse de portefeuille';

  @override
  String get nostrConnectEvent => 'Nostr Connect';

  @override
  String get blobsStoredOnMediaservers => 'Blobs stockés sur serveurs média';

  @override
  String get httpAuth => 'Authentification HTTP';

  @override
  String get categorizedPeopleList => 'Liste de personnes catégorisée';

  @override
  String get categorizedBookmarkList => 'Liste de favoris catégorisée';

  @override
  String get categorizedRelayList => 'Liste de relais catégorisée';

  @override
  String get bookmarkSets => 'Ensembles de favoris';

  @override
  String get curationSets => 'Ensembles de curation';

  @override
  String get videoSets => 'Ensembles de vidéos';

  @override
  String get kindMuteSets => 'Ensembles de kinds en sourdine';

  @override
  String get profileBadges => 'Badges de profil';

  @override
  String get badgeDefinition => 'Définition de badge';

  @override
  String get interestSets => 'Ensembles d\'intérêts';

  @override
  String get createOrUpdateStall => 'Créer ou mettre à jour un stand';

  @override
  String get createOrUpdateProduct => 'Créer ou mettre à jour un produit';

  @override
  String get marketplaceUiUx => 'Interface marché';

  @override
  String get productSoldAsAuction => 'Produit vendu aux enchères';

  @override
  String get longFormContent => 'Contenu long format';

  @override
  String get draftLongFormContent => 'Brouillon contenu long';

  @override
  String get emojiSets => 'Ensembles d\'émojis';

  @override
  String get curatedPublicationItem => 'Élément de publication organisée';

  @override
  String get curatedPublicationDraft => 'Brouillon de publication organisée';

  @override
  String get releaseArtifactSets => 'Ensembles d\'artefacts de release';

  @override
  String get applicationSpecificData => 'Données spécifiques à l\'application';

  @override
  String get relayDiscovery => 'Découverte de relais';

  @override
  String get appCurationSets => 'Ensembles de curation d\'apps';

  @override
  String get liveEvent => 'Événement en direct';

  @override
  String get userStatus => 'Statut utilisateur';

  @override
  String get slideSet => 'Ensemble de diapositives';

  @override
  String get classifiedListing => 'Petite annonce';

  @override
  String get draftClassifiedListing => 'Brouillon de petite annonce';

  @override
  String get repositoryAnnouncement => 'Annonce de dépôt';

  @override
  String get repositoryStateAnnouncement => 'Annonce d\'état de dépôt';

  @override
  String get wikiArticle => 'Article wiki';

  @override
  String get redirects => 'Redirections';

  @override
  String get draftEvent => 'Brouillon d\'événement';

  @override
  String get linkSet => 'Ensemble de liens';

  @override
  String get feed => 'Flux';

  @override
  String get dateBasedCalendarEvent => 'Événement calendrier par date';

  @override
  String get timeBasedCalendarEvent => 'Événement calendrier par heure';

  @override
  String get calendar => 'Calendrier';

  @override
  String get calendarEventRsvp => 'RSVP événement calendrier';

  @override
  String get handlerRecommendation => 'Recommandation de gestionnaire';

  @override
  String get handlerInformation => 'Information de gestionnaire';

  @override
  String get softwareApplication => 'Application logicielle';

  @override
  String get videoView => 'Vue vidéo';

  @override
  String get communityDefinition => 'Définition de communauté';

  @override
  String get geocacheListing => 'Liste de géocache';

  @override
  String get mintAnnouncement => 'Annonce de mint';

  @override
  String get mintQuote => 'Devis de mint';

  @override
  String get peerToPeerOrder => 'Commande pair-à-pair';

  @override
  String get groupMetadata => 'Métadonnées de groupe';

  @override
  String get groupAdminMetadata => 'Métadonnées admin de groupe';

  @override
  String get groupMemberMetadata => 'Métadonnées membre de groupe';

  @override
  String get groupAdminsList => 'Liste des admins de groupe';

  @override
  String get groupMembersList => 'Liste des membres de groupe';

  @override
  String get groupRoles => 'Rôles de groupe';

  @override
  String get groupPermissions => 'Permissions de groupe';

  @override
  String get groupChatMessage => 'Message de chat de groupe';

  @override
  String get groupChatThread => 'Fil de chat de groupe';

  @override
  String get groupPinned => 'Épinglé du groupe';

  @override
  String get starterPacks => 'Packs de démarrage';

  @override
  String get mediaStarterPacks => 'Packs médias de démarrage';

  @override
  String get webBookmarks => 'Favoris web';

  @override
  String unknownEventKind(int kind) {
    return 'Type d\'événement $kind';
  }

  @override
  String get walletsTitle => 'Portefeuilles';

  @override
  String get recentActivityTitle => 'Activité Récente';

  @override
  String get addCashuWallet => 'Ajouter un Portefeuille Cashu';

  @override
  String get addNwcWallet => 'Ajouter un Portefeuille NWC';

  @override
  String get addLnurlWallet => 'Ajouter un Portefeuille LNURL';

  @override
  String get addCashuTooltip => 'Ajouter un Portefeuille Cashu';

  @override
  String get addNwcTooltip => 'Ajouter un Portefeuille NWC';

  @override
  String get addLnurlTooltip => 'Ajouter un Portefeuille LNURL';

  @override
  String get addCashuWalletTitle => 'Ajouter un Portefeuille Cashu';

  @override
  String get enterMintUrl =>
      'Entrez l\'URL du mint pour ajouter un portefeuille Cashu.';

  @override
  String get mintUrl => 'URL du Mint';

  @override
  String get mintUrlHint => 'https://mint.exemple.com';

  @override
  String get pleaseEnterMintUrl => 'Veuillez entrer une URL du mint';

  @override
  String get cashuWalletAdded => 'Portefeuille Cashu ajouté avec succès !';

  @override
  String get failedToAddMint =>
      'Échec de l\'ajout du mint. Veuillez vérifier l\'URL et réessayer.';

  @override
  String get addNwcWalletTitle => 'Ajouter un Portefeuille NWC';

  @override
  String get faucet => 'Robinet';

  @override
  String get manual => 'Manuel';

  @override
  String get nwcFaucetDescription =>
      'Créez un portefeuille de test avec des sats du robinet NWC.';

  @override
  String get startingBalance => 'Solde de Départ';

  @override
  String get startingBalanceHint => '10000';

  @override
  String get nwcConnectionUri => 'URI de Connexion NWC';

  @override
  String get nwcConnectionUriHint => 'nostr+walletconnect://...';

  @override
  String get nwcWalletAdded => 'Portefeuille NWC ajouté avec succès !';

  @override
  String nwcFaucetWalletAdded(int balance) {
    return 'Portefeuille robinet NWC ajouté avec $balance sats !';
  }

  @override
  String get invalidFaucetResponse => 'Réponse invalide du robinet';

  @override
  String get errorCreatingWallet =>
      'Erreur lors de la création du portefeuille';

  @override
  String get addLnurlWalletTitle => 'Ajouter un Portefeuille LNURL';

  @override
  String get enterLnurlIdentifier =>
      'Entrez votre identifiant LNURL (utilisateur@domaine.com).';

  @override
  String get lnurlIdentifierHint => 'utilisateur@exemple.com';

  @override
  String get pleaseEnterValidIdentifier =>
      'Veuillez entrer un identifiant valide (utilisateur@domaine.com)';

  @override
  String get lnurlWalletAdded => 'Portefeuille LNURL ajouté avec succès !';

  @override
  String get cancel => 'Annuler';

  @override
  String get add => 'Ajouter';

  @override
  String get send => 'Envoyer';

  @override
  String get receive => 'Recevoir';

  @override
  String get setAsDefaultForReceiving => 'Définir par défaut pour la réception';

  @override
  String get setAsDefaultForSending => 'Définir par défaut pour l\'envoi';

  @override
  String get defaultForReceiving => 'Par défaut pour la réception';

  @override
  String get defaultForSending => 'Par défaut pour l\'envoi';

  @override
  String get defaultWalletForReceivingTooltip =>
      'Ce portefeuille est celui par défaut pour recevoir des paiements.';

  @override
  String get defaultWalletForSendingTooltip =>
      'Ce portefeuille est celui par défaut pour envoyer des paiements.';

  @override
  String get sendOptionsTitle => 'Options d\'Envoi';

  @override
  String get sendByToken => 'Envoyer par Token';

  @override
  String get sendByTokenDescription => 'Créer un token Cashu à envoyer';

  @override
  String get sendByLightning => 'Envoyer par Lightning';

  @override
  String get sendByLightningDescription => 'Payer une facture Lightning';

  @override
  String get payInvoiceTitle => 'Payer la Facture';

  @override
  String get sendToWallet => 'Envoyer vers un portefeuille';

  @override
  String get sendToWalletDescription =>
      'Transférer vers un autre portefeuille compatible';

  @override
  String get noCompatibleReceivingWallets =>
      'Aucun portefeuille de réception compatible';

  @override
  String get noCompatibleReceivingWalletsDescription =>
      'Ajoutez ou connectez un autre portefeuille pouvant recevoir un paiement pris en charge par ce portefeuille.';

  @override
  String get destinationWallet => 'Portefeuille de destination';

  @override
  String walletTransferSubmitted(String walletName) {
    return 'Paiement envoyé à $walletName';
  }

  @override
  String get invoice => 'Facture';

  @override
  String get invoiceHint => 'lnbc...';

  @override
  String get pleaseEnterInvoice => 'Veuillez entrer une facture';

  @override
  String get invoicePaid => 'Facture payée !';

  @override
  String paymentFailed(String message) {
    return 'Paiement échoué : $message';
  }

  @override
  String get receiveOptionsTitle => 'Options de Réception';

  @override
  String get receiveByToken => 'Recevoir par Token';

  @override
  String get receiveByTokenDescription => 'Recevoir un token Cashu';

  @override
  String get receiveByLightning => 'Recevoir par Lightning';

  @override
  String get receiveByLightningDescription => 'Créer une facture Lightning';

  @override
  String get receiveByTokenTitle => 'Recevoir par Token';

  @override
  String get token => 'Token';

  @override
  String get tokenHint => 'Collez le token ici...';

  @override
  String get pleaseEnterToken => 'Veuillez entrer un token';

  @override
  String get tokenReceived => 'Token reçu !';

  @override
  String get createInvoiceTitle => 'Créer une Facture';

  @override
  String get amount => 'Montant';

  @override
  String get amountHint => '100';

  @override
  String get pleaseEnterValidAmount => 'Veuillez entrer un montant valide';

  @override
  String get tokenCopiedToClipboard => 'Token copié dans le presse-papiers !';

  @override
  String get invoiceCreatedAndCopied => 'Facture créée et copiée !';

  @override
  String get invoiceTrackingTitle => 'Facture Lightning';

  @override
  String get invoiceCreatedMessage => 'Facture créée et copiée !';

  @override
  String get close => 'Fermer';

  @override
  String get copyAgain => 'Copier à Nouveau';

  @override
  String get copied => 'Copié !';

  @override
  String get paymentReceived => 'Paiement reçu !';

  @override
  String get waitingForPayment => 'En attente du paiement...';

  @override
  String get paid => 'Payé !';

  @override
  String get createToken => 'Créer un Token';

  @override
  String get pay => 'Payer';

  @override
  String get create => 'Créer';

  @override
  String get pendingTransactions => 'En Attente';

  @override
  String get backupSeedWarning =>
      'Sauvegardez votre phrase de récupération cashu';

  @override
  String get backupSeedTitle => 'Sauvegarder la phrase de récupération cashu';

  @override
  String get backupSeedInstructions =>
      'Notez ces mots dans l\'ordre et conservez-les en lieu sûr. C\'est le seul moyen de récupérer vos fonds cashu si vous perdez cet appareil.';

  @override
  String get backupSeedConfirm =>
      'J\'ai noté ma phrase de récupération et l\'ai conservée en lieu sûr';

  @override
  String get backupSeedDone => 'Je l\'ai sauvegardée';

  @override
  String get reclaimPendingFunds => 'Récupérer les fonds en attente';

  @override
  String get reclaimPendingTitle => 'Récupérer les fonds en attente';

  @override
  String get recentTransactions => 'Transactions Récentes';

  @override
  String get noRecentTransactions => 'Aucune transaction récente';

  @override
  String get noWalletsYet => 'Aucun portefeuille encore';

  @override
  String get noWalletsAvailable => 'Aucun portefeuille disponible';

  @override
  String get tapToAddWallet => 'Appuyez sur + pour en ajouter un';

  @override
  String get delete => 'Supprimer';

  @override
  String error(String message) {
    return 'Erreur : $message';
  }

  @override
  String get unknownWalletType => 'Inconnu';

  @override
  String get cashuWallet => 'Cashu';

  @override
  String get nwcWallet => 'NWC';

  @override
  String get lnurlWallet => 'LNURL';

  @override
  String get nwcWalletSubtitle => 'Portefeuille NWC';

  @override
  String get balance => 'Solde';

  @override
  String get sats => 'sats';

  @override
  String get selected => 'SÉLECTIONNÉ';

  @override
  String get receiveOnlyWallet => 'Portefeuille uniquement pour recevoir';

  @override
  String receiveRange(int min, int max) {
    return 'Recevoir : $min - $max sats';
  }

  @override
  String get limitsUnavailable => 'Limites non disponibles';

  @override
  String get tokenCopied => 'Token copié';

  @override
  String get deleteWalletConfirmation => 'Supprimer le Portefeuille?';

  @override
  String get deleteWalletConfirmationMessage =>
      'Êtes-vous sûr de vouloir supprimer ce portefeuille? Cette action ne peut pas être annulée.';

  @override
  String get addWalletTitle => 'Ajouter un Portefeuille';

  @override
  String get addWalletDescription =>
      'Scannez un QR code de portefeuille compatible, collez ses informations ou connectez-vous via une application de portefeuille.';

  @override
  String get scanWalletQrCode => 'Scanner le QR code du portefeuille';

  @override
  String get connectWithWallet => 'Connecter un portefeuille';

  @override
  String get chooseWalletApp => 'Choisir une application de portefeuille';

  @override
  String get oneClickConnect => 'Connexion en 1 clic';

  @override
  String get chooseWallet => 'Choisir un portefeuille';

  @override
  String get albyWalletOption => 'Alby';

  @override
  String get albyCloudOption => 'Alby Cloud';

  @override
  String get coinosWalletOption => 'Coinos';

  @override
  String get manualNwcConnection => 'Connexion NWC manuelle';

  @override
  String walletConnectionFinishIn(String walletName) {
    return 'Terminez la connexion dans $walletName';
  }

  @override
  String walletConnectionConnecting(String walletName) {
    return 'Connexion à $walletName…';
  }

  @override
  String walletConnectionConnected(String walletName) {
    return '$walletName connecté';
  }

  @override
  String walletConnectionFailed(String walletName) {
    return 'Impossible de connecter $walletName';
  }

  @override
  String get retry => 'Réessayer';

  @override
  String get walletUnreachable => 'Portefeuille inaccessible';

  @override
  String get chooseAnotherWallet => 'Choisir un autre portefeuille';

  @override
  String get chooseWalletAppDescription =>
      'Approuvez une connexion NWC dans un portefeuille installé';

  @override
  String get walletInput => 'Adresse ou connexion du portefeuille';

  @override
  String get walletInputHint =>
      'NWC, adresse Lightning/BIP353, offre BOLT12/BIP321 ou URL HTTPS d\'un mint Cashu';

  @override
  String get unsupportedWalletInput =>
      'Cette adresse ou connexion de portefeuille n\'est pas prise en charge.';

  @override
  String get detected => 'Détecté';

  @override
  String get lightningAddressInputType => 'Adresse Lightning ou BIP353';

  @override
  String get manualWalletSetup => 'Configurer manuellement';

  @override
  String get chooseWalletType => 'Choisir le type de portefeuille';

  @override
  String get nwcWalletTypeTitle => 'Nostr Wallet Connect';

  @override
  String get nwcWalletTypeSubtitle =>
      'Connecter un portefeuille distant avec NWC';

  @override
  String get lnurlWalletTypeTitle => 'Adresse Lightning (LNURL)';

  @override
  String get lnurlWalletTypeSubtitle =>
      'Utiliser une adresse Lightning (LNURL) pour la réception uniquement';

  @override
  String get cashuWalletTypeTitle => 'Cashu';

  @override
  String get chooseCashuMint => 'Choisir un mint Cashu';

  @override
  String get cashuMintRatingsNotice =>
      'Les notes de la communauté proviennent d\'avis Nostr signés. Une note élevée ne garantit pas la sécurité d\'un mint.';

  @override
  String get cashuMintDiscoveryFailed =>
      'Impossible de charger les suggestions de mints.';

  @override
  String get noCashuMintSuggestions => 'Aucune suggestion de mint disponible.';

  @override
  String get noRatingsYet => 'Aucune note pour le moment';

  @override
  String cashuMintRating(String rating, int count) {
    return '★ $rating · $count avis';
  }

  @override
  String get enterMintUrlManually => 'Saisir l\'URL du mint manuellement';

  @override
  String get cashuWalletTypeSubtitle =>
      'Utiliser un portefeuille ecash adosse a une mint Cashu';

  @override
  String get cashuOption => 'Cashu';

  @override
  String get nwcOption => 'NWC';

  @override
  String get lnurlOption => 'LNURL';

  @override
  String get connectNwcTitle => 'Connecter NWC';

  @override
  String get chooseNwcMethod => 'Choisir la méthode de connexion';

  @override
  String get albyGoOption => 'Alby Go';

  @override
  String get albyGoQrScanInstructions =>
      'Dans Alby Go, appuyez sur « Envoyer », puis scannez ce code QR.';

  @override
  String get allodOption => 'Allod';

  @override
  String get allodQrScanInstructions =>
      'Dans Allod, appuyez sur « Envoyer », puis scannez ce code QR.';

  @override
  String walletAppInfoLink(String walletName, String site) {
    return 'Nouveau sur $walletName ? Lancez un nœud et obtenez l\'app sur $site';
  }

  @override
  String get manualOption => 'Manuel';

  @override
  String get faucetOption => 'Faucet';

  @override
  String get invalidNwcQrCode => 'Code QR NWC invalide';

  @override
  String get scanNwcQrCodeTitle => 'Scanner le code QR NWC';

  @override
  String get cameraNotAvailable => 'Caméra non disponible';

  @override
  String get scanNwcInstructions =>
      'Scannez le code QR de votre application de portefeuille NWC';

  @override
  String get invalidNwcUri => 'URI NWC invalide';

  @override
  String get paste => 'Coller';

  @override
  String get clearInput => 'Effacer la saisie';

  @override
  String get pasteOrEnter => 'Coller ou saisir';

  @override
  String get fromYourProfile => 'De votre profil';

  @override
  String get orEnterManually => 'Ou saisissez manuellement:';

  @override
  String get renameWallet => 'Renommer';

  @override
  String get pickColor => 'Choisir une couleur';

  @override
  String get deleteWallet => 'Supprimer';

  @override
  String get walletName => 'Nom du portefeuille';

  @override
  String get walletNameHint => 'Saisir le nom du portefeuille';

  @override
  String get save => 'Enregistrer';

  @override
  String get walletRenamed => 'Portefeuille renommé';

  @override
  String budgetUsedOf(int used, int total) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Budget : $usedString / $totalString';
  }

  @override
  String budgetRenewsIn(int days) {
    return 'Renouvelle dans $days jours';
  }

  @override
  String get budgetDaily => 'Quotidien';

  @override
  String get budgetWeekly => 'Hebdomadaire';

  @override
  String get budgetMonthly => 'Mensuel';

  @override
  String get budgetYearly => 'Annuel';

  @override
  String get budgetNever => 'Jamais';

  @override
  String get backup => 'Sauvegarde';

  @override
  String get restore => 'Restaurer';

  @override
  String get cashuBackupTitle => 'Sauvegarde Cashu';

  @override
  String get cashuBackupWarning =>
      'Cette sauvegarde contient vos preuves ecash, qui permettent à leur détenteur de dépenser les fonds. Gardez-la privée et conservez-la en lieu sûr. Votre phrase de récupération est sauvegardée séparément.';

  @override
  String get generatingBackup => 'Création de la sauvegarde...';

  @override
  String get copyBackup => 'Copier la sauvegarde';

  @override
  String get backupCopiedToClipboard =>
      'Sauvegarde copiée dans le presse-papiers';

  @override
  String get cashuRestoreTitle => 'Restaurer une sauvegarde Cashu';

  @override
  String get backupJson => 'Sauvegarde JSON';

  @override
  String get backupJsonHint => 'Collez votre sauvegarde JSON ici';

  @override
  String get pleaseEnterBackup => 'Veuillez saisir une sauvegarde';

  @override
  String get restoringBackup => 'Restauration de la sauvegarde...';

  @override
  String appUpdateVersionAvailable(String version) {
    return 'Version $version disponible';
  }

  @override
  String get appUpdateLater => 'Plus tard';

  @override
  String get appUpdateView => 'Voir la mise à jour';

  @override
  String get appUpdateChecking => 'Recherche de mises à jour…';

  @override
  String get appUpdateCheckFailed => 'Échec de la recherche de mises à jour';

  @override
  String appUpdateInstalled(String version) {
    return 'Version installée : $version';
  }

  @override
  String get appUpdatesTitle => 'Mises à jour de l’application';

  @override
  String get appUpdateNone => 'Aucune mise à jour disponible';

  @override
  String appUpdateTitle(String currentVersion, String availableVersion) {
    return 'Mise à jour $currentVersion → $availableVersion';
  }

  @override
  String appUpdateSizeMb(String size) {
    return '$size Mo';
  }

  @override
  String get appUpdateAllowInstalls =>
      'Autorisez les installations depuis cette application, puis touchez de nouveau Mettre à jour.';

  @override
  String get appUpdateCompleteInstallation =>
      'Terminez l’installation dans le programme d’installation Android.';

  @override
  String get appUpdateFailed => 'Échec de la mise à jour';

  @override
  String get appUpdateCancel => 'Annuler';

  @override
  String get appUpdateAction => 'Mettre à jour';

  @override
  String get appUpdateDownload => 'Télécharger';

  @override
  String get appUpdateUpToDate => 'Vous êtes à jour';

  @override
  String get appUpdateAheadOfPublished => 'Plus récente que la version publiée';

  @override
  String appUpdateAheadOfPublishedMessage(
    String installedVersion,
    String publishedVersion,
  ) {
    return 'La version installée $installedVersion est plus récente que la dernière version publiée $publishedVersion. Les détails apparaîtront lorsque cette version sera publiée.';
  }

  @override
  String get appUpdateCheckFailedMessage =>
      'Impossible de rechercher les mises à jour.';

  @override
  String appUpdateLatest(String version) {
    return 'La version $version est la plus récente disponible.';
  }

  @override
  String get appUpdateClose => 'Fermer';

  @override
  String get appUpdateCheckAgain => 'Vérifier à nouveau';

  @override
  String appUpdateInstalledVersion(String version) {
    return 'Version installée $version';
  }

  @override
  String appUpdateInstalledAndAvailable(
    String installedVersion,
    String availableVersion,
  ) {
    return 'Version installée $installedVersion. Mise à jour $availableVersion disponible.';
  }

  @override
  String get appUpdateChangelog => 'Journal des modifications';

  @override
  String get appUpdateReleaseHistory => 'Historique des versions';

  @override
  String get appUpdateInstalledBadge => 'Installée';

  @override
  String get appUpdateAvailableBadge => 'Mise à jour disponible';

  @override
  String get appUpdateLatestBadge => 'Dernière';

  @override
  String get appUpdateNoReleases => 'Aucune version n’a encore été publiée.';

  @override
  String get appUpdateAcrossAllReleases => 'Toutes versions confondues';

  @override
  String get appUpdateReleaseDetails => 'Détails de la version';

  @override
  String get appUpdateWhatsNew => 'Nouveautés';

  @override
  String appUpdatePublishedOn(String date) {
    return 'Publié le $date';
  }

  @override
  String appUpdateChannel(String channel) {
    return 'Canal : $channel';
  }

  @override
  String appUpdateArchitecture(String architecture) {
    return 'Architecture : $architecture';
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
  String get appUpdateNoReleaseNotes => 'Aucune note de version publiée.';

  @override
  String get appUpdatePublisher => 'Éditeur';

  @override
  String get appUpdatePublisherSignatureVerified =>
      'Signature de l’événement Nostr vérifiée';

  @override
  String get appUpdateCertificateDeclared =>
      'Certificat de signature Android déclaré par l’éditeur';

  @override
  String appUpdateSource(String host) {
    return 'Source du téléchargement : $host';
  }

  @override
  String get appUpdateCommunity => 'Communauté';

  @override
  String appUpdateZapSummary(int count, int sats) {
    return '$count zaps · $sats sats';
  }

  @override
  String get appUpdateSatsBy => 'sats par';

  @override
  String appUpdateReactionCount(int count) {
    return '$count réactions';
  }

  @override
  String appUpdateCommentCount(int count) {
    return '$count commentaires';
  }

  @override
  String get appUpdateSocialLoadFailed =>
      'Impossible de charger l’activité de la communauté.';

  @override
  String get appUpdateComments => 'Commentaires';

  @override
  String get appUpdateNoComments => 'Aucun commentaire pour le moment.';

  @override
  String get appUpdateCommentHint => 'Partagez votre avis sur cette version';

  @override
  String get appUpdatePostComment => 'Publier le commentaire';

  @override
  String get appUpdateSignInToComment =>
      'Connectez-vous avec un compte Nostr pour commenter.';

  @override
  String get appUpdateTechnicalDetails => 'Détails techniques';

  @override
  String get appUpdateViewStatus => 'Voir l’état des mises à jour';

  @override
  String restoreSuccess(int count) {
    return 'Preuves restaurées depuis la sauvegarde : $count';
  }

  @override
  String get bolt12Wallet => 'Portefeuille BOLT12';

  @override
  String get bolt12WalletSubtitle => 'Offre Lightning réutilisable';

  @override
  String get bolt12PrivateOfferSubtitle => 'Offre privée réutilisable';

  @override
  String get anyAmount => 'Montant libre';

  @override
  String get blindedRoute => 'Route masquée';

  @override
  String fromAmountSats(String amount) {
    return 'À partir de $amount sats';
  }

  @override
  String fromAmountMsats(String amount) {
    return 'À partir de $amount msats';
  }

  @override
  String fromCurrencyAmount(String amount, String currency) {
    return 'À partir de $amount $currency';
  }

  @override
  String bolt12Expires(String date) {
    return 'Expire le $date';
  }

  @override
  String get bolt12WalletTypeTitle => 'Offre BOLT12';

  @override
  String get bip353WalletTypeTitle => 'BIP353';

  @override
  String get lnurlProtocol => 'LNURL';

  @override
  String get bolt12WalletTypeSubtitle =>
      'Portefeuille de réception avec offre réutilisable';

  @override
  String get addBolt12WalletTitle => 'Ajouter un portefeuille BOLT12';

  @override
  String get enterBolt12Input =>
      'Saisissez ou scannez une offre lno, un URI bitcoin:?lno=… ou une adresse BIP353.';

  @override
  String get bolt12Input => 'Cible de paiement BOLT12';

  @override
  String get bolt12InputHint =>
      'lno1…, bitcoin:?lno=… ou utilisateur@domaine.com';

  @override
  String get walletNameOptional => 'Nom du portefeuille (facultatif)';

  @override
  String get scanBolt12QrCodeTitle => 'Scanner le QR code BOLT12';

  @override
  String get invalidBolt12QrCode =>
      'Le code QR ne contient pas de destination de paiement BOLT12, BIP321 ou BIP353.';

  @override
  String get pleaseEnterBolt12Input =>
      'Saisissez une offre BOLT12 ou une adresse BIP353.';

  @override
  String get bolt12WalletAdded => 'Portefeuille BOLT12 ajouté !';

  @override
  String get bolt12OfferTitle => 'Recevoir avec BOLT12';

  @override
  String get bolt12OfferInstructions =>
      'Partagez cette offre réutilisable pour recevoir un paiement Lightning.';

  @override
  String get confirm => 'Confirmer';

  @override
  String get reviewWallet => 'Vérifier le portefeuille';

  @override
  String get confirmWalletTitle => 'Confirmer le portefeuille';

  @override
  String get confirmWalletDescription =>
      'Vérifiez ces informations avant d\'ajouter ce portefeuille.';

  @override
  String get walletDetailType => 'Type de portefeuille';

  @override
  String get walletDetailAddress => 'Adresse';

  @override
  String get walletDetailDomain => 'Domaine';

  @override
  String get walletDetailUrl => 'URL';

  @override
  String get walletDetailPublicKey => 'Clé publique';

  @override
  String get walletDetailRelay => 'Relais';

  @override
  String get walletDetailRelays => 'Relais';

  @override
  String get walletDetailSecret => 'Secret de connexion';

  @override
  String get walletSecretHidden =>
      'Présent et masqué pour des raisons de sécurité';

  @override
  String get walletDetailDescription => 'Description';

  @override
  String get walletDetailDetails => 'Détails';

  @override
  String get walletDetailIssuer => 'Émetteur';

  @override
  String get walletDetailAmount => 'Montant';

  @override
  String get walletDetailCurrency => 'Devise';

  @override
  String get walletDetailExpiry => 'Expiration';

  @override
  String get walletDetailNodeId => 'ID du nœud';

  @override
  String get walletDetailOffer => 'Offre BOLT12';

  @override
  String get walletDetailVersion => 'Version';

  @override
  String get walletDetailUnits => 'Unités prises en charge';

  @override
  String get walletDetailContact => 'Contact';

  @override
  String get walletDetailTerms => 'Conditions d\'utilisation';

  @override
  String get walletDetailMessage => 'Message';

  @override
  String get walletDetailCommunityRating => 'Note de la communauté';

  @override
  String get walletDetailCommunityReviews => 'Avis récents de la communauté';

  @override
  String get refreshBalance => 'Actualiser le solde';

  @override
  String get balanceRefreshed => 'Solde actualisé';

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
  String get cashuQuoteRecoveryTitle => 'Récupérer un devis de mint';

  @override
  String get recoverQuote => 'Récupérer le devis';

  @override
  String get enterQuoteId =>
      'Saisissez l\'identifiant du devis de mint à récupérer. La clé de verrouillage est dérivée de votre phrase de récupération.';

  @override
  String get quoteId => 'Identifiant du devis';

  @override
  String get quoteIdHint => 'Collez l\'identifiant du devis ici';

  @override
  String get pleaseEnterQuoteId => 'Veuillez saisir un identifiant de devis';

  @override
  String get cashuQuoteRecoveryStageFetchingQuote =>
      'Récupération du devis auprès du mint…';

  @override
  String get cashuQuoteRecoveryStageRecoveringKey =>
      'Récupération de la clé de verrouillage depuis votre graine…';

  @override
  String get cashuQuoteRecoveryStageCompletingMint => 'Finalisation du mint…';

  @override
  String cashuQuoteRecoveryKeyRecovered(int counter) {
    return 'Clé de verrouillage récupérée (compteur de dérivation $counter)';
  }

  @override
  String get cashuQuoteRecoveryCompleted =>
      'Devis récupéré et fonds ajoutés à votre solde';

  @override
  String get quoteRecoveryFailed => 'Échec de la récupération du devis';

  @override
  String get restoreFundsFromMint => 'Restaurer les fonds depuis le mint';

  @override
  String get cashuRestoreFundsTitle => 'Restaurer les fonds depuis le mint';

  @override
  String get cashuRestoreDescription =>
      'Recherche les preuves dérivées de votre graine auprès du mint et les restaure dans ce portefeuille.';

  @override
  String get startRestore => 'Lancer la restauration';

  @override
  String get cashuRestoreStageFetchingKeysets =>
      'Récupération des jeux de clés du mint…';

  @override
  String get cashuRestoreStageScanning =>
      'Scan du mint à la recherche de vos fonds…';

  @override
  String cashuRestoreScanProgress(int keysets, int proofs) {
    return '$keysets jeu(x) de clés scanné(s) · $proofs preuve(s) trouvée(s)';
  }

  @override
  String get cashuRestoreStageCompleted => 'Restauration terminée';

  @override
  String get cashuRestoreAlsoRestoresQuotes =>
      'Récupère également les devis de mint en attente';

  @override
  String restoredFromMint(int count) {
    return '$count preuve(s) restaurée(s) depuis le mint';
  }

  @override
  String get restoreFailed => 'Échec de la restauration';

  @override
  String get restoreFromBackup => 'Restaurer depuis une sauvegarde';

  @override
  String get cashuRestoreMenuTitle => 'Restaurer et sauvegarder';

  @override
  String get cashuSeedPhraseOption => 'Définir la phrase de récupération';

  @override
  String get cashuSeedPhraseTitle => 'Phrase de récupération Cashu';

  @override
  String get cashuSeedPhraseWarning =>
      'Cette phrase de récupération est partagée par TOUS les portefeuilles Cashu. C\'est le seul moyen de récupérer vos fonds après la perte de cet appareil. La modifier remplace la graine utilisée pour dériver les clés de chaque portefeuille Cashu ; les fonds reçus avec la graine précédente ne pourront donc plus être retrouvés automatiquement.';

  @override
  String get cashuSeedPhraseInstructions =>
      'Saisissez la phrase de récupération que vous souhaitez utiliser (12, 15, 18, 21 ou 24 mots). Ne modifiez la graine que lorsque vous restaurez des portefeuilles à partir d\'une phrase déjà sauvegardée.';

  @override
  String get cashuSeedPhraseLabel => 'Phrase de récupération';

  @override
  String get cashuSeedPhraseHint => 'Collez votre phrase de récupération ici';

  @override
  String get cashuSeedPhraseConfirmChange =>
      'Je comprends que cela change la graine pour tous les portefeuilles Cashu';

  @override
  String get cashuSeedPhraseInvalid =>
      'Cela ne ressemble pas à une phrase de récupération valide. Vérifiez que tous les mots sont correctement orthographiés et dans le bon ordre.';

  @override
  String get cashuSeedPhraseUpdated =>
      'Phrase de récupération mise à jour. Elle s\'applique désormais à tous les portefeuilles Cashu. Sauvegardez la nouvelle phrase.';

  @override
  String get cashuSeedPhraseUpdateFailed =>
      'Impossible de mettre à jour la phrase de récupération';
}
