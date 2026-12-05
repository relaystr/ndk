import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_flutter/ndk_flutter.dart';

import '../../l10n/app_localizations.dart';
import 'n_cashu_mint_icon.dart';
import 'n_nwc_wallet_icon.dart';
import 'wallet_action_dialogs.dart';

/// Configuration for wallet type icons
class WalletIconConfig {
  /// Widget to display as the main icon (e.g., in the top left)
  final Widget? iconWidget;

  /// Widget to display as the background decoration
  /// If null, the iconWidget will be used with reduced opacity
  final Widget? backgroundWidget;

  /// Size of the main icon
  final double iconSize;

  /// Size of the background decoration
  final double backgroundSize;

  /// Opacity of the background decoration (0.0 - 1.0)
  final double backgroundOpacity;

  const WalletIconConfig({
    this.iconWidget,
    this.backgroundWidget,
    this.iconSize = 32,
    this.backgroundSize = 120,
    this.backgroundOpacity = 0.12,
  });
}

/// Individual wallet card widget used by the wallets UI.
class NWalletCard extends StatefulWidget {
  final Wallet wallet;
  final NdkFlutter ndkFlutter;
  final bool isSelected;
  final bool isDefaultForReceiving;
  final bool isDefaultForSending;
  final VoidCallback onTap;
  final VoidCallback? onDefaultWalletChanged;
  final Future<void> Function(BuildContext context, Wallet wallet)? onDelete;
  final bool showBudgetRenewalDays;

  /// Width of the card. Defaults to 280.
  final double width;

  /// Custom icon configuration for Cashu wallets
  final WalletIconConfig? cashuIcon;

  /// Custom icon configuration for NWC wallets
  final WalletIconConfig? nwcIcon;

  /// Custom icon configuration for LNURL wallets
  final WalletIconConfig? lnurlIcon;

  /// Custom icon configuration for BOLT12 wallets
  final WalletIconConfig? bolt12Icon;

  const NWalletCard({
    super.key,
    required this.wallet,
    required this.ndkFlutter,
    required this.isSelected,
    this.isDefaultForReceiving = false,
    this.isDefaultForSending = false,
    required this.onTap,
    this.onDefaultWalletChanged,
    this.onDelete,
    this.width = 280,
    this.showBudgetRenewalDays = false,
    this.cashuIcon,
    this.nwcIcon,
    this.lnurlIcon,
    this.bolt12Icon,
  });

  @override
  State<NWalletCard> createState() => _NWalletCardState();
}

