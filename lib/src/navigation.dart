import 'package:material_ui/material_ui.dart';

import 'effects.dart';
import 'assets.dart';
import 'haptics.dart';
import 'labels.dart';
import 'palette.dart';
import 'widgets.dart';

/// Emphasized deceleration used across the kit.
const motionEmphasized = Cubic(.05, .7, .1, 1);

/// Slight overshoot for things that land, like the tab indicator.
const motionLand = Cubic(.34, 1.36, .64, 1);

class MotionTab {
  const MotionTab({required this.asset, required this.label});

  const MotionTab.home({this.label = 'Home'}) : asset = MotionAsset.tabHome;
  const MotionTab.search({this.label = 'Search'}) : asset = MotionAsset.tabSearch;
  const MotionTab.chat({this.label = 'Messages'}) : asset = MotionAsset.tabChat;
  const MotionTab.profile({this.label = 'Profile'}) : asset = MotionAsset.tabProfile;

  final MotionAsset asset;
  final String label;
}

/// Bottom navigation whose icons fill and bounce when selected, with a
/// pill that glides between tabs.
class MotionTabBar extends StatelessWidget {
  const MotionTabBar({super.key, required this.tabs, required this.currentIndex, required this.onTap});

  final List<MotionTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onTap;

  void _select(BuildContext context, int i) {
    if (i != currentIndex) MotionFeedback.fire(context, MotionMoment.tick);
    onTap(i);
  }

  @override
  Widget build(BuildContext context) {
    final palette = MotionPalette.of(context);
    final theme = Theme.of(context);
    final reduce = isMotionReduced(context);
    final n = tabs.length;
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Stack(
            children: [
              AnimatedAlign(
                alignment: AlignmentDirectional(n == 1 ? 0 : -1 + 2 * currentIndex / (n - 1), -.55),
                duration: reduce ? Duration.zero : const Duration(milliseconds: 480),
                curve: motionLand,
                child: FractionallySizedBox(
                  widthFactor: 1 / n,
                  child: Center(
                    child: Container(
                      width: 60,
                      height: 34,
                      decoration: BoxDecoration(color: palette.soft, borderRadius: BorderRadius.circular(17)),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, tab) in tabs.indexed)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == currentIndex,
                        label: tab.label,
                        excludeSemantics: true,
                        onTap: () => _select(context, i),
                        child: InkResponse(
                          onTap: () => _select(context, i),
                          radius: 36,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 34,
                                height: 34,
                                child: OverflowBox(
                                  maxWidth: 58,
                                  maxHeight: 58,
                                  child: MotionStateIcon(asset: tab.asset, value: i == currentIndex, size: 58),
                                ),
                              ),
                              const SizedBox(height: 4),
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 220),
                                style: theme.textTheme.labelSmall!.copyWith(
                                  color: i == currentIndex ? palette.accent : theme.colorScheme.onSurfaceVariant,
                                  fontWeight: i == currentIndex ? FontWeight.w700 : FontWeight.w500,
                                ),
                                child: Text(tab.label),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MotionFabAction {
  const MotionFabAction({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
}

/// A floating action button that turns into a cross and fans out [actions]
/// over a scrim. Put it in `Scaffold.floatingActionButton`.
class MotionFabMenu extends StatefulWidget {
  const MotionFabMenu({super.key, required this.actions, this.icon = Icons.add, this.tooltip = 'Create'});

  final List<MotionFabAction> actions;
  final IconData icon;
  final String tooltip;

  @override
  State<MotionFabMenu> createState() => _MotionFabMenuState();
}

class _MotionFabMenuState extends State<MotionFabMenu> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    reverseDuration: const Duration(milliseconds: 260),
  );
  final _portal = OverlayPortalController();
  final _link = LayerLink();

  bool get _open => _c.status == AnimationStatus.forward || _c.status == AnimationStatus.completed;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    MotionFeedback.fire(context, MotionMoment.select);
    if (isMotionReduced(context)) {
      _c.duration = _c.reverseDuration = Duration.zero;
    }
    if (_open) {
      await _c.reverse();
      _portal.hide();
    } else {
      _portal.show();
      await _c.forward();
    }
    if (mounted) setState(() {});
  }

  Widget _fab({required bool inOverlay}) => FloatingActionButton(
    heroTag: null,
    tooltip: inOverlay ? MotionLabels.of(context).close : widget.tooltip,
    onPressed: _toggle,
    child: RotationTransition(
      turns: Tween(
        begin: 0.0,
        end: .125,
      ).animate(CurvedAnimation(parent: _c, curve: motionLand, reverseCurve: Curves.easeInCubic)),
      child: Icon(widget.icon),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actions = widget.actions;
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _toggle,
              child: FadeTransition(
                opacity: CurvedAnimation(parent: _c, curve: const Interval(0, .5)),
                child: ColoredBox(color: theme.colorScheme.scrim.withValues(alpha: .38)),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: CompositedTransformFollower(
              link: _link,
              targetAnchor: AlignmentDirectional.bottomEnd.resolve(Directionality.of(context)),
              followerAnchor: AlignmentDirectional.bottomEnd.resolve(Directionality.of(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (i, action) in actions.indexed)
                    _ActionRow(
                      action: action,
                      animation: CurvedAnimation(
                        parent: _c,
                        curve: Interval(
                          .08 * (actions.length - 1 - i),
                          (.55 + .08 * (actions.length - 1 - i)).clamp(0, 1),
                          curve: motionLand,
                        ),
                        reverseCurve: Curves.easeInCubic,
                      ),
                      onTap: () async {
                        await _toggle();
                        action.onPressed();
                      },
                    ),
                  _fab(inOverlay: true),
                ],
              ),
            ),
          ),
        ],
      ),
      child: CompositedTransformTarget(
        link: _link,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, fab) => Opacity(opacity: _c.isDismissed ? 1 : 0, child: fab),
          child: _fab(inOverlay: false),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.action, required this.animation, required this.onTap});

  final MotionFabAction action;
  final Animation<double> animation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 14, end: 4),
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, row) {
          final v = animation.value;
          return Opacity(
            opacity: v.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, (1 - v) * 28),
              child: Transform.scale(
                scale: .7 + .3 * v,
                alignment: AlignmentDirectional.centerEnd.resolve(Directionality.of(context)),
                child: row,
              ),
            ),
          );
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: scheme.surface,
              elevation: 2,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Text(action.label, style: Theme.of(context).textTheme.labelLarge),
              ),
            ),
            const SizedBox(width: 12),
            FloatingActionButton.small(
              heroTag: null,
              onPressed: onTap,
              tooltip: action.label,
              child: Icon(action.icon),
            ),
          ],
        ),
      ),
    );
  }
}
