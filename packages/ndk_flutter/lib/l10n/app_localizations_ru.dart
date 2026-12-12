// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get lnbitsWalletOption => 'LNbits';

  @override
  String get lnbitsConnectionInstructions =>
      'В LNbits выберите кошелёк для подключения, откройте его, нажмите «Документация API» и скопируйте ключ администратора. Вставьте его ниже:';

  @override
  String get lnbitsAdminKey => 'Ключ администратора LNbits';

  @override
  String get lnbitsKeyType => 'Тип ключа LNbits';

  @override
  String get lnbitsInvoiceReadKey => 'Ключ счетов/чтения LNbits';

  @override
  String get lnbitsReadOnlyDescription =>
      'Кошелёк только для получения: просмотр баланса и истории, создание счетов. Отправка платежей отключена.';

  @override
  String get lnbitsUrl => 'URL LNbits';

  @override
  String get lnbitsCredentialsRequired =>
      'Введите ключ администратора и URL LNbits.';

  @override
  String get lnbitsWalletAdded => 'Кошелёк LNbits добавлен';

  @override
  String get walletDetailWalletId => 'ID кошелька';

  @override
  String get saveBackupToFile => 'Сохранить резервную копию в файл';

  @override
  String get backupSavedToFile => 'Резервная копия сохранена в файл';

  @override
  String get restoreFromFile => 'Восстановить из файла';

  @override
  String get backupFileReadFailed =>
      'Не удалось прочитать выбранный файл резервной копии.';

  @override
  String get fetchingWalletConnectionInfo =>
      'Получение данных подключения кошелька…';

  @override
  String get createAccount => 'Создать аккаунт';

  @override
  String get newHere => 'Вы здесь новенький?';

  @override
  String get nostrAddress => 'Адрес Nostr';

  @override
  String get publicKey => 'Публичный ключ';

  @override
  String get privateKey => 'Приватный ключ (небезопасно)';

  @override
  String get browserExtension => 'Расширение браузера';

  @override
  String get connect => 'Подключить';

  @override
  String get install => 'Установить';

  @override
  String get logout => 'Выйти';

  @override
  String get nostrAddressHint => 'имя@пример.com';

  @override
  String get invalidAddress => 'Неверный адрес';

  @override
  String get unableToConnect => 'Не удается подключиться';

  @override
  String get publicKeyHint => 'npub1...';

  @override
  String get privateKeyHint => 'nsec1...';

  @override
  String get newToNostr => 'Новичок в Nostr?';

  @override
  String get getStarted => 'Начать';

  @override
  String get bunker => 'Бункер';

  @override
  String get bunkerAuthentication => 'Аутентификация Bunker';

  @override
  String tapToOpen(String url) {
    return 'Нажмите, чтобы открыть: $url';
  }

  @override
  String get showNostrConnectQrcode => 'Показать QR-код nostr connect';

  @override
  String get loginWithSignerApp => 'Войти через приложение для подписи';

  @override
  String get nostrConnectUrl => 'URL подключения Nostr';

  @override
  String get copy => 'Копировать';

  @override
  String get addAccount => 'Добавить аккаунт';

  @override
  String get readOnly => 'Только чтение';

  @override
  String get nsec => 'Nsec';

  @override
  String get extension => 'Расширение';

  @override
  String get userMetadata => 'Метаданные пользователя';

  @override
  String get shortTextNote => 'Короткая заметка';

  @override
  String get recommendRelay => 'Рекомендовать реле';

  @override
  String get follows => 'Подписки';

  @override
  String get encryptedDirectMessages => 'Зашифрованные сообщения';

  @override
  String get eventDeletionRequest => 'Запрос на удаление';

  @override
  String get repost => 'Репост';

  @override
  String get reaction => 'Реакция';

  @override
  String get badgeAward => 'Награда значком';

  @override
  String get chatMessage => 'Сообщение чата';

  @override
  String get groupChatThreadedReply => 'Ответ в треде группы';

  @override
  String get thread => 'Тред';

  @override
  String get groupThreadReply => 'Ответ в треде группы';

  @override
  String get seal => 'Печать';

  @override
  String get directMessage => 'Личное сообщение';

  @override
  String get fileMessage => 'Файловое сообщение';

  @override
  String get genericRepost => 'Общий репост';

  @override
  String get reactionToWebsite => 'Реакция на сайт';

  @override
  String get picture => 'Изображение';

  @override
  String get videoEvent => 'Видео событие';

  @override
  String get shortFormPortraitVideoEvent => 'Короткое вертикальное видео';

  @override
  String get internalReference => 'Внутренняя ссылка';

  @override
  String get externalReference => 'Внешняя ссылка';

  @override
  String get hardcopyReference => 'Печатная ссылка';

  @override
  String get promptReference => 'Ссылка на промпт';

  @override
  String get channelCreation => 'Создание канала';

  @override
  String get channelMetadata => 'Метаданные канала';

  @override
  String get channelMessage => 'Сообщение канала';

  @override
  String get channelHideMessage => 'Скрыть сообщение канала';

  @override
  String get channelMuteUser => 'Заглушить пользователя';

  @override
  String get requestToVanish => 'Запрос на удаление';

  @override
  String get chessPgn => 'Шахматы (PGN)';

  @override
  String get mlsKeyPackage => 'MLS пакет ключей';

  @override
  String get mlsWelcome => 'MLS приветствие';

  @override
  String get mlsGroupEvent => 'MLS групповое событие';

  @override
  String get mergeRequests => 'Запросы на слияние';

  @override
  String get pollResponse => 'Ответ на опрос';

  @override
  String get marketplaceBid => 'Ставка на маркетплейсе';

  @override
  String get marketplaceBidConfirmation => 'Подтверждение ставки';

  @override
  String get openTimestamps => 'OpenTimestamps';

  @override
  String get giftWrap => 'Подарочная упаковка';

  @override
  String get fileMetadata => 'Метаданные файла';

  @override
  String get poll => 'Опрос';

  @override
  String get comment => 'Комментарий';

  @override
  String get voiceMessage => 'Голосовое сообщение';

  @override
  String get voiceMessageComment => 'Комментарий голосом';

  @override
  String get liveChatMessage => 'Сообщение живого чата';

  @override
  String get codeSnippet => 'Фрагмент кода';

  @override
  String get gitPatch => 'Git патч';

  @override
  String get gitPullRequest => 'Git Pull Request';

  @override
  String get gitStatusUpdate => 'Обновление статуса Git';

  @override
  String get gitIssue => 'Git Issue';

  @override
  String get gitIssueUpdate => 'Обновление Git Issue';

  @override
  String get status => 'Статус';

  @override
  String get statusUpdate => 'Обновление статуса';

  @override
  String get statusDelete => 'Удаление статуса';

  @override
  String get statusReply => 'Ответ на статус';

  @override
  String get problemTracker => 'Трекер проблем';

  @override
  String get reporting => 'Жалоба';

  @override
  String get label => 'Метка';

  @override
  String get relayReviews => 'Отзывы о реле';

  @override
  String get aiEmbeddings => 'AI эмбеддинги / Векторные списки';

  @override
  String get torrent => 'Торрент';

  @override
  String get torrentComment => 'Комментарий торрента';

  @override
  String get coinjoinPool => 'Coinjoin пул';

  @override
  String get communityPostApproval => 'Одобрение поста сообщества';

  @override
  String get jobRequest => 'Запрос задания';

  @override
  String get jobResult => 'Результат задания';

  @override
  String get jobFeedback => 'Отзыв о задании';

  @override
  String get cashuWalletToken => 'Токен кошелька Cashu';

  @override
  String get cashuWalletProofs => 'Доказательства Cashu';

  @override
  String get cashuWalletHistory => 'История кошелька Cashu';

  @override
  String get geocacheCreate => 'Создание геокеша';

  @override
  String get geocacheUpdate => 'Обновление геокеша';

  @override
  String get groupControlEvent => 'Событие управления группой';

  @override
  String get zapGoal => 'Цель Zap';

  @override
  String get nutzap => 'Nutzap';

  @override
  String get tidalLogin => 'Вход в Tidal';

  @override
  String get zapRequest => 'Запрос Zap';

  @override
  String get zap => 'Zap';

  @override
  String get highlights => 'Выделения';

  @override
  String get muteList => 'Список заглушённых';

  @override
  String get pinList => 'Закреплённый список';

  @override
  String get relayListMetadata => 'Метаданные списка реле';

  @override
  String get bookmarkList => 'Список закладок';

  @override
  String get communitiesList => 'Список сообществ';

  @override
  String get publicChatsList => 'Список публичных чатов';

  @override
  String get blockedRelaysList => 'Список заблокированных реле';

  @override
  String get searchRelaysList => 'Список поисковых реле';

  @override
  String get userGroups => 'Группы пользователя';

  @override
  String get favoritesList => 'Список избранного';

  @override
  String get privateEventsList => 'Список приватных событий';

  @override
  String get interestsList => 'Список интересов';

  @override
  String get mediaFollowsList => 'Список подписок на медиа';

  @override
  String get peopleFollowsList => 'Список подписок на людей';

  @override
  String get userEmojiList => 'Список эмодзи пользователя';

  @override
  String get dmRelayList => 'Список DM реле';

  @override
  String get keyPackageRelayList => 'Список реле KeyPackage';

  @override
  String get userServerList => 'Список серверов пользователя';

  @override
  String get fileStorageServerList => 'Список серверов хранения';

  @override
  String get relayMonitorAnnouncement => 'Объявление монитора реле';

  @override
  String get roomPresence => 'Присутствие в комнате';

  @override
  String get proxyAnnouncement => 'Объявление прокси';

  @override
  String get transportMethodAnnouncement => 'Объявление транспорта';

  @override
  String get walletInfo => 'Информация о кошельке';

  @override
  String get cashuWalletEvent => 'Событие кошелька Cashu';

  @override
  String get lightningPubRpc => 'Lightning Pub RPC';

  @override
  String get clientAuthentication => 'Аутентификация клиента';

  @override
  String get walletRequest => 'Запрос кошелька';

  @override
  String get walletResponse => 'Ответ кошелька';

  @override
  String get nostrConnectEvent => 'Nostr Connect';

  @override
  String get blobsStoredOnMediaservers => 'Blob на медиасерверах';

  @override
  String get httpAuth => 'HTTP аутентификация';

  @override
  String get categorizedPeopleList => 'Категоризованный список людей';

  @override
  String get categorizedBookmarkList => 'Категоризованные закладки';

  @override
  String get categorizedRelayList => 'Категоризованный список реле';

  @override
  String get bookmarkSets => 'Наборы закладок';

  @override
  String get curationSets => 'Наборы кураций';

  @override
  String get videoSets => 'Наборы видео';

  @override
  String get kindMuteSets => 'Наборы заглушённых типов';

  @override
  String get profileBadges => 'Значки профиля';

  @override
  String get badgeDefinition => 'Определение значка';

  @override
  String get interestSets => 'Наборы интересов';

  @override
  String get createOrUpdateStall => 'Создать/обновить стенд';

  @override
  String get createOrUpdateProduct => 'Создать/обновить товар';

  @override
  String get marketplaceUiUx => 'Интерфейс маркетплейса';

  @override
  String get productSoldAsAuction => 'Товар на аукционе';

  @override
  String get longFormContent => 'Длинный контент';

  @override
  String get draftLongFormContent => 'Черновик длинного контента';

  @override
  String get emojiSets => 'Наборы эмодзи';

  @override
  String get curatedPublicationItem => 'Курированная публикация';

  @override
  String get curatedPublicationDraft => 'Черновик публикации';

  @override
  String get releaseArtifactSets => 'Наборы артефактов релиза';

  @override
  String get applicationSpecificData => 'Данные приложения';

  @override
  String get relayDiscovery => 'Обнаружение реле';

  @override
  String get appCurationSets => 'Наборы кураций приложений';

  @override
  String get liveEvent => 'Прямой эфир';

  @override
  String get userStatus => 'Статус пользователя';

  @override
  String get slideSet => 'Набор слайдов';

  @override
  String get classifiedListing => 'Объявление';

  @override
  String get draftClassifiedListing => 'Черновик объявления';

  @override
  String get repositoryAnnouncement => 'Объявление репозитория';

  @override
  String get repositoryStateAnnouncement => 'Состояние репозитория';

  @override
  String get wikiArticle => 'Wiki статья';

  @override
  String get redirects => 'Перенаправления';

  @override
  String get draftEvent => 'Черновик события';

  @override
  String get linkSet => 'Набор ссылок';

  @override
  String get feed => 'Лента';

  @override
  String get dateBasedCalendarEvent => 'Событие по дате';

  @override
  String get timeBasedCalendarEvent => 'Событие по времени';

  @override
  String get calendar => 'Календарь';

  @override
  String get calendarEventRsvp => 'RSVP события';

  @override
  String get handlerRecommendation => 'Рекомендация обработчика';

  @override
  String get handlerInformation => 'Информация обработчика';

  @override
  String get softwareApplication => 'Программное приложение';

  @override
  String get videoView => 'Просмотр видео';

  @override
  String get communityDefinition => 'Определение сообщества';

  @override
  String get geocacheListing => 'Список геокешей';

  @override
  String get mintAnnouncement => 'Объявление минта';

  @override
  String get mintQuote => 'Котировка минта';

  @override
  String get peerToPeerOrder => 'P2P заказ';

  @override
  String get groupMetadata => 'Метаданные группы';

  @override
  String get groupAdminMetadata => 'Метаданные админа группы';

  @override
  String get groupMemberMetadata => 'Метаданные участника';

  @override
  String get groupAdminsList => 'Список админов группы';

  @override
  String get groupMembersList => 'Список участников группы';

  @override
  String get groupRoles => 'Роли группы';

  @override
  String get groupPermissions => 'Разрешения группы';

  @override
  String get groupChatMessage => 'Сообщение группового чата';

  @override
  String get groupChatThread => 'Тред группового чата';

  @override
  String get groupPinned => 'Закреплённое в группе';

  @override
  String get starterPacks => 'Стартовые паки';

  @override
  String get mediaStarterPacks => 'Медиа стартовые паки';

  @override
  String get webBookmarks => 'Веб-закладки';

  @override
  String unknownEventKind(int kind) {
    return 'Тип события $kind';
  }

  @override
  String get walletsTitle => 'Кошельки';

  @override
  String get recentActivityTitle => 'Недавняя Активность';

  @override
  String get addCashuWallet => 'Добавить Кошелёк Cashu';

  @override
  String get addNwcWallet => 'Добавить Кошелёк NWC';

  @override
  String get addLnurlWallet => 'Добавить Кошелёк LNURL';

  @override
  String get addCashuTooltip => 'Добавить Кошелёк Cashu';

  @override
  String get addNwcTooltip => 'Добавить Кошелёк NWC';

  @override
  String get addLnurlTooltip => 'Добавить Кошелёк LNURL';

  @override
  String get addCashuWalletTitle => 'Добавить Кошелёк Cashu';

  @override
  String get enterMintUrl => 'Введите URL минта для добавления кошелька Cashu.';

  @override
  String get mintUrl => 'URL Минта';

  @override
  String get mintUrlHint => 'https://mint.example.com';

  @override
  String get pleaseEnterMintUrl => 'Пожалуйста, введите URL минта';

  @override
  String get cashuWalletAdded => 'Кошелёк Cashu успешно добавлен!';

  @override
  String get failedToAddMint =>
      'Не удалось добавить минт. Пожалуйста, проверьте URL и попробуйте снова.';

  @override
  String get addNwcWalletTitle => 'Добавить Кошелёк NWC';

  @override
  String get faucet => 'Кран';

  @override
  String get manual => 'Вручную';

  @override
  String get nwcFaucetDescription =>
      'Создайте тестовый кошелёк с сатами из крана NWC.';

  @override
  String get startingBalance => 'Начальный Баланс';

  @override
  String get startingBalanceHint => '10000';

  @override
  String get nwcConnectionUri => 'URI Подключения NWC';

  @override
  String get nwcConnectionUriHint => 'nostr+walletconnect://...';

  @override
  String get nwcWalletAdded => 'Кошелёк NWC успешно добавлен!';

  @override
  String nwcFaucetWalletAdded(int balance) {
    return 'Кошелёк крана NWC добавлен с $balance сатами!';
  }

  @override
  String get invalidFaucetResponse => 'Неверный ответ от крана';

  @override
  String get errorCreatingWallet => 'Ошибка создания кошелька';

  @override
  String get addLnurlWalletTitle => 'Добавить Кошелёк LNURL';

  @override
  String get enterLnurlIdentifier =>
      'Введите ваш LNURL идентификатор (user@domain.com).';

  @override
  String get lnurlIdentifierHint => 'user@example.com';

  @override
  String get pleaseEnterValidIdentifier =>
      'Пожалуйста, введите действительный идентификатор (user@domain.com)';

  @override
  String get lnurlWalletAdded => 'Кошелёк LNURL успешно добавлен!';

  @override
  String get cancel => 'Отмена';

  @override
  String get add => 'Добавить';

  @override
  String get send => 'Отправить';

  @override
  String get receive => 'Получить';

  @override
  String get setAsDefaultForReceiving => 'Сделать по умолчанию для получения';

  @override
  String get setAsDefaultForSending => 'Сделать по умолчанию для отправки';

  @override
  String get defaultForReceiving => 'По умолчанию для получения';

  @override
  String get defaultForSending => 'По умолчанию для отправки';

  @override
  String get defaultWalletForReceivingTooltip =>
      'Этот кошелёк используется по умолчанию для получения платежей.';

  @override
  String get defaultWalletForSendingTooltip =>
      'Этот кошелёк используется по умолчанию для отправки платежей.';

  @override
  String get sendOptionsTitle => 'Опции Отправки';

  @override
  String get sendByToken => 'Отправить Токеном';

  @override
  String get sendByTokenDescription => 'Создать токен Cashu для отправки';

  @override
  String get sendByLightning => 'Отправить через Lightning';

  @override
  String get sendByLightningDescription => 'Оплатить Lightning-счёт';

  @override
  String get payInvoiceTitle => 'Оплатить Счёт';

  @override
  String get sendToWallet => 'Отправить на кошелёк';

  @override
  String get sendToWalletDescription =>
      'Перевести на другой совместимый кошелёк';

  @override
  String get noCompatibleReceivingWallets =>
      'Нет совместимых кошельков для получения';

  @override
  String get noCompatibleReceivingWalletsDescription =>
      'Добавьте или подключите другой кошелёк, который может принять платёж, поддерживаемый этим кошельком.';

  @override
  String get destinationWallet => 'Кошелёк получателя';

  @override
  String walletTransferSubmitted(String walletName) {
    return 'Платёж отправлен на $walletName';
  }

  @override
  String get invoice => 'Счёт';

  @override
  String get invoiceHint => 'lnbc...';

  @override
  String get pleaseEnterInvoice => 'Пожалуйста, введите счёт';

  @override
  String get invoicePaid => 'Счёт оплачен!';

  @override
  String paymentFailed(String message) {
    return 'Оплата не удалась: $message';
  }

  @override
  String get receiveOptionsTitle => 'Опции Получения';

  @override
  String get receiveByToken => 'Получить Токеном';

  @override
  String get receiveByTokenDescription => 'Получить токен Cashu';

  @override
  String get receiveByLightning => 'Получить через Lightning';

  @override
  String get receiveByLightningDescription => 'Создать Lightning-счёт';

  @override
  String get receiveByTokenTitle => 'Получить Токеном';

  @override
  String get token => 'Токен';

  @override
  String get tokenHint => 'Вставьте токен здесь...';

  @override
  String get pleaseEnterToken => 'Пожалуйста, введите токен';

  @override
  String get tokenReceived => 'Токен получен!';

  @override
  String get createInvoiceTitle => 'Создать Счёт';

  @override
  String get amount => 'Сумма';

  @override
  String get amountHint => '100';

  @override
  String get pleaseEnterValidAmount =>
      'Пожалуйста, введите действительную сумму';

  @override
  String get tokenCopiedToClipboard => 'Токен скопирован в буфер обмена!';

  @override
  String get invoiceCreatedAndCopied => 'Счёт создан и скопирован!';

  @override
  String get invoiceTrackingTitle => 'Lightning Счёт';

  @override
  String get invoiceCreatedMessage => 'Счёт создан и скопирован!';

  @override
  String get close => 'Закрыть';

  @override
  String get copyAgain => 'Копировать Снова';

  @override
  String get copied => 'Скопировано!';

  @override
  String get paymentReceived => 'Платёж получен!';

  @override
  String get waitingForPayment => 'Ожидание платежа...';

  @override
  String get paid => 'Оплачено!';

  @override
  String get createToken => 'Создать Токен';

  @override
  String get pay => 'Оплатить';

  @override
  String get create => 'Создать';

  @override
  String get pendingTransactions => 'В Ожидании';

  @override
  String get backupSeedWarning => 'Сохраните вашу cashu-фразу восстановления';

  @override
  String get backupSeedTitle => 'Резервная копия cashu-фразы восстановления';

  @override
  String get backupSeedInstructions =>
      'Запишите эти слова по порядку и храните в надёжном месте. Это единственный способ восстановить ваши средства cashu при потере устройства.';

  @override
  String get backupSeedConfirm =>
      'Я записал фразу восстановления и надёжно сохранил её';

  @override
  String get backupSeedDone => 'Я сохранил её';

  @override
  String get reclaimPendingFunds => 'Вернуть ожидающие средства';

  @override
  String get reclaimPendingTitle => 'Вернуть ожидающие средства';

  @override
  String get recentTransactions => 'Недавние Транзакции';

  @override
  String get noRecentTransactions => 'Нет недавних транзакций';

  @override
  String get noWalletsYet => 'Пока нет кошельков';

  @override
  String get noWalletsAvailable => 'Нет доступных кошельков';

  @override
  String get tapToAddWallet => 'Нажмите + чтобы добавить';

  @override
  String get delete => 'Удалить';

  @override
  String error(String message) {
    return 'Ошибка: $message';
  }

  @override
  String get unknownWalletType => 'Неизвестно';

  @override
  String get cashuWallet => 'Cashu';

  @override
  String get nwcWallet => 'NWC';

  @override
  String get lnurlWallet => 'LNURL';

  @override
  String get nwcWalletSubtitle => 'Кошелёк NWC';

  @override
  String get balance => 'Баланс';

  @override
  String get sats => 'саты';

  @override
  String get selected => 'ВЫБРАНО';

  @override
  String get receiveOnlyWallet => 'Кошелёк только для получения';

  @override
  String receiveRange(int min, int max) {
    return 'Получить: $min - $max сат';
  }

  @override
  String get limitsUnavailable => 'Лимиты недоступны';

  @override
  String get tokenCopied => 'Токен скопирован';

  @override
  String get deleteWalletConfirmation => 'Удалить Кошелёк?';

  @override
  String get deleteWalletConfirmationMessage =>
      'Вы уверены, что хотите удалить этот кошелёк? Это действие нельзя отменить.';

  @override
  String get addWalletTitle => 'Добавить Кошелёк';

  @override
  String get addWalletDescription =>
      'Отсканируйте поддерживаемый QR-код кошелька, вставьте данные или подключитесь через приложение кошелька.';

  @override
  String get scanWalletQrCode => 'Сканировать QR-код кошелька';

  @override
  String get connectWithWallet => 'Подключить кошелёк';

  @override
  String get chooseWalletApp => 'Выбрать приложение кошелька';

  @override
  String get oneClickConnect => 'Подключить в 1 клик';

  @override
  String get chooseWallet => 'Выбрать кошелёк';

  @override
  String get albyWalletOption => 'Alby';

  @override
  String get albyCloudOption => 'Alby Cloud';

  @override
  String get coinosWalletOption => 'Coinos';

  @override
  String get manualNwcConnection => 'Ручное подключение NWC';

  @override
  String walletConnectionFinishIn(String walletName) {
    return 'Завершите подключение в $walletName';
  }

  @override
  String walletConnectionConnecting(String walletName) {
    return 'Подключение к $walletName…';
  }

  @override
  String walletConnectionConnected(String walletName) {
    return '$walletName подключён';
  }

  @override
  String walletConnectionFailed(String walletName) {
    return 'Не удалось подключить $walletName';
  }

  @override
  String get retry => 'Повторить';

  @override
  String get walletUnreachable => 'Кошелёк недоступен';

  @override
  String get chooseAnotherWallet => 'Выбрать другой кошелёк';

  @override
  String get chooseWalletAppDescription =>
      'Подтвердите NWC-подключение в установленном кошельке';

  @override
  String get walletInput => 'Адрес или подключение кошелька';

  @override
  String get walletInputHint =>
      'NWC, адрес Lightning/BIP353, предложение BOLT12/BIP321 или HTTPS-адрес минта Cashu';

  @override
  String get unsupportedWalletInput =>
      'Этот адрес или подключение кошелька не поддерживается.';

  @override
  String get detected => 'Обнаружено';

  @override
  String get lightningAddressInputType => 'Адрес Lightning или BIP353';

  @override
  String get manualWalletSetup => 'Настроить вручную';

  @override
  String get chooseWalletType => 'Выберите тип кошелька';

  @override
  String get nwcWalletTypeTitle => 'Nostr Wallet Connect';

  @override
  String get nwcWalletTypeSubtitle =>
      'Подключиться к удаленному кошельку через NWC';

  @override
  String get lnurlWalletTypeTitle => 'Lightning-адрес (LNURL)';

  @override
  String get lnurlWalletTypeSubtitle =>
      'Использовать Lightning-адрес (LNURL) только для получения';

  @override
  String get cashuWalletTypeTitle => 'Cashu';

  @override
  String get chooseCashuMint => 'Выбрать минт Cashu';

  @override
  String get cashuMintRatingsNotice =>
      'Оценки сообщества взяты из подписанных отзывов Nostr. Высокая оценка не гарантирует безопасность минта.';

  @override
  String get cashuMintDiscoveryFailed =>
      'Не удалось загрузить предложения минтов.';

  @override
  String get noCashuMintSuggestions =>
      'Доступные предложения минтов не найдены.';

  @override
  String get noRatingsYet => 'Оценок пока нет';

  @override
  String cashuMintRating(String rating, int count) {
    return '★ $rating · отзывов: $count';
  }

  @override
  String get enterMintUrlManually => 'Ввести URL минта вручную';

  @override
  String get cashuWalletTypeSubtitle =>
      'Использовать ecash-кошелек на базе монетного двора Cashu';

  @override
  String get cashuOption => 'Cashu';

  @override
  String get nwcOption => 'NWC';

  @override
  String get lnurlOption => 'LNURL';

  @override
  String get connectNwcTitle => 'Подключить NWC';

  @override
  String get chooseNwcMethod => 'Выберите способ подключения';

  @override
  String get albyGoOption => 'Alby Go';

  @override
  String get albyGoQrScanInstructions =>
      'В Alby Go нажмите «Отправить», затем отсканируйте этот QR-код.';

  @override
  String get allodOption => 'Allod';

  @override
  String get allodQrScanInstructions =>
      'В Allod нажмите «Отправить», затем отсканируйте этот QR-код.';

  @override
  String walletAppInfoLink(String walletName, String site) {
    return 'Впервые в $walletName? Запустите узел и установите приложение: $site';
  }

  @override
  String get manualOption => 'Вручную';

  @override
  String get faucetOption => 'Кран';

  @override
  String get invalidNwcQrCode => 'Неверный QR-код NWC';

  @override
  String get scanNwcQrCodeTitle => 'Сканировать QR-код NWC';

  @override
  String get cameraNotAvailable => 'Камера недоступна';

  @override
  String get scanNwcInstructions =>
      'Отсканируйте QR-код из приложения кошелька NWC';

  @override
  String get invalidNwcUri => 'Неверный URI NWC';

  @override
  String get paste => 'Вставить';

  @override
  String get clearInput => 'Очистить поле';

  @override
  String get pasteOrEnter => 'Вставить или ввести';

  @override
  String get fromYourProfile => 'Из вашего профиля';

  @override
  String get orEnterManually => 'Или введите вручную:';

  @override
  String get renameWallet => 'Переименовать';

  @override
  String get pickColor => 'Выбрать цвет';

  @override
  String get deleteWallet => 'Удалить';

  @override
  String get walletName => 'Название кошелька';

  @override
  String get walletNameHint => 'Введите название кошелька';

  @override
  String get save => 'Сохранить';

  @override
  String get walletRenamed => 'Кошелек переименован';

  @override
  String budgetUsedOf(int used, int total) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Бюджет: $usedString / $totalString';
  }

  @override
  String budgetRenewsIn(int days) {
    return 'Обновление через $days дн.';
  }

  @override
  String get budgetDaily => 'Ежедневно';

  @override
  String get budgetWeekly => 'Еженедельно';

  @override
  String get budgetMonthly => 'Ежемесячно';

  @override
  String get budgetYearly => 'Ежегодно';

  @override
  String get budgetNever => 'Никогда';

  @override
  String get backup => 'Резервная копия';

  @override
  String get restore => 'Восстановить';

  @override
  String get cashuBackupTitle => 'Резервная копия Cashu';

  @override
  String get cashuBackupWarning =>
      'Эта копия содержит ваши доказательства ecash, позволяющие их владельцу потратить средства. Не раскрывайте её и храните в безопасном месте. Резервная копия фразы восстановления создаётся отдельно.';

  @override
  String get generatingBackup => 'Создание резервной копии...';

  @override
  String get copyBackup => 'Копировать резервную копию';

  @override
  String get backupCopiedToClipboard =>
      'Резервная копия скопирована в буфер обмена';

  @override
  String get cashuRestoreTitle => 'Восстановить резервную копию Cashu';

  @override
  String get backupJson => 'Резервная копия JSON';

  @override
  String get backupJsonHint => 'Вставьте сюда резервную копию JSON';

  @override
  String get pleaseEnterBackup => 'Введите резервную копию';

  @override
  String get restoringBackup => 'Восстановление резервной копии...';

  @override
  String appUpdateVersionAvailable(String version) {
    return 'Доступна версия $version';
  }

  @override
  String get appUpdateLater => 'Позже';

  @override
  String get appUpdateView => 'Показать обновление';

  @override
  String get appUpdateChecking => 'Проверка обновлений…';

  @override
  String get appUpdateCheckFailed => 'Не удалось проверить обновления';

  @override
  String appUpdateInstalled(String version) {
    return 'Установлена: $version';
  }

  @override
  String get appUpdatesTitle => 'Обновления приложения';

  @override
  String get appUpdateNone => 'Обновлений нет';

  @override
  String appUpdateTitle(String currentVersion, String availableVersion) {
    return 'Обновление $currentVersion → $availableVersion';
  }

  @override
  String appUpdateSizeMb(String size) {
    return '$size МБ';
  }

  @override
  String get appUpdateAllowInstalls =>
      'Разрешите установку из этого приложения, затем снова нажмите «Обновить».';

  @override
  String get appUpdateCompleteInstallation =>
      'Завершите установку в системном установщике Android.';

  @override
  String get appUpdateFailed => 'Обновление не удалось';

  @override
  String get appUpdateCancel => 'Отмена';

  @override
  String get appUpdateAction => 'Обновить';

  @override
  String get appUpdateDownload => 'Скачать';

  @override
  String get appUpdateUpToDate => 'У вас последняя версия';

  @override
  String get appUpdateAheadOfPublished => 'Новее опубликованной версии';

  @override
  String appUpdateAheadOfPublishedMessage(
    String installedVersion,
    String publishedVersion,
  ) {
    return 'Установленная версия $installedVersion новее последней опубликованной версии $publishedVersion. Сведения появятся после публикации этой версии.';
  }

  @override
  String get appUpdateCheckFailedMessage => 'Не удалось проверить обновления.';

  @override
  String appUpdateLatest(String version) {
    return 'Версия $version — самая новая из доступных.';
  }

  @override
  String get appUpdateClose => 'Закрыть';

  @override
  String get appUpdateCheckAgain => 'Проверить снова';

  @override
  String appUpdateInstalledVersion(String version) {
    return 'Установлена версия $version';
  }

  @override
  String appUpdateInstalledAndAvailable(
    String installedVersion,
    String availableVersion,
  ) {
    return 'Установлена версия $installedVersion. Доступно обновление $availableVersion.';
  }

  @override
  String get appUpdateChangelog => 'Журнал изменений';

  @override
  String get appUpdateReleaseHistory => 'История версий';

  @override
  String get appUpdateInstalledBadge => 'Установлена';

  @override
  String get appUpdateAvailableBadge => 'Доступно обновление';

  @override
  String get appUpdateLatestBadge => 'Последняя';

  @override
  String get appUpdateNoReleases => 'Пока не опубликовано ни одной версии.';

  @override
  String get appUpdateAcrossAllReleases => 'Для всех версий';

  @override
  String get appUpdateReleaseDetails => 'Сведения о выпуске';

  @override
  String get appUpdateWhatsNew => 'Что нового';

  @override
  String appUpdatePublishedOn(String date) {
    return 'Опубликовано $date';
  }

  @override
  String appUpdateChannel(String channel) {
    return 'Канал: $channel';
  }

  @override
  String appUpdateArchitecture(String architecture) {
    return 'Архитектура: $architecture';
  }

  @override
  String appUpdateVersionCode(int versionCode) {
    return 'Сборка $versionCode';
  }

  @override
  String appUpdateReleaseVersion(String version) {
    return 'Версия $version';
  }

  @override
  String get appUpdateNoReleaseNotes => 'Примечания к выпуску не опубликованы.';

  @override
  String get appUpdatePublisher => 'Издатель';

  @override
  String get appUpdatePublisherSignatureVerified =>
      'Подпись события Nostr проверена';

  @override
  String get appUpdateCertificateDeclared =>
      'Издатель указал сертификат подписи Android';

  @override
  String appUpdateSource(String host) {
    return 'Источник загрузки: $host';
  }

  @override
  String get appUpdateCommunity => 'Сообщество';

  @override
  String appUpdateZapSummary(int count, int sats) {
    return 'Запов: $count · $sats сат';
  }

  @override
  String get appUpdateSatsBy => 'сат от';

  @override
  String appUpdateReactionCount(int count) {
    return 'Реакций: $count';
  }

  @override
  String appUpdateCommentCount(int count) {
    return 'Комментариев: $count';
  }

  @override
  String get appUpdateSocialLoadFailed =>
      'Не удалось загрузить активность сообщества.';

  @override
  String get appUpdateComments => 'Комментарии';

  @override
  String get appUpdateNoComments => 'Комментариев пока нет.';

  @override
  String get appUpdateCommentHint => 'Оставьте отзыв об этой версии';

  @override
  String get appUpdatePostComment => 'Опубликовать комментарий';

  @override
  String get appUpdateSignInToComment =>
      'Войдите в аккаунт Nostr, чтобы комментировать.';

  @override
  String get appUpdateTechnicalDetails => 'Технические сведения';

  @override
  String get appUpdateViewStatus => 'Показать статус обновления';

  @override
  String restoreSuccess(int count) {
    return 'Восстановлено доказательств из резервной копии: $count';
  }

  @override
  String get bolt12Wallet => 'Кошелёк BOLT12';

  @override
  String get bolt12WalletSubtitle => 'Многоразовое предложение Lightning';

  @override
  String get bolt12PrivateOfferSubtitle => 'Приватное многоразовое предложение';

  @override
  String get anyAmount => 'Любая сумма';

  @override
  String get blindedRoute => 'Скрытый маршрут';

  @override
  String fromAmountSats(String amount) {
    return 'От $amount сат';
  }

  @override
  String fromAmountMsats(String amount) {
    return 'От $amount мсат';
  }

  @override
  String fromCurrencyAmount(String amount, String currency) {
    return 'От $amount $currency';
  }

  @override
  String bolt12Expires(String date) {
    return 'Истекает $date';
  }

  @override
  String get bolt12WalletTypeTitle => 'Предложение BOLT12';

  @override
  String get bip353WalletTypeTitle => 'BIP353';

  @override
  String get lnurlProtocol => 'LNURL';

  @override
  String get bolt12WalletTypeSubtitle =>
      'Кошелёк только для получения с многоразовым предложением';

  @override
  String get addBolt12WalletTitle => 'Добавить кошелёк BOLT12';

  @override
  String get enterBolt12Input =>
      'Введите или отсканируйте предложение lno, URI bitcoin:?lno=… или адрес BIP353.';

  @override
  String get bolt12Input => 'Цель платежа BOLT12';

  @override
  String get bolt12InputHint =>
      'lno1…, bitcoin:?lno=… или пользователь@домен.com';

  @override
  String get walletNameOptional => 'Название кошелька (необязательно)';

  @override
  String get scanBolt12QrCodeTitle => 'Сканировать QR-код BOLT12';

  @override
  String get invalidBolt12QrCode =>
      'QR-код не содержит адресата платежа BOLT12, BIP321 или BIP353.';

  @override
  String get pleaseEnterBolt12Input =>
      'Введите предложение BOLT12 или адрес BIP353.';

  @override
  String get bolt12WalletAdded => 'Кошелёк BOLT12 успешно добавлен!';

  @override
  String get bolt12OfferTitle => 'Получить через BOLT12';

  @override
  String get bolt12OfferInstructions =>
      'Поделитесь этим многоразовым предложением, чтобы получить платёж Lightning.';

  @override
  String get confirm => 'Подтвердить';

  @override
  String get reviewWallet => 'Проверить кошелёк';

  @override
  String get confirmWalletTitle => 'Подтвердить кошелёк';

  @override
  String get confirmWalletDescription =>
      'Проверьте эти данные перед добавлением кошелька.';

  @override
  String get walletDetailType => 'Тип кошелька';

  @override
  String get walletDetailAddress => 'Адрес';

  @override
  String get walletDetailDomain => 'Домен';

  @override
  String get walletDetailUrl => 'URL';

  @override
  String get walletDetailPublicKey => 'Публичный ключ';

  @override
  String get walletDetailRelay => 'Ретранслятор';

  @override
  String get walletDetailRelays => 'Ретрансляторы';

  @override
  String get walletDetailSecret => 'Секрет подключения';

  @override
  String get walletSecretHidden => 'Присутствует и скрыт для безопасности';

  @override
  String get walletDetailDescription => 'Описание';

  @override
  String get walletDetailDetails => 'Сведения';

  @override
  String get walletDetailIssuer => 'Эмитент';

  @override
  String get walletDetailAmount => 'Сумма';

  @override
  String get walletDetailCurrency => 'Валюта';

  @override
  String get walletDetailExpiry => 'Истекает';

  @override
  String get walletDetailNodeId => 'ID узла';

  @override
  String get walletDetailOffer => 'Предложение BOLT12';

  @override
  String get walletDetailVersion => 'Версия';

  @override
  String get walletDetailUnits => 'Поддерживаемые единицы';

  @override
  String get walletDetailContact => 'Контакт';

  @override
  String get walletDetailTerms => 'Условия использования';

  @override
  String get walletDetailMessage => 'Сообщение';

  @override
  String get walletDetailCommunityRating => 'Оценка сообщества';

  @override
  String get walletDetailCommunityReviews => 'Недавние отзывы сообщества';

  @override
  String get refreshBalance => 'Обновить баланс';

  @override
  String get balanceRefreshed => 'Баланс обновлён';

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
  String get cashuQuoteRecoveryTitle => 'Восстановление котировки минта';

  @override
  String get recoverQuote => 'Восстановить котировку';

  @override
  String get enterQuoteId =>
      'Введите ID котировки минта для восстановления. Ключ блокировки восстанавливается из вашей seed-фразы.';

  @override
  String get quoteId => 'ID котировки';

  @override
  String get quoteIdHint => 'Вставьте сюда ID котировки';

  @override
  String get pleaseEnterQuoteId => 'Пожалуйста, введите ID котировки';

  @override
  String get cashuQuoteRecoveryStageFetchingQuote =>
      'Получение котировки с минта...';

  @override
  String get cashuQuoteRecoveryStageRecoveringKey =>
      'Восстановление ключа блокировки из вашей seed-фразы...';

  @override
  String get cashuQuoteRecoveryStageCompletingMint => 'Завершение чеканки...';

  @override
  String cashuQuoteRecoveryKeyRecovered(int counter) {
    return 'Ключ блокировки восстановлен (счётчик деривации $counter)';
  }

  @override
  String get cashuQuoteRecoveryCompleted =>
      'Котировка восстановлена, средства добавлены на ваш баланс';

  @override
  String get quoteRecoveryFailed => 'Не удалось восстановить котировку';

  @override
  String get restoreFundsFromMint => 'Восстановить средства с минта';

  @override
  String get cashuRestoreFundsTitle => 'Восстановление средств с минта';

  @override
  String get cashuRestoreDescription =>
      'Сканирует минт на предмет доказательств, полученных из вашей seed-фразы, и восстанавливает их в этот кошелёк.';

  @override
  String get startRestore => 'Начать восстановление';

  @override
  String get cashuRestoreStageFetchingKeysets => 'Получение keysets минта...';

  @override
  String get cashuRestoreStageScanning =>
      'Сканирование минта в поисках ваших средств...';

  @override
  String cashuRestoreScanProgress(int keysets, int proofs) {
    return 'Отсканировано keysets: $keysets · найдено proofs: $proofs';
  }

  @override
  String get cashuRestoreStageCompleted => 'Восстановление завершено';

  @override
  String get cashuRestoreAlsoRestoresQuotes =>
      'Также восстанавливает ожидающие котировки минтов';

  @override
  String restoredFromMint(int count) {
    return 'Восстановлено $count доказательств с минта';
  }

  @override
  String get restoreFailed => 'Не удалось выполнить восстановление';

  @override
  String get restoreFromBackup => 'Восстановить из резервной копии';

  @override
  String get cashuRestoreMenuTitle => 'Восстановление и резервная копия';

  @override
  String get cashuSeedPhraseOption => 'Задать seed-фразу';

  @override
  String get cashuSeedPhraseTitle => 'Cashu seed-фраза';

  @override
  String get cashuSeedPhraseWarning =>
      'Эта seed-фраза является общей для ВСЕХ кошельков Cashu. Это единственный способ восстановить средства после потери этого устройства. Её изменение заменяет seed, используемую для создания ключей каждого кошелька Cashu, поэтому средства, полученные под предыдущей seed, больше не будут находиться автоматически.';

  @override
  String get cashuSeedPhraseInstructions =>
      'Введите фразу восстановления, которую хотите использовать (12, 15, 18, 21 или 24 слова). Меняйте seed только при восстановлении кошельков из уже сохранённой фразы.';

  @override
  String get cashuSeedPhraseLabel => 'Seed-фраза';

  @override
  String get cashuSeedPhraseHint => 'Вставьте сюда вашу seed-фразу';

  @override
  String get cashuSeedPhraseConfirmChange =>
      'Я понимаю, что это изменит seed для всех кошельков Cashu';

  @override
  String get cashuSeedPhraseInvalid =>
      'Похоже, это не корректная seed-фраза. Проверьте, что все слова написаны правильно и в правильном порядке.';

  @override
  String get cashuSeedPhraseUpdated =>
      'Seed-фраза обновлена. Теперь она применяется ко всем кошелькам Cashu. Создайте резервную копию новой фразы.';

  @override
  String get cashuSeedPhraseUpdateFailed => 'Не удалось обновить seed-фразу';
}
