import 'package:material_ui/material_ui.dart';

import 'speech.dart';


String str(Object? raw) => raw is String ? raw : '';

/// The version the About panel shows. A test compares it with pubspec.yaml, so
/// it cannot drift behind the build the way "الإصدار 1.3.0" did.
const appVersion = '1.19.1';

const _isoStart = '\u2066';
const _isoEnd = '\u2069';

// Arabic letters only: the Arabic comma, semicolon and question mark are
// neutral and must not break a Latin run that sits between them.
final _arabicLetter = RegExp(r'[\u0620-\u064A\u066E-\u06D3]');
final _latinLetter = RegExp(r'[A-Za-z\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u00FF\u0100-\u017F]');
final _space = RegExp(r'\s');
final _digit = RegExp(r'[0-9]');

/// Wraps every Latin run that sits inside an Arabic sentence in a left-to-right
/// isolate. Without this the bidi algorithm reorders the German: "Ich bin
/// müde." comes out as "müde. bin Ich". Umlauts count as Latin letters, which a
/// plain [A-Za-z] test misses.
String bidiTitle(Object? raw) {
  final value = str(raw);
  if (value.isEmpty) return value;
  if (!_latinLetter.hasMatch(value)) return value;
  if (!_arabicLetter.hasMatch(value)) return '$_isoStart$value$_isoEnd';

  final chars = value.split('');
  // 0 = Arabic, 1 = Latin, 2 = neutral (digits, punctuation, spaces)
  // Digits count as part of a Latin run: "Die Zahlen bis 1000" is one run, so
  // the number is not left outside the isolate to be reordered on its own.
  final kinds = <int>[
    for (final ch in chars)
      _latinLetter.hasMatch(ch) || _digit.hasMatch(ch)
          ? 1
          : _arabicLetter.hasMatch(ch)
          ? 0
          : 2,
  ];

  // Kept as a list, not a buffer: pulling punctuation back to the front of a
  // Latin run means taking back characters already emitted. The old buffer
  // could not, so "(sein)" came out as "((sein)".
  final out = <String>[];
  var i = 0;
  while (i < chars.length) {
    if (kinds[i] != 1) {
      out.add(chars[i]);
      i++;
      continue;
    }
    // Pull in punctuation glued to the front of the run, so "(aus)" keeps its
    // opening bracket inside the isolate.
    var start = i;
    while (start > 0 &&
        kinds[start - 1] == 2 &&
        !_space.hasMatch(chars[start - 1]) &&
        (start < 2 || kinds[start - 2] != 1)) {
      start--;
    }
    var end = i;
    while (end + 1 < chars.length) {
      if (kinds[end + 1] == 1) {
        end++;
        continue;
      }
      // A neutral run only stays inside the Latin span when Latin follows it.
      var look = end + 1;
      while (look < chars.length && kinds[look] == 2) {
        look++;
      }
      if (look < chars.length && kinds[look] == 1) {
        end = look;
        continue;
      }
      // Otherwise take the punctuation glued to the word ("müde." keeps its dot).
      var glued = end;
      var probe = end + 1;
      while (probe < chars.length &&
          kinds[probe] == 2 &&
          !_space.hasMatch(chars[probe])) {
        glued = probe;
        probe++;
      }
      end = glued;
      break;
    }
    // Everything before `i` is already emitted one character at a time, so
    // taking back the punctuation we just pulled in is a range removal.
    if (start < i) out.removeRange(out.length - (i - start), out.length);
    out.add(_isoStart);
    out.add(chars.sublist(start, end + 1).join());
    out.add(_isoEnd);
    i = end + 1;
  }
  return out.join();
}

/// Design tokens lifted from the desktop app's Design/Design.axaml so the phone
/// looks like the same product: same greens, same greys, same status pills.
const ink = Color(0xFF0B1F1A);
const mint = Color(0xFF7BE0B6);
const paper = Color(0xFFF2F3F2);
const night = Color(0xFF16181A);

