import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/entry.dart';
import '../application/scheduled.dart';

import '../l10n/app_localizations.dart';
import 'screens/accounts/accounts_screen.dart';
import 'screens/add/add_screen.dart';
import 'screens/dashboard/home_screen.dart';
import 'screens/placeholder_screen.dart';
import 'screens/stats/stats_screen.dart';
import 'theme/palettes.dart';

enum _Tab { home, stats, accounts, sync }

/// Main screen: the current tab plus the floating black navigation bar.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  _Tab _tab = _Tab.home;

  @override
  void initState() {
    super.initState();
    ref.read(launchMaterializationProvider);
  }

  @override
  Widget build(BuildContext context) {
    // Warm the entry screen's data so it opens already filled.
    ref.watch(accountsProvider);
    ref.watch(categoriesProvider);
    final l10n = AppLocalizations.of(context);
    final body = switch (_tab) {
      _Tab.home => const HomeScreen(),
      _Tab.stats => const StatsScreen(),
      _Tab.accounts => const AccountsScreen(),
      _Tab.sync => PlaceholderScreen(title: l10n.syncTitle),
    };
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: body),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: _NavBar(
                current: _tab,
                syncBadge: 0,
                onSelect: (t) => setState(() => _tab = t),
                onAdd: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AddScreen()),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({
    required this.current,
    required this.onSelect,
    required this.onAdd,
    required this.syncBadge,
  });

  final _Tab current;
  final ValueChanged<_Tab> onSelect;
  final VoidCallback onAdd;

  /// Number of items awaiting reconciliation; the badge is hidden at 0.
  final int syncBadge;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    Widget item(_Tab tab, IconData icon, String tooltip, {int badge = 0}) {
      final active = tab == current;
      return _BarButton(
        tooltip: tooltip,
        background: active ? p.card : null,
        onPressed: () => onSelect(tab),
        child: Badge(
          isLabelVisible: badge > 0,
          label: Text('$badge'),
          child: Icon(icon, color: active ? p.ink : p.card),
        ),
      );
    }

    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: p.ink,
        borderRadius: BorderRadius.circular(34),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          item(_Tab.home, Icons.home_rounded, l10n.navHome),
          item(_Tab.stats, Icons.bar_chart_rounded, l10n.navStats),
          _BarButton(
            tooltip: l10n.navAdd,
            background: p.a2,
            onPressed: onAdd,
            child: Icon(Icons.add_rounded, color: p.ink),
          ),
          item(
            _Tab.accounts,
            Icons.account_balance_wallet_rounded,
            l10n.navAccounts,
          ),
          item(_Tab.sync, Icons.sync_rounded, l10n.navSync, badge: syncBadge),
        ],
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.tooltip,
    required this.child,
    required this.onPressed,
    this.background,
  });

  final String tooltip;
  final Widget child;
  final Color? background;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
