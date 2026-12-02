import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mse_market_connect/core/services/ad_service.dart';
import 'package:mse_market_connect/core/services/portfolio_service.dart';
import 'package:mse_market_connect/core/services/subscription_service.dart';
import 'package:mse_market_connect/core/services/trade_order_service.dart';
import 'package:mse_market_connect/core/theme/app_theme.dart';
import 'package:mse_market_connect/features/brokers/presentation/broker_list_screen.dart';
import 'package:mse_market_connect/features/learning/presentation/learning_screen.dart';
import 'package:mse_market_connect/features/market/presentation/market_screen.dart';
import 'package:mse_market_connect/features/market/presentation/my_alerts_screen.dart';
import 'package:mse_market_connect/features/profile/presentation/settings_screen.dart';
import 'package:mse_market_connect/features/profile/presentation/support_screen.dart';
import 'package:mse_market_connect/features/profile/presentation/upgrade_screen.dart';
import 'package:mse_market_connect/features/trade/presentation/my_orders_screen.dart';
import 'package:mse_market_connect/features/trade/presentation/order_detail_screen.dart';
import 'package:mse_market_connect/features/home/presentation/widgets/ad_carousel.dart';
import 'package:mse_market_connect/shared/models/ad_model.dart';
import 'package:mse_market_connect/shared/models/holding_model.dart';
import 'package:mse_market_connect/shared/models/trade_order_model.dart';
import 'package:mse_market_connect/shared/widgets/company_logo.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final _portfolioService = PortfolioService();
  final _orderService = TradeOrderService();
  final _tickerKey = GlobalKey<_StockPriceTickerState>();
  UniqueKey _adPanelKey = UniqueKey();

  bool _isPremium = false;
  bool _expanded = false;
  bool _hideBalances = false;
  bool _loadingPortfolio = true;

  List<HoldingModel> _holdings = [];
  List<TradeOrderModel> _recentOrders = [];
  RealtimeChannel? _stocksChannel;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    _checkPremiumStatus();
    _loadPortfolioData();
    _listenStocksRealtime();
  }

  @override
  void dispose() {
    if (_stocksChannel != null) {
      Supabase.instance.client.removeChannel(_stocksChannel!);
    }
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _hideBalances = prefs.getBool('hide_balances') ?? false;
    });
  }

  Future<void> _toggleHideBalances() async {
    final newVal = !_hideBalances;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hide_balances', newVal);
    if (!mounted) return;
    setState(() => _hideBalances = newVal);
  }

  Future<void> _checkPremiumStatus() async {
    try {
      final sub = await SubscriptionService().getOrCreateMySubscription();
      if (!mounted) return;
      setState(() {
        _isPremium = sub.isPremium;
      });
    } catch (_) {}
  }

  Future<void> _loadPortfolioData() async {
    try {
      final h = await _portfolioService.getMyHoldings();
      final o = await _orderService.getMyOrders(limit: 5);
      if (!mounted) return;
      setState(() {
        _holdings = h;
        _recentOrders = o;
        _loadingPortfolio = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingPortfolio = false);
    }
  }

  void _listenStocksRealtime() {
    _stocksChannel = Supabase.instance.client
        .channel('home-portfolio-live')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'stocks',
          callback: (payload) {
            final rec = payload.newRecord;
            if (rec.isEmpty) return;
            final symbol = (rec['symbol'] ?? '').toString().toUpperCase();
            if (symbol.isEmpty) return;
            final idx = _holdings.indexWhere((h) => h.symbol == symbol);
            if (idx == -1) return;
            final price = (rec['price'] as num?)?.toDouble();
            final chg = (rec['change_percent'] as num?)?.toDouble();
            if (!mounted) return;
            setState(() {
              final updated = _holdings[idx].copyWith(
                currentPrice: price ?? _holdings[idx].currentPrice,
                changePercent: chg ?? _holdings[idx].changePercent,
              );
              final copy = [..._holdings];
              copy[idx] = updated;
              _holdings = copy;
            });
          },
        )
        .subscribe();
  }

  Future<void> _handleRefresh() async {
    await Future.wait([
      _tickerKey.currentState?.refresh() ?? Future.value(),
      _checkPremiumStatus(),
      _loadPortfolioData(),
    ]);
    if (mounted) {
      setState(() {
        _adPanelKey = UniqueKey();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final actions = <_QuickActionItem>[
      _QuickActionItem(
        icon: Icons.show_chart_rounded,
        label: 'Market',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MarketScreen()),
        ),
      ),
      _QuickActionItem(
        icon: Icons.star_rounded,
        label: 'Watchlist',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MyAlertsScreen()),
        ),
      ),
      _QuickActionItem(
        icon: Icons.receipt_long_rounded,
        label: 'Orders',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MyOrdersScreen()),
        ),
      ),
      _QuickActionItem(
        icon: Icons.business_center_rounded,
        label: 'Brokers',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const BrokerListScreen()),
        ),
      ),
      _QuickActionItem(
        icon: Icons.school_rounded,
        label: 'Learn',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LearningScreen()),
        ),
      ),
      _QuickActionItem(
        icon: Icons.settings_outlined,
        label: 'Settings',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SettingsScreen()),
        ),
      ),
      _QuickActionItem(
        icon: Icons.support_agent_rounded,
        label: 'Support',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SupportScreen()),
        ),
      ),
    ];

    final shownActions = _expanded ? actions : actions.take(4).toList();

    // Calculate portfolio totals
    final totalValue = _holdings.fold<double>(0, (s, h) => s + h.marketValue);
    final totalCost = _holdings.fold<double>(0, (s, h) => s + h.totalCost);
    final totalGain = totalValue - totalCost;
    final totalGainPct = totalCost > 0 ? (totalGain / totalCost) * 100 : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MSE Market Connect'),
        actions: [
          IconButton(
            icon: Icon(_hideBalances ? Icons.visibility_off : Icons.visibility),
            tooltip: _hideBalances ? 'Show balances' : 'Hide balances',
            onPressed: _toggleHideBalances,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: _handleRefresh,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Animated Upgrade banner (hides if already premium)
            AnimatedSlide(
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              offset: _isPremium ? const Offset(0, -1.2) : Offset.zero,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: _isPremium ? 0.0 : 1.0,
                child: _PremiumBanner(
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const UpgradeScreen()),
                    );
                    _checkPremiumStatus();
                  },
                ),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _handleRefresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  children: [
                    // 1. Stock Price Marquee Ticker (Stocks ONLY)
                    _StockPriceTicker(key: _tickerKey),
                    const SizedBox(height: 16),

                    // 2. Investor Portfolio Card
                    if (_loadingPortfolio)
                      Container(
                        height: 140,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(),
                      )
                    else
                      _TotalValueCard(
                        value: totalValue,
                        gain: totalGain,
                        gainPercent: totalGainPct,
                        hide: _hideBalances,
                      ),
                    const SizedBox(height: 18),

                    // 3. Quick Actions Header & Grid
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Quick Actions',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        TextButton(
                          onPressed: () => setState(() => _expanded = !_expanded),
                          child: Text(_expanded ? 'Show Less' : 'View All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _QuickActionsGrid(
                      key: ValueKey(shownActions.length),
                      actions: shownActions,
                    ),
                    const SizedBox(height: 20),

                    // 4. Ad Carousel
                    _AdPanel(key: _adPanelKey),
                    const SizedBox(height: 24),

                    // 5. My Holdings Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _SectionHeader(title: 'My Holdings'),
                        if (_holdings.isNotEmpty)
                          Text(
                            '${_holdings.length} stocks',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_holdings.isEmpty && !_loadingPortfolio)
                      const _EmptyCard(
                        icon: Icons.account_balance_wallet_outlined,
                        message: 'No shares owned yet.\nExplore the Market tab to start trading.',
                      )
                    else
                      ..._holdings.map((h) => _HoldingCard(
                            holding: h,
                            hideBalances: _hideBalances,
                          )),
                    const SizedBox(height: 24),

                    // 6. Recent Orders Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _SectionHeader(title: 'Recent Orders'),
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const MyOrdersScreen()),
                          ),
                          child: const Text('View All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (_recentOrders.isEmpty && !_loadingPortfolio)
                      const _EmptyCard(
                        icon: Icons.receipt_outlined,
                        message: 'No orders placed yet.\nYour orders will appear here.',
                      )
                    else
                      ..._recentOrders.map((o) => _OrderCard(order: o)),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Total Value Card ──────────────────────────────────────────
class _TotalValueCard extends StatelessWidget {
  final double value;
  final double gain;
  final double gainPercent;
  final bool hide;

  const _TotalValueCard({
    required this.value,
    required this.gain,
    required this.gainPercent,
    required this.hide,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = gain >= 0;
    final gainColor = isPositive ? AppTheme.gainColor : AppTheme.lossColor;
    final sign = isPositive ? '+' : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D47A1), Color(0xFF1565C0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D47A1).withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PORTFOLIO VALUE',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hide ? 'MWK ••••••••' : 'MWK ${value.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                isPositive ? Icons.trending_up : Icons.trending_down,
                color: gainColor,
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                hide
                    ? '••••••'
                    : '$sign${gain.toStringAsFixed(2)} ($sign${gainPercent.toStringAsFixed(2)}%)',
                style: TextStyle(
                  color: gainColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Holding Card ──────────────────────────────────────────────
class _HoldingCard extends StatelessWidget {
  final HoldingModel holding;
  final bool hideBalances;

  const _HoldingCard({
    required this.holding,
    required this.hideBalances,
  });

  @override
  Widget build(BuildContext context) {
    final isUp = holding.changePercent >= 0;
    final trendColor = isUp ? AppTheme.gainColor : AppTheme.lossColor;
    final sign = isUp ? '+' : '';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CompanyLogo(symbol: holding.symbol, logoUrl: holding.logoUrl, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    holding.symbol,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    holding.companyName.isNotEmpty ? holding.companyName : 'MSE Stock',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${holding.shares} shares @ ${holding.avgCost.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  hideBalances ? '••••' : 'MWK ${holding.marketValue.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  '$sign${holding.changePercent.toStringAsFixed(2)}%',
                  style: TextStyle(
                    color: trendColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Order Card ────────────────────────────────────────────────
class _OrderCard extends StatelessWidget {
  final TradeOrderModel order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side.toLowerCase() == 'buy';
    final sideColor = isBuy ? AppTheme.gainColor : AppTheme.lossColor;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
        ),
        leading: CircleAvatar(
          backgroundColor: sideColor.withValues(alpha: 0.12),
          child: Icon(
            isBuy ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
            color: sideColor,
            size: 18,
          ),
        ),
        title: Text(
          '${order.stockSymbol} ${order.side.toUpperCase()}',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        subtitle: Text(
          'Qty: ${order.quantity} • ${order.status.toUpperCase()}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right, size: 20),
      ),
    );
  }
}

// ─── Section Header & Empty Card ───────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyCard({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).cardColor.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Column(
          children: [
            Icon(icon, size: 40, color: Colors.grey[400]),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Pure Stock Price Ticker (NO NEWS) ─────────────────────────
class _StockPriceTicker extends StatefulWidget {
  const _StockPriceTicker({super.key});

  @override
  _StockPriceTickerState createState() => _StockPriceTickerState();
}

class _StockPriceTickerState extends State<_StockPriceTicker> {
  final _db = Supabase.instance.client;
  List<_TickerItem> _items = [];
  RealtimeChannel? _stocksChannel;

  @override
  void initState() {
    super.initState();
    _load();
    _listen();
  }

  @override
  void dispose() {
    if (_stocksChannel != null) _db.removeChannel(_stocksChannel!);
    super.dispose();
  }

  Future<void> refresh() async => _load();

  Future<void> _load() async {
    try {
      final stocksRes = await _db
          .from('stocks')
          .select('symbol, price, change_percent')
          .eq('is_active', true)
          .order('symbol', ascending: true)
          .limit(20);

      final items = (stocksRes as List).map((r) {
        final sym = (r['symbol'] ?? '').toString();
        final price = (r['price'] as num?)?.toDouble() ?? 0.0;
        final chg = (r['change_percent'] as num?)?.toDouble() ?? 0.0;
        return _TickerItem(symbol: sym, price: price, changePercent: chg);
      }).toList();

      if (!mounted) return;
      setState(() => _items = items);
    } catch (_) {}
  }

  void _listen() {
    _stocksChannel = _db
        .channel('ticker-stocks-realtime')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'stocks',
          callback: (_) => _load(),
        )
        .subscribe();
  }

  Widget _buildTickerText(BuildContext context) {
    final darkMode = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = darkMode ? Colors.white : AppTheme.primaryColor;
    List<InlineSpan> spans = [];

    if (_items.isEmpty) {
      return Text(
        'Loading MSE Market Data...',
        style: TextStyle(fontSize: 13, color: defaultColor, fontWeight: FontWeight.w600),
      );
    }

    for (final item in _items) {
      final gain = item.changePercent >= 0;
      final changeColor = gain ? AppTheme.gainColor : AppTheme.lossColor;
      final sign = gain ? '+' : '';
      final changeStr = '$sign${item.changePercent.toStringAsFixed(2)}%';

      spans.add(TextSpan(
        text: '${item.symbol} ',
        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: defaultColor),
      ));
      spans.add(TextSpan(
        text: 'MWK ${item.price.toStringAsFixed(2)} (',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: defaultColor),
      ));
      spans.add(TextSpan(
        text: changeStr,
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: changeColor),
      ));
      spans.add(TextSpan(
        text: ')       ',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: defaultColor),
      ));
    }

    return RichText(
      text: TextSpan(children: spans),
      maxLines: 1,
      overflow: TextOverflow.clip,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? Colors.white.withValues(alpha: 0.08)
            : AppTheme.primaryColor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
      ),
      child: _Marquee(child: _buildTickerText(context)),
    );
  }
}

// ─── Ticker Item Model ─────────────────────────────────────────
class _TickerItem {
  final String symbol;
  final double price;
  final double changePercent;
  const _TickerItem({
    required this.symbol,
    required this.price,
    required this.changePercent,
  });
}

// ─── Marquee Animation Widget ──────────────────────────────────
class _Marquee extends StatefulWidget {
  final Widget child;
  const _Marquee({required this.child});

  @override
  State<_Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<_Marquee> {
  final _controller = ScrollController();
  bool _running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void didUpdateWidget(covariant _Marquee oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.child != widget.child && _controller.hasClients) {
      _controller.jumpTo(0);
    }
    if (!_running) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _start());
    }
  }

  void _start() {
    if (_running) return;
    _running = true;
    () async {
      while (mounted) {
        if (!_controller.hasClients) {
          await Future.delayed(const Duration(milliseconds: 120));
          continue;
        }
        final max = _controller.position.maxScrollExtent;
        if (max <= 0) {
          await Future.delayed(const Duration(milliseconds: 200));
          continue;
        }
        const double pxPerSecond = 20.0;
        final ms = ((max / pxPerSecond) * 1000).toInt().clamp(10000, 120000);
        await _controller.animateTo(
          max,
          duration: Duration(milliseconds: ms),
          curve: Curves.linear,
        );
        if (!mounted) break;
        _controller.jumpTo(0);
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: Row(
          children: [
            widget.child,
            const SizedBox(width: 60),
            widget.child,
          ],
        ),
      ),
    );
  }
}

// ─── Premium banner ────────────────────────────────────────────
class _PremiumBanner extends StatefulWidget {
  final VoidCallback onTap;
  const _PremiumBanner({required this.onTap});

  @override
  _PremiumBannerState createState() => _PremiumBannerState();
}

class _PremiumBannerState extends State<_PremiumBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) => Transform.scale(
            scale: _pulse.value,
            child: Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFB300), Color(0xFFFFC107)],
                ),
                borderRadius: BorderRadius.circular(50),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.workspace_premium, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Upgrade to Premium',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Quick Action items & Grid ─────────────────────────────────