class MasarColors extends ThemeExtension<MasarColors> {
  const MasarColors({
    required this.canvas,
    required this.sidebar,
    required this.sidebarText,
    required this.sidebarMuted,
    required this.sidebarActive,
    required this.card,
    required this.cardAlt,
    required this.border,
    required this.borderStrong,
    required this.inkColor,
    required this.muted,
    required this.faint,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.accentInk,
    required this.mintColor,
    required this.warn,
    required this.warnSoft,
    required this.danger,
    required this.trackBar,
    required this.hover,
    required this.todoBg,
    required this.todoFg,
    required this.assessBg,
    required this.assessFg,
    required this.doingBg,
    required this.doingFg,
    required this.doneBg,
    required this.doneFg,
    required this.hero,
  });

  final Color canvas;
  final Color sidebar;
  final Color sidebarText;
  final Color sidebarMuted;
  final Color sidebarActive;
  final Color card;
  final Color cardAlt;
  final Color border;
  final Color borderStrong;
  final Color inkColor;
  final Color muted;
  final Color faint;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color accentInk;
  final Color mintColor;
  final Color warn;
  final Color warnSoft;
  final Color danger;
  final Color trackBar;
  final Color hover;
  final Color todoBg;
  final Color todoFg;
  final Color assessBg;
  final Color assessFg;
  final Color doingBg;
  final Color doingFg;
  final Color doneBg;
  final Color doneFg;
  final List<Color> hero;

  static const light = MasarColors(
    canvas: Color(0xFFF2F3F2),
    sidebar: Color(0xFF1A1D1F),
    sidebarText: Color(0xFFE8EAE8),
    sidebarMuted: Color(0xFF9AA1A7),
    sidebarActive: Color(0xFF2B3033),
    card: Color(0xFFFFFFFF),
    cardAlt: Color(0xFFF6F7F6),
    border: Color(0xFFE2E4E2),
    borderStrong: Color(0xFFCDD1CE),
    inkColor: Color(0xFF16191B),
    muted: Color(0xFF5A6167),
    faint: Color(0xFF868D93),
    accent: Color(0xFF127A5B),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFE3F2EC),
    accentInk: Color(0xFF0A4A38),
    mintColor: Color(0xFF7BE0B6),
    warn: Color(0xFF8A5510),
    warnSoft: Color(0xFFFAF0DE),
    danger: Color(0xFFB23A31),
    trackBar: Color(0xFFE6E8E6),
    hover: Color(0xFFF2F4F3),
    todoBg: Color(0xFFECEEEC),
    todoFg: Color(0xFF4C545A),
    assessBg: Color(0xFFF7EBD6),
    assessFg: Color(0xFF7C520F),
    doingBg: Color(0xFFE1EAF7),
    doingFg: Color(0xFF1F4A7C),
    doneBg: Color(0xFFDCF0E7),
    doneFg: Color(0xFF0B5540),
    hero: [Color(0xFF1C2022), Color(0xFF252A2D), Color(0xFF2E3437)],
  );

  static const dark = MasarColors(
    canvas: Color(0xFF16181A),
    sidebar: Color(0xFF111314),
    sidebarText: Color(0xFFDDE1E0),
    sidebarMuted: Color(0xFF868D93),
    sidebarActive: Color(0xFF24282B),
    card: Color(0xFF202325),
    cardAlt: Color(0xFF262A2C),
    border: Color(0xFF303538),
    borderStrong: Color(0xFF3C4245),
    inkColor: Color(0xFFECEEEF),
    muted: Color(0xFF9BA2A8),
    faint: Color(0xFF787F85),
    accent: Color(0xFF4FD3A2),
    onAccent: Color(0xFF06231D),
    accentSoft: Color(0xFF1D3831),
    accentInk: Color(0xFFB6F0D8),
    mintColor: Color(0xFF7BE0B6),
    warn: Color(0xFFE0A356),
    warnSoft: Color(0xFF33281A),
    danger: Color(0xFFF07A70),
    trackBar: Color(0xFF2A2F31),
    hover: Color(0xFF23272A),
    todoBg: Color(0xFF26292C),
    todoFg: Color(0xFFA6ADB3),
    assessBg: Color(0xFF3A2E18),
    assessFg: Color(0xFFF0C07A),
    doingBg: Color(0xFF1B2A42),
    doingFg: Color(0xFF9CC7FA),
    doneBg: Color(0xFF123529),
    doneFg: Color(0xFF74E3B6),
    hero: [Color(0xFF062B26), Color(0xFF0B4438), Color(0xFF0F5A4B)],
  );

  @override
  MasarColors copyWith({Color? accent, Color? canvas}) => this;

  @override
  MasarColors lerp(ThemeExtension<MasarColors>? other, double t) =>
      t < 0.5 ? this : (other as MasarColors? ?? this);
}

