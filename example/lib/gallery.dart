import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';

/// Every component, one page per area.
class GalleryPage extends StatelessWidget {
  const GalleryPage({super.key});

  static final pages = <(String, String, IconData, WidgetBuilder)>[
    ('Forms', 'Checkbox, password, one-time code, search', Icons.edit_note_rounded, (_) => const FormsDemo()),
    ('Gestures & menus', 'Swipe to delete, reorder, context menu', Icons.swipe_rounded, (_) => const GesturesDemo()),
    ('Sheets & dialogs', 'Spring sheet, pop-in dialog, undo toast', Icons.layers_rounded, (_) => const SheetsDemo()),
    (
      'Lists',
      'Collapsing header, cascade, load more, back to top',
      Icons.view_agenda_rounded,
      (_) => const ListsDemo(),
    ),
    (
      'Chat',
      'Bubbles, typing, ticks, reactions, voice',
      Icons.chat_bubble_rounded,
      (_) => const ChatPage(title: 'Ava'),
    ),
    ('Media', 'Play/pause, waveform, record, photo viewer', Icons.play_circle_rounded, (_) => const MediaDemo()),
    (
      'Numbers & data',
      'Rolling counter, chart, rating, stepper, timer',
      Icons.insights_rounded,
      (_) => const NumbersDemo(),
    ),
    ('Shopping', 'Quantity, payment, order tracking, coupon', Icons.shopping_bag_rounded, (_) => const ShopDemo()),
    ('Security', 'Fingerprint, PIN pad, lock', Icons.fingerprint_rounded, (_) => const SecurityDemo()),
    (
      'System screens',
      'Theme switch, permissions, status pages',
      Icons.dashboard_customize_rounded,
      (_) => const SystemDemo(),
    ),
    ('Rewards', 'Streak, badge unlock, level up', Icons.emoji_events_rounded, (_) => const RewardsDemo()),
    ('Haptics & sound', 'Feel and hear every moment', Icons.vibration_rounded, (_) => const HapticsDemo()),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('All components')),
      body: MotionStaggeredList(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: pages.length,
        itemBuilder: (context, i) {
          final (title, subtitle, icon, builder) = pages[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: MotionPressable(
              scale: .97,
              onTap: () => Navigator.of(context).push(MotionPageRoute<void>(builder: builder)),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(20)),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: scheme.onPrimaryContainer),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          Text(subtitle, style: TextStyle(color: scheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DemoPage extends StatelessWidget {
  const _DemoPage({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        for (final (i, child) in children.indexed)
          MotionEntrance(
            delay: Duration(milliseconds: 50 * i),
            child: child,
          ),
      ],
    ),
  );
}

class _Block extends StatelessWidget {
  const _Block(this.title, this.child, {this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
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
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
          ),
          child: child,
        ),
      ],
    ),
  );
}

// ---------------- Forms ----------------
class FormsDemo extends StatefulWidget {
  const FormsDemo({super.key});

  @override
  State<FormsDemo> createState() => _FormsDemoState();
}

class _FormsDemoState extends State<FormsDemo> {
  final checks = [true, false, false];
  String? passwordError;
  final password = TextEditingController();
  final code = TextEditingController();
  bool codeError = false, codeOk = false;