class _QuickActionItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

class _QuickActionsGrid extends StatelessWidget {
  final List<_QuickActionItem> actions;
  const _QuickActionsGrid({required this.actions, super.key});

  @override
  Widget build(BuildContext context) {
    final iconColor = AppTheme.primaryColor;
    final bg = AppTheme.primaryColor.withValues(alpha: 0.08);
    final border = AppTheme.primaryColor.withValues(alpha: 0.14);

    return LayoutBuilder(
      builder: (context, c) {
        final crossAxisCount = c.maxWidth < 360 ? 3 : 4;
        return GridView.builder(
          itemCount: actions.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 14,
            crossAxisSpacing: 10,
            childAspectRatio: 0.95,
          ),
          itemBuilder: (context, i) {
            final item = actions[i];
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: item.onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    height: 52,
                    width: 52,
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: bg,
                      border: Border.all(color: border),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryColor.withValues(alpha: 0.12),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(item.icon, color: iconColor, size: 24),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ─── Ad Panel ──────────────────────────────────────────────────
class _AdPanel extends StatelessWidget {
  const _AdPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AdModel>>(
      future: AdService().getActiveAds(limit: 5),
      builder: (context, snapshot) {
        final ads = snapshot.data ?? const <AdModel>[];
        return AdCarousel(ads: ads, hideMissingImages: true);
      },
    );
  }
}