extension MasarContext on BuildContext {
  MasarColors get c =>
      Theme.of(this).extension<MasarColors>() ?? MasarColors.dark;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  TextStyle get body => TextStyle(fontSize: 14, height: 1.7, color: c.inkColor);
}

ThemeData masarTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final m = dark ? MasarColors.dark : MasarColors.light;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: m.accent,
        brightness: brightness,
      ).copyWith(
        primary: m.accent,
        onPrimary: m.onAccent,
        surface: m.canvas,
        onSurface: m.inkColor,
        surfaceContainerLowest: m.card,
        surfaceContainerLow: m.cardAlt,
        surfaceContainer: m.cardAlt,
        onSurfaceVariant: m.muted,
        outline: m.borderStrong,
        outlineVariant: m.border,
        error: m.danger,
      );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'Cairo',
    scaffoldBackgroundColor: m.canvas,
    canvasColor: m.canvas,
    splashFactory: InkSparkle.splashFactory,
    textTheme: const TextTheme(
      displaySmall: TextStyle(fontSize: 30, height: 1.5, fontWeight: FontWeight.w700),
      headlineMedium: TextStyle(fontSize: 24, height: 1.5, fontWeight: FontWeight.w700),
      titleLarge: TextStyle(fontSize: 18, height: 1.65, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontSize: 15, height: 1.7, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontSize: 15, height: 1.75),
      bodyMedium: TextStyle(fontSize: 14, height: 1.75),
      bodySmall: TextStyle(fontSize: 12.5, height: 1.65),
      labelSmall: TextStyle(fontSize: 11.5, height: 1.6),
    ).apply(bodyColor: m.inkColor, displayColor: m.inkColor),
    appBarTheme: AppBarTheme(
      backgroundColor: m.canvas,
      surfaceTintColor: Colors.transparent,
      foregroundColor: m.inkColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Cairo',
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: m.inkColor,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: m.card,
      surfaceTintColor: Colors.transparent,
      height: 66,
      elevation: 0,
      indicatorColor: m.accentSoft,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 23,
          color: states.contains(WidgetState.selected) ? m.accentInk : m.faint,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Cairo',
          fontSize: 11.5,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w600,
          color: states.contains(WidgetState.selected) ? m.accentInk : m.muted,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: m.card,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: m.card,
      showDragHandle: true,
      dragHandleColor: m.borderStrong,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
    ),
    dividerTheme: DividerThemeData(color: m.border, thickness: 1, space: 1),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? m.onAccent : m.card,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? m.accent : m.trackBar,
      ),
      trackOutlineColor: WidgetStatePropertyAll(m.borderStrong),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: m.card,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      hintStyle: TextStyle(color: m.faint, fontSize: 13.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: m.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: m.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: m.accent, width: 1.4),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: m.sidebar,
      contentTextStyle: TextStyle(
        fontFamily: 'Cairo',
        color: m.sidebarText,
        fontSize: 13,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: m.cardAlt,
      selectedColor: m.accentSoft,
      side: BorderSide(color: m.border),
      labelStyle: TextStyle(
        fontFamily: 'Cairo',
        fontSize: 12.5,
        color: m.inkColor,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: m.accent,
        foregroundColor: m.onAccent,
        elevation: 0,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        textStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: m.accent,
        textStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: m.inkColor,
        side: BorderSide(color: m.borderStrong),
        minimumSize: const Size(0, 42),
        textStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    extensions: [m],
  );
}

/// Status vocabulary, the four states the tracker understands.
const stateLabels = {
  'todo': 'لسه',
  'assess': 'محتاج تقييم',
  'doing': 'شغال عليه',
  'done': 'خلصته',
};

class Panel extends StatelessWidget {
  const Panel({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.color,
    this.radius = 12,
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: m.border),
    );
    return Material(
      color: color ?? m.card,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Text(
    // An eyebrow carries titles: "الدرس 16 · Was ist Nominativ?" put the
    // question mark at the wrong end until the Latin run was isolated here.
    bidiTitle(title),
    style: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: .3,
      color: context.c.accent,
    ),
  );
}

