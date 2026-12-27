import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/auto_backup.dart';
import '../application/balance_gap.dart';
import '../application/categories.dart' show useCaseRefProvider;
import '../application/entry.dart';
import '../application/forecast.dart' show annualHabitsProvider;
import '../application/launch_sync.dart';
import '../application/navigation.dart';
import '../application/settings.dart';
import '../application/sharing_auto.dart';
import '../l10n/app_localizations.dart';
import 'screens/accounts/accounts_screen.dart';
import 'screens/add/add_screen.dart';
import 'screens/associations/associations_screen.dart';
import 'screens/budget/budget_screen.dart';
import 'screens/dashboard/home_screen.dart';
import 'screens/joint/joint_screen.dart';
import 'screens/operations/operations_screen.dart';
import 'screens/scheduled/scheduled_screen.dart';
import 'screens/settings/auto_backup_text.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/stats/stats_screen.dart';
import 'screens/sync/sync_screen.dart';
import 'theme/palettes.dart';
import 'widgets/app_toast.dart';

/// Bottom padding for tab screens so the last item clears the floating bar:
/// bar height (68) + its margin (16) + system inset + breathing room (24).
double navBarClearance(BuildContext context) =>
    68 + 16 + MediaQuery.viewPaddingOf(context).bottom + 24;

/// Main screen: the current tab plus the floating black navigation bar.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    ref.read(launchSyncProvider);
    unawaited(ref.read(sharingAutoProvider).start());
    WidgetsBinding.instance.addObserver(this);
    // After the first screen, and after the launch sync when it runs.
    ref.listenManual(
      launchAutoBackupProvider,
      (_, next) => _warnIfFailed(next.value),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      unawaited(ref.read(sharingAutoProvider).pause());
    }
    if (state != AppLifecycleState.resumed) return;
    unawaited(ref.read(sharingAutoProvider).resume());
    runAutoBackup(ref.read(useCaseRefProvider)).then(_warnIfFailed);
  }

  Future<void> _warnIfFailed(AutoBackupResult? result) async {
    if (result != AutoBackupResult.failed) return;
    final settings = await ref.read(autoBackupSettingsProvider.future);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    showAppToast(
      context,
      l10n.autoBackupFailed(
        autoBackupReasonText(l10n, settings.lastFailureReason),
      ),
      kind: AppToastKind.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Warm the entry screen's data so it opens already filled.
    ref.watch(accountsProvider);
    ref.watch(categoriesProvider);
    // The Comptes tab lists the yearly habits: load them now, or its content
    // grows (and shifts) once they arrive.
    ref.watch(annualHabitsProvider);
    // Same for the settings screen's switches.
    ref.watch(syncOnLaunchProvider);
    ref.watch(biometricLockProvider);
    ref.watch(autoBackupSettingsProvider);
    final tab = ref.watch(mainTabProvider);
    final associations = ref.watch(associationsOpenProvider);
    final joint = ref.watch(jointOpenProvider);
    final openCount = ref.watch(syncToReviewCountProvider);
    void openBudget() => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const BudgetScreen()));
    final body = switch (tab) {
      MainTab.home => HomeScreen(
        onOpenSync: () =>
            ref.read(mainTabProvider.notifier).select(MainTab.sync),
        onOpenSettings: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SettingsScreen(onOpenBudget: openBudget),
          ),
        ),
        onOpenOperations: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OperationsScreen(
              onOpenScheduled: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ScheduledScreen(),
                ),
              ),
            ),
          ),
        ),
      ),
      MainTab.stats => StatsScreen(
        onOpenSettings: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SettingsScreen(onOpenBudget: openBudget),
          ),
        ),
      ),
      MainTab.accounts => AccountsScreen(
        onOpenScheduled: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ScheduledScreen()),
        ),
        onOpenBudget: openBudget,
        onOpenJoint: ref.read(jointOpenProvider.notifier).open,
      ),
      MainTab.sync when associations => const AssociationsScreen(),
      MainTab.sync => SyncScreen(
        onOpenJoint: ref.read(jointOpenProvider.notifier).open,
        onOpenAssociations: ref.read(associationsOpenProvider.notifier).open,
        onOpenSettings: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SettingsScreen(onOpenBudget: openBudget),
          ),
        ),
      ),
    };
    return PopScope(
      canPop: tab == MainTab.home && !associations && joint == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (joint != null) {
          ref.read(jointOpenProvider.notifier).close();
        } else if (associations) {
          ref.read(associationsOpenProvider.notifier).close();
        } else {
          ref.read(mainTabProvider.notifier).select(MainTab.home);
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: joint == null
                  ? body
                  : JointScreen(accountId: joint.accountId),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: SafeArea(
                top: false,
                child: _NavBar(
                  current: tab,
                  syncBadge: openCount,
                  onSelect: (t) {
                    ref.read(associationsOpenProvider.notifier).close();
                    ref.read(jointOpenProvider.notifier).close();
                    ref.read(mainTabProvider.notifier).select(t);
                  },
                  onAdd: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AddScreen()),
                  ),
                ),
              ),
            ),
          ],
        ),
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

  final MainTab current;
  final ValueChanged<MainTab> onSelect;
  final VoidCallback onAdd;

  /// Number of items awaiting reconciliation; the badge is hidden at 0.
  final int syncBadge;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    Widget item(MainTab tab, IconData icon, String tooltip, {int badge = 0}) {
      final active = tab == current;
      return _BarButton(
        tooltip: tooltip,
        semanticLabel: l10n.navTabSemantics(tooltip),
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
      key: const Key('shell.navBar'),
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: p.ink,
        borderRadius: BorderRadius.circular(34),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          item(MainTab.home, Icons.home_rounded, l10n.navHome),
          item(MainTab.stats, Icons.bar_chart_rounded, l10n.navStats),
          _BarButton(
            tooltip: l10n.navAdd,
            background: p.a2,
            onPressed: onAdd,
            child: Icon(Icons.add_rounded, color: p.ink),
          ),
          item(
            MainTab.accounts,
            Icons.account_balance_wallet_rounded,
            l10n.navAccounts,
          ),
          item(
            MainTab.sync,
            Icons.sync_rounded,
            l10n.navSync,
            badge: syncBadge,
          ),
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
    this.semanticLabel,
  });

  final String tooltip;

  /// Spoken label when it must differ from the [tooltip].
  final String? semanticLabel;
  final Widget child;
  final Color? background;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: semanticLabel ?? tooltip,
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
