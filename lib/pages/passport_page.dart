import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../passport.dart';
import '../store.dart';

/// The CEFR progress passport: 19 units, each with its can-do goal and the
/// figures the app really measured for it. A skill with nothing behind it says
/// «لسه ما اتقاسش» — never a guess, never a zero.
class PassportPage extends StatelessWidget {
  const PassportPage(this.store, {this.focus, super.key});

  final Store store;

  /// The level he opened the passport from, shown first.
  final String? focus;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final passport = Passport.of(store);
    final levels = [...passport.levels];
    if (focus != null) {
      levels.sort((a, b) {
        if (a.code == focus) return -1;
        if (b.code == focus) return 1;
        return 0;
      });
    }

    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'جواز التقدم',
            eyebrow: 'CEFR · ${passport.unitCount} وحدة',
            line: 'كل رقم هنا جه من شغل عملته في التطبيق. اللي ما اتقاسش بيقول كده.',
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              children: [
                _line(
                  context,
                  'وحدات فيها قياس',
                  '${passport.measuredUnits} / ${passport.unitCount}',
                ),
                _line(
                  context,
                  'شيك بوينتات محفوظة',
                  '${passport.checkpoints} / ${passport.unitCount}',
                ),
                _line(
                  context,
                  'امتحانات تجريبية خلصت',
                  passport.exams.isEmpty
                      ? 'لسه ما اتقاسش'
                      : '${passport.exams.length}',
                  unmeasured: passport.exams.isEmpty,
                ),
              ],
            ),
          ),
          for (final level in levels) ...[
            const SizedBox(height: 16),
            SectionHead(
              // The level title already carries its code.
              level.title,
              caption: counted(
                level.units.length,
                one: 'وحدة واحدة',
                two: 'وحدتين',
                few: 'وحدات',
                many: 'وحدة',
              ),
            ),
            const SizedBox(height: 6),
            _ExamPanel(passport.exams[level.code], level: level),
            for (final evidence in passport.of(level)) ...[
              const SizedBox(height: 8),
              _UnitCard(store, evidence),
            ],
          ],
          const SizedBox(height: 16),
          Panel(
            color: m.cardAlt,
            child: MixedText(
              'القياس في مسار أربع حاجات بس: شيك بوينت الوحدة، إجاباتك في المراجعة، '
              'وامتحان المستوى التجريبي. مفيش تقييم من نفسك، ومفيش رقم من غير قياس.',
              style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _line(
    BuildContext context,
    String label,
    String value, {
    bool unmeasured = false,
  }) {
    final m = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: MixedText(
              label,
              style: TextStyle(fontSize: 12.5, color: m.inkColor),
            ),
          ),
          unmeasured
              ? MixedText(
                  value,
                  style: TextStyle(fontSize: 11.5, color: m.muted),
                )
              : Num(value, style: TextStyle(fontSize: 13, color: m.accentInk)),
        ],
      ),
    );
  }
}

/// The last finished mock exam for a level, section by section.
class _ExamPanel extends StatelessWidget {
  const _ExamPanel(this.evidence, {required this.level});

  final ExamEvidence? evidence;
  final Level level;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final exam = evidence;
    if (exam == null) {
      return Panel(
        child: MixedText(
          'امتحان ${level.code} التجريبي: لسه ما اتقاسش',
          style: TextStyle(fontSize: 12, color: m.muted),
        ),
      );
    }
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: MixedText(
                  'امتحان ${level.code} التجريبي',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
              ),
              Num(
                '${exam.right} / ${exam.asked}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: m.accentInk,
                ),
              ),
              const SizedBox(width: 6),
              Pill(
                exam.passed
                    ? 'فوق ${isoLabel('60%')}'
                    : 'تحت ${isoLabel('60%')}',
                tone: exam.passed ? Tone.done : Tone.assess,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 2),
          MixedText(
            passportDate(exam.at),
            style: TextStyle(fontSize: 10.5, color: m.muted),
          ),
          const SizedBox(height: 6),
          for (final entry in exam.sections.entries)
            _EvidenceRow(
              label: passportSkillLabel(entry.key),
              evidence: entry.value,
              // The panel's own header already names the exam and its date.
              showSource: false,
            ),
          const SizedBox(height: 4),
          MixedText(
            'الامتحان مش بيقيّم الكلام، فمفيش رقم ليه هنا.',
            style: TextStyle(fontSize: 10.5, height: 1.6, color: m.muted),
          ),
          const SizedBox(height: 2),
          // The rule behind the pill, and what it is applied to. Goethe's
          // pass mark is 60% for A1, A2 and B1 (goethe.de/de/spr/prf/pes/pas1
          // and /ins/de/de/prf/ogf), and A2 also asks for 45 of 75 written and
          // 15 of 25 spoken — which this app cannot check, because it does not
          // score speaking at all.
          MixedText(
            'الشرط هنا ${isoLabel('60%')} على الأقسام المتقيّمة، وده شرط جوته للامتحانات دي. '
            'جوته بيشترط كمان النجاح في الكلام، والتطبيق مش بيقيسه، فالحكم على '
            'القراءة والكتابة والسمع بس.',
            style: TextStyle(fontSize: 10.5, height: 1.7, color: m.muted),
          ),
        ],
      ),
    );
  }
}

/// One unit: its can-do goal, then a row per skill.
class _UnitCard extends StatelessWidget {
  const _UnitCard(this.store, this.evidence);