class SectionHead extends StatelessWidget {
  const SectionHead(this.title, {this.caption, this.action, super.key});
  final String title;
  final String? caption;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MixedText(
                title,
                style: TextStyle(
                  fontSize: 18,
                  height: 1.6,
                  fontWeight: FontWeight.w700,
                  color: m.inkColor,
                ),
              ),
              if (caption != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: MixedText(
                    caption!,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.6,
                      color: m.muted,
                    ),
                  ),
                ),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

/// A page's own title block: bold title plus the one-line description every
/// desktop page opens with.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {this.line, this.eyebrow, super.key});
  final String title;
  final String? line;
  final String? eyebrow;
  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          Eyebrow(eyebrow!),
          const SizedBox(height: 3),
        ],
        MixedText(
          title,
          style: TextStyle(
            fontSize: 23,
            height: 1.5,
            fontWeight: FontWeight.w700,
            color: m.inkColor,
          ),
        ),
        if (line != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: MixedText(
              line!,
              style: TextStyle(fontSize: 13, height: 1.7, color: m.muted),
            ),
          ),
      ],
    );
  }
}

enum Tone { todo, assess, doing, done, accent, warn, plain }

class Pill extends StatelessWidget {
  const Pill(this.label, {this.tone = Tone.plain, this.dense = false, super.key});
  final String label;
  final Tone tone;
  final bool dense;

  static Tone toneOf(Object? status) => switch (status) {
    'todo' => Tone.todo,
    'assess' => Tone.assess,
    'doing' => Tone.doing,
    'done' => Tone.done,
    _ => Tone.plain,
  };

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final (bg, fg) = switch (tone) {
      Tone.todo => (m.todoBg, m.todoFg),
      Tone.assess => (m.assessBg, m.assessFg),
      Tone.doing => (m.doingBg, m.doingFg),
      Tone.done => (m.doneBg, m.doneFg),
      Tone.accent => (m.accentSoft, m.accentInk),
      Tone.warn => (m.warnSoft, m.warn),
      Tone.plain => (m.cardAlt, m.muted),
    };
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 7 : 9,
        vertical: dense ? 2 : 3.5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: MixedText(
        label,
        style: TextStyle(
          fontSize: dense ? 10.5 : 11.5,
          height: 1.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class Bar extends StatelessWidget {
  const Bar(this.value, {this.height = 6, this.color, super.key});
  final double value;
  final double height;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Stack(
        children: [
          Container(height: height, color: m.trackBar),
          FractionallySizedBox(
            widthFactor: v,
            child: Container(height: height, color: color ?? m.accent),
          ),
        ],
      ),
    );
  }
}


/// The month names the app prints, January first.
const _arabicMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// A date the way the app writes it: 12 ديسمبر 2026.
String arabicDate(DateTime at) =>
    '${at.day} ${_arabicMonths[at.month - 1]} ${at.year}';

/// Latin/numeric runs stay left-to-right inside an RTL page, like the desktop's
/// TextBlock.num.
class Num extends StatelessWidget {
  const Num(this.value, {this.style, this.maxLines = 1, super.key});
  final Object? value;
  final TextStyle? style;
  final int maxLines;
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Text(
      '$value',
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.left,
      style: style ?? TextStyle(
        fontWeight: FontWeight.w700,
        color: context.c.inkColor,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}

enum ButtonKind { primary, ghost, danger, quiet }

class MasarButton extends StatelessWidget {
  const MasarButton(
    this.label, {
    this.onPressed,
    this.kind = ButtonKind.primary,
    this.icon,
    this.expand = false,
    this.small = false,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final IconData? icon;
  final bool expand;
  final bool small;
  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final (bg, fg, side) = switch (kind) {
      ButtonKind.primary => (m.accent, m.onAccent, null),
      ButtonKind.ghost => (Colors.transparent, m.inkColor, m.borderStrong),
      ButtonKind.danger => (m.danger.withValues(alpha: .12), m.danger, null),
      ButtonKind.quiet => (m.cardAlt, m.inkColor, null),
    };
    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: small ? 15 : 17, color: fg),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: small ? 12.5 : 13.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ],
    );
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: side == null ? BorderSide.none : BorderSide(color: side),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: small ? 10 : 14,
            vertical: small ? 7 : 10,
          ),
          child: child,
        ),
      ),
    );
  }
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel(
    this.title,
    this.hint, {
    this.icon = Icons.inbox_outlined,
    this.action,
    super.key,
  });
  final String title;
  final String hint;
  final IconData icon;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Icon(icon, size: 30, color: m.accent),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: m.inkColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, height: 1.7, color: m.muted),
            ),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}