  @override
  void dispose() {
    password.dispose();
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _DemoPage(
    title: 'Forms',
    children: [
      _Block(
        'Checkbox',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, label) in ['Email me product news', 'Remember this device', 'I agree to the terms'].indexed)
              MotionCheckbox(value: checks[i], onChanged: (v) => setState(() => checks[i] = v), label: Text(label)),
          ],
        ),
      ),
      _Block(
        'Password · show/hide, shake on error',
        Column(
          children: [
            MotionPasswordField(
              controller: password,
              decoration: InputDecoration(
                labelText: 'Password',
                errorText: passwordError,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() => passwordError = null),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () =>
                    setState(() => passwordError = password.text.length < 8 ? 'Use at least 8 characters' : null),
                child: const Text('Sign in'),
              ),
            ),
          ],
        ),
      ),
      _Block(
        'One-time code · try 123456',
        Column(
          children: [
            MotionOtpField(
              controller: code,
              error: codeError,
              onChanged: (_) => setState(() => codeError = false),
              onCompleted: (v) {
                final ok = v == '123456';
                setState(() {
                  codeError = !ok;
                  codeOk = ok;
                });
                if (ok) {
                  MotionToast.show(context, 'Verified');
                } else {
                  Future<void>.delayed(const Duration(milliseconds: 700), () {
                    if (mounted) code.clear();
                  });
                }
              },
            ),
            const SizedBox(height: 8),
            Text(
              codeOk ? 'Code accepted' : 'Paste or type the 6-digit code',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      const _Block('Search · tap the icon', MotionSearchBar(hintText: 'Search photos')),
    ],
  );
}

// ---------------- Gestures ----------------
class GesturesDemo extends StatefulWidget {
  const GesturesDemo({super.key});

  @override
  State<GesturesDemo> createState() => _GesturesDemoState();
}

class _GesturesDemoState extends State<GesturesDemo> {
  var inbox = ['Weekly report', 'Design review notes', 'Invoice #2041', 'Trip to Lisbon', 'Team lunch'];
  var order = ['Morning run', 'Answer email', 'Ship release', 'Call mum'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _DemoPage(
      title: 'Gestures & menus',
      children: [
        _Block(
          'Swipe left to delete',
          Column(
            children: [
              for (final (i, item) in inbox.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: MotionSwipeToDelete(
                    key: ValueKey(item),
                    borderRadius: BorderRadius.circular(14),
                    onDelete: () => setState(() => inbox = [...inbox]..remove(item)),
                    onUndo: () => setState(() => inbox = [...inbox]..insert(math.min(i, inbox.length), item)),
                    child: Material(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: ListTile(leading: const Icon(Icons.mail_outline_rounded), title: Text(item)),
                    ),
                  ),
                ),
              if (inbox.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Inbox zero')),
            ],
          ),
        ),
        _Block(
          'Long-press the handle to reorder',
          SizedBox(
            height: order.length * 64.0,
            child: MotionReorderableList(
              itemCount: order.length,
              onReorder: (from, to) => setState(
                () => order = [...order]
                  ..insert(to, order[from])
                  ..removeAt(from < to ? from : from + 1),
              ),
              itemBuilder: (context, i) => Material(
                key: ValueKey(order[i]),
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  title: Text(order[i]),
                  trailing: ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle_rounded)),
                ),
              ),
            ),
          ),
        ),
        _Block(
          'Long-press the card · tap the ⋯ button',
          Row(
            children: [
              Expanded(
                child: MotionContextMenu(
                  actions: [
                    MotionMenuAction(
                      label: 'Share',
                      icon: Icons.ios_share_rounded,
                      onSelected: () => MotionToast.show(context, 'Shared'),
                    ),
                    MotionMenuAction(
                      label: 'Favourite',
                      icon: Icons.favorite_border_rounded,
                      onSelected: () => MotionToast.show(context, 'Added to favourites'),
                    ),
                    MotionMenuAction(
                      label: 'Delete',
                      icon: Icons.delete_outline_rounded,
                      destructive: true,
                      onSelected: () => MotionToast.show(context, 'Deleted', kind: MotionToastKind.plain),
                    ),
                  ],
                  child: Container(
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(colors: [scheme.primary, scheme.tertiary]),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Hold me',
                      style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w700, fontSize: 18),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              MotionMenuButton(
                tooltip: 'More',
                actions: [
                  MotionMenuAction(label: 'Rename', icon: Icons.edit_outlined, onSelected: () {}),
                  MotionMenuAction(label: 'Duplicate', icon: Icons.copy_rounded, onSelected: () {}),
                  MotionMenuAction(label: 'Archive', icon: Icons.archive_outlined, onSelected: () {}),
                ],
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: scheme.secondaryContainer,
                  child: const Icon(Icons.more_horiz_rounded),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------- Sheets ----------------
class SheetsDemo extends StatelessWidget {
  const SheetsDemo({super.key});

  @override
  Widget build(BuildContext context) => _DemoPage(
    title: 'Sheets & dialogs',
    children: [
      _Block(
        'Bottom sheet',
        FilledButton.tonal(
          onPressed: () => showMotionSheet<void>(
            context: context,
            builder: (context) => Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Share to',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 18,
                    runSpacing: 12,
                    children: [
                      for (final (i, (icon, label)) in const [
                        (Icons.link, 'Copy link'),
                        (Icons.mail_outline, 'Mail'),
                        (Icons.message_outlined, 'Messages'),
                        (Icons.more_horiz, 'More'),
                      ].indexed)
                        MotionEntrance(
                          delay: Duration(milliseconds: 120 + 50 * i),
                          child: Column(
                            children: [
                              CircleAvatar(radius: 28, child: Icon(icon)),
                              const SizedBox(height: 6),
                              Text(label),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          child: const Text('Open sheet'),
        ),
      ),
      _Block(
        'Dialog',
        FilledButton.tonal(
          onPressed: () => showMotionDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Discard draft?'),
              content: const Text('Your changes will be lost.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Keep editing')),
                FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Discard')),
              ],
            ),
          ),
          child: const Text('Open dialog'),
        ),
      ),
      _Block(
        'Toast with undo',
        FilledButton.tonal(
          onPressed: () => MotionToast.show(
            context,
            'Message archived',
            kind: MotionToastKind.plain,
            actionLabel: 'Undo',
            onAction: () {},
          ),
          child: const Text('Archive'),
        ),
      ),
    ],
  );
}

// ---------------- Lists ----------------
class ListsDemo extends StatefulWidget {
  const ListsDemo({super.key});

  @override
  State<ListsDemo> createState() => _ListsDemoState();
}

class _ListsDemoState extends State<ListsDemo> {
  final scroll = ScrollController();
  int count = 12;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      floatingActionButton: MotionScrollToTop(controller: scroll),
      body: CustomScrollView(
        controller: scroll,
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          MotionCollapsingHeader(
            title: 'Weekend in Lisbon',
            leading: const BackButton(),
            actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.ios_share_rounded))],
            background: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [scheme.primary, scheme.tertiary, const Color(0xFFFFB020)],
                ),
              ),
              child: const Align(
                alignment: Alignment(.7, -.2),
                child: Icon(Icons.wb_sunny_rounded, size: 96, color: Colors.white70),
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: true,
            child: MotionStaggeredList(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: count,
              itemBuilder: (context, i) => Card.filled(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text('Place ${i + 1}'),
                  subtitle: const Text('Cascades in as it appears'),
                ),
              ),
              footer: MotionLoadMore(
                hasMore: count < 36,
                onLoad: () async {
                  await Future<void>.delayed(const Duration(milliseconds: 900));
                  if (mounted) setState(() => count += 8);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Chat ----------------
class _Msg {
  _Msg(this.text, this.me, {this.receipt, this.voice = false, this.photo = false});

  final String text;
  final bool me, voice, photo;
  MotionReceipt? receipt;
  String? reaction;
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.title});

  final String title;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final messages = <_Msg>[
    _Msg('Are we still on for Saturday?', false),
    _Msg('Yes! I found a great place for brunch', true, receipt: MotionReceipt.read),
    _Msg('', true, receipt: MotionReceipt.read, photo: true),
    _Msg('', false, voice: true),
  ];
  final input = TextEditingController();
  final timers = <Timer>[];
  bool typing = false, playing = false;
  double voice = 0;
  Timer? voiceTimer;

  @override
  void dispose() {
    for (final t in timers) {
      t.cancel();
    }
    voiceTimer?.cancel();
    input.dispose();
    super.dispose();
  }

  void after(int ms, VoidCallback f) => timers.add(
    Timer(Duration(milliseconds: ms), () {
      if (mounted) setState(f);
    }),
  );

  void send() {
    final text = input.text.trim();
    if (text.isEmpty) return;
    final m = _Msg(text, true, receipt: MotionReceipt.sending);
    setState(() => messages.add(m));
    input.clear();
    after(400, () => m.receipt = MotionReceipt.sent);
    after(1100, () => m.receipt = MotionReceipt.delivered);
    after(1900, () {
      m.receipt = MotionReceipt.read;
      typing = true;
    });
    after(3800, () {
      typing = false;
      messages.add(_Msg('Perfect, see you there 👋', false));
    });
  }

  void togglePlay(bool play) {
    setState(() => playing = play);
    voiceTimer?.cancel();
    if (!play) return;
    voiceTimer = Timer.periodic(const Duration(milliseconds: 60), (t) {
      setState(() => voice = math.min(1, voice + .012));
      if (voice >= 1) {
        t.cancel();
        setState(() {
          playing = false;
          voice = 0;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final samples = [for (var i = 0; i < 34; i++) .25 + .75 * (math.sin(i * .7) * math.sin(i * .23)).abs()];
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              reverse: true,
              children: [
                MotionTypingIndicator(visible: typing),
                for (final m in messages.reversed)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: MotionMessageBubble(
                      key: ObjectKey(m),
                      isMe: m.me,
                      time: m.me ? '9:41' : null,
                      receipt: m.receipt,
                      reaction: m.reaction,
                      onReact: (r) => setState(() => m.reaction = r),
                      animate: messages.indexOf(m) > 3,
                      child: m.photo
                          ? MotionPhoto(
                              tag: m,
                              child: Container(
                                width: 200,
                                height: 140,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Color(0xFFFFB020), Color(0xFFFF3D68)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: const Icon(Icons.restaurant_rounded, color: Colors.white, size: 48),
                              ),
                            )
                          : m.voice
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                MotionPlayPauseButton(playing: playing, onChanged: togglePlay, size: 40),
                                const SizedBox(width: 8),
                                MotionWaveform(
                                  samples: samples,
                                  progress: voice,
                                  onSeek: (p) => setState(() => voice = p),
                                  height: 30,
                                ),
                              ],
                            )
                          : Text(m.text),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      onSubmitted: (_) => send(),
                      decoration: InputDecoration(
                        hintText: 'Message',
                        filled: true,
                        fillColor: scheme.surfaceContainerHigh,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                    ),
                  ),
                  MotionRecordButton(size: 52, onStop: () => MotionToast.show(context, 'Voice note saved')),
                  MotionIconButton.send(onPressed: send, size: 48),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Media ----------------
class MediaDemo extends StatefulWidget {
  const MediaDemo({super.key});

  @override
  State<MediaDemo> createState() => _MediaDemoState();
}

class _MediaDemoState extends State<MediaDemo> {
  bool playing = false;
  double progress = .35;

  @override
  Widget build(BuildContext context) {
    final samples = [for (var i = 0; i < 40; i++) .2 + .8 * (math.sin(i * .5) * math.cos(i * .17)).abs()];
    const colors = [
      Color(0xFF3355FF),
      Color(0xFF12B76A),
      Color(0xFFFF3D68),
      Color(0xFFFFB020),
      Color(0xFF7A5AF8),
      Color(0xFF0BA5EC),
    ];
    return _DemoPage(
      title: 'Media',
      children: [
        _Block(
          'Voice note',
          Row(
            children: [
              MotionPlayPauseButton(playing: playing, onChanged: (v) => setState(() => playing = v)),
              const SizedBox(width: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => MotionWaveform(
                    samples: samples.take((box.maxWidth / 5).floor()).toList(),
                    progress: progress,
                    onSeek: (p) => setState(() => progress = p),
                  ),
                ),
              ),
            ],
          ),
        ),
        _Block(
          'Record · tap to start and stop',
          Center(child: MotionRecordButton(onStop: () => MotionToast.show(context, 'Saved'))),
        ),
        _Block(
          'Photos · tap, pinch, double-tap, drag down',
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (final (i, c) in colors.indexed)
                MotionPhoto(
                  tag: 'photo$i',
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [c, Color.lerp(c, Colors.white, .45)!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: const AspectRatio(
                      aspectRatio: 1,
                      child: Icon(Icons.landscape_rounded, color: Colors.white, size: 40),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------- Numbers ----------------
class NumbersDemo extends StatefulWidget {
  const NumbersDemo({super.key});

  @override
  State<NumbersDemo> createState() => _NumbersDemoState();
}

class _NumbersDemoState extends State<NumbersDemo> {
  final rnd = math.Random(4);
  double balance = 12480.50;
  var chart = <double>[12, 18, 14, 22, 19, 27, 24, 31, 29, 36];
  int rating = 3, step = 1, timer = 0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _DemoPage(
      title: 'Numbers & data',
      children: [
        _Block(
          'Rolling counter',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MotionCounter(
                value: balance,
                prefix: r'$',
                fractionDigits: 2,
                style: text.displaySmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton.tonal(
                    onPressed: () => setState(() => balance += 1 + rnd.nextInt(400) + rnd.nextDouble()),
                    child: const Text('Add'),
                  ),
                  OutlinedButton(
                    onPressed: () => setState(() => balance = math.max(0, balance - 250)),
                    child: const Text('Spend 250'),
                  ),
                ],
              ),
            ],
          ),
        ),
        _Block(
          'Chart · drag to inspect',
          MotionLineChart(values: chart, label: (i, v) => 'Day ${i + 1}: ${v.toStringAsFixed(0)}'),
          trailing: TextButton(
            onPressed: () => setState(() => chart = [for (var i = 0; i < 10; i++) 10 + rnd.nextInt(30).toDouble()]),
            child: const Text('Shuffle'),
          ),
        ),
        _Block(
          'Rating',
          Center(
            child: MotionRating(value: rating, onChanged: (v) => setState(() => rating = v), size: 40),
          ),
        ),
        _Block(
          'Stepper',
          Column(
            children: [
              MotionStepper(steps: const ['Cart', 'Address', 'Payment', 'Review'], current: step),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: step > 0 ? () => setState(() => step--) : null, child: const Text('Back')),
                  FilledButton(onPressed: step < 4 ? () => setState(() => step++) : null, child: const Text('Next')),
                ],
              ),
            ],
          ),
        ),
        _Block(
          'Countdown',
          Center(
            child: MotionCountdown(key: ValueKey(timer), duration: const Duration(seconds: 12)),
          ),
          trailing: TextButton(onPressed: () => setState(() => timer++), child: const Text('Restart')),
        ),
      ],
    );
  }
}

// ---------------- Shopping ----------------
class ShopDemo extends StatefulWidget {
  const ShopDemo({super.key});

  @override
  State<ShopDemo> createState() => _ShopDemoState();
}

class _ShopDemoState extends State<ShopDemo> {
  int qty = 1, stage = 1, coupon = 0;

  void pay(bool succeed) => showMotionSheet<void>(
    context: context,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Center(
        child: MotionPayment(
          pay: () async {
            await Future<void>.delayed(const Duration(milliseconds: 2200));
            return succeed;
          },
          onDone: (ok) => Future<void>.delayed(const Duration(milliseconds: 900), () {
            if (context.mounted) Navigator.of(context).pop();
          }),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => _DemoPage(
    title: 'Shopping',
    children: [
      _Block(
        'Quantity · 1 to 5',
        Row(
          children: [
            const Expanded(
              child: Text('Linen shirt', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            MotionQuantity(value: qty, max: 5, onChanged: (v) => setState(() => qty = v)),
          ],
        ),
      ),
      _Block(
        'Payment',
        Wrap(
          spacing: 8,
          children: [
            FilledButton(onPressed: () => pay(true), child: const Text('Pay \$48')),
            OutlinedButton(onPressed: () => pay(false), child: const Text('Try a declined card')),
          ],
        ),
      ),
      _Block(
        'Order tracking',
        MotionOrderTimeline(
          current: stage,
          steps: const [
            MotionTimelineStep('Order placed', 'Mon, 9:41'),
            MotionTimelineStep('Packed', 'Tue, 14:02'),
            MotionTimelineStep('Out for delivery', 'Courier is nearby'),
            MotionTimelineStep('Delivered'),
          ],
        ),
        trailing: TextButton(onPressed: () => setState(() => stage = (stage + 1) % 5), child: const Text('Advance')),
      ),
      _Block(
        'Coupon',
        Center(
          child: MotionLottie(MotionAsset.coupon, key: ValueKey(coupon), autoplay: 'apply', size: 140),
        ),
        trailing: TextButton(
          onPressed: () {
            setState(() => coupon++);
            MotionToast.show(context, 'SPRING20 applied · −20%');
          },
          child: const Text('Apply'),
        ),
      ),
    ],
  );
}

// ---------------- Security ----------------
class SecurityDemo extends StatefulWidget {
  const SecurityDemo({super.key});

  @override
  State<SecurityDemo> createState() => _SecurityDemoState();
}

class _SecurityDemoState extends State<SecurityDemo> {
  int attempts = 0, bio = 0;
  bool locked = true;

  @override
  Widget build(BuildContext context) => _DemoPage(
    title: 'Security',
    children: [
      _Block(
        'Fingerprint · fails once, then works',
        Center(
          child: MotionBiometric(
            key: ValueKey(bio),
            authenticate: () async {
              await Future<void>.delayed(const Duration(milliseconds: 1600));
              return (++attempts).isEven;
            },
          ),
        ),
        trailing: TextButton(onPressed: () => setState(() => bio++), child: const Text('Reset')),
      ),
      _Block(
        'Lock',
        Center(
          child: GestureDetector(
            onTap: () {
              MotionFeedback.fire(context, locked ? MotionMoment.unlock : MotionMoment.select);
              setState(() => locked = !locked);
            },
            child: MotionStateIcon(
              asset: MotionAsset.lock,
              value: !locked,
              onMarker: 'unlock',
              offMarker: 'lock',
              size: 96,
            ),
          ),
        ),
      ),
      _Block(
        'PIN · 1234',
        Center(
          child: MotionPinPad(
            onCompleted: (pin) async {
              await Future<void>.delayed(const Duration(milliseconds: 250));
              return pin == '1234';
            },
            onSuccess: () => MotionToast.show(context, 'Unlocked'),
          ),
        ),
      ),
    ],
  );
}

// ---------------- System ----------------
class SystemDemo extends StatelessWidget {
  const SystemDemo({super.key});

  void _open(BuildContext context, Widget body) => Navigator.of(context).push(
    MotionPageRoute<void>(
      builder: (context) => Scaffold(appBar: AppBar(), body: body),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return _DemoPage(
      title: 'System screens',
      children: [
        _Block(
          'Theme · the new theme spreads from the button',
          Row(
            children: [
              const Expanded(child: Text('Dark mode')),
              MotionThemeSwitch(isDark: dark, onChanged: (v) => DemoSettings.of(context).setDark(v)),
            ],
          ),
        ),
        _Block(
          'Permissions',
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (kind, title, message) in const [
                (
                  MotionPermissionKind.location,
                  'See what’s nearby',
                  'We use your location to show places and events around you.',
                ),
                (MotionPermissionKind.camera, 'Scan in a snap', 'Allow camera access to scan cards and receipts.'),
                (
                  MotionPermissionKind.notifications,
                  'Never miss a reply',
                  'Turn on notifications to hear back the moment someone answers.',
                ),
              ])
                FilledButton.tonal(
                  onPressed: () => _open(
                    context,
                    Builder(
                      builder: (context) => MotionPermission(
                        kind: kind,
                        title: title,
                        message: message,
                        onAllow: () => Navigator.of(context).pop(),
                        onLater: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                  child: Text(kind.name[0].toUpperCase() + kind.name.substring(1)),
                ),
            ],
          ),
        ),
        _Block(
          'Status pages',
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, view) in [
                ('No results', const MotionStatusView.noResults()),
                ('404', MotionStatusView.notFound(onAction: () {})),
                ('Update', MotionStatusView.update(onAction: () {})),
                ('Maintenance', const MotionStatusView.maintenance()),
                ('Offline', MotionStatusView.offline(onAction: () {})),
                ('Empty', const MotionStatusView.empty()),
              ])
                FilledButton.tonal(onPressed: () => _open(context, view), child: Text(label)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Lets demo pages flip app-wide settings.
class DemoSettings extends InheritedWidget {
  const DemoSettings({super.key, required this.setDark, required super.child});

  final ValueChanged<bool> setDark;

  static DemoSettings of(BuildContext context) => context.getInheritedWidgetOfExactType<DemoSettings>()!;

  @override
  bool updateShouldNotify(DemoSettings oldWidget) => false;
}

// ---------------- Rewards ----------------
class RewardsDemo extends StatefulWidget {
  const RewardsDemo({super.key});

  @override
  State<RewardsDemo> createState() => _RewardsDemoState();
}

class _RewardsDemoState extends State<RewardsDemo> {
  int streak = 6;

  @override
  Widget build(BuildContext context) => _DemoPage(
    title: 'Rewards',
    children: [
      _Block(
        'Streak',
        Center(child: MotionStreak(count: streak)),
        trailing: TextButton(onPressed: () => setState(() => streak++), child: const Text('+1 day')),
      ),
      _Block(
        'Moments',
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: () => MotionReward.show(
                context,
                kind: MotionRewardKind.badge,
                title: 'Early bird',
                message: 'You finished 5 workouts before 8am.',
              ),
              child: const Text('Unlock badge'),
            ),
            FilledButton.tonal(
              onPressed: () => MotionReward.show(
                context,
                kind: MotionRewardKind.levelUp,
                title: 'Level 12',
                message: 'New themes are now available.',
              ),
              child: const Text('Level up'),
            ),
          ],
        ),
      ),
    ],
  );
}

// ---------------- Haptics ----------------
class HapticsDemo extends StatelessWidget {
  const HapticsDemo({super.key});

  @override
  Widget build(BuildContext context) => _DemoPage(
    title: 'Haptics & sound',
    children: [
      const Text(
        'Tap a moment to feel it. Turn on sound in Profile to hear it too. Every Motion Kit widget fires these for you.',
      ),
      _Block(
        'Moments',
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in MotionMoment.values)
              ActionChip(label: Text(m.name), onPressed: () => MotionFeedback.fire(context, m)),
          ],
        ),
      ),
    ],
  );
}
