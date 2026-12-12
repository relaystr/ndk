// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get lnbitsWalletOption => 'LNbits';

  @override
  String get lnbitsConnectionInstructions =>
      'In LNbits, choose the wallet you want to connect, open it, click API docs, and copy the Admin Key. Paste it below:';

  @override
  String get lnbitsAdminKey => 'LNbits Admin Key';

  @override
  String get lnbitsKeyType => 'LNbits key type';

  @override
  String get lnbitsInvoiceReadKey => 'LNbits invoice/read key';

  @override
  String get lnbitsReadOnlyDescription =>
      'Receive-only wallet: view balance and history, and create invoices. Sending payments is disabled.';

  @override
  String get lnbitsUrl => 'LNbits URL';

  @override
  String get lnbitsCredentialsRequired =>
      'Enter both the LNbits Admin Key and URL.';

  @override
  String get lnbitsWalletAdded => 'LNbits wallet added successfully';

  @override
  String get walletDetailWalletId => 'Wallet ID';

  @override
  String get saveBackupToFile => 'Save backup to file';

  @override
  String get backupSavedToFile => 'Backup saved to file';

  @override
  String get restoreFromFile => 'Restore from file';

  @override
  String get backupFileReadFailed => 'Could not read the selected backup file.';

  @override
  String get fetchingWalletConnectionInfo => 'Fetching wallet connection info…';

  @override
  String get createAccount => 'Create your account';

  @override
  String get newHere => 'Are you new here?';

  @override
  String get nostrAddress => 'Nostr Address';

  @override
  String get publicKey => 'Public Key';

  @override
  String get privateKey => 'Private Key (insecure)';

  @override
  String get browserExtension => 'Browser extension';

  @override
  String get connect => 'Connect';

  @override
  String get install => 'Install';

  @override
  String get logout => 'Logout';

  @override
  String get nostrAddressHint => 'name@example.com';

  @override
  String get invalidAddress => 'Invalid Address';

  @override
  String get unableToConnect => 'Unable to connect';

  @override
  String get publicKeyHint => 'npub1...';

  @override
  String get privateKeyHint => 'nsec1...';

  @override
  String get newToNostr => 'New to Nostr?';

  @override
  String get getStarted => 'Get Started';

  @override
  String get bunker => 'Bunker';

  @override
  String get bunkerAuthentication => 'Bunker Authentication';

  @override
  String tapToOpen(String url) {
    return 'Tap to open: $url';
  }

  @override
  String get showNostrConnectQrcode => 'Show nostr connect qrcode';

  @override
  String get loginWithSignerApp => 'Login with signer app';

  @override
  String get nostrConnectUrl => 'Nostr connect URL';

  @override
  String get copy => 'Copy';

  @override
  String get addAccount => 'Add account';

  @override
  String get readOnly => 'Read-only';

  @override
  String get nsec => 'Nsec';

  @override
  String get extension => 'Extension';

  @override
  String get userMetadata => 'User Metadata';

  @override
  String get shortTextNote => 'Short Text Note';

  @override
  String get recommendRelay => 'Recommend Relay';

  @override
  String get follows => 'Follows';

  @override
  String get encryptedDirectMessages => 'Encrypted Direct Messages';

  @override
  String get eventDeletionRequest => 'Event Deletion Request';

  @override
  String get repost => 'Repost';

  @override
  String get reaction => 'Reaction';

  @override
  String get badgeAward => 'Badge Award';

  @override
  String get chatMessage => 'Chat Message';

  @override
  String get groupChatThreadedReply => 'Group Chat Threaded Reply';

  @override
  String get thread => 'Thread';

  @override
  String get groupThreadReply => 'Group Thread Reply';

  @override
  String get seal => 'Seal';

  @override
  String get directMessage => 'Direct Message';

  @override
  String get fileMessage => 'File Message';

  @override
  String get genericRepost => 'Generic Repost';

  @override
  String get reactionToWebsite => 'Reaction to a website';

  @override
  String get picture => 'Picture';

  @override
  String get videoEvent => 'Video Event';

  @override
  String get shortFormPortraitVideoEvent => 'Short-form Portrait Video Event';

  @override
  String get internalReference => 'Internal reference';

  @override
  String get externalReference => 'External reference';

  @override
  String get hardcopyReference => 'Hardcopy reference';

  @override
  String get promptReference => 'Prompt reference';

  @override
  String get channelCreation => 'Channel Creation';

  @override
  String get channelMetadata => 'Channel Metadata';

  @override
  String get channelMessage => 'Channel Message';

  @override
  String get channelHideMessage => 'Channel Hide Message';

  @override
  String get channelMuteUser => 'Channel Mute User';

  @override
  String get requestToVanish => 'Request to Vanish';

  @override
  String get chessPgn => 'Chess (PGN)';

  @override
  String get mlsKeyPackage => 'MLS KeyPackage';

  @override
  String get mlsWelcome => 'MLS Welcome';

  @override
  String get mlsGroupEvent => 'MLS Group Event';

  @override
  String get mergeRequests => 'Merge Requests';

  @override
  String get pollResponse => 'Poll Response';

  @override
  String get marketplaceBid => 'Marketplace Bid';

  @override
  String get marketplaceBidConfirmation => 'Marketplace Bid Confirmation';

  @override
  String get openTimestamps => 'OpenTimestamps';

  @override
  String get giftWrap => 'Gift Wrap';

  @override
  String get fileMetadata => 'File Metadata';

  @override
  String get poll => 'Poll';

  @override
  String get comment => 'Comment';

  @override
  String get voiceMessage => 'Voice Message';

  @override
  String get voiceMessageComment => 'Voice Message Comment';

  @override
  String get liveChatMessage => 'Live Chat Message';

  @override
  String get codeSnippet => 'Code Snippet';

  @override
  String get gitPatch => 'Git Patch';

  @override
  String get gitPullRequest => 'Git Pull Request';

  @override
  String get gitStatusUpdate => 'Git Status Update';

  @override
  String get gitIssue => 'Git Issue';

  @override
  String get gitIssueUpdate => 'Git Issue Update';

  @override
  String get status => 'Status';

  @override
  String get statusUpdate => 'Status Update';

  @override
  String get statusDelete => 'Status Delete';

  @override
  String get statusReply => 'Status Reply';

  @override
  String get problemTracker => 'Problem Tracker';

  @override
  String get reporting => 'Reporting';

  @override
  String get label => 'Label';

  @override
  String get relayReviews => 'Relay reviews';

  @override
  String get aiEmbeddings => 'AI Embeddings / Vector lists';

  @override
  String get torrent => 'Torrent';

  @override
  String get torrentComment => 'Torrent Comment';

  @override
  String get coinjoinPool => 'Coinjoin Pool';

  @override
  String get communityPostApproval => 'Community Post Approval';

  @override
  String get jobRequest => 'Job Request';

  @override
  String get jobResult => 'Job Result';

  @override
  String get jobFeedback => 'Job Feedback';

  @override
  String get cashuWalletToken => 'Cashu Wallet Token';

  @override
  String get cashuWalletProofs => 'Cashu Wallet Proofs';

  @override
  String get cashuWalletHistory => 'Cashu Wallet History';

  @override
  String get geocacheCreate => 'Geocache Create';

  @override
  String get geocacheUpdate => 'Geocache Update';

  @override
  String get groupControlEvent => 'Group Control Event';

  @override
  String get zapGoal => 'Zap Goal';

  @override
  String get nutzap => 'Nutzap';

  @override
  String get tidalLogin => 'Tidal login';

  @override
  String get zapRequest => 'Zap Request';

  @override
  String get zap => 'Zap';

  @override
  String get highlights => 'Highlights';

  @override
  String get muteList => 'Mute List';

  @override
  String get pinList => 'Pin List';

  @override
  String get relayListMetadata => 'Relay List Metadata';

  @override
  String get bookmarkList => 'Bookmark List';

  @override
  String get communitiesList => 'Communities List';

  @override
  String get publicChatsList => 'Public Chats List';

  @override
  String get blockedRelaysList => 'Blocked Relays List';

  @override
  String get searchRelaysList => 'Search Relays List';

  @override
  String get userGroups => 'User Groups';

  @override
  String get favoritesList => 'Favorites List';

  @override
  String get privateEventsList => 'Private Events List';

  @override
  String get interestsList => 'Interests List';

  @override
  String get mediaFollowsList => 'Media Follows List';

  @override
  String get peopleFollowsList => 'People Follows List';

  @override
  String get userEmojiList => 'User Emoji List';

  @override
  String get dmRelayList => 'DM Relay List';

  @override
  String get keyPackageRelayList => 'KeyPackage Relay List';

  @override
  String get userServerList => 'User Server List';

  @override
  String get fileStorageServerList => 'File Storage Server List';

  @override
  String get relayMonitorAnnouncement => 'Relay Monitor Announcement';

  @override
  String get roomPresence => 'Room Presence';

  @override
  String get proxyAnnouncement => 'Proxy Announcement';

  @override
  String get transportMethodAnnouncement => 'Transport Method Announcement';

  @override
  String get walletInfo => 'Wallet Info';

  @override
  String get cashuWalletEvent => 'Cashu Wallet Event';

  @override
  String get lightningPubRpc => 'Lightning Pub RPC';

  @override
  String get clientAuthentication => 'Client Authentication';

  @override
  String get walletRequest => 'Wallet Request';

  @override
  String get walletResponse => 'Wallet Response';

  @override
  String get nostrConnectEvent => 'Nostr Connect';

  @override
  String get blobsStoredOnMediaservers => 'Blobs stored on mediaservers';

  @override
  String get httpAuth => 'HTTP Auth';

  @override
  String get categorizedPeopleList => 'Categorized People List';

  @override
  String get categorizedBookmarkList => 'Categorized Bookmark List';

  @override
  String get categorizedRelayList => 'Categorized Relay List';

  @override
  String get bookmarkSets => 'Bookmark Sets';

  @override
  String get curationSets => 'Curation Sets';

  @override
  String get videoSets => 'Video Sets';

  @override
  String get kindMuteSets => 'Kind Mute Sets';

  @override
  String get profileBadges => 'Profile Badges';

  @override
  String get badgeDefinition => 'Badge Definition';

  @override
  String get interestSets => 'Interest Sets';

  @override
  String get createOrUpdateStall => 'Create or Update Stall';

  @override
  String get createOrUpdateProduct => 'Create or Update Product';

  @override
  String get marketplaceUiUx => 'Marketplace UI/UX';

  @override
  String get productSoldAsAuction => 'Product Sold as Auction';

  @override
  String get longFormContent => 'Long-form Content';

  @override
  String get draftLongFormContent => 'Draft Long-form Content';

  @override
  String get emojiSets => 'Emoji Sets';

  @override
  String get curatedPublicationItem => 'Curated Publication Item';

  @override
  String get curatedPublicationDraft => 'Curated Publication Draft';

  @override
  String get releaseArtifactSets => 'Release Artifact Sets';

  @override
  String get applicationSpecificData => 'Application-specific Data';

  @override
  String get relayDiscovery => 'Relay Discovery';

  @override
  String get appCurationSets => 'App Curation Sets';

  @override
  String get liveEvent => 'Live Event';

  @override
  String get userStatus => 'User Status';

  @override
  String get slideSet => 'Slide Set';

  @override
  String get classifiedListing => 'Classified Listing';

  @override
  String get draftClassifiedListing => 'Draft Classified Listing';

  @override
  String get repositoryAnnouncement => 'Repository Announcement';

  @override
  String get repositoryStateAnnouncement => 'Repository State Announcement';

  @override
  String get wikiArticle => 'Wiki Article';

  @override
  String get redirects => 'Redirects';

  @override
  String get draftEvent => 'Draft Event';

  @override
  String get linkSet => 'Link Set';

  @override
  String get feed => 'Feed';

  @override
  String get dateBasedCalendarEvent => 'Date-Based Calendar Event';

  @override
  String get timeBasedCalendarEvent => 'Time-Based Calendar Event';

  @override
  String get calendar => 'Calendar';

  @override
  String get calendarEventRsvp => 'Calendar Event RSVP';

  @override
  String get handlerRecommendation => 'Handler Recommendation';

  @override
  String get handlerInformation => 'Handler Information';

  @override
  String get softwareApplication => 'Software Application';

  @override
  String get videoView => 'Video View';

  @override
  String get communityDefinition => 'Community Definition';

  @override
  String get geocacheListing => 'Geocache Listing';

  @override
  String get mintAnnouncement => 'Mint Announcement';

  @override
  String get mintQuote => 'Mint Quote';

  @override
  String get peerToPeerOrder => 'Peer-to-peer Order';

  @override
  String get groupMetadata => 'Group Metadata';

  @override
  String get groupAdminMetadata => 'Group Admin Metadata';

  @override
  String get groupMemberMetadata => 'Group Member Metadata';

  @override
  String get groupAdminsList => 'Group Admins List';

  @override
  String get groupMembersList => 'Group Members List';

  @override
  String get groupRoles => 'Group Roles';

  @override
  String get groupPermissions => 'Group Permissions';

  @override
  String get groupChatMessage => 'Group Chat Message';

  @override
  String get groupChatThread => 'Group Chat Thread';

  @override
  String get groupPinned => 'Group Pinned';

  @override
  String get starterPacks => 'Starter Packs';

  @override
  String get mediaStarterPacks => 'Media Starter Packs';

  @override
  String get webBookmarks => 'Web Bookmarks';

  @override
  String unknownEventKind(int kind) {
    return 'Event Kind $kind';
  }

  @override
  String get walletsTitle => 'Wallets';

  @override
  String get recentActivityTitle => 'Recent Activity';

  @override
  String get addCashuWallet => 'Add Cashu Wallet';

  @override
  String get addNwcWallet => 'Add NWC Wallet';

  @override
  String get addLnurlWallet => 'Add LNURL Wallet';

  @override
  String get addCashuTooltip => 'Add Cashu Wallet';

  @override
  String get addNwcTooltip => 'Add NWC Wallet';

  @override
  String get addLnurlTooltip => 'Add LNURL Wallet';

  @override
  String get addCashuWalletTitle => 'Add Cashu Wallet';

  @override
  String get enterMintUrl => 'Enter the mint URL to add a Cashu wallet.';

  @override
  String get mintUrl => 'Mint URL';

  @override
  String get mintUrlHint => 'https://mint.example.com';

  @override
  String get pleaseEnterMintUrl => 'Please enter a mint URL';

  @override
  String get cashuWalletAdded => 'Cashu wallet added successfully!';

  @override
  String get failedToAddMint =>
      'Failed to add mint. Please check the URL and try again.';

  @override
  String get addNwcWalletTitle => 'Add NWC Wallet';

  @override
  String get faucet => 'Faucet';

  @override
  String get manual => 'Manual';

  @override
  String get nwcFaucetDescription =>
      'Create a test wallet with sats from the NWC faucet.';

  @override
  String get startingBalance => 'Starting Balance';

  @override
  String get startingBalanceHint => '10000';

  @override
  String get nwcConnectionUri => 'NWC Connection URI';

  @override
  String get nwcConnectionUriHint => 'nostr+walletconnect://...';

  @override
  String get nwcWalletAdded => 'NWC wallet added successfully!';

  @override
  String nwcFaucetWalletAdded(int balance) {
    return 'NWC faucet wallet added with $balance sats!';
  }

  @override
  String get invalidFaucetResponse => 'Invalid response from faucet';

  @override
  String get errorCreatingWallet => 'Error creating wallet';

  @override
  String get addLnurlWalletTitle => 'Add LNURL Wallet';

  @override
  String get enterLnurlIdentifier =>
      'Enter your LNURL identifier (user@domain.com).';

  @override
  String get lnurlIdentifierHint => 'user@example.com';

  @override
  String get pleaseEnterValidIdentifier =>
      'Please enter a valid identifier (user@domain.com)';

  @override
  String get lnurlWalletAdded => 'LNURL wallet added successfully!';

  @override
  String get cancel => 'Cancel';

  @override
  String get add => 'Add';

  @override
  String get send => 'Send';

  @override
  String get receive => 'Receive';

  @override
  String get setAsDefaultForReceiving => 'Set as default for receiving';

  @override
  String get setAsDefaultForSending => 'Set as default for sending';

  @override
  String get defaultForReceiving => 'Default for receiving';

  @override
  String get defaultForSending => 'Default for sending';

  @override
  String get defaultWalletForReceivingTooltip =>
      'This wallet is the default one for receiving payments.';

  @override
  String get defaultWalletForSendingTooltip =>
      'This wallet is the default one for sending payments.';

  @override
  String get sendOptionsTitle => 'Send Options';

  @override
  String get sendByToken => 'Send by Token';

  @override
  String get sendByTokenDescription => 'Create a Cashu token to send';

  @override
  String get sendByLightning => 'Send by Lightning';

  @override
  String get sendByLightningDescription => 'Pay a Lightning invoice';

  @override
  String get payInvoiceTitle => 'Pay Invoice';

  @override
  String get sendToWallet => 'Send to Wallet';

  @override
  String get sendToWalletDescription => 'Transfer to another compatible wallet';

  @override
  String get noCompatibleReceivingWallets => 'No compatible receiving wallets';

  @override
  String get noCompatibleReceivingWalletsDescription =>
      'Add or connect another wallet that can receive a payment supported by this wallet.';

  @override
  String get destinationWallet => 'Destination wallet';

  @override
  String walletTransferSubmitted(String walletName) {
    return 'Payment sent to $walletName';
  }

  @override
  String get invoice => 'Invoice';

  @override
  String get invoiceHint => 'lnbc...';

  @override
  String get pleaseEnterInvoice => 'Please enter an invoice';

  @override
  String get invoicePaid => 'Invoice paid!';

  @override
  String paymentFailed(String message) {
    return 'Payment failed: $message';
  }

  @override
  String get receiveOptionsTitle => 'Receive Options';

  @override
  String get receiveByToken => 'Receive by Token';

  @override
  String get receiveByTokenDescription => 'Receive a Cashu token';

  @override
  String get receiveByLightning => 'Receive by Lightning';

  @override
  String get receiveByLightningDescription => 'Create a Lightning invoice';

  @override
  String get receiveByTokenTitle => 'Receive by Token';

  @override
  String get token => 'Token';

  @override
  String get tokenHint => 'Paste token here...';

  @override
  String get pleaseEnterToken => 'Please enter a token';

  @override
  String get tokenReceived => 'Token received!';

  @override
  String get createInvoiceTitle => 'Create Invoice';

  @override
  String get amount => 'Amount';

  @override
  String get amountHint => '100';

  @override
  String get pleaseEnterValidAmount => 'Please enter a valid amount';

  @override
  String get tokenCopiedToClipboard => 'Token copied to clipboard!';

  @override
  String get invoiceCreatedAndCopied => 'Invoice created and copied!';

  @override
  String get invoiceTrackingTitle => 'Lightning Invoice';

  @override
  String get invoiceCreatedMessage => 'Invoice created and copied!';

  @override
  String get close => 'Close';

  @override
  String get copyAgain => 'Copy Again';

  @override
  String get copied => 'Copied!';

  @override
  String get paymentReceived => 'Payment received!';

  @override
  String get waitingForPayment => 'Waiting for payment...';

  @override
  String get paid => 'Paid!';

  @override
  String get createToken => 'Create Token';

  @override
  String get pay => 'Pay';

  @override
  String get create => 'Create';

  @override
  String get pendingTransactions => 'Pending';

  @override
  String get backupSeedWarning => 'Back up your cashu recovery phrase';

  @override
  String get backupSeedTitle => 'Back up cashu recovery phrase';

  @override
  String get backupSeedInstructions =>
      'Write down these words in order and store them somewhere safe. They are the only way to recover your cashu funds if you lose this device.';

  @override
  String get backupSeedConfirm =>
      'I have written down my recovery phrase and stored it safely';

  @override
  String get backupSeedDone => 'I\'ve backed it up';

  @override
  String get reclaimPendingFunds => 'Reclaim pending funds';

  @override
  String get reclaimPendingTitle => 'Reclaim Pending Funds';

  @override
  String get recentTransactions => 'Recent Transactions';

  @override
  String get noRecentTransactions => 'No recent transactions';

  @override
  String get noWalletsYet => 'No wallets yet';

  @override
  String get noWalletsAvailable => 'No wallets available';

  @override
  String get tapToAddWallet => 'Tap + to add one';

  @override
  String get delete => 'Delete';

  @override
  String error(String message) {
    return 'Error: $message';
  }

  @override
  String get unknownWalletType => 'Unknown';

  @override
  String get cashuWallet => 'Cashu';

  @override
  String get nwcWallet => 'NWC';

  @override
  String get lnurlWallet => 'LNURL';

  @override
  String get nwcWalletSubtitle => 'NWC Wallet';

  @override
  String get balance => 'Balance';

  @override
  String get sats => 'sats';

  @override
  String get selected => 'SELECTED';

  @override
  String get receiveOnlyWallet => 'Receive-only wallet';

  @override
  String receiveRange(int min, int max) {
    return 'Receive: $min - $max sats';
  }

  @override
  String get limitsUnavailable => 'Limits unavailable';

  @override
  String get tokenCopied => 'Token copied';

  @override
  String get deleteWalletConfirmation => 'Delete Wallet?';

  @override
  String get deleteWalletConfirmationMessage =>
      'Are you sure you want to delete this wallet? This action cannot be undone.';

  @override
  String get addWalletTitle => 'Add Wallet';

  @override
  String get addWalletDescription =>
      'Scan any supported wallet QR code, paste its details, or connect through a wallet app.';

  @override
  String get scanWalletQrCode => 'Scan wallet QR code';

  @override
  String get connectWithWallet => 'Connect with a wallet';

  @override
  String get chooseWalletApp => 'Choose wallet app';

  @override
  String get oneClickConnect => '1-click connect';

  @override
  String get chooseWallet => 'Choose wallet';

  @override
  String get albyWalletOption => 'Alby';

  @override
  String get albyCloudOption => 'Alby Cloud';

  @override
  String get coinosWalletOption => 'Coinos';

  @override
  String get manualNwcConnection => 'Manual NWC connection';

  @override
  String walletConnectionFinishIn(String walletName) {
    return 'Finish connection in $walletName';
  }

  @override
  String walletConnectionConnecting(String walletName) {
    return 'Connecting $walletName…';
  }

  @override
  String walletConnectionConnected(String walletName) {
    return '$walletName connected';
  }

  @override
  String walletConnectionFailed(String walletName) {
    return 'Could not connect $walletName';
  }

  @override
  String get retry => 'Retry';

  @override
  String get walletUnreachable => 'Wallet unreachable';

  @override
  String get chooseAnotherWallet => 'Choose another wallet';

  @override
  String get chooseWalletAppDescription =>
      'Approve an NWC connection in an installed wallet';

  @override
  String get walletInput => 'Wallet address or connection';

  @override
  String get walletInputHint =>
      'NWC, Lightning/BIP353 address, BOLT12/BIP321 offer, or HTTPS Cashu mint URL';

  @override
  String get unsupportedWalletInput =>
      'This is not a supported wallet address or connection.';

  @override
  String get detected => 'Detected';

  @override
  String get lightningAddressInputType => 'Lightning or BIP353 address';

  @override
  String get manualWalletSetup => 'Set up manually';

  @override
  String get chooseWalletType => 'Choose wallet type';

  @override
  String get nwcWalletTypeTitle => 'Nostr Wallet Connect';

  @override
  String get nwcWalletTypeSubtitle => 'Connect to a remote wallet with NWC';

  @override
  String get lnurlWalletTypeTitle => 'Lightning Address (LNURL)';

  @override
  String get lnurlWalletTypeSubtitle =>
      'Use a Lightning address (LNURL) for receiving only';

  @override
  String get cashuWalletTypeTitle => 'Cashu';

  @override
  String get chooseCashuMint => 'Choose Cashu mint';

  @override
  String get cashuMintRatingsNotice =>
      'Community ratings come from signed Nostr reviews. A high rating does not guarantee that a mint is safe.';

  @override
  String get cashuMintDiscoveryFailed => 'Could not load mint suggestions.';

  @override
  String get noCashuMintSuggestions => 'No available mint suggestions found.';

  @override
  String get noRatingsYet => 'No ratings yet';

  @override
  String cashuMintRating(String rating, int count) {
    return '★ $rating · $count reviews';
  }

  @override
  String get enterMintUrlManually => 'Enter mint URL manually';

  @override
  String get cashuWalletTypeSubtitle =>
      'Use an ecash wallet backed by a Cashu mint';

  @override
  String get cashuOption => 'Cashu';

  @override
  String get nwcOption => 'NWC';

  @override
  String get lnurlOption => 'LNURL';

  @override
  String get connectNwcTitle => 'Connect NWC';

  @override
  String get chooseNwcMethod => 'Choose connection method';

  @override
  String get albyGoOption => 'Alby Go';

  @override
  String get albyGoQrScanInstructions =>
      'In Alby Go, tap Send, then scan this QR code.';

  @override
  String get allodOption => 'Allod';

  @override
  String get allodQrScanInstructions =>
      'In Allod, tap Send, then scan this QR code.';

  @override
  String walletAppInfoLink(String walletName, String site) {
    return 'New to $walletName? Run a node and get the app at $site';
  }

  @override
  String get manualOption => 'Manual';

  @override
  String get faucetOption => 'Faucet';

  @override
  String get invalidNwcQrCode => 'Invalid NWC QR code';

  @override
  String get scanNwcQrCodeTitle => 'Scan NWC QR Code';

  @override
  String get cameraNotAvailable => 'Camera not available';

  @override
  String get scanNwcInstructions => 'Scan the QR code from your NWC wallet app';

  @override
  String get invalidNwcUri => 'Invalid NWC URI';

  @override
  String get paste => 'Paste';

  @override
  String get clearInput => 'Clear input';

  @override
  String get pasteOrEnter => 'Paste or type';

  @override
  String get fromYourProfile => 'From your profile';

  @override
  String get orEnterManually => 'Or enter manually:';

  @override
  String get renameWallet => 'Rename';

  @override
  String get pickColor => 'Pick Color';

  @override
  String get deleteWallet => 'Delete';

  @override
  String get walletName => 'Wallet Name';

  @override
  String get walletNameHint => 'Enter wallet name';

  @override
  String get save => 'Save';

  @override
  String get walletRenamed => 'Wallet renamed';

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
    return 'Renews in $days days';
  }

  @override
  String get budgetDaily => 'Daily';

  @override
  String get budgetWeekly => 'Weekly';

  @override
  String get budgetMonthly => 'Monthly';

  @override
  String get budgetYearly => 'Yearly';

  @override
  String get budgetNever => 'Never';

  @override
  String get backup => 'Backup';

  @override
  String get restore => 'Restore';

  @override
  String get cashuBackupTitle => 'Cashu Backup';

  @override
  String get cashuBackupWarning =>
      'This backup contains your ecash proofs, which are bearer funds. Keep it private and store it somewhere safe. Your seed phrase is backed up separately.';

  @override
  String get generatingBackup => 'Generating backup...';

  @override
  String get copyBackup => 'Copy backup';

  @override
  String get backupCopiedToClipboard => 'Backup copied to clipboard';

  @override
  String get cashuRestoreTitle => 'Restore Cashu Backup';

  @override
  String get backupJson => 'Backup JSON';

  @override
  String get backupJsonHint => 'Paste your backup JSON here';

  @override
  String get pleaseEnterBackup => 'Please enter a backup';

  @override
  String get restoringBackup => 'Restoring backup...';

  @override
  String appUpdateVersionAvailable(String version) {
    return 'Version $version available';
  }

  @override
  String get appUpdateLater => 'Later';

  @override
  String get appUpdateView => 'View update';

  @override
  String get appUpdateChecking => 'Checking for updates…';

  @override
  String get appUpdateCheckFailed => 'Update check failed';

  @override
  String appUpdateInstalled(String version) {
    return 'Installed $version';
  }

  @override
  String get appUpdatesTitle => 'App updates';

  @override
  String get appUpdateNone => 'No update available';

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
      'Allow installs from this app, then tap Update again.';

  @override
  String get appUpdateCompleteInstallation =>
      'Complete installation in Android system installer.';

  @override
  String get appUpdateFailed => 'Update failed';

  @override
  String get appUpdateCancel => 'Cancel';

  @override
  String get appUpdateAction => 'Update';

  @override
  String get appUpdateDownload => 'Download';

  @override
  String get appUpdateUpToDate => 'You’re up to date';

  @override
  String get appUpdateAheadOfPublished => 'Newer than published';

  @override
  String appUpdateAheadOfPublishedMessage(
    String installedVersion,
    String publishedVersion,
  ) {
    return 'Installed version $installedVersion is newer than latest published version $publishedVersion. Release details will appear after this version is published.';
  }

  @override
  String get appUpdateCheckFailedMessage => 'Could not check for updates.';

  @override
  String appUpdateLatest(String version) {
    return 'Version $version is the latest available version.';
  }

  @override
  String get appUpdateClose => 'Close';

  @override
  String get appUpdateCheckAgain => 'Check again';

  @override
  String appUpdateInstalledVersion(String version) {
    return 'Installed version $version';
  }

  @override
  String appUpdateInstalledAndAvailable(
    String installedVersion,
    String availableVersion,
  ) {
    return 'Installed version $installedVersion. Update $availableVersion available.';
  }

  @override
  String get appUpdateChangelog => 'Changelog';

  @override
  String get appUpdateReleaseHistory => 'Release history';

  @override
  String get appUpdateInstalledBadge => 'Installed';

  @override
  String get appUpdateAvailableBadge => 'Update available';

  @override
  String get appUpdateLatestBadge => 'Latest';

  @override
  String get appUpdateNoReleases => 'No releases have been published yet.';

  @override
  String get appUpdateAcrossAllReleases => 'Across all releases';

  @override
  String get appUpdateReleaseDetails => 'Release details';

  @override
  String get appUpdateWhatsNew => 'What’s new';

  @override
  String appUpdatePublishedOn(String date) {
    return 'Published $date';
  }

  @override
  String appUpdateChannel(String channel) {
    return 'Channel: $channel';
  }

  @override
  String appUpdateArchitecture(String architecture) {
    return 'Architecture: $architecture';
  }

  @override
  String appUpdateVersionCode(int versionCode) {
    return 'Build $versionCode';
  }

  @override
  String appUpdateReleaseVersion(String version) {
    return 'Release $version';
  }

  @override
  String get appUpdateNoReleaseNotes => 'No release notes were published.';

  @override
  String get appUpdatePublisher => 'Publisher';

  @override
  String get appUpdatePublisherSignatureVerified =>
      'Nostr event signature verified';

  @override
  String get appUpdateCertificateDeclared =>
      'Android signing certificate declared by publisher';

  @override
  String appUpdateSource(String host) {
    return 'Download source: $host';
  }

  @override
  String get appUpdateCommunity => 'Community';

  @override
  String appUpdateZapSummary(int count, int sats) {
    return '$count zaps · $sats sats';
  }

  @override
  String get appUpdateSatsBy => 'sats by';

  @override
  String appUpdateReactionCount(int count) {
    return '$count reactions';
  }

  @override
  String appUpdateCommentCount(int count) {
    return '$count comments';
  }

  @override
  String get appUpdateSocialLoadFailed =>
      'Community activity could not be loaded.';

  @override
  String get appUpdateComments => 'Comments';

  @override
  String get appUpdateNoComments => 'No comments yet.';

  @override
  String get appUpdateCommentHint => 'Share feedback about this release';

  @override
  String get appUpdatePostComment => 'Post comment';

  @override
  String get appUpdateSignInToComment =>
      'Sign in with a Nostr account to comment.';

  @override
  String get appUpdateTechnicalDetails => 'Technical details';

  @override
  String get appUpdateViewStatus => 'View update status';

  @override
  String restoreSuccess(int count) {
    return 'Restored $count proofs from backup';
  }

  @override
  String get bolt12Wallet => 'BOLT12 Wallet';

  @override
  String get bolt12WalletSubtitle => 'Reusable Lightning offer';

  @override
  String get bolt12PrivateOfferSubtitle => 'Reusable private offer';

  @override
  String get anyAmount => 'Any amount';

  @override
  String get blindedRoute => 'Blinded';

  @override
  String fromAmountSats(String amount) {
    return 'From $amount sats';
  }

  @override
  String fromAmountMsats(String amount) {
    return 'From $amount msats';
  }

  @override
  String fromCurrencyAmount(String amount, String currency) {
    return 'From $amount $currency';
  }

  @override
  String bolt12Expires(String date) {
    return 'Expires $date';
  }

  @override
  String get bolt12WalletTypeTitle => 'BOLT12 Offer';

  @override
  String get bip353WalletTypeTitle => 'BIP353';

  @override
  String get lnurlProtocol => 'LNURL';

  @override
  String get bolt12WalletTypeSubtitle =>
      'Receive-only wallet using a reusable offer';

  @override
  String get addBolt12WalletTitle => 'Add BOLT12 Wallet';

  @override
  String get enterBolt12Input =>
      'Enter or scan an lno offer, a bitcoin:?lno=... URI, or a BIP353 address.';

  @override
  String get bolt12Input => 'BOLT12 payment target';

  @override
  String get bolt12InputHint => 'lno1..., bitcoin:?lno=..., or user@domain.com';

  @override
  String get walletNameOptional => 'Wallet name (optional)';

  @override
  String get scanBolt12QrCodeTitle => 'Scan BOLT12 QR code';

  @override
  String get invalidBolt12QrCode =>
      'The QR code is not a BOLT12, BIP321, or BIP353 payment target.';

  @override
  String get pleaseEnterBolt12Input =>
      'Please enter a BOLT12 offer or BIP353 address.';

  @override
  String get bolt12WalletAdded => 'BOLT12 wallet added successfully!';

  @override
  String get bolt12OfferTitle => 'Receive with BOLT12';

  @override
  String get bolt12OfferInstructions =>
      'Share this reusable offer to receive a Lightning payment.';

  @override
  String get confirm => 'Confirm';

  @override
  String get reviewWallet => 'Review wallet';

  @override
  String get confirmWalletTitle => 'Confirm wallet';

  @override
  String get confirmWalletDescription =>
      'Review these details before adding this wallet.';

  @override
  String get walletDetailType => 'Wallet type';

  @override
  String get walletDetailAddress => 'Address';

  @override
  String get walletDetailDomain => 'Domain';

  @override
  String get walletDetailUrl => 'URL';

  @override
  String get walletDetailPublicKey => 'Public key';

  @override
  String get walletDetailRelay => 'Relay';

  @override
  String get walletDetailRelays => 'Relays';

  @override
  String get walletDetailSecret => 'Connection secret';

  @override
  String get walletSecretHidden => 'Present and hidden for security';

  @override
  String get walletDetailDescription => 'Description';

  @override
  String get walletDetailDetails => 'Details';

  @override
  String get walletDetailIssuer => 'Issuer';

  @override
  String get walletDetailAmount => 'Amount';

  @override
  String get walletDetailCurrency => 'Currency';

  @override
  String get walletDetailExpiry => 'Expires';

  @override
  String get walletDetailNodeId => 'Node ID';

  @override
  String get walletDetailOffer => 'BOLT12 offer';

  @override
  String get walletDetailVersion => 'Version';

  @override
  String get walletDetailUnits => 'Supported units';

  @override
  String get walletDetailContact => 'Contact';

  @override
  String get walletDetailTerms => 'Terms of service';

  @override
  String get walletDetailMessage => 'Message';

  @override
  String get walletDetailCommunityRating => 'Community rating';

  @override
  String get walletDetailCommunityReviews => 'Recent community reviews';

  @override
  String get refreshBalance => 'Refresh balance';

  @override
  String get balanceRefreshed => 'Balance refreshed';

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
  String get cashuQuoteRecoveryTitle => 'Recover Mint Quote';

  @override
  String get recoverQuote => 'Recover quote';

  @override
  String get enterQuoteId =>
      'Enter the mint quote ID to recover. The lock key is recovered from your seed phrase.';

  @override
  String get quoteId => 'Quote ID';

  @override
  String get quoteIdHint => 'Paste the quote ID here';

  @override
  String get pleaseEnterQuoteId => 'Please enter a quote ID';

  @override
  String get cashuQuoteRecoveryStageFetchingQuote =>
      'Fetching quote from mint...';

  @override
  String get cashuQuoteRecoveryStageRecoveringKey =>
      'Recovering lock key from your seed...';

  @override
  String get cashuQuoteRecoveryStageCompletingMint => 'Completing mint...';

  @override
  String cashuQuoteRecoveryKeyRecovered(int counter) {
    return 'Lock key recovered (derivation counter $counter)';
  }

  @override
  String get cashuQuoteRecoveryCompleted =>
      'Quote recovered and funds added to your balance';

  @override
  String get quoteRecoveryFailed => 'Quote recovery failed';

  @override
  String get restoreFundsFromMint => 'Restore funds from mint';

  @override
  String get cashuRestoreFundsTitle => 'Restore Funds from Mint';

  @override
  String get cashuRestoreDescription =>
      'Scans the mint for proofs derived from your seed and restores them to this wallet.';

  @override
  String get startRestore => 'Start restore';

  @override
  String get cashuRestoreStageFetchingKeysets => 'Fetching mint keysets...';

  @override
  String get cashuRestoreStageScanning => 'Scanning mint for your funds...';

  @override
  String cashuRestoreScanProgress(int keysets, int proofs) {
    return 'Scanned $keysets keyset(s) · $proofs proof(s) found';
  }

  @override
  String get cashuRestoreStageCompleted => 'Restore complete';

  @override
  String get cashuRestoreAlsoRestoresQuotes =>
      'Also recovers pending mint quotes';

  @override
  String restoredFromMint(int count) {
    return 'Restored $count proofs from the mint';
  }

  @override
  String get restoreFailed => 'Restore failed';

  @override
  String get restoreFromBackup => 'Restore from backup';

  @override
  String get cashuRestoreMenuTitle => 'Restore & backup';

  @override
  String get cashuSeedPhraseOption => 'Set seed phrase';

  @override
  String get cashuSeedPhraseTitle => 'Cashu seed phrase';

  @override
  String get cashuSeedPhraseWarning =>
      'This seed phrase is shared by ALL Cashu wallets. It is the only way to recover your funds after losing this device. Changing it replaces the seed used to derive keys for every Cashu wallet, so funds received under the previous seed can no longer be found automatically.';

  @override
  String get cashuSeedPhraseInstructions =>
      'Enter the recovery phrase you want to use (12, 15, 18, 21 or 24 words). Only change the seed when restoring wallets from a phrase you already saved.';

  @override
  String get cashuSeedPhraseLabel => 'Seed phrase';

  @override
  String get cashuSeedPhraseHint => 'Paste your seed phrase here';

  @override
  String get cashuSeedPhraseConfirmChange =>
      'I understand this changes the seed for all Cashu wallets';

  @override
  String get cashuSeedPhraseInvalid =>
      'That does not look like a valid seed phrase. Check that all words are spelled correctly and in the right order.';

  @override
  String get cashuSeedPhraseUpdated =>
      'Seed phrase updated. It now applies to all Cashu wallets. Back up the new phrase.';

  @override
  String get cashuSeedPhraseUpdateFailed => 'Could not update the seed phrase';
}
