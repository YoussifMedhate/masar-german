import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../backup.dart';
import '../design.dart';
import '../store.dart';

/// The cloud backup slice: one file that holds everything, a way to send it to
/// the place he keeps things (Drive, Files, a chat to himself), and the copies
/// the app keeps on the phone so a restore is always undoable.
///
/// Nothing on this screen claims a backup that did not happen. The date at the
/// top only moves when a file actually left the app, and the Android line
/// reports what the phone says, not what the app hopes.
class BackupPage extends StatefulWidget {
  const BackupPage(this.store, {this.backups, this.clock, super.key});

  final Store store;
  final BackupSink? backups;
  final DateTime Function()? clock;

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  BackupSink? _backups;
  List<BackupEntry> _entries = const [];
  bool? _autoBackup;
  bool _busy = false;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _backups = widget.backups;
    _load();
  }

  Future<BackupSink> _store() async {
    final existing = _backups;
    if (existing != null) return existing;
    return _backups = BackupStore(() async {
      final base = await getApplicationSupportDirectory();
      return Directory('${base.path}/backups');
    });
  }

  Future<void> _load() async {
    var auto = _autoBackup;
    if (auto == null) {
      try {
        final status = await const MethodChannel('masar/backup')
            .invokeMapMethod<String, Object?>('status');
        auto = status?['auto'] == true;
      } catch (_) {
        auto = null;
      }
    }
    List<BackupEntry> entries;
    try {
      entries = await (await _store()).list();
    } catch (_) {
      entries = const [];
    }
    if (!mounted) return;
    setState(() {
      _autoBackup = auto;
      _entries = entries;
    });
  }

  /// Sends the backup through the phone's share sheet. The date at the top only
  /// moves when the app he picked reports that it took the file.
  Future<void> _share(BuildContext context) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final text = buildBackup(
        widget.store.exportJson(),
        at: _now,
        appVersion: appVersion,
      );
      final shared = await const MethodChannel('masar/files')
          .invokeMethod<bool>('shareBackup', {
            'name': backupFileName(_now),
            'text': text,
          });
      if (shared == true) {
        await widget.store.markBackup(_now);
        if (context.mounted) {
          toast(context, 'النسخة خرجت من التطبيق. لو حفظتها في درايف، بقت على السحابة.');
        }
      } else if (context.mounted) {
        toast(
          context,
          'التطبيق اللي اخترته مردّش تأكيد إنه خد الملف، فالتاريخ فوق ما اتغيرش.',
        );
      }
    } catch (_) {
      if (context.mounted) {
        toast(context, 'مقدرناش نفتح قايمة المشاركة. جرّب تاني.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Writes a copy on the phone itself.
  Future<void> _saveLocal(BuildContext context) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await (await _store()).take(
        widget.store.exportJson(),
        at: _now,
        appVersion: appVersion,
      );
      await _load();
      if (context.mounted) {
        toast(context, 'اتحفظت نسخة على الموبايل. بقت في القايمة تحت.');
      }
    } catch (_) {
      if (context.mounted) toast(context, 'مقدرناش نحفظ نسخة على الموبايل.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Restores a copy he picks. Before anything is replaced, the app writes what
  /// he has now, so a wrong pick costs him nothing.
  Future<void> _restore(BuildContext context, BackupInfo info, String label) async {
    final go = await masarSheet<bool>(
      context,
      (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHead('ترجّع النسخة دي؟', caption: 'ده اللي الملف فيه'),
          const SizedBox(height: 10),
          Panel(
            child: Column(
              children: [
                _line(context, 'الكلمات', '${info.words}'),
                _line(context, 'الدروس اللي خلصتها', '${info.lessons}'),
                _line(
                  context,
                  'تاريخ النسخة',
                  info.at == null ? 'مش مكتوب في الملف' : arabicDate(info.at!),
                ),
                _line(context, 'اسم الملف', label),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'اللي عندك دلوقتي هيتشال، بس مش هيضيع: هنحفظ نسخة منه على الموبايل الأول، وتلاقيها في القايمة.',
            style: TextStyle(
              fontSize: 11.5,
              height: 1.7,
              color: context.c.muted,
            ),
          ),
          const SizedBox(height: 14),
          MasarButton(
            'رجّع النسخة',
            icon: Icons.restore_rounded,
            expand: true,
            onPressed: () => Navigator.pop(sheet, true),
          ),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: () => Navigator.pop(sheet, false),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(42),
            ),
            child: const Text('سيبها زي ما هي'),
          ),
        ],
      ),
    );
    if (go != true) return;
    try {
      await (await _store()).take(
        widget.store.exportJson(),
        at: _now,
        appVersion: appVersion,
      );
      await widget.store.importJson(info.progress);
      await _load();
      if (context.mounted) {
        toast(context, 'رجعت النسخة. اللي كان عندك محفوظ في القايمة لو غيرت رأيك.');
      }
    } on FormatException catch (error) {
      if (context.mounted) toast(context, error.message);
    } catch (_) {
      if (context.mounted) toast(context, 'مقدرناش نرجّع النسخة دي.');
    }
  }

  Future<void> _restoreFromFile(BuildContext context) async {
    String? text;
    try {
      text = await const MethodChannel('masar/files').invokeMethod<String>(
        'openProgress',
      );
    } catch (_) {
      if (context.mounted) toast(context, 'مقدرناش نفتح ملفات الموبايل.');
      return;
    }
    if (text == null || text.trim().isEmpty) return;
    BackupInfo info;
    try {
      info = BackupInfo.parse(text);
    } on FormatException catch (error) {
      if (context.mounted) toast(context, error.message);
      return;
    }
    if (!context.mounted) return;
    await _restore(context, info, 'الملف اللي اخترته');
  }

  Future<void> _restoreLocal(BuildContext context, BackupEntry entry) async {
    String text;
    try {
      text = await (await _store()).read(entry.name);
    } catch (_) {
      if (context.mounted) toast(context, 'مقدرناش نقرا النسخة دي من الموبايل.');
      return;
    }
    BackupInfo info;
    try {
      info = BackupInfo.parse(text);
    } on FormatException catch (error) {
      if (context.mounted) toast(context, error.message);
      return;
    }
    if (!context.mounted) return;
    await _restore(context, info, entry.name);
  }

  Widget _line(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: context.c.muted),
          ),
        ),
        Flexible(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.left,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: context.c.inkColor,
            ),
          ),
        ),
      ],
    ),
  );

  /// A copy's date and time. Two copies from the same day are different
  /// copies, so the row has to say which is which.
  String _stamp(DateTime at) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${arabicDate(at)} · \u2066${two(at.hour)}:${two(at.minute)}\u2069';
  }

  String _size(int bytes) => bytes < 1024
      ? '$bytes بايت'
      : '${(bytes / 1024).round()} كيلوبايت';

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final last = widget.store.lastBackupAt;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'النسخة الاحتياطية',
            line: 'تقدمك كله في ملف واحد تقدر تحطه في درايف وترجعه في أي وقت',
            eyebrow: last == null ? 'لسه مفيش نسخة خرجت' : 'آخر نسخة: ${arabicDate(last)}',
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              children: [
                _line(
                  context,
                  'آخر نسخة خرجت من الموبايل',
                  last == null ? 'لسه مفيش' : _stamp(last),
                ),
                _line(
                  context,
                  'نسخ محفوظة على الموبايل',
                  '${_entries.length} من ${BackupStore.keep}',
                ),
                _line(
                  context,
                  'باك أب أندرويد التلقائي',
                  _autoBackup == null
                      ? 'مش معروف على الجهاز ده'
                      : _autoBackup!
                      ? 'مفعّل في إعدادات الموبايل'
                      : 'مقفول في إعدادات الموبايل',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          MasarButton(
            _busy ? 'لحظة…' : 'انسخ نسخة لدرايف أو أي مكان',
            icon: Icons.cloud_upload_outlined,
            expand: true,
            onPressed: _busy ? null : () => _share(context),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _saveLocal(context),
            icon: const Icon(Icons.save_alt_rounded, size: 18),
            label: const Text('احفظ نسخة على الموبايل'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(42),
            ),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _restoreFromFile(context),
            icon: const Icon(Icons.folder_open_rounded, size: 18),
            label: const Text('رجّع نسخة من ملف'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(42),
            ),
          ),
          const SizedBox(height: 18),
          const SectionHead(
            'نسخ على الموبايل',
            caption: 'آخر خمس نسخ، والأقدم بيتشال لوحده',
          ),
          const SizedBox(height: 10),
          if (_entries.isEmpty)
            const EmptyPanel(
              'مفيش نسخ محفوظة',
              'احفظ نسخة على الموبايل ولو مرة، وهتلاقيها هنا ترجعها لو حصل حاجة.',
              icon: Icons.inventory_2_outlined,
            )
          else
            for (final entry in _entries) ...[
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _stamp(entry.at),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: m.inkColor,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${counted(entry.words, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')} · '
                            '${counted(entry.lessons, one: 'درس واحد', two: 'درسين', few: 'دروس', many: 'درس')} · '
                            '${_size(entry.bytes)}',
                            style: TextStyle(fontSize: 11.5, color: m.muted),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _restoreLocal(context, entry),
                      child: const Text('رجّعها'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 10),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'إيه اللي بيحصل بالظبط',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '«انسخ نسخة» بتفتح قايمة المشاركة في الموبايل. اختار درايف أو الملفات أو ابعت الملف لنفسك، والنسخة تبقى بره التطبيق. '
                  'لو قفلت القايمة من غير ما تختار، مفيش نسخة بتتحفظ والتاريخ فوق مش بيتغير.',
                  style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
                ),
                const SizedBox(height: 8),
                Text(
                  'أندرويد نفسه كمان بياخد نسخة من بيانات التطبيق لحساب جوجل اللي على الموبايل، بس ده بيتحكم فيه من إعدادات الموبايل (النسخ الاحتياطي)، '
                  'والتطبيق مش بيعرف امتى آخر مرة حصل. عشان كده النسخة اللي فوق هي اللي مضمونة، وهي اللي تقدر تشوفها وترجعها بنفسك.',
                  style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