class _NWalletCardState extends State<NWalletCard>
    with WalletActionDialogsMixin {
  List<Color>? _customGradientColors;
  GetBudgetResponse? _budgetResponse;
  bool _isFetchingBudget = false;
  bool _isRefreshingBalance = false;
  bool _isWalletAvailable = true;
  int _connectionCheckGeneration = 0;

  @override
  NdkFlutter get ndkFlutter => widget.ndkFlutter;

  Set<String> _nwcPermissions(NwcWallet wallet) {
    final livePermissions = wallet.connection?.permissions;
    if (livePermissions != null && livePermissions.isNotEmpty) {
      return livePermissions;
    }
    return wallet.cachedPermissions;
  }

  @override
  void initState() {
    super.initState();
    _loadCustomColor();
    _initializeNwcBalanceIfNeeded();
    _fetchBudgetIfNeeded();
    _checkWalletConnection();
  }

  Future<void> _checkWalletConnection() async {
    final generation = ++_connectionCheckGeneration;
    final walletId = widget.wallet.id;
    try {
      await widget.ndkFlutter.ndk.wallets
          .reconnectWallet(walletId)
          .timeout(const Duration(seconds: 10));
      if (mounted &&
          widget.wallet.id == walletId &&
          generation == _connectionCheckGeneration) {
        setState(() => _isWalletAvailable = true);
      }
    } catch (_) {
      if (mounted &&
          widget.wallet.id == walletId &&
          generation == _connectionCheckGeneration) {
        setState(() => _isWalletAvailable = false);
      }
    }
  }

  void _initializeNwcBalanceIfNeeded() {
    if (widget.wallet is! NwcWallet) return;
    try {
      widget.ndkFlutter.ndk.wallets.getBalance(widget.wallet.id, 'sat');
    } catch (_) {
      // Keep initialization best-effort.
    }
  }

  void _fetchBudgetIfNeeded() {
    if (widget.wallet is NwcWallet) {
      _fetchBudgetWhenReady();
    }
  }

  Future<void> _fetchBudgetWhenReady() async {
    if (widget.wallet is! NwcWallet) return;
    if (_isFetchingBudget) return;
    _isFetchingBudget = true;

    final nwcWallet = widget.wallet as NwcWallet;

    try {
      // Ensure NWC wallet balance stream is initialized.
      _initializeNwcBalanceIfNeeded();

      // Use the balance stream to detect when wallet is fully initialized.
      await for (final _
          in widget.ndkFlutter.ndk.wallets
              .getBalancesStream(nwcWallet.id)
              .take(1)
              .timeout(const Duration(seconds: 10))) {
        break;
      }

      final connection = nwcWallet.connection;
      final permissions = _nwcPermissions(nwcWallet);
      if (connection == null || permissions.isEmpty) {
        if (mounted) {
          setState(() {
            _budgetResponse = null;
          });
        }
        return;
      }

      // Check if get_budget permission is available
      if (!permissions.contains(NwcMethod.GET_BUDGET.name)) {
        if (mounted) {
          setState(() {
            _budgetResponse = null;
          });
        }
        return;
      }

      final budget = await widget.ndkFlutter.ndk.nwc.getBudget(connection);

      if (mounted) {
        setState(() {
          _budgetResponse = budget;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isWalletAvailable = false);
      }
    } finally {
      _isFetchingBudget = false;
    }
  }

  void _loadCustomColor() {
    final customColorValue = widget.wallet.metadata['cardColor'] as int?;
    if (customColorValue != null) {
      final color = Color(customColorValue);
      final hsl = HSLColor.fromColor(color);
      final lighterColor = hsl
          .withLightness((hsl.lightness + 0.2).clamp(0.0, 1.0))
          .toColor();
      _customGradientColors = [color, lighterColor];
    } else {
      _customGradientColors = null;
    }
  }

  @override
  void didUpdateWidget(NWalletCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reload color when wallet changes or is updated
    if (oldWidget.wallet.id != widget.wallet.id ||
        oldWidget.wallet.metadata['cardColor'] !=
            widget.wallet.metadata['cardColor']) {
      setState(() {
        _loadCustomColor();
      });
    }
    final isCurrentNwc = widget.wallet is NwcWallet;
    final isOldNwc = oldWidget.wallet is NwcWallet;
    final walletIdChanged = oldWidget.wallet.id != widget.wallet.id;

    if (walletIdChanged) {
      _isWalletAvailable = true;
      _checkWalletConnection();
    }

    if (isCurrentNwc) {
      _initializeNwcBalanceIfNeeded();
    }

    // Refresh budget when switching wallet OR when NWC connection/permissions changed.
    if (isCurrentNwc) {
      bool shouldRefreshBudget = walletIdChanged || !isOldNwc;

      if (!shouldRefreshBudget && isOldNwc) {
        final oldNwc = oldWidget.wallet as NwcWallet;
        final newNwc = widget.wallet as NwcWallet;
        final oldConnection = oldNwc.connection;
        final newConnection = newNwc.connection;

        final oldPermissions = _nwcPermissions(oldNwc);
        final newPermissions = _nwcPermissions(newNwc);

        final connectionChanged = oldConnection?.uri != newConnection?.uri;

        final permissionsChanged =
            oldPermissions.length != newPermissions.length ||
            oldPermissions.difference(newPermissions).isNotEmpty ||
            newPermissions.difference(oldPermissions).isNotEmpty;

        shouldRefreshBudget = connectionChanged || permissionsChanged;
      }

      if (shouldRefreshBudget) {
        _fetchBudgetWhenReady();
      }
    } else if (isOldNwc && !isCurrentNwc) {
      // Switched away from NWC wallet; clear stale budget state.
      if (_budgetResponse != null) {
        setState(() {
          _budgetResponse = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bool isCashu = widget.wallet is CashuWallet;
    final bool isNwc = widget.wallet is NwcWallet;
    final bool isLnurl = widget.wallet is LnurlWallet;
    final bool isBolt12 = widget.wallet is Bolt12Wallet;
    final bool isLnBits = widget.wallet is LnBitsWallet;
    final nwcPermissions = isNwc
        ? _nwcPermissions(widget.wallet as NwcWallet)
        : const <String>{};
    final bool canShowNwcBalance =
        !isNwc || nwcPermissions.contains(NwcMethod.GET_BALANCE.name);
    final bool showBudgetInfo = isNwc && _shouldShowBudgetInfo();
    final bool showReceiveOnlyLabel =
        (isNwc || isLnurl || isLnBits) &&
        widget.wallet.canReceive &&
        !widget.wallet.canSend;
    final bool isWalletUnavailable = !_isWalletAvailable;
    final bool isAllod =
        isNwc && (widget.wallet as NwcWallet).providerId == kAllodProviderId;

    final String walletName;
    if (isCashu) {
      final cashuWallet = widget.wallet as CashuWallet;
      // Use custom wallet.name if set, otherwise fall back to mint name
      walletName = cashuWallet.name.isNotEmpty
          ? cashuWallet.name
          : (cashuWallet.mintInfo.name ?? l10n.cashuWallet);
    } else if (isNwc) {
      walletName = (widget.wallet as NwcWallet).name;
    } else if (isLnurl) {
      walletName = (widget.wallet as LnurlWallet).name;
    } else if (isBolt12) {
      walletName = (widget.wallet as Bolt12Wallet).name;
    } else if (isLnBits) {
      walletName = (widget.wallet as LnBitsWallet).name;
    } else {
      walletName = l10n.unknownWalletType;
    }

    final String subtitle;
    if (isCashu) {
      subtitle = (widget.wallet as CashuWallet).mintUrl.replaceAll(
        'https://',
        '',
      );
    } else if (isNwc) {
      subtitle = l10n.nwcWalletSubtitle;
    } else if (isLnurl) {
      final lnurlWallet = widget.wallet as LnurlWallet;
      subtitle = lnurlWallet.identifier == lnurlWallet.name
          ? ''
          : lnurlWallet.identifier;
    } else if (isBolt12) {
      final bolt12Wallet = widget.wallet as Bolt12Wallet;
      subtitle =
          _nonEmpty(bolt12Wallet.bip353Address) ??
          _nonEmpty(bolt12Wallet.issuer) ??
          (bolt12Wallet.hasBlindedPaths
              ? l10n.bolt12PrivateOfferSubtitle
              : l10n.bolt12WalletSubtitle);
    } else if (isLnBits) {
      subtitle = (widget.wallet as LnBitsWallet).lnbitsUrl.replaceFirst(
        RegExp(r'^https?://'),
        '',
      );
    } else {
      subtitle = '';
    }
    final bool showSubtitle = !isNwc && subtitle.isNotEmpty;

    // Use custom gradient if set (immediate UI update), otherwise load from metadata
    final List<Color> gradientColors;
    if (_customGradientColors != null) {
      gradientColors = _customGradientColors!;
    } else {
      final customColorValue = widget.wallet.metadata['cardColor'] as int?;
      if (customColorValue != null) {
        final color = Color(customColorValue);
        final hsl = HSLColor.fromColor(color);
        final lighterColor = hsl
            .withLightness((hsl.lightness + 0.2).clamp(0.0, 1.0))
            .toColor();
        gradientColors = [color, lighterColor];
      } else if (isAllod) {
        gradientColors = kAllodGradientColors;
      } else {
        gradientColors = _getDefaultGradientColors(
          isCashu,
          isNwc,
          isLnurl,
          isBolt12,
          isLnBits,
        );
      }
    }
    final effectiveGradientColors = isWalletUnavailable
        ? [Colors.grey.shade700, Colors.grey.shade500]
        : gradientColors;
    final Color shadowColor = effectiveGradientColors[0];

    // Determine icon configuration based on wallet type
    final WalletIconConfig iconConfig;
    final String? defaultAssetName;
    final IconData fallbackIcon;
    if (isCashu) {
      iconConfig = widget.cashuIcon ?? const WalletIconConfig();
      defaultAssetName = 'cashu.png';
      fallbackIcon = Icons.account_balance_wallet;
    } else if (isNwc) {
      iconConfig = widget.nwcIcon ?? const WalletIconConfig();
      defaultAssetName = 'nwc.png';
      fallbackIcon = Icons.cloud;
    } else if (isLnurl) {
      iconConfig = widget.lnurlIcon ?? const WalletIconConfig();
      defaultAssetName = null; // LNURL uses bolt icon, not PNG
      fallbackIcon = Icons.bolt;
    } else if (isBolt12) {
      iconConfig = widget.bolt12Icon ?? const WalletIconConfig();
      defaultAssetName = null;
      fallbackIcon = Icons.electric_bolt;
    } else if (isLnBits) {
      iconConfig = const WalletIconConfig();
      defaultAssetName = null;
      fallbackIcon = Icons.bolt;
    } else {
      iconConfig = const WalletIconConfig();
      defaultAssetName = 'wallet.png';
      fallbackIcon = Icons.wallet;
    }

    // Build main icon widget (full color, not monochromatic)
    final Widget mainIcon =
        iconConfig.iconWidget ??
        (isCashu
            ? NCashuMintIcon(
                wallet: widget.wallet as CashuWallet,
                size: iconConfig.iconSize,
              )
            : isNwc
            ? NNwcWalletIcon(
                wallet: widget.wallet as NwcWallet,
                size: iconConfig.iconSize,
              )
            : isLnBits
            ? NLnBitsIcon(size: iconConfig.iconSize)
            : defaultAssetName != null
            ? Image.asset(
                'assets/images/$defaultAssetName',
                package: 'ndk_flutter',
                width: iconConfig.iconSize,
                height: iconConfig.iconSize,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    fallbackIcon,
                    color: Colors.white,
                    size: iconConfig.iconSize,
                  );
                },
              )
            : Icon(
                fallbackIcon,
                color: Colors.white,
                size: iconConfig.iconSize,
              ));

    // Build background widget
    final Widget backgroundWidget =
        iconConfig.backgroundWidget ??
        (isAllod
            // Allod's A as the watermark, in place of the NWC plug.
            ? Image.asset(
                'assets/images/allod_glyph.png',
                package: 'ndk_flutter',
                width: iconConfig.backgroundSize,
                height: iconConfig.backgroundSize,
                color: Colors.white.withAlpha(
                  (iconConfig.backgroundOpacity * 255).round(),
                ),
              )
            : isLnBits
            ? Opacity(
                opacity: iconConfig.backgroundOpacity,
                child: NLnBitsIcon(size: iconConfig.backgroundSize),
              )
            : defaultAssetName != null
            ? Image.asset(
                'assets/images/$defaultAssetName',
                package: 'ndk_flutter',
                width: iconConfig.backgroundSize,
                height: iconConfig.backgroundSize,
                color: Colors.white.withAlpha(
                  (iconConfig.backgroundOpacity * 255).round(),
                ),
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    fallbackIcon,
                    size: iconConfig.backgroundSize,
                    color: Colors.white.withAlpha(30),
                  );
                },
              )
            : Icon(
                fallbackIcon,
                size: iconConfig.backgroundSize,
                color: Colors.white.withAlpha(30),
              ));

    const unavailableColorFilter = ColorFilter.matrix(<double>[
      0.2126,
      0.7152,
      0.0722,
      0,
      0,
      0.2126,
      0.7152,
      0.0722,
      0,
      0,
      0.2126,
      0.7152,
      0.0722,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
    ]);
    final effectiveMainIcon = isWalletUnavailable
        ? ColorFiltered(colorFilter: unavailableColorFilter, child: mainIcon)
        : mainIcon;
    final effectiveBackgroundWidget = isWalletUnavailable
        ? ColorFiltered(
            colorFilter: unavailableColorFilter,
            child: backgroundWidget,
          )
        : backgroundWidget;

    return GestureDetector(
      onTap: isWalletUnavailable ? null : widget.onTap,
      child: Container(
        width: widget.width,
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: effectiveGradientColors,
          ),
          boxShadow: [
            BoxShadow(
              color: shadowColor.withAlpha(100),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
          border: widget.isSelected
              ? Border.all(color: Colors.white, width: 3)
              : null,
        ),
        child: Stack(
          children: [
            Positioned(right: -20, top: -20, child: effectiveBackgroundWidget),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      effectiveMainIcon,
                      if (showReceiveOnlyLabel)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12, right: 28),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Tooltip(
                                message: l10n.receiveOnlyWallet,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(32),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.lock_outline,
                                        color: Colors.white,
                                        size: 12,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          l10n.receiveOnlyWallet,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      // if (widget.isSelected)
                      //   Container(
                      //     margin: const EdgeInsets.only(right: 32),
                      //     padding: const EdgeInsets.symmetric(
                      //       horizontal: 8,
                      //       vertical: 4,
                      //     ),
                      //     decoration: BoxDecoration(
                      //       color: Colors.white.withAlpha(200),
                      //       borderRadius: BorderRadius.circular(12),
                      //     ),
                      //     child: Text(
                      //       l10n.selected,
                      //       style: const TextStyle(
                      //         color: Colors.black87,
                      //         fontSize: 10,
                      //         fontWeight: FontWeight.bold,
                      //       ),
                      //     ),
                      //   ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        walletName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (showSubtitle) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: Colors.white.withAlpha(200),
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      SizedBox(height: showBudgetInfo ? 4 : 16),
                      isWalletUnavailable
                          ? _buildUnavailableInfo(context)
                          : isLnurl
                          ? _buildLnurlInfo(
                              context,
                              widget.wallet as LnurlWallet,
                            )
                          : isBolt12
                          ? _buildBolt12Info(
                              context,
                              widget.wallet as Bolt12Wallet,
                            )
                          : (canShowNwcBalance
                                ? _buildBalance(context)
                                : const SizedBox.shrink()),
                      if (showBudgetInfo) _buildBudgetInfo(context),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              right: 4,
              top: 4,
              child: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white70),
                itemBuilder: (context) {
                  final bool isCashuWallet = widget.wallet is CashuWallet;
                  final reclaimable = isCashuWallet
                      ? reclaimablePending(
                          widget
                                  .ndkFlutter
                                  .ndk
                                  .cashu
                                  .pendingTransactions
                                  .valueOrNull ??
                              const <CashuWalletTransaction>[],
                          mintUrl: (widget.wallet as CashuWallet).mintUrl,
                        )
                      : const <CashuWalletTransaction>[];

                  // Send / Receive / Reclaim section, enabled per capability.
                  final actionItems = <PopupMenuEntry<String>>[
                    PopupMenuItem(
                      value: 'send',
                      enabled: !isWalletUnavailable && widget.wallet.canSend,
                      child: Row(
                        children: [
                          const Icon(Icons.send, size: 20),
                          const SizedBox(width: 8),
                          Text(l10n.send),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'receive',
                      enabled: !isWalletUnavailable && widget.wallet.canReceive,
                      child: Row(
                        children: [
                          const Icon(Icons.download, size: 20),
                          const SizedBox(width: 8),
                          Text(l10n.receive),
                        ],
                      ),
                    ),
                    if (isCashuWallet)
                      PopupMenuItem(
                        value: 'reclaim',
                        enabled: !isWalletUnavailable && reclaimable.isNotEmpty,
                        child: Row(
                          children: [
                            const Icon(Icons.replay, size: 20),
                            const SizedBox(width: 8),
                            Text(l10n.reclaimPendingFunds),
                          ],
                        ),
                      ),
                    if (isCashuWallet)
                      PopupMenuItem(
                        value: 'cashu_restore',
                        child: Row(
                          children: [
                            const Icon(Icons.restore, size: 20),
                            const SizedBox(width: 8),
                            Text(l10n.restore),
                          ],
                        ),
                      ),
                  ];

                  final defaultItems = <PopupMenuEntry<String>>[
                    if (widget.wallet.canReceive)
                      PopupMenuItem(
                        value: 'set_default_receive',
                        enabled:
                            !isWalletUnavailable &&
                            !widget.isDefaultForReceiving,
                        child: Row(
                          children: [
                            Icon(
                              widget.isDefaultForReceiving
                                  ? Icons.check_circle
                                  : Icons.call_received,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              widget.isDefaultForReceiving
                                  ? l10n.defaultForReceiving
                                  : l10n.setAsDefaultForReceiving,
                              style: widget.isDefaultForReceiving
                                  ? const TextStyle(color: Colors.grey)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    if (widget.wallet.canSend)
                      PopupMenuItem(
                        value: 'set_default_send',
                        enabled:
                            !isWalletUnavailable && !widget.isDefaultForSending,
                        child: Row(
                          children: [
                            Icon(
                              widget.isDefaultForSending
                                  ? Icons.check_circle
                                  : Icons.call_made,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              widget.isDefaultForSending
                                  ? l10n.defaultForSending
                                  : l10n.setAsDefaultForSending,
                              style: widget.isDefaultForSending
                                  ? const TextStyle(color: Colors.grey)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                  ];

                  return [
                    ...actionItems,
                    const PopupMenuDivider(),
                    ...defaultItems,
                    if (defaultItems.isNotEmpty) const PopupMenuDivider(),
                    PopupMenuItem(
                      value: 'rename',
                      child: Row(
                        children: [
                          const Icon(Icons.edit, size: 20),
                          const SizedBox(width: 8),
                          Text(l10n.renameWallet),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'color',
                      child: Row(
                        children: [
                          const Icon(Icons.palette, size: 20),
                          const SizedBox(width: 8),
                          Text(l10n.pickColor),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.deleteWallet,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ];
                },
                onSelected: (value) async {
                  switch (value) {
                    case 'send':
                      showSendDialog(context, widget.wallet);
                      break;
                    case 'receive':
                      showReceiveFlow(context, widget.wallet);
                      break;
                    case 'reclaim':
                      await showReclaimPending(
                        context,
                        widget.wallet as CashuWallet,
                      );
                      break;
                    case 'cashu_restore':
                      await _showCashuRestoreOptions();
                      break;
                    case 'set_default_receive':
                      widget.ndkFlutter.ndk.wallets
                          .setDefaultWalletForReceiving(widget.wallet.id);
                      widget.onDefaultWalletChanged?.call();
                      break;
                    case 'set_default_send':
                      widget.ndkFlutter.ndk.wallets.setDefaultWalletForSending(
                        widget.wallet.id,
                      );
                      widget.onDefaultWalletChanged?.call();
                      break;
                    case 'rename':
                      await _showRenameDialog(context);
                      break;
                    case 'color':
                      await _showColorPickerDialog(context);
                      break;
                    case 'delete':
                      final handler = widget.onDelete;
                      if (handler != null) {
                        await handler(context, widget.wallet);
                      } else {
                        await _defaultDeleteHandler(context);
                      }
                      break;
                  }
                },
              ),
            ),
            if (widget.isDefaultForReceiving || widget.isDefaultForSending)
              Positioned(right: 50, top: -1, child: _buildDefaultRibbons()),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultRibbons() {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.isDefaultForReceiving)
          _buildDefaultRibbonTag(
            icon: Icons.call_received,
            tooltipMessage: l10n.defaultWalletForReceivingTooltip,
          ),
        if (widget.isDefaultForReceiving && widget.isDefaultForSending)
          const SizedBox(width: 6),
        if (widget.isDefaultForSending)
          _buildDefaultRibbonTag(
            icon: Icons.call_made,
            tooltipMessage: l10n.defaultWalletForSendingTooltip,
          ),
      ],
    );
  }

  Widget _buildDefaultRibbonTag({
    required IconData icon,
    required String tooltipMessage,
  }) {
    const Color ribbonColor = Color(0xFFcccccc);
    const Color foldColor = Color(0xFFEDEDED);
    const Color borderColor = Colors.black;
    const Color iconColor = Colors.black;

    return Tooltip(
      message: tooltipMessage,
      triggerMode: TooltipTriggerMode.tap,
      waitDuration: const Duration(milliseconds: 200),
      child: SizedBox(
        width: 20,
        height: 48,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: 0,
              left: 2,
              right: 2,
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: foldColor,
                  border: Border.all(color: borderColor, width: 1),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(2),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 1,
              left: 0,
              right: 0,
              child: SizedBox(
                height: 42,
                child: CustomPaint(
                  painter: const _RibbonPainter(
                    fillColor: ribbonColor,
                    borderColor: borderColor,
                  ),
                  child: Align(
                    alignment: const Alignment(0, -0.08),
                    child: Icon(icon, size: 12, color: iconColor),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Color> _getDefaultGradientColors(
    bool isCashu,
    bool isNwc,
    bool isLnurl,
    bool isBolt12,
    bool isLnBits,
  ) {
    if (isCashu) {
      return [const Color(0xFF7F38CA), const Color(0xFF9B5AD8)];
    } else if (isNwc) {
      return [
        const Color.fromRGBO(137, 127, 255, 1.0),
        const Color.fromRGBO(160, 153, 255, 1.0),
      ];
    } else if (isLnurl) {
      return [const Color(0xFFFFB300), const Color(0xFFFFC107)];
    } else if (isBolt12) {
      return [const Color(0xFF1B5E20), const Color(0xFF43A047)];
    } else if (isLnBits) {
      return [const Color(0xFF21172F), const Color(0xFF3B2853)];
    } else {
      return [Colors.grey[700]!, Colors.grey[400]!];
    }
  }

  Future<void> _showRenameDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final nameController = TextEditingController(text: widget.wallet.name);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    final String? newName = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.renameWallet),
          content: TextField(
            controller: nameController,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: l10n.walletName,
              hintText: l10n.walletNameHint,
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, nameController.text.trim()),
              child: Text(l10n.save),
            ),
          ],
        );
      },
    );

    if (newName != null &&
        newName.isNotEmpty &&
        newName != widget.wallet.name) {
      try {
        setState(() {
          widget.wallet.name = newName;
        });
        await widget.ndkFlutter.ndk.wallets.addWallet(widget.wallet);
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(l10n.walletRenamed),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(l10n.error(e.toString())),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showColorPickerDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;

    final List<Color> presetColors = [
      const Color(0xFF7F38CA), // Cashu purple
      const Color(0xFF9B5AD8), // Light purple
      const Color.fromRGBO(137, 127, 255, 1.0), // NWC blue
      const Color.fromRGBO(160, 153, 255, 1.0), // Light blue
      const Color(0xFFFFB300), // LNURL amber
      const Color(0xFFFFC107), // Amber light
      Colors.red,
      Colors.pink,
      Colors.purple,
      Colors.deepPurple,
      Colors.indigo,
      Colors.blue,
      Colors.lightBlue,
      Colors.cyan,
      Colors.teal,
      Colors.green,
      Colors.lightGreen,
      Colors.lime,
      Colors.yellow,
      Colors.orange,
      Colors.deepOrange,
      Colors.brown,
      Colors.grey,
      Colors.blueGrey,
    ];

    Color selectedColor = presetColors[0];

    final Color? result = await showDialog<Color>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(l10n.pickColor),
              content: SizedBox(
                width: double.maxFinite,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: presetColors.map((color) {
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedColor = color;
                        });
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(20),
                          border: selectedColor == color
                              ? Border.all(color: Colors.white, width: 3)
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(50),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.cancel),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, selectedColor),
                  child: Text(l10n.save),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      setState(() {
        // Create a gradient from the selected color to a lighter version
        final hsl = HSLColor.fromColor(result);
        final lighterColor = hsl
            .withLightness((hsl.lightness + 0.2).clamp(0.0, 1.0))
            .toColor();
        _customGradientColors = [result, lighterColor];
      });

      // Save color to wallet metadata by creating updated wallet
      try {
        final updatedMetadata = Map<String, dynamic>.from(
          widget.wallet.metadata,
        );
        updatedMetadata['cardColor'] = result.toARGB32();

        Wallet updatedWallet;
        if (widget.wallet is CashuWallet) {
          final w = widget.wallet as CashuWallet;
          updatedWallet = CashuWallet(
            id: w.id,
            name: w.name,
            supportedUnits: w.supportedUnits,
            mintUrl: w.mintUrl,
            mintInfo: w.mintInfo,
            metadata: updatedMetadata,
          );
        } else if (widget.wallet is NwcWallet) {
          final w = widget.wallet as NwcWallet;
          updatedWallet = NwcWallet(
            id: w.id,
            name: w.name,
            supportedUnits: w.supportedUnits,
            nwcUrl: w.nwcUrl,
            providerId: w.providerId,
            metadata: updatedMetadata,
          );
        } else if (widget.wallet is LnurlWallet) {
          final w = widget.wallet as LnurlWallet;
          updatedWallet = LnurlWallet(
            id: w.id,
            name: w.name,
            supportedUnits: w.supportedUnits,
            identifier: w.identifier,
            lnurlPayUrl: w.lnurlPayUrl,
            minSendable: w.minSendable,
            maxSendable: w.maxSendable,
            metadataFetchedAt: w.metadataFetchedAt,
            metadata: updatedMetadata,
          );
        } else if (widget.wallet is Bolt12Wallet) {
          final w = widget.wallet as Bolt12Wallet;
          updatedWallet = Bolt12Wallet(
            id: w.id,
            name: w.name,
            supportedUnits: w.supportedUnits,
            offer: w.offer,
            source: w.source,
            bip353Address: w.bip353Address,
            description: w.description,
            nodeId: w.nodeId,
            amount: w.amount,
            issuer: w.issuer,
            currency: w.currency,
            expiresAt: w.expiresAt,
            quantityMax: w.quantityMax,
            hasBlindedPaths: w.hasBlindedPaths,
            metadata: updatedMetadata,
          );
        } else {
          throw UnsupportedError('Unknown wallet type');
        }

        await widget.ndkFlutter.ndk.wallets.addWallet(updatedWallet);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to save color: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  /// Shows the restore/backup options sheet for the current Cashu wallet. The
  /// card menu exposes a single "Restore" entry (see the `cashu_restore` menu
  /// value) which reveals all restore options here: backup, restore from
  /// backup, recover quote, restore funds from mint and seed phrase override.
  Future<void> _showCashuRestoreOptions() async {
    final l10n = AppLocalizations.of(context)!;
    final wallet = widget.wallet as CashuWallet;

    final String? option = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        Widget optionTile({
          required IconData icon,
          required String label,
          required String value,
        }) {
          return ListTile(
            leading: Icon(icon),
            title: Text(label),
            onTap: () => Navigator.of(sheetContext).pop(value),
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(
                  l10n.cashuRestoreMenuTitle,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
              ),
              optionTile(
                icon: Icons.backup,
                label: l10n.backup,
                value: 'backup',
              ),
              optionTile(
                icon: Icons.settings_backup_restore,
                label: l10n.restoreFromBackup,
                value: 'restore',
              ),
              optionTile(
                icon: Icons.find_in_page,
                label: l10n.recoverQuote,
                value: 'recover_quote',
              ),
              optionTile(
                icon: Icons.cloud_sync,
                label: l10n.restoreFundsFromMint,
                value: 'restore_funds',
              ),
              optionTile(
                icon: Icons.key,
                label: l10n.cashuSeedPhraseOption,
                value: 'seed_phrase',
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (!mounted || option == null) return;
    switch (option) {
      case 'backup':
        showBackupDialog(context, wallet);
        break;
      case 'restore':
        showRestoreDialog(context, wallet);
        break;
      case 'recover_quote':
        await showCashuQuoteRecoveryDialog(
          context,
          ndkFlutter,
          defaultMintUrl: wallet.mintUrl,
        );
        break;
      case 'restore_funds':
        await showCashuRestoreDialog(
          context,
          ndkFlutter,
          defaultMintUrl: wallet.mintUrl,
        );
        break;
      case 'seed_phrase':
        await showCashuSeedPhraseDialog(context, ndkFlutter);
        break;
    }
  }

  Widget _buildLnurlInfo(BuildContext context, LnurlWallet lnWallet) {
    final l10n = AppLocalizations.of(context)!;
    if (lnWallet.minSendable != null && lnWallet.maxSendable != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.receiveRange(
              lnWallet.minSendable! ~/ 1000,
              lnWallet.maxSendable! ~/ 1000,
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      );
    }

    return Text(
      l10n.limitsUnavailable,
      style: TextStyle(color: Colors.white.withAlpha(200), fontSize: 12),
    );
  }

  Widget _buildBolt12Info(BuildContext context, Bolt12Wallet wallet) {
    final l10n = AppLocalizations.of(context)!;
    final description = _nonEmpty(wallet.description);
    final summary = <String>[
      l10n.receiveOnlyWallet,
      _formatBolt12Amount(context, wallet),
      if (wallet.hasBlindedPaths) l10n.blindedRoute,
      if (wallet.expiresAt != null)
        l10n.bolt12Expires(
          DateFormat.yMd(Localizations.localeOf(context).toString()).format(
            DateTime.fromMillisecondsSinceEpoch(
              wallet.expiresAt! * 1000,
              isUtc: true,
            ).toLocal(),
          ),
        ),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          description ?? _shortBolt12Offer(wallet.offer),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          summary,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.white.withAlpha(200), fontSize: 12),
        ),
      ],
    );
  }

  String _formatBolt12Amount(BuildContext context, Bolt12Wallet wallet) {
    final l10n = AppLocalizations.of(context)!;
    final rawAmount = _nonEmpty(wallet.amount);
    final amount = rawAmount == null ? null : int.tryParse(rawAmount);
    if (rawAmount == null || amount == 0) return l10n.anyAmount;

    final formatter = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    final formattedAmount = amount == null
        ? rawAmount
        : formatter.format(amount);
    final currency = _nonEmpty(wallet.currency);
    if (currency != null) {
      return l10n.fromCurrencyAmount(formattedAmount, currency.toUpperCase());
    }
    if (amount != null && amount % 1000 == 0) {
      return l10n.fromAmountSats(formatter.format(amount ~/ 1000));
    }
    return l10n.fromAmountMsats(formattedAmount);
  }

  String _shortBolt12Offer(String offer) {
    if (offer.length <= 18) return offer;
    return '${offer.substring(0, 9)}…${offer.substring(offer.length - 6)}';
  }

  String? _nonEmpty(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  Widget _buildUnavailableInfo(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        const Icon(Icons.cloud_off_outlined, color: Colors.white, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            l10n.walletUnreachable,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withAlpha(220),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.retry,
          color: Colors.white,
          visualDensity: VisualDensity.compact,
          onPressed: _isRefreshingBalance ? null : _refreshBalance,
          icon: _isRefreshingBalance
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _buildBalance(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final numberFormatter = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    final isCompactNwc = widget.wallet is NwcWallet && _shouldShowBudgetInfo();
    final balanceFontSize = isCompactNwc ? 24.0 : 28.0;
    final unitFontSize = isCompactNwc ? 12.0 : 14.0;
    return StreamBuilder<List<WalletBalance>>(
      stream: widget.ndkFlutter.ndk.wallets.getBalancesStream(widget.wallet.id),
      builder: (context, snapshot) {
        final balances = snapshot.data ?? [];
        final satBalance = balances
            .firstWhere(
              (b) => b.unit == 'sat',
              orElse: () => WalletBalance(
                walletId: widget.wallet.id,
                unit: 'sat',
                amount: 0,
              ),
            )
            .amount;

        return Row(
          children: [
            Text(
              numberFormatter.format(satBalance),
              style: TextStyle(
                color: Colors.white,
                fontSize: balanceFontSize,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              l10n.sats,
              style: TextStyle(
                color: Colors.white.withAlpha(200),
                fontSize: unitFontSize,
              ),
            ),
            if (widget.wallet is LnBitsWallet ||
                widget.wallet is NwcWallet) ...[
              const Spacer(),
              IconButton(
                tooltip: l10n.refreshBalance,
                color: Colors.white,
                visualDensity: VisualDensity.compact,
                onPressed: _isRefreshingBalance ? null : _refreshBalance,
                icon: _isRefreshingBalance
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.refresh),
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _refreshBalance() async {
    final generation = ++_connectionCheckGeneration;
    final walletId = widget.wallet.id;
    final wasUnavailable = !_isWalletAvailable;
    setState(() => _isRefreshingBalance = true);
    try {
      await widget.ndkFlutter.ndk.wallets
          .reconnectWallet(walletId)
          .timeout(const Duration(seconds: 10));
      final canRefreshBalance =
          widget.wallet is LnBitsWallet ||
          (widget.wallet is NwcWallet &&
              _nwcPermissions(widget.wallet as NwcWallet)
                  .contains(NwcMethod.GET_BALANCE.name));
      if (canRefreshBalance) {
        await widget.ndkFlutter.ndk.wallets
            .refreshBalance(walletId)
            .timeout(const Duration(seconds: 10));
      }
      if (mounted &&
          widget.wallet.id == walletId &&
          generation == _connectionCheckGeneration) {
        setState(() => _isWalletAvailable = true);
        final l10n = AppLocalizations.of(context)!;
        displaySuccess(
          wasUnavailable
              ? l10n.walletConnectionConnected(widget.wallet.name)
              : l10n.balanceRefreshed,
        );
      }
    } catch (error) {
      if (mounted &&
          widget.wallet.id == walletId &&
          generation == _connectionCheckGeneration) {
        setState(() => _isWalletAvailable = false);
        displayError(error.toString());
      }
    } finally {
      if (mounted) setState(() => _isRefreshingBalance = false);
    }
  }

  bool _shouldShowBudgetInfo() {
    final budget = _budgetResponse;
    if (budget == null) return false;
    return !(budget.usedBudget == 0 && budget.totalBudget == 0);
  }

  Widget _buildBudgetInfo(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final budget = _budgetResponse!;

    final usedSats = budget.usedBudget ~/ 1000;
    final totalSats = budget.totalBudget ~/ 1000;
    final progress = totalSats > 0 ? usedSats / totalSats : 0.0;

    String renewalText;
    if (budget.renewalPeriod == BudgetRenewalPeriod.never) {
      renewalText = '';
    } else {
      String periodText;
      switch (budget.renewalPeriod) {
        case BudgetRenewalPeriod.daily:
          periodText = l10n.budgetDaily;
          break;
        case BudgetRenewalPeriod.weekly:
          periodText = l10n.budgetWeekly;
          break;
        case BudgetRenewalPeriod.monthly:
          periodText = l10n.budgetMonthly;
          break;
        case BudgetRenewalPeriod.yearly:
          periodText = l10n.budgetYearly;
          break;
        default:
          periodText = '';
      }

      if (widget.showBudgetRenewalDays && budget.renewsAt != null) {
        final renewsAt = DateTime.fromMillisecondsSinceEpoch(
          budget.renewsAt! * 1000,
        );
        final now = DateTime.now();
        final daysUntilRenewal = renewsAt.difference(now).inDays;

        if (daysUntilRenewal > 0) {
          renewalText = periodText.isNotEmpty
              ? '${l10n.budgetRenewsIn(daysUntilRenewal)} ($periodText)'
              : '';
        } else {
          renewalText = periodText;
        }
      } else {
        renewalText = periodText;
      }
    }
    final bool showRenewalText = renewalText.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(1.5),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            backgroundColor: Colors.white.withAlpha(50),
            valueColor: AlwaysStoppedAnimation<Color>(
              progress > 0.9 ? Colors.red[300]! : Colors.white.withAlpha(200),
            ),
            minHeight: 3,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                l10n.budgetUsedOf(usedSats, totalSats),
                style: TextStyle(
                  color: Colors.white.withAlpha(200),
                  fontSize: 9,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (showRenewalText) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  renewalText,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.white.withAlpha(200),
                    fontSize: 9,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
        // Text(
        //   renewalText,
        //   style: TextStyle(color: Colors.white.withAlpha(200), fontSize: 9),
        //   maxLines: 1,
        //   overflow: TextOverflow.ellipsis,
        // ),
      ],
    );
  }

  Future<void> _defaultDeleteHandler(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final wallets = widget.ndkFlutter.ndk.wallets;
    final walletId = widget.wallet.id;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(l10n.deleteWalletConfirmation),
          content: Text(l10n.deleteWalletConfirmationMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              child: Text(l10n.delete),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await wallets.removeWallet(walletId);
    } catch (e) {
      if (!scaffoldMessenger.mounted) return;
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(l10n.error(e.toString())),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _RibbonPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  const _RibbonPainter({required this.fillColor, required this.borderColor});

  @override
  void paint(Canvas canvas, Size size) {
    final notchDepth = size.height * 0.2;
    final notchHalfWidth = size.width * 0.28;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo((size.width / 2) + notchHalfWidth, size.height)
      ..lineTo(size.width / 2, size.height - notchDepth)
      ..lineTo((size.width / 2) - notchHalfWidth, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawShadow(path, Colors.black.withAlpha(150), 2.5, false);

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _RibbonPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor;
  }
}