class PageList extends StatelessWidget {
  const PageList({required this.children, this.controller, super.key});
  final List<Widget> children;
  final ScrollController? controller;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 700),
      child: ListView(
        controller: controller,
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
        children: children,
      ),
    ),
  );
}

Future<T?> masarSheet<T>(
  BuildContext context,
  Widget Function(BuildContext) content,
) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 18, 22),
        child: content(context),
      ),
    ),
  ),
);

void toast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// A sentence that may mix Arabic and German, rendered with the German kept in
/// its own left-to-right run.
class MixedText extends StatelessWidget {
  const MixedText(this.value, {this.style, this.textAlign, super.key});

  final Object? value;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text(
    bidiTitle(value),
    style: style,
    textAlign: textAlign,
  );
}

/// The product mark, kept in the app bar on every page so the page itself can
/// carry its one heading. The desktop puts the same mark at the top of its
/// sidebar and lets each page own its title.
class Brand extends StatelessWidget {
  const Brand({this.compact = false, super.key});
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 30 : 34,
          height: compact ? 30 : 34,
          decoration: BoxDecoration(
            color: m.sidebar,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.route_rounded,
            size: compact ? 18 : 20,
            color: m.mintColor,
          ),
        ),
        const SizedBox(width: 9),
        Text(
          'مسار ألماني',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: compact ? 17 : 21,
            color: m.inkColor,
          ),
        ),
      ],
    );
  }
}

/// An ISO date inside an Arabic sentence. Without the left-to-right isolate the
/// bidi algorithm reorders it (2026-12-04 becomes 04-12-2026), so every date the
/// app prints goes through here, matching the desktop's own format.
String isoLabel(Object? value) => '\u2066${str(value)}\u2069';

/// An Arabic counted noun. Arabic changes the noun with the number: one, two,
/// three to ten, and eleven and up each take a different form, so every count
/// the app prints in words goes through here instead of pasting "غلطة" after
/// any number.
String counted(
  int n, {
  required String one,
  required String two,
  required String few,
  required String many,
}) {
  if (n == 1) return one;
  if (n == 2) return two;
  final rest = n % 100;
  if (rest >= 3 && rest <= 10) return '$n $few';
  return '$n $many';
}

/// The pronunciation under a German word: small, muted, and isolated
/// left-to-right so brackets and stress marks cannot jump position inside the
/// Arabic layout. Draws nothing at all when the word has no transcription.
class IpaLine extends StatelessWidget {
  const IpaLine(this.ipa, {this.align = TextAlign.left, super.key});

  final String? ipa;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final value = (ipa ?? '').trim();
    if (value.isEmpty) return const SizedBox.shrink();
    return Text(
      isoLabel(value),
      textAlign: align,
      style: TextStyle(
        fontSize: 11,
        height: 1.5,
        fontFamily: 'IpaSans',
        color: context.c.faint,
      ),
    );
  }
}

/// Speaks a German word with the phone's own voice, from wherever the word is
/// shown. Says so plainly when the device has no German voice.
class SpeakButton extends StatelessWidget {
  const SpeakButton(this.text, {this.size = 18, super.key});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: () async {
      final spoke = await Speech.say(text);
      if (!spoke && context.mounted) {
        toast(context, 'مفيش صوت ألماني على الجهاز ده.');
      }
    },
    icon: Icon(Icons.volume_up_rounded, size: size, color: context.c.accent),
    tooltip: 'اسمع النطق',
    visualDensity: VisualDensity.compact,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
  );
}

/// A page bar: back arrow, the brand, and whatever actions the page needs.
PreferredSizeWidget masarBar({List<Widget> actions = const []}) => AppBar(
  titleSpacing: 0,
  title: const Brand(compact: true),
  actions: [...actions, const SizedBox(width: 6)],
);