  final Store store;
  final UnitEvidence evidence;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final unit = evidence.unit;
    return Panel(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => UnitPassportPage(store, evidence),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MixedText(
            unit.title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: m.inkColor,
            ),
          ),
          const SizedBox(height: 2),
          MixedText(
            'أقدر أعمل: ${unit.canDo}',
            style: TextStyle(fontSize: 11.5, height: 1.6, color: m.muted),
          ),
          const SizedBox(height: 4),
          // Lesson progress, named as lesson progress: a bare 0/6 next to
          // «السمع 4/5» reads as "nothing measured in this unit".
          MixedText(
            'الدروس اللي خلصتها في الوحدة: ${evidence.lessonsDone} من '
            '${evidence.lessonsTotal}',
            style: TextStyle(fontSize: 11, height: 1.6, color: m.muted),
          ),
          const SizedBox(height: 8),
          Divider(height: 1, color: m.border),
          const SizedBox(height: 6),
          for (final skill in passportSkills)
            _EvidenceRow(
              label: passportSkillLabel(skill),
              evidence: evidence.checkpoint[skill],
              why: skill == 'sprechen' ? speakingWhy : null,
            ),
          _EvidenceRow(
            label: 'كلمات الوحدة',
            evidence: evidence.review,
            why: 'لسه ما جاوبتش على كلمة من الوحدة دي في المراجعة',
          ),
        ],
      ),
    );
  }
}

/// One skill row: a figure with its source, or the honest gap.
class _EvidenceRow extends StatelessWidget {
  const _EvidenceRow({
    required this.label,
    this.evidence,
    this.why,
    this.showSource = true,
  });

  final String label;
  final SkillEvidence? evidence;

  /// Printed under «لسه ما اتقاسش» when the gap has a reason worth naming.
  final String? why;

  /// False when the panel around the row already names where it came from.
  final bool showSource;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final value = evidence;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: MixedText(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: m.inkColor,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: value == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MixedText(
                        'لسه ما اتقاسش',
                        style: TextStyle(fontSize: 12, color: m.muted),
                      ),
                      if (why != null)
                        MixedText(
                          why,
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 1.6,
                            color: m.muted,
                          ),
                        ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Num(
                            '${value.right} / ${value.asked}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: m.accentInk,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Num(
                            '${value.share}%',
                            style: TextStyle(fontSize: 11, color: m.muted),
                          ),
                        ],
                      ),
                      if (showSource)
                        MixedText(
                          value.at == null
                              ? value.source
                              : '${value.source} · ${passportDate(value.at!)}',
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 1.6,
                            color: m.muted,
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// One unit, opened: its can-do goal, the goal of every lesson inside it with
/// what the app knows about that lesson, then the measured evidence.
class UnitPassportPage extends StatelessWidget {
  const UnitPassportPage(this.store, this.evidence, {super.key});

  final Store store;
  final UnitEvidence evidence;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final level = evidence.level;
    final unit = evidence.unit;
    final lessons = level.lessonsOf(unit);
    final exam = examEvidence(store, level);

    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            unit.title,
            eyebrow: '${level.code} · الوحدة',
            line: 'أقدر أعمل: ${unit.canDo}',
          ),
          const SizedBox(height: 12),
          SectionHead(
            'أهداف الدروس',
            caption: counted(
              lessons.length,
              one: 'درس واحد',
              two: 'درسين',
              few: 'دروس',
              many: 'درس',
            ),
          ),
          const SizedBox(height: 6),
          for (final lesson in lessons) ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: MixedText(
                          'الدرس ${lesson.number}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: m.inkColor,
                          ),
                        ),
                      ),
                      Pill(
                        store.isDone(lesson.id) ? 'خلصته' : 'لسه مفتوح',
                        tone: store.isDone(lesson.id) ? Tone.done : Tone.plain,
                        dense: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  MixedText(
                    lesson.goal.isEmpty ? lesson.title : lesson.goal,
                    style: TextStyle(fontSize: 11.5, height: 1.6, color: m.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 6),
          const SectionHead('الأدلة'),
          const SizedBox(height: 6),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final skill in passportSkills)
                  _EvidenceRow(
                    label: passportSkillLabel(skill),
                    evidence: evidence.checkpoint[skill],
                    why: skill == 'sprechen' ? speakingWhy : null,
                  ),
                _EvidenceRow(
                  label: 'كلمات الوحدة',
                  evidence: evidence.review,
                  why: 'لسه ما جاوبتش على كلمة من الوحدة دي في المراجعة',
                ),
                const SizedBox(height: 4),
                MixedText(
                  'الشيك بوينت بيقيس الوحدة دي بنفسها. المراجعة بتحسب إجاباتك على '
                  'كلمات الوحدة. مفيش رقم هنا جه من غير قياس.',
                  style: TextStyle(fontSize: 10.5, height: 1.7, color: m.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Panel(
            color: m.cardAlt,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MixedText(
                  exam == null
                      ? 'امتحان ${level.code} التجريبي: لسه ما اتقاسش'
                      : 'امتحان ${level.code} التجريبي: ${exam.right} / ${exam.asked}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 2),
                MixedText(
                  'الامتحان على المستوى كله مش على الوحدة، فمش بنحسبه دليل للوحدة.',
                  style: TextStyle(fontSize: 10.5, height: 1.7, color: m.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
