import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../store.dart';
import 'level_page.dart';

void openLevel(BuildContext context, Store store, Level level) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => LevelPage(store, level)),
  );
}

class LevelsPage extends StatelessWidget {
  const LevelsPage(this.store, {required this.onOpenLevel, super.key});

  final Store store;
  final void Function(Level level) onOpenLevel;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return PageList(
      children: [
        const SizedBox(height: 4),
        const PageHeader(
          'المستويات',
          line: 'A1 ثم A2 ثم B1 — كل مستوى دروسه وكلماته لوحده',
          eyebrow: 'اختر مستواك',
        ),
        const SizedBox(height: 14),
        for (final level in store.levels) ...[
          _LevelCard(store: store, level: level, onTap: () => onOpenLevel(level)),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 4),
        Panel(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: m.muted),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'تقدمك وكلماتك محفوظة لكل مستوى لوحده، والمراجعة بتجمع كلمات المستويات اللي بدأتها كلها.',
                  style: TextStyle(fontSize: 12.5, height: 1.7, color: m.muted),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.store,
    required this.level,
    required this.onTap,
  });

  final Store store;
  final Level level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final content = level.lessons;
    final done = store.doneCount(content);
    final active = store.activeLevel == level.code;
    final started = done > 0;
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Pill(
                level.code,
                tone: active ? Tone.accent : Tone.plain,
                dense: false,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MixedText(
                  level.title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
              ),
              if (active)
                const Pill('مستواك الحالي', tone: Tone.done, dense: true),
            ],
          ),
          const SizedBox(height: 6),
          MixedText(
            level.line,
            style: TextStyle(fontSize: 12.5, height: 1.7, color: m.muted),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Bar(done / (content.isEmpty ? 1 : content.length), height: 7)),
              const SizedBox(width: 10),
              Num(
                '$done/${content.length}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: m.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${counted(level.lessons.length, one: 'درس واحد', two: 'درسين', few: 'دروس', many: 'درسًا')} · ${counted(level.videoCount, one: 'فيديو واحد', two: 'فيديوهين', few: 'فيديوهات', many: 'فيديو')} · ${counted(level.wordCount, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')}',
            style: TextStyle(fontSize: 11.5, color: m.faint),
          ),
          const SizedBox(height: 10),
          MasarButton(
            started ? 'كمّل المستوى' : 'ابدأ المستوى',
            icon: Icons.play_arrow_rounded,
            kind: active ? ButtonKind.primary : ButtonKind.ghost,
            expand: true,
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}
