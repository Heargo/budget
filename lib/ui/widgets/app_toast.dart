import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/palettes.dart';

/// What a toast reports: drives the badge colour and glyph.
enum AppToastKind { success, warning }

const _enterDuration = Duration(milliseconds: 220);
const _plainDuration = Duration(milliseconds: 2600);
const _actionDuration = Duration(milliseconds: 4500);

_ToastHandle? _current;

class _ToastHandle {
  _ToastHandle(this.entry);

  final OverlayEntry entry;
  bool removed = false;

  void remove() {
    if (removed) return;
    removed = true;
    // An entry whose overlay is already gone (test teardown, hot restart)
    // has nothing left to remove.
    if (entry.mounted) {
      entry.remove();
      entry.dispose();
    }
    if (identical(_current, this)) _current = null;
  }
}

/// Shows a toast anchored at the top of the screen, in the root overlay.
///
/// A new toast replaces the one on screen. With an [actionLabel] the toast
/// stays longer; touching the action runs [onAction] and closes the toast.
void showAppToast(
  BuildContext context,
  String message, {
  AppToastKind kind = AppToastKind.success,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  _current?.remove();
  late final _ToastHandle handle;
  final entry = OverlayEntry(
    builder: (_) => _Toast(
      message: message,
      kind: kind,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: actionLabel == null ? _plainDuration : _actionDuration,
      onDone: () => handle.remove(),
    ),
  );
  handle = _ToastHandle(entry);
  _current = handle;
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.message,
    required this.kind,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
    required this.onDone,
  });

  final String message;
  final AppToastKind kind;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _enterDuration,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _offset = Tween(
    begin: const Offset(0, -0.6),
    end: Offset.zero,
  ).animate(_curved);
  Timer? _timer;
  double _drag = 0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(widget.duration, _close);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    _timer?.cancel();
    try {
      await _controller.reverse().orCancel;
    } on TickerCanceled {
      return;
    }
    widget.onDone();
  }

  void _runAction() {
    if (_closing) return;
    widget.onAction?.call();
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final media = MediaQuery.of(context);
    final warning = widget.kind == AppToastKind.warning;
    final slide = media.disableAnimations
        ? const AlwaysStoppedAnimation(Offset.zero)
        : _offset;
    final actionLabel = widget.actionLabel;

    return Positioned(
      top: media.viewPadding.top + 16,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: slide,
        child: FadeTransition(
          opacity: _curved,
          // A translucent listener: the swipe is seen, but taps still reach
          // what sits under the toast (e.g. the top bar buttons).
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _drag = 0,
            onPointerMove: (e) => _drag += e.delta.dy,
            onPointerUp: (_) {
              if (_drag < -20) _close();
              _drag = 0;
            },
            onPointerCancel: (_) => _drag = 0,
            child: Semantics(
              liveRegion: true,
              container: true,
              label: widget.message,
              child: Stack(
                key: const Key('toast'),
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: p.ink.withValues(alpha: 0.14),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  DefaultTextStyle(
                    style: Theme.of(context).textTheme.bodyMedium!
                        .copyWith(decoration: TextDecoration.none),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            _Inert(
                              child: Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: warning ? p.a3 : p.a2,
                                  shape: BoxShape.circle,
                                ),
                                child: warning
                                    ? Text(
                                        '!',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: p.ink,
                                        ),
                                      )
                                    : Icon(
                                        Icons.check_rounded,
                                        size: 18,
                                        color: p.ink,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _Inert(
                                child: Text(
                                  widget.message,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                            ),
                            if (actionLabel != null) ...[
                              const SizedBox(width: 8),
                              Material(
                                type: MaterialType.transparency,
                                child: InkWell(
                                  key: const Key('toast.action'),
                                  onTap: _runAction,
                                  borderRadius: BorderRadius.circular(22),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: 44,
                                      minWidth: 44,
                                    ),
                                    child: Center(
                                      widthFactor: 1,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.soft,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          actionLabel,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: p.ink,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Neither touchable nor read on its own: the toast's label says it all.
class _Inert extends StatelessWidget {
  const _Inert({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: IgnorePointer(child: child));
}
