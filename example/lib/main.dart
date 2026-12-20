import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';

import 'gallery.dart';

void main() => runApp(const MotionKitDemo());

const accents = <String, Color>{
  'Cobalt': Color(0xFF3355FF),
  'Ember': Color(0xFFFF5A1F),
  'Jade': Color(0xFF0E9F6E),
  'Graphite': Color(0xFF2B2F38),
};

enum Stage { splash, onboarding, app }

class MotionKitDemo extends StatefulWidget {
  const MotionKitDemo({super.key, this.startAt = Stage.splash});

  final Stage startAt;

  @override
  State<MotionKitDemo> createState() => _MotionKitDemoState();
}

class _MotionKitDemoState extends State<MotionKitDemo> {
  late Stage stage = widget.startAt;
  Color accent = accents.values.first;
  bool dark = false, sound = false;
  final players = <MotionMoment, AudioPlayer>{};

  @override
  void dispose() {
    for (final p in players.values) {
      p.dispose();
    }
    super.dispose();
  }

  /// Plays the kit's WAV for [m]. Only wired in when sound is on, so tests
  /// never touch the audio plugin.
  void playSound(MotionMoment m) => players
      .putIfAbsent(
        m,
        () => AudioPlayer()
          ..audioCache = AudioCache(prefix: '')
          ..setPlayerMode(PlayerMode.lowLatency),
      )
      .play(AssetSource(m.assetKey), volume: .6);

