// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get lnbitsWalletOption => 'LNbits';

  @override
  String get lnbitsConnectionInstructions =>
      '在 LNbits 中选择并打开要连接的钱包，点击 API 文档并复制管理员密钥。粘贴到下方：';

  @override
  String get lnbitsAdminKey => 'LNbits 管理员密钥';

  @override
  String get lnbitsKeyType => 'LNbits 密钥类型';

  @override
  String get lnbitsInvoiceReadKey => 'LNbits 发票/只读密钥';

  @override
  String get lnbitsReadOnlyDescription => '仅收款钱包：可查看余额和历史记录并创建发票，无法发送付款。';

  @override
  String get lnbitsUrl => 'LNbits URL';

  @override
  String get lnbitsCredentialsRequired => '请输入 LNbits 管理员密钥和 URL。';

  @override
  String get lnbitsWalletAdded => 'LNbits 钱包已添加';

  @override
  String get walletDetailWalletId => '钱包 ID';

  @override
  String get saveBackupToFile => '将备份保存到文件';

  @override
  String get backupSavedToFile => '备份已保存到文件';

  @override
  String get restoreFromFile => '从文件恢复';

  @override
  String get backupFileReadFailed => '无法读取所选备份文件。';

  @override
  String get fetchingWalletConnectionInfo => '正在获取钱包连接信息…';

  @override
  String get createAccount => '创建账户';

  @override
  String get newHere => '您是新用户吗？';

  @override
  String get nostrAddress => 'Nostr 地址';

  @override
  String get publicKey => '公钥';

  @override
  String get privateKey => '私钥（不安全）';

  @override
  String get browserExtension => '浏览器扩展';

  @override
  String get connect => '连接';

  @override
  String get install => '安装';

  @override
  String get logout => '退出登录';

  @override
  String get nostrAddressHint => 'name@example.com';

  @override
  String get invalidAddress => '无效地址';

  @override
  String get unableToConnect => '无法连接';

  @override
  String get publicKeyHint => 'npub1...';

  @override
  String get privateKeyHint => 'nsec1...';

  @override
  String get newToNostr => '初次使用 Nostr？';

  @override
  String get getStarted => '开始使用';

  @override
  String get bunker => 'Bunker';

  @override
  String get bunkerAuthentication => 'Bunker 身份验证';

  @override
  String tapToOpen(String url) {
    return '点击打开：$url';
  }

  @override
  String get showNostrConnectQrcode => '显示 nostr connect 二维码';

  @override
  String get loginWithSignerApp => '使用签名应用登录';

  @override
  String get nostrConnectUrl => 'Nostr 连接 URL';

  @override
  String get copy => '复制';

  @override
  String get addAccount => '添加账户';

  @override
  String get readOnly => '只读';

  @override
  String get nsec => 'Nsec';

  @override
  String get extension => '扩展';

  @override
  String get userMetadata => '用户元数据';

  @override
  String get shortTextNote => '短文本笔记';

  @override
  String get recommendRelay => '推荐中继';

  @override
  String get follows => '关注';

  @override
  String get encryptedDirectMessages => '加密私信';

  @override
  String get eventDeletionRequest => '事件删除请求';

  @override
  String get repost => '转发';

  @override
  String get reaction => '反应';

  @override
  String get badgeAward => '徽章授予';

  @override
  String get chatMessage => '聊天消息';

  @override
  String get groupChatThreadedReply => '群聊帖子回复';

  @override
  String get thread => '帖子';

  @override
  String get groupThreadReply => '群组帖子回复';

  @override
  String get seal => '密封';

  @override
  String get directMessage => '私信';

  @override
  String get fileMessage => '文件消息';

  @override
  String get genericRepost => '通用转发';

  @override
  String get reactionToWebsite => '网站反应';

  @override
  String get picture => '图片';

  @override
  String get videoEvent => '视频事件';

  @override
  String get shortFormPortraitVideoEvent => '短视频';

  @override
  String get internalReference => '内部引用';

  @override
  String get externalReference => '外部引用';

  @override
  String get hardcopyReference => '纸质引用';

  @override
  String get promptReference => '提示引用';

  @override
  String get channelCreation => '创建频道';

  @override
  String get channelMetadata => '频道元数据';

  @override
  String get channelMessage => '频道消息';

  @override
  String get channelHideMessage => '隐藏频道消息';

  @override
  String get channelMuteUser => '静音频道用户';

  @override
  String get requestToVanish => '消失请求';

  @override
  String get chessPgn => '国际象棋 (PGN)';

  @override
  String get mlsKeyPackage => 'MLS 密钥包';

  @override
  String get mlsWelcome => 'MLS 欢迎';

  @override
  String get mlsGroupEvent => 'MLS 群组事件';

  @override
  String get mergeRequests => '合并请求';

  @override
  String get pollResponse => '投票回复';

  @override
  String get marketplaceBid => '市场出价';

  @override
  String get marketplaceBidConfirmation => '出价确认';

  @override
  String get openTimestamps => 'OpenTimestamps';

  @override
  String get giftWrap => '礼物包装';

  @override
  String get fileMetadata => '文件元数据';

  @override
  String get poll => '投票';

  @override
  String get comment => '评论';

  @override
  String get voiceMessage => '语音消息';

  @override
  String get voiceMessageComment => '语音评论';

  @override
  String get liveChatMessage => '直播聊天消息';

  @override
  String get codeSnippet => '代码片段';

  @override
  String get gitPatch => 'Git 补丁';

  @override
  String get gitPullRequest => 'Git Pull Request';

  @override
  String get gitStatusUpdate => 'Git 状态更新';

  @override
  String get gitIssue => 'Git Issue';

  @override
  String get gitIssueUpdate => 'Git Issue 更新';

  @override
  String get status => '状态';

  @override
  String get statusUpdate => '状态更新';

  @override
  String get statusDelete => '状态删除';

  @override
  String get statusReply => '状态回复';

  @override
  String get problemTracker => '问题追踪器';

  @override
  String get reporting => '举报';

  @override
  String get label => '标签';

  @override
  String get relayReviews => '中继评价';

  @override
  String get aiEmbeddings => 'AI 嵌入 / 向量列表';

  @override
  String get torrent => '种子';

  @override
  String get torrentComment => '种子评论';

  @override
  String get coinjoinPool => 'Coinjoin 池';

  @override
  String get communityPostApproval => '社区帖子审批';

  @override
  String get jobRequest => '任务请求';

  @override
  String get jobResult => '任务结果';

  @override
  String get jobFeedback => '任务反馈';

  @override
  String get cashuWalletToken => 'Cashu 钱包代币';

  @override
  String get cashuWalletProofs => 'Cashu 钱包证明';

  @override
  String get cashuWalletHistory => 'Cashu 钱包历史';

  @override
  String get geocacheCreate => '创建地理缓存';

  @override
  String get geocacheUpdate => '更新地理缓存';

  @override
  String get groupControlEvent => '群组控制事件';

  @override
  String get zapGoal => 'Zap 目标';

  @override
  String get nutzap => 'Nutzap';

  @override
  String get tidalLogin => 'Tidal 登录';

  @override
  String get zapRequest => 'Zap 请求';

  @override
  String get zap => 'Zap';

  @override
  String get highlights => '高亮';

  @override
  String get muteList => '静音列表';

  @override
  String get pinList => '置顶列表';

  @override
  String get relayListMetadata => '中继列表元数据';

  @override
  String get bookmarkList => '书签列表';

  @override
  String get communitiesList => '社区列表';

  @override
  String get publicChatsList => '公共聊天列表';

  @override
  String get blockedRelaysList => '已屏蔽中继列表';

  @override
  String get searchRelaysList => '搜索中继列表';

  @override
  String get userGroups => '用户群组';

  @override
  String get favoritesList => '收藏列表';

  @override
  String get privateEventsList => '私密事件列表';

  @override
  String get interestsList => '兴趣列表';

  @override
  String get mediaFollowsList => '媒体关注列表';

  @override
  String get peopleFollowsList => '人物关注列表';

  @override
  String get userEmojiList => '用户表情列表';

  @override
  String get dmRelayList => '私信中继列表';

  @override
  String get keyPackageRelayList => '密钥包中继列表';

  @override
  String get userServerList => '用户服务器列表';

  @override
  String get fileStorageServerList => '文件存储服务器列表';

  @override
  String get relayMonitorAnnouncement => '中继监控公告';

  @override
  String get roomPresence => '房间在线状态';

  @override
  String get proxyAnnouncement => '代理公告';

  @override
  String get transportMethodAnnouncement => '传输方式公告';

  @override
  String get walletInfo => '钱包信息';

  @override
  String get cashuWalletEvent => 'Cashu 钱包事件';

  @override
  String get lightningPubRpc => 'Lightning Pub RPC';

  @override
  String get clientAuthentication => '客户端认证';

  @override
  String get walletRequest => '钱包请求';

  @override
  String get walletResponse => '钱包响应';

  @override
  String get nostrConnectEvent => 'Nostr Connect';

  @override
  String get blobsStoredOnMediaservers => '媒体服务器上的 Blob';

  @override
  String get httpAuth => 'HTTP 认证';

  @override
  String get categorizedPeopleList => '分类人物列表';

  @override
  String get categorizedBookmarkList => '分类书签列表';

  @override
  String get categorizedRelayList => '分类中继列表';

  @override
  String get bookmarkSets => '书签集';

  @override
  String get curationSets => '策展集';

  @override
  String get videoSets => '视频集';

  @override
  String get kindMuteSets => '类型静音集';

  @override
  String get profileBadges => '个人资料徽章';

  @override
  String get badgeDefinition => '徽章定义';

  @override
  String get interestSets => '兴趣集';

  @override
  String get createOrUpdateStall => '创建或更新摊位';

  @override
  String get createOrUpdateProduct => '创建或更新商品';

  @override
  String get marketplaceUiUx => '市场界面';

  @override
  String get productSoldAsAuction => '拍卖商品';

  @override
  String get longFormContent => '长文内容';

  @override
  String get draftLongFormContent => '长文草稿';

  @override
  String get emojiSets => '表情集';

  @override
  String get curatedPublicationItem => '策展出版物';

  @override
  String get curatedPublicationDraft => '出版物草稿';

  @override
  String get releaseArtifactSets => '发布工件集';

  @override
  String get applicationSpecificData => '应用特定数据';

  @override
  String get relayDiscovery => '中继发现';

  @override
  String get appCurationSets => '应用策展集';

  @override
  String get liveEvent => '直播事件';

  @override
  String get userStatus => '用户状态';

  @override
  String get slideSet => '幻灯片集';

  @override
  String get classifiedListing => '分类广告';

  @override
  String get draftClassifiedListing => '分类广告草稿';

  @override
  String get repositoryAnnouncement => '仓库公告';

  @override
  String get repositoryStateAnnouncement => '仓库状态公告';

  @override
  String get wikiArticle => 'Wiki 文章';

  @override
  String get redirects => '重定向';

  @override
  String get draftEvent => '事件草稿';

  @override
  String get linkSet => '链接集';

  @override
  String get feed => '动态';

  @override
  String get dateBasedCalendarEvent => '按日期日历事件';

  @override
  String get timeBasedCalendarEvent => '按时间日历事件';

  @override
  String get calendar => '日历';

  @override
  String get calendarEventRsvp => '日历事件 RSVP';

  @override
  String get handlerRecommendation => '处理器推荐';

  @override
  String get handlerInformation => '处理器信息';

  @override
  String get softwareApplication => '软件应用';

  @override
  String get videoView => '视频浏览';

  @override
  String get communityDefinition => '社区定义';

  @override
  String get geocacheListing => '地理缓存列表';

  @override
  String get mintAnnouncement => 'Mint 公告';

  @override
  String get mintQuote => 'Mint 报价';

  @override
  String get peerToPeerOrder => '点对点订单';

  @override
  String get groupMetadata => '群组元数据';

  @override
  String get groupAdminMetadata => '群组管理员元数据';

  @override
  String get groupMemberMetadata => '群组成员元数据';

  @override
  String get groupAdminsList => '群组管理员列表';

  @override
  String get groupMembersList => '群组成员列表';

  @override
  String get groupRoles => '群组角色';

  @override
  String get groupPermissions => '群组权限';

  @override
  String get groupChatMessage => '群组聊天消息';

  @override
  String get groupChatThread => '群组聊天帖子';

  @override
  String get groupPinned => '群组置顶';

  @override
  String get starterPacks => '新手包';

  @override
  String get mediaStarterPacks => '媒体新手包';

  @override
  String get webBookmarks => '网页书签';

  @override
  String unknownEventKind(int kind) {
    return '事件类型 $kind';
  }

  @override
  String get walletsTitle => '钱包';

  @override
  String get recentActivityTitle => '最近活动';

  @override
  String get addCashuWallet => '添加 Cashu 钱包';

  @override
  String get addNwcWallet => '添加 NWC 钱包';

  @override
  String get addLnurlWallet => '添加 LNURL 钱包';

  @override
  String get addCashuTooltip => '添加 Cashu 钱包';

  @override
  String get addNwcTooltip => '添加 NWC 钱包';

  @override
  String get addLnurlTooltip => '添加 LNURL 钱包';

  @override
  String get addCashuWalletTitle => '添加 Cashu 钱包';

  @override
  String get enterMintUrl => '输入 mint URL 以添加 Cashu 钱包。';

  @override
  String get mintUrl => 'Mint URL';

  @override
  String get mintUrlHint => 'https://mint.example.com';

  @override
  String get pleaseEnterMintUrl => '请输入 mint URL';

  @override
  String get cashuWalletAdded => 'Cashu 钱包添加成功！';

  @override
  String get failedToAddMint => '添加 mint 失败。请检查 URL 后重试。';

  @override
  String get addNwcWalletTitle => '添加 NWC 钱包';

  @override
  String get faucet => '水龙头';

  @override
  String get manual => '手动';

  @override
  String get nwcFaucetDescription => '使用 NWC 水龙头的 sats 创建测试钱包。';

  @override
  String get startingBalance => '起始余额';

  @override
  String get startingBalanceHint => '10000';

  @override
  String get nwcConnectionUri => 'NWC 连接 URI';

  @override
  String get nwcConnectionUriHint => 'nostr+walletconnect://...';

  @override
  String get nwcWalletAdded => 'NWC 钱包添加成功！';

  @override
  String nwcFaucetWalletAdded(int balance) {
    return '已添加 $balance sats 的 NWC 水龙头钱包！';
  }

  @override
  String get invalidFaucetResponse => '水龙头响应无效';

  @override
  String get errorCreatingWallet => '创建钱包时出错';

  @override
  String get addLnurlWalletTitle => '添加 LNURL 钱包';

  @override
  String get enterLnurlIdentifier => '输入您的 LNURL 标识符 (user@domain.com)。';

  @override
  String get lnurlIdentifierHint => 'user@example.com';

  @override
  String get pleaseEnterValidIdentifier => '请输入有效的标识符 (user@domain.com)';

  @override
  String get lnurlWalletAdded => 'LNURL 钱包添加成功！';

  @override
  String get cancel => '取消';

  @override
  String get add => '添加';

  @override
  String get send => '发送';

  @override
  String get receive => '接收';

  @override
  String get setAsDefaultForReceiving => '设为接收默认钱包';

  @override
  String get setAsDefaultForSending => '设为发送默认钱包';

  @override
  String get defaultForReceiving => '接收默认钱包';

  @override
  String get defaultForSending => '发送默认钱包';

  @override
  String get defaultWalletForReceivingTooltip => '该钱包是接收付款的默认钱包。';

  @override
  String get defaultWalletForSendingTooltip => '该钱包是发送付款的默认钱包。';

  @override
  String get sendOptionsTitle => '发送选项';

  @override
  String get sendByToken => '通过 Token 发送';

  @override
  String get sendByTokenDescription => '创建要发送的 Cashu token';

  @override
  String get sendByLightning => '通过 Lightning 发送';

  @override
  String get sendByLightningDescription => '支付 Lightning 发票';

  @override
  String get payInvoiceTitle => '支付发票';

  @override
  String get sendToWallet => '发送到钱包';

  @override
  String get sendToWalletDescription => '转账到其他兼容的钱包';

  @override
  String get noCompatibleReceivingWallets => '没有兼容的收款钱包';

  @override
  String get noCompatibleReceivingWalletsDescription =>
      '添加或连接另一个可以接收此钱包所支持付款的钱包。';

  @override
  String get destinationWallet => '目标钱包';

  @override
  String walletTransferSubmitted(String walletName) {
    return '已向 $walletName 付款';
  }

  @override
  String get invoice => '发票';

  @override
  String get invoiceHint => 'lnbc...';

  @override
  String get pleaseEnterInvoice => '请输入发票';

  @override
  String get invoicePaid => '发票已支付！';

  @override
  String paymentFailed(String message) {
    return '支付失败：$message';
  }

  @override
  String get receiveOptionsTitle => '接收选项';

  @override
  String get receiveByToken => '通过 Token 接收';

  @override
  String get receiveByTokenDescription => '接收 Cashu token';

  @override
  String get receiveByLightning => '通过 Lightning 接收';

  @override
  String get receiveByLightningDescription => '创建 Lightning 发票';

  @override
  String get receiveByTokenTitle => '通过 Token 接收';

  @override
  String get token => 'Token';

  @override
  String get tokenHint => '在此处粘贴 token...';

  @override
  String get pleaseEnterToken => '请输入 token';

  @override
  String get tokenReceived => 'Token 已接收！';

  @override
  String get createInvoiceTitle => '创建发票';

  @override
  String get amount => '金额';

  @override
  String get amountHint => '100';

  @override
  String get pleaseEnterValidAmount => '请输入有效金额';

  @override
  String get tokenCopiedToClipboard => 'Token 已复制到剪贴板！';

  @override
  String get invoiceCreatedAndCopied => '发票已创建并复制！';

  @override
  String get invoiceTrackingTitle => 'Lightning 发票';

  @override
  String get invoiceCreatedMessage => '发票已创建并复制！';

  @override
  String get close => '关闭';

  @override
  String get copyAgain => '再次复制';

  @override
  String get copied => '已复制！';

  @override
  String get paymentReceived => '付款已接收！';

  @override
  String get waitingForPayment => '等待付款...';

  @override
  String get paid => '已支付！';

  @override
  String get createToken => '创建 Token';

  @override
  String get pay => '支付';

  @override
  String get create => '创建';

  @override
  String get pendingTransactions => '待处理';

  @override
  String get backupSeedWarning => '备份你的 cashu 恢复短语';

  @override
  String get backupSeedTitle => '备份 cashu 恢复短语';

  @override
  String get backupSeedInstructions =>
      '请按顺序写下这些单词并保存在安全的地方。如果你丢失此设备，这是恢复 cashu 资金的唯一方法。';

  @override
  String get backupSeedConfirm => '我已写下恢复短语并安全保存';

  @override
  String get backupSeedDone => '我已备份';

  @override
  String get reclaimPendingFunds => '找回待处理资金';

  @override
  String get reclaimPendingTitle => '找回待处理资金';

  @override
  String get recentTransactions => '最近交易';

  @override
  String get noRecentTransactions => '无最近交易';

  @override
  String get noWalletsYet => '尚无钱包';

  @override
  String get noWalletsAvailable => '无可用钱包';

  @override
  String get tapToAddWallet => '点击 + 添加';

  @override
  String get delete => '删除';

  @override
  String error(String message) {
    return '错误：$message';
  }

  @override
  String get unknownWalletType => '未知';

  @override
  String get cashuWallet => 'Cashu';

  @override
  String get nwcWallet => 'NWC';

  @override
  String get lnurlWallet => 'LNURL';

  @override
  String get nwcWalletSubtitle => 'NWC 钱包';

  @override
  String get balance => '余额';

  @override
  String get sats => 'sats';

  @override
  String get selected => '已选择';

  @override
  String get receiveOnlyWallet => '仅接收钱包';

  @override
  String receiveRange(int min, int max) {
    return '接收：$min - $max sats';
  }

  @override
  String get limitsUnavailable => '限制不可用';

  @override
  String get tokenCopied => 'Token 已复制';

  @override
  String get deleteWalletConfirmation => '删除钱包?';

  @override
  String get deleteWalletConfirmationMessage => '您确定要删除此钱包吗? 此操作无法撤销。';

  @override
  String get addWalletTitle => '添加钱包';

  @override
  String get addWalletDescription => '扫描受支持的钱包二维码、粘贴连接信息，或通过钱包应用连接。';

  @override
  String get scanWalletQrCode => '扫描钱包二维码';

  @override
  String get connectWithWallet => '连接钱包';

  @override
  String get chooseWalletApp => '选择钱包应用';

  @override
  String get oneClickConnect => '一键连接';

  @override
  String get chooseWallet => '选择钱包';

  @override
  String get albyWalletOption => 'Alby';

  @override
  String get albyCloudOption => 'Alby Cloud';

  @override
  String get coinosWalletOption => 'Coinos';

  @override
  String get manualNwcConnection => '手动连接 NWC';

  @override
  String walletConnectionFinishIn(String walletName) {
    return '请在 $walletName 中完成连接';
  }

  @override
  String walletConnectionConnecting(String walletName) {
    return '正在连接 $walletName…';
  }

  @override
  String walletConnectionConnected(String walletName) {
    return '已连接 $walletName';
  }

  @override
  String walletConnectionFailed(String walletName) {
    return '无法连接 $walletName';
  }

  @override
  String get retry => '重试';

  @override
  String get walletUnreachable => '无法连接钱包';

  @override
  String get chooseAnotherWallet => '选择其他钱包';

  @override
  String get chooseWalletAppDescription => '在已安装的钱包中批准 NWC 连接';

  @override
  String get walletInput => '钱包地址或连接信息';

  @override
  String get walletInputHint =>
      'NWC、Lightning/BIP353 地址、BOLT12/BIP321 报价或 Cashu 铸币厂 HTTPS URL';

  @override
  String get unsupportedWalletInput => '不支持此钱包地址或连接信息。';

  @override
  String get detected => '已检测';

  @override
  String get lightningAddressInputType => 'Lightning 或 BIP353 地址';

  @override
  String get manualWalletSetup => '手动设置';

  @override
  String get chooseWalletType => '选择钱包类型';

  @override
  String get nwcWalletTypeTitle => 'Nostr Wallet Connect';

  @override
  String get nwcWalletTypeSubtitle => '通过 NWC 连接远程钱包';

  @override
  String get lnurlWalletTypeTitle => 'Lightning 地址（LNURL）';

  @override
  String get lnurlWalletTypeSubtitle => '仅使用 Lightning 地址（LNURL）接收';

  @override
  String get cashuWalletTypeTitle => 'Cashu';

  @override
  String get chooseCashuMint => '选择 Cashu 铸币厂';

  @override
  String get cashuMintRatingsNotice => '社区评分来自已签名的 Nostr 评论。高评分并不能保证铸币厂安全。';

  @override
  String get cashuMintDiscoveryFailed => '无法加载铸币厂建议。';

  @override
  String get noCashuMintSuggestions => '未找到可用的铸币厂建议。';

  @override
  String get noRatingsYet => '暂无评分';

  @override
  String cashuMintRating(String rating, int count) {
    return '★ $rating · $count 条评论';
  }

  @override
  String get enterMintUrlManually => '手动输入铸币厂 URL';

  @override
  String get cashuWalletTypeSubtitle => '使用由 Cashu mint 支持的 ecash 钱包';

  @override
  String get cashuOption => 'Cashu';

  @override
  String get nwcOption => 'NWC';

  @override
  String get lnurlOption => 'LNURL';

  @override
  String get connectNwcTitle => '连接 NWC';

  @override
  String get chooseNwcMethod => '选择连接方式';

  @override
  String get albyGoOption => 'Alby Go';

  @override
  String get albyGoQrScanInstructions => '在 Alby Go 中点击“发送”，然后扫描此二维码。';

  @override
  String get allodOption => 'Allod';

  @override
  String get allodQrScanInstructions => '在 Allod 中点按“发送”，然后扫描此二维码。';

  @override
  String walletAppInfoLink(String walletName, String site) {
    return '初次使用 $walletName？在 $site 了解如何运行节点并获取应用';
  }

  @override
  String get manualOption => '手动';

  @override
  String get faucetOption => '水龙头';

  @override
  String get invalidNwcQrCode => '无效的NWC二维码';

  @override
  String get scanNwcQrCodeTitle => '扫描NWC二维码';

  @override
  String get cameraNotAvailable => '相机不可用';

  @override
  String get scanNwcInstructions => '从您的NWC钱包应用扫描二维码';

  @override
  String get invalidNwcUri => '无效的NWC URI';

  @override
  String get paste => '粘贴';

  @override
  String get clearInput => '清除输入';

  @override
  String get pasteOrEnter => '粘贴或输入';

  @override
  String get fromYourProfile => '来自您的个人资料';

  @override
  String get orEnterManually => '或手动输入:';

  @override
  String get renameWallet => '重命名';

  @override
  String get pickColor => '选择颜色';

  @override
  String get deleteWallet => '删除';

  @override
  String get walletName => '钱包名称';

  @override
  String get walletNameHint => '输入钱包名称';

  @override
  String get save => '保存';

  @override
  String get walletRenamed => '钱包已重命名';

  @override
  String budgetUsedOf(int used, int total) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '预算：$usedString / $totalString';
  }

  @override
  String budgetRenewsIn(int days) {
    return '$days 天后更新';
  }

  @override
  String get budgetDaily => '每日';

  @override
  String get budgetWeekly => '每周';

  @override
  String get budgetMonthly => '每月';

  @override
  String get budgetYearly => '每年';

  @override
  String get budgetNever => '从不';

  @override
  String get backup => '备份';

  @override
  String get restore => '恢复';

  @override
  String get cashuBackupTitle => 'Cashu 备份';

  @override
  String get cashuBackupWarning =>
      '此备份包含您的 ecash 凭证，持有凭证的人即可花费资金。请勿公开，并将其保存在安全的地方。助记词需单独备份。';

  @override
  String get generatingBackup => '正在生成备份...';

  @override
  String get copyBackup => '复制备份';

  @override
  String get backupCopiedToClipboard => '备份已复制到剪贴板';

  @override
  String get cashuRestoreTitle => '恢复 Cashu 备份';

  @override
  String get backupJson => 'JSON 备份';

  @override
  String get backupJsonHint => '在此粘贴您的 JSON 备份';

  @override
  String get pleaseEnterBackup => '请输入备份';

  @override
  String get restoringBackup => '正在恢复备份...';

  @override
  String appUpdateVersionAvailable(String version) {
    return '版本 $version 可用';
  }

  @override
  String get appUpdateLater => '稍后';

  @override
  String get appUpdateView => '查看更新';

  @override
  String get appUpdateChecking => '正在检查更新…';

  @override
  String get appUpdateCheckFailed => '检查更新失败';

  @override
  String appUpdateInstalled(String version) {
    return '已安装：$version';
  }

  @override
  String get appUpdatesTitle => '应用更新';

  @override
  String get appUpdateNone => '没有可用更新';

  @override
  String appUpdateTitle(String currentVersion, String availableVersion) {
    return '更新 $currentVersion → $availableVersion';
  }

  @override
  String appUpdateSizeMb(String size) {
    return '$size MB';
  }

  @override
  String get appUpdateAllowInstalls => '允许从此应用安装，然后再次点击“更新”。';

  @override
  String get appUpdateCompleteInstallation => '请在 Android 系统安装程序中完成安装。';

  @override
  String get appUpdateFailed => '更新失败';

  @override
  String get appUpdateCancel => '取消';

  @override
  String get appUpdateAction => '更新';

  @override
  String get appUpdateDownload => '下载';

  @override
  String get appUpdateUpToDate => '已是最新版本';

  @override
  String get appUpdateAheadOfPublished => '比已发布版本更新';

  @override
  String appUpdateAheadOfPublishedMessage(
    String installedVersion,
    String publishedVersion,
  ) {
    return '已安装版本 $installedVersion 比最新发布版本 $publishedVersion 更新。发布此版本后将显示版本详情。';
  }

  @override
  String get appUpdateCheckFailedMessage => '无法检查更新。';

  @override
  String appUpdateLatest(String version) {
    return '版本 $version 是当前最新版本。';
  }

  @override
  String get appUpdateClose => '关闭';

  @override
  String get appUpdateCheckAgain => '重新检查';

  @override
  String appUpdateInstalledVersion(String version) {
    return '已安装版本 $version';
  }

  @override
  String appUpdateInstalledAndAvailable(
    String installedVersion,
    String availableVersion,
  ) {
    return '已安装版本 $installedVersion。更新 $availableVersion 可用。';
  }

  @override
  String get appUpdateChangelog => '更新日志';

  @override
  String get appUpdateReleaseHistory => '版本历史';

  @override
  String get appUpdateInstalledBadge => '已安装';

  @override
  String get appUpdateAvailableBadge => '有可用更新';

  @override
  String get appUpdateLatestBadge => '最新';

  @override
  String get appUpdateNoReleases => '尚未发布任何版本。';

  @override
  String get appUpdateAcrossAllReleases => '所有版本共有';

  @override
  String get appUpdateReleaseDetails => '版本详情';

  @override
  String get appUpdateWhatsNew => '更新内容';

  @override
  String appUpdatePublishedOn(String date) {
    return '发布于 $date';
  }

  @override
  String appUpdateChannel(String channel) {
    return '频道：$channel';
  }

  @override
  String appUpdateArchitecture(String architecture) {
    return '架构：$architecture';
  }

  @override
  String appUpdateVersionCode(int versionCode) {
    return '构建 $versionCode';
  }

  @override
  String appUpdateReleaseVersion(String version) {
    return '版本 $version';
  }

  @override
  String get appUpdateNoReleaseNotes => '未发布版本说明。';

  @override
  String get appUpdatePublisher => '发布者';

  @override
  String get appUpdatePublisherSignatureVerified => 'Nostr 事件签名已验证';

  @override
  String get appUpdateCertificateDeclared => '发布者已声明 Android 签名证书';

  @override
  String appUpdateSource(String host) {
    return '下载来源：$host';
  }

  @override
  String get appUpdateCommunity => '社区';

  @override
  String appUpdateZapSummary(int count, int sats) {
    return '$count 次打赏 · $sats sats';
  }

  @override
  String get appUpdateSatsBy => 'sats，来自';

  @override
  String appUpdateReactionCount(int count) {
    return '$count 条回应';
  }

  @override
  String appUpdateCommentCount(int count) {
    return '$count 条评论';
  }

  @override
  String get appUpdateSocialLoadFailed => '无法加载社区动态。';

  @override
  String get appUpdateComments => '评论';

  @override
  String get appUpdateNoComments => '暂无评论。';

  @override
  String get appUpdateCommentHint => '分享对此版本的反馈';

  @override
  String get appUpdatePostComment => '发表评论';

  @override
  String get appUpdateSignInToComment => '登录 Nostr 账户后即可评论。';

  @override
  String get appUpdateTechnicalDetails => '技术详情';

  @override
  String get appUpdateViewStatus => '查看更新状态';

  @override
  String restoreSuccess(int count) {
    return '已从备份恢复 $count 份凭证';
  }

  @override
  String get bolt12Wallet => 'BOLT12 钱包';

  @override
  String get bolt12WalletSubtitle => '可重复使用的 Lightning 报价';

  @override
  String get bolt12PrivateOfferSubtitle => '可重复使用的私密报价';

  @override
  String get anyAmount => '任意金额';

  @override
  String get blindedRoute => '隐藏路由';

  @override
  String fromAmountSats(String amount) {
    return '$amount sats 起';
  }

  @override
  String fromAmountMsats(String amount) {
    return '$amount msats 起';
  }

  @override
  String fromCurrencyAmount(String amount, String currency) {
    return '$amount $currency 起';
  }

  @override
  String bolt12Expires(String date) {
    return '到期时间：$date';
  }

  @override
  String get bolt12WalletTypeTitle => 'BOLT12 报价';

  @override
  String get bip353WalletTypeTitle => 'BIP353';

  @override
  String get lnurlProtocol => 'LNURL';

  @override
  String get bolt12WalletTypeSubtitle => '使用可重复报价的仅收款钱包';

  @override
  String get addBolt12WalletTitle => '添加 BOLT12 钱包';

  @override
  String get enterBolt12Input => '输入或扫描 lno 报价、bitcoin:?lno=… URI 或 BIP353 地址。';

  @override
  String get bolt12Input => 'BOLT12 支付目标';

  @override
  String get bolt12InputHint => 'lno1…、bitcoin:?lno=… 或 user@domain.com';

  @override
  String get walletNameOptional => '钱包名称（可选）';

  @override
  String get scanBolt12QrCodeTitle => '扫描 BOLT12 二维码';

  @override
  String get invalidBolt12QrCode => '此二维码不包含 BOLT12、BIP321 或 BIP353 付款目标。';

  @override
  String get pleaseEnterBolt12Input => '请输入 BOLT12 报价或 BIP353 地址。';

  @override
  String get bolt12WalletAdded => 'BOLT12 钱包添加成功！';

  @override
  String get bolt12OfferTitle => '通过 BOLT12 收款';

  @override
  String get bolt12OfferInstructions => '分享此可重复使用的报价以接收 Lightning 付款。';

  @override
  String get confirm => '确认';

  @override
  String get reviewWallet => '检查钱包';

  @override
  String get confirmWalletTitle => '确认钱包';

  @override
  String get confirmWalletDescription => '添加钱包前请检查这些信息。';

  @override
  String get walletDetailType => '钱包类型';

  @override
  String get walletDetailAddress => '地址';

  @override
  String get walletDetailDomain => '域名';

  @override
  String get walletDetailUrl => 'URL';

  @override
  String get walletDetailPublicKey => '公钥';

  @override
  String get walletDetailRelay => '中继';

  @override
  String get walletDetailRelays => '中继';

  @override
  String get walletDetailSecret => '连接密钥';

  @override
  String get walletSecretHidden => '已提供并因安全原因隐藏';

  @override
  String get walletDetailDescription => '说明';

  @override
  String get walletDetailDetails => '详情';

  @override
  String get walletDetailIssuer => '发行方';

  @override
  String get walletDetailAmount => '金额';

  @override
  String get walletDetailCurrency => '货币';

  @override
  String get walletDetailExpiry => '到期时间';

  @override
  String get walletDetailNodeId => '节点 ID';

  @override
  String get walletDetailOffer => 'BOLT12 报价';

  @override
  String get walletDetailVersion => '版本';

  @override
  String get walletDetailUnits => '支持的单位';

  @override
  String get walletDetailContact => '联系方式';

  @override
  String get walletDetailTerms => '服务条款';

  @override
  String get walletDetailMessage => '消息';

  @override
  String get walletDetailCommunityRating => '社区评分';

  @override
  String get walletDetailCommunityReviews => '近期社区评论';

  @override
  String get refreshBalance => '刷新余额';

  @override
  String get balanceRefreshed => '余额已刷新';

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
  String get cashuQuoteRecoveryTitle => '恢复铸币报价';

  @override
  String get recoverQuote => '恢复报价';

  @override
  String get enterQuoteId => '输入要恢复的铸币报价 ID。锁定密钥将从您的助记词中恢复。';

  @override
  String get quoteId => '报价 ID';

  @override
  String get quoteIdHint => '在此粘贴报价 ID';

  @override
  String get pleaseEnterQuoteId => '请输入报价 ID';

  @override
  String get cashuQuoteRecoveryStageFetchingQuote => '正在从铸币厂获取报价…';

  @override
  String get cashuQuoteRecoveryStageRecoveringKey => '正在从您的助记词中恢复锁定密钥…';

  @override
  String get cashuQuoteRecoveryStageCompletingMint => '正在完成铸币…';

  @override
  String cashuQuoteRecoveryKeyRecovered(int counter) {
    return '锁定密钥已恢复（派生计数器 $counter）';
  }

  @override
  String get cashuQuoteRecoveryCompleted => '报价已恢复，资金已添加到您的余额中';

  @override
  String get quoteRecoveryFailed => '报价恢复失败';

  @override
  String get restoreFundsFromMint => '从铸币厂恢复资金';

  @override
  String get cashuRestoreFundsTitle => '从铸币厂恢复资金';

  @override
  String get cashuRestoreDescription => '扫描铸币厂中由您的助记词派生的凭证，并将其恢复到该钱包中。';

  @override
  String get startRestore => '开始恢复';

  @override
  String get cashuRestoreStageFetchingKeysets => '正在获取铸币厂密钥集…';

  @override
  String get cashuRestoreStageScanning => '正在扫描铸币厂以查找您的资金…';

  @override
  String cashuRestoreScanProgress(int keysets, int proofs) {
    return '已扫描 $keysets 个密钥集 · 找到 $proofs 个凭证';
  }

  @override
  String get cashuRestoreStageCompleted => '恢复完成';

  @override
  String get cashuRestoreAlsoRestoresQuotes => '同时恢复待处理的铸币报价';

  @override
  String restoredFromMint(int count) {
    return '已从铸币厂恢复 $count 个凭证';
  }

  @override
  String get restoreFailed => '恢复失败';

  @override
  String get restoreFromBackup => '从备份恢复';

  @override
  String get cashuRestoreMenuTitle => '恢复与备份';

  @override
  String get cashuSeedPhraseOption => '设置助记词';

  @override
  String get cashuSeedPhraseTitle => 'Cashu 助记词';

  @override
  String get cashuSeedPhraseWarning =>
      '此助记词由所有 Cashu 钱包共享。这是您在丢失此设备后恢复资金的唯一方法。更改它会替换用于为每个 Cashu 钱包派生密钥的助记词，因此使用先前助记词收到的资金将无法再自动找到。';

  @override
  String get cashuSeedPhraseInstructions =>
      '输入您要使用的恢复短语（12、15、18、21 或 24 个单词）。仅在从您已保存的短语恢复钱包时更改助记词。';

  @override
  String get cashuSeedPhraseLabel => '助记词';

  @override
  String get cashuSeedPhraseHint => '在此粘贴您的助记词';

  @override
  String get cashuSeedPhraseConfirmChange => '我了解这会更改所有 Cashu 钱包的助记词';

  @override
  String get cashuSeedPhraseInvalid => '这看起来不是有效的助记词。请检查所有单词是否拼写正确且顺序正确。';

  @override
  String get cashuSeedPhraseUpdated => '助记词已更新。现在适用于所有 Cashu 钱包。请备份新的助记词。';

  @override
  String get cashuSeedPhraseUpdateFailed => '无法更新助记词';
}