  ThemeData _theme(Brightness b) => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: b).copyWith(primary: accent),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: MotionPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Motion Kit',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    // The theme switch reveals the new theme itself; skip the cross-fade.
    themeAnimationDuration: Duration.zero,
    builder: (context, child) => MotionTheme(
      onSound: sound ? playSound : null,
      child: DemoSettings(
        setDark: (v) => setState(() => dark = v),
        child: MotionThemeReveal(child: child!),
      ),
    ),
    home: switch (stage) {
      Stage.splash => Scaffold(
        body: Center(
          child: MotionSplash(
            size: 280,
            ready: Future<void>.delayed(const Duration(milliseconds: 500)),
            onFinished: () => setState(() => stage = Stage.onboarding),
          ),
        ),
      ),
      Stage.onboarding => Scaffold(
        body: MotionOnboarding(
          onDone: () => setState(() => stage = Stage.app),
          pages: const [
            MotionOnboardingPage(
              asset: MotionAsset.onboardDiscover,
              title: 'Find what you love',
              body: 'Save the things that catch your eye and come back to them anytime.',
            ),
            MotionOnboardingPage(
              asset: MotionAsset.onboardConnect,
              title: 'Bring your people',
              body: 'Share with friends and keep every conversation in one place.',
            ),
            MotionOnboardingPage(
              asset: MotionAsset.onboardSecure,
              title: 'Private by default',
              body: 'Your data stays yours. Change what you share whenever you like.',
            ),
          ],
        ),
      ),
      Stage.app => AppShell(
        accent: accent,
        onAccent: (c) => setState(() => accent = c),
        sound: sound,
        onSound: (v) => setState(() => sound = v),
        onRestart: () => setState(() => stage = Stage.splash),
      ),
    },
  );
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.accent,
    required this.sound,
    required this.onAccent,
    required this.onSound,
    required this.onRestart,
  });

  final Color accent;
  final bool sound;
  final ValueChanged<Color> onAccent;
  final ValueChanged<bool> onSound;
  final VoidCallback onRestart;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: tab,
      children: [
        const HomeTab(),
        const SearchTab(),
        const MessagesTab(),
        ProfileTab(
          accent: widget.accent,
          sound: widget.sound,
          onAccent: widget.onAccent,
          onSound: widget.onSound,
          onRestart: widget.onRestart,
        ),
      ],
    ),
    floatingActionButton: tab == 0
        ? MotionFabMenu(
            actions: [
              MotionFabAction(
                icon: Icons.photo_outlined,
                label: 'Photo',
                onPressed: () => MotionToast.show(context, 'Photo added'),
              ),
              MotionFabAction(
                icon: Icons.edit_outlined,
                label: 'Note',
                onPressed: () => MotionToast.show(context, 'Note created'),
              ),
              MotionFabAction(
                icon: Icons.link,
                label: 'Link',
                onPressed: () => MotionToast.show(context, 'Link copied', kind: MotionToastKind.copied),
              ),
            ],
          )
        : null,
    bottomNavigationBar: MotionTabBar(
      currentIndex: tab,
      onTap: (i) => setState(() => tab = i),
      tabs: const [MotionTab.home(), MotionTab.search(), MotionTab.chat(), MotionTab.profile()],
    ),
  );
}

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  bool liked = false, saved = false, failNext = false;
  int replay = 0;
  double download = 0;
  Timer? ticker;
  final bell = MotionController();

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  void startDownload() {
    ticker?.cancel();
    setState(() => download = 0);
    ticker = Timer.periodic(const Duration(milliseconds: 180), (t) {
      setState(() => download = (download + .07).clamp(0, 1));
      if (download >= 1) t.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return MotionRefresh(
      onRefresh: () async {
        await Future<void>.delayed(const Duration(milliseconds: 1300));
        if (failNext) {
          setState(() => failNext = false);
          throw Exception('Network unavailable');
        }
        bell.play('ring');
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        slivers: [
          SliverSafeArea(
            sliver: SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Motion Kit', style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      MotionIconButton.addToCart(onPressed: () {}, size: 52),
                      MotionIconButton.bell(controller: bell, onPressed: () {}, size: 52),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(child: Text('Pull down to refresh', style: text.bodyMedium)),
                      Text('Fail next', style: text.labelMedium),
                      const SizedBox(width: 6),
                      MotionSwitch(
                        value: failNext,
                        height: 24,
                        onChanged: (v) => setState(() => failNext = v),
                        semanticLabel: 'Fail next refresh',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  MotionContainer(
                    closedBuilder: (context, open) => ListTile(
                      onTap: open,
                      contentPadding: const EdgeInsets.all(14),
                      leading: const SizedBox(
                        width: 56,
                        child: MotionLottie(MotionAsset.onboardDiscover, loop: 'idle'),
                      ),
                      title: const Text('Tap to expand', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('Container transform: this card becomes the next page.'),
                    ),
                    openBuilder: (context, close) => const DetailPage(),
                  ),
                  const SizedBox(height: 10),
                  MotionPressable(
                    scale: .97,
                    onTap: () => Navigator.of(context).push(MotionPageRoute<void>(builder: (_) => const GalleryPage())),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          colors: [scheme.primary, Color.lerp(scheme.primary, scheme.tertiary, .7)!],
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'All components',
                                  style: text.titleMedium?.copyWith(
                                    color: scheme.onPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Forms, chat, media, shop, security and more',
                                  style: text.bodySmall?.copyWith(color: scheme.onPrimary.withValues(alpha: .85)),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.arrow_forward_rounded, color: scheme.onPrimary),
                        ],
                      ),
                    ),
                  ),
                  _Section('Micro-interactions', [
                    _Tile('Like', MotionIconToggle.like(value: liked, onChanged: (v) => setState(() => liked = v))),
                    _Tile('Save', MotionIconToggle.bookmark(value: saved, onChanged: (v) => setState(() => saved = v))),
                    _Tile(
                      'Copy',
                      MotionIconButton.copy(
                        onPressed: () => Clipboard.setData(const ClipboardData(text: 'Motion Kit')),
                      ),
                    ),
                    _Tile('Send', MotionIconButton.send(onPressed: () {})),
                  ]),
                  _Section('Feedback', [
                    _Tile(
                      'Download',
                      GestureDetector(
                        onTap: startDownload,
                        child: MotionProgress(progress: download, size: 60),
                      ),
                    ),
                    _Tile(
                      'Toast',
                      IconButton.filledTonal(
                        onPressed: () => MotionToast.show(context, 'Saved to your library'),
                        icon: const Icon(Icons.notifications_active_outlined),
                      ),
                    ),
                    _Tile(
                      'Error toast',
                      IconButton.filledTonal(
                        onPressed: () =>
                            MotionToast.show(context, 'Couldn’t upload. Try again.', kind: MotionToastKind.error),
                        icon: const Icon(Icons.error_outline),
                      ),
                    ),
                    _Tile(
                      'Celebrate',
                      IconButton.filled(
                        onPressed: () => MotionCelebration.show(context),
                        icon: const Icon(Icons.celebration_outlined),
                      ),
                    ),
                  ]),
                  _Section('Loaders', const [
                    _Tile('Spinner', MotionLottie(MotionAsset.spinner, loop: 'loop', size: 48)),
                    _Tile('Dots', MotionLottie(MotionAsset.dots, loop: 'loop', size: 40)),
                    _Tile('Offline', MotionLottie(MotionAsset.offline, loop: 'loop', size: 84)),
                  ]),
                  _Section('States', [
                    _Tile(
                      'Success',
                      MotionLottie(MotionAsset.success, key: ValueKey('s$replay'), autoplay: 'play', size: 96),
                    ),
                    _Tile(
                      'Error',
                      MotionLottie(MotionAsset.error, key: ValueKey('e$replay'), autoplay: 'play', size: 96),
                    ),
                    const _Tile('Empty', MotionLottie(MotionAsset.emptyState, loop: 'loop', size: 96)),
                  ], trailing: TextButton(onPressed: () => setState(() => replay++), child: const Text('Replay'))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DetailPage extends StatelessWidget {
  const DetailPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 220, child: MotionLottie(MotionAsset.onboardDiscover, loop: 'idle')),
        Text('Opened from a card', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Press back and the page shrinks into the card it came from.'),
      ],
    ),
  );
}

class SearchTab extends StatefulWidget {
  const SearchTab({super.key});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Skeletons',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            TextButton(onPressed: _load, child: const Text('Reload')),
          ],
        ),
        const SizedBox(height: 12),
        MotionReveal(
          loading: loading,
          skeleton: const Column(
            children: [
              SkeletonBox(height: 160, radius: 20),
              SizedBox(height: 16),
              SkeletonListTile(),
              SkeletonListTile(),
              SkeletonListTile(),
            ],
          ),
          child: Column(
            children: [
              Container(
                height: 160,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Center(child: MotionLottie(MotionAsset.onboardConnect, loop: 'idle', size: 150)),
              ),
              const SizedBox(height: 16),
              for (final name in ['Ava Chen', 'Marcus Reid', 'Priya Nair'])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(child: Text(name[0])),
                  title: Text(name),
                  subtitle: const Text('Shared 3 new items'),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class MessagesTab extends StatelessWidget {
  const MessagesTab({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Messages', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final name in ['Design team', 'Ava', 'Weekend plans'])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(child: Text(name[0])),
            title: Text(name),
            subtitle: const Text('Tap to open the chat'),
            onTap: () => Navigator.of(context).push(MotionPageRoute<void>(builder: (context) => ChatPage(title: name))),
          ),
      ],
    ),
  );
}

class ProfileTab extends StatelessWidget {
  const ProfileTab({
    super.key,
    required this.accent,
    required this.sound,
    required this.onAccent,
    required this.onSound,
    required this.onRestart,
  });

  final Color accent;
  final bool sound;
  final ValueChanged<Color> onAccent;
  final ValueChanged<bool> onSound;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Profile', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        const MotionStreak(count: 12),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            for (final MapEntry(key: name, value: color) in accents.entries)
              ChoiceChip(label: Text(name), selected: color == accent, onSelected: (_) => onAccent(color)),
          ],
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Dark mode'),
          trailing: MotionThemeSwitch(
            isDark: Theme.of(context).brightness == Brightness.dark,
            onChanged: DemoSettings.of(context).setDark,
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('UI sounds'),
          subtitle: const Text('Haptics are always on'),
          trailing: MotionSwitch(value: sound, onChanged: onSound, semanticLabel: 'UI sounds'),
        ),
        OutlinedButton(onPressed: onRestart, child: const Text('Replay launch and onboarding')),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children, {this.trailing});

  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(letterSpacing: 1.2),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: children),
      ],
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.child);

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: 98,
    height: 122,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(height: 90, child: Center(child: child)),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    ),
  );
}
