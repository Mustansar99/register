import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database_helper.dart';
import '../models/scratch_note.dart';
import '../services/widget_sync_service.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import '../widgets/register_decorations.dart';

/// TextEditingController that renders `# ` as H1 and `## ` as H2 with real
/// visual size and definition while keeping 1:1 character offsets for editing.
class RichScratchController extends TextEditingController {
  RichScratchController({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final rc = Theme.of(context).extension<RegisterColors>();
    final baseStyle = style ?? const TextStyle(fontSize: 14.5, height: 1.5);
    final ink = rc?.inkPrimary ?? baseStyle.color ?? Colors.black;
    final accent = rc?.accentBlue ?? Colors.blue;
    final muted = rc?.inkSecondary ?? Colors.grey;

    final lines = text.split('\n');
    final children = <InlineSpan>[];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final suffix = i < lines.length - 1 ? '\n' : '';

      if (line.startsWith('## ')) {
        children.add(TextSpan(
          text: '## ',
          style: baseStyle.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: accent.withValues(alpha: 0.45),
          ),
        ));
        children.add(TextSpan(
          text: '${line.substring(3)}$suffix',
          style: baseStyle.copyWith(
            fontSize: 17.5,
            fontWeight: FontWeight.w800,
            height: 1.35,
            color: accent,
          ),
        ));
      } else if (line.startsWith('# ')) {
        children.add(TextSpan(
          text: '# ',
          style: baseStyle.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: accent.withValues(alpha: 0.45),
          ),
        ));
        children.add(TextSpan(
          text: '${line.substring(2)}$suffix',
          style: baseStyle.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            height: 1.3,
            letterSpacing: -0.3,
            color: ink,
          ),
        ));
      } else if (line.startsWith('• ')) {
        children.add(TextSpan(
          text: '• ',
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w900,
            color: accent,
          ),
        ));
        children.add(TextSpan(
          text: '${line.substring(2)}$suffix',
          style: baseStyle.copyWith(color: ink),
        ));
      } else if (line.startsWith('────────')) {
        children.add(TextSpan(
          text: '$line$suffix',
          style: baseStyle.copyWith(
            color: muted.withValues(alpha: 0.6),
            letterSpacing: 1.5,
          ),
        ));
      } else {
        children.add(TextSpan(
          text: '$line$suffix',
          style: baseStyle.copyWith(color: ink),
        ));
      }
    }

    return TextSpan(style: baseStyle, children: children);
  }
}

/// Daily notebook screen with Separate (daily boxes) and Combine (continuous) modes
/// plus H1, H2, Smart Bullet, and Divider formatting bar.
class ScratchBookScreen extends StatefulWidget {
  const ScratchBookScreen({
    super.key,
    required this.controller,
    this.embedded = false,
  });

  final RegisterController controller;
  final bool embedded;

  @override
  State<ScratchBookScreen> createState() => _ScratchBookScreenState();
}

class _ScratchBookScreenState extends State<ScratchBookScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;

  bool _loading = true;
  bool _combined = false;
  bool _bulletMode = false;

  List<String> _dateKeys = [];
  final Map<String, RichScratchController> _dayControllers = {};
  final Map<String, FocusNode> _dayFocusNodes = {};
  final Map<String, String> _lastTexts = {};
  String? _activeDateKey;

  final RichScratchController _combinedController = RichScratchController();
  final FocusNode _combinedFocusNode = FocusNode();
  String _lastCombinedText = '';

  Timer? _saveDebounce;

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    for (final c in _dayControllers.values) {
      c.dispose();
    }
    for (final f in _dayFocusNodes.values) {
      f.dispose();
    }
    _combinedController.dispose();
    _combinedFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    List<ScratchNote> notes = const [];
    try {
      notes = await _db.getScratchNotes();
    } catch (_) {}
    final todayKey = ScratchNote.keyForDate(DateTime.now());

    final keys = <String>[todayKey];
    for (final n in notes) {
      if (!keys.contains(n.dateKey)) {
        keys.add(n.dateKey);
      }
      _ensureDayController(n.dateKey, n.content);
    }
    _ensureDayController(todayKey, _dayControllers[todayKey]?.text ?? '');
    keys.sort((a, b) => b.compareTo(a));

    if (!mounted) return;
    setState(() {
      _dateKeys = keys;
      _activeDateKey = todayKey;
      _loading = false;
    });
  }

  RichScratchController _ensureDayController(String key, String initial) {
    if (_dayControllers.containsKey(key)) return _dayControllers[key]!;
    final ctrl = RichScratchController(text: initial);
    _lastTexts[key] = initial;
    final node = FocusNode();
    node.addListener(() {
      if (node.hasFocus) {
        _activeDateKey = key;
        _syncBulletModeFromCursor(ctrl);
      }
    });
    _dayControllers[key] = ctrl;
    _dayFocusNodes[key] = node;
    return ctrl;
  }

  void _syncBulletModeFromCursor(TextEditingController ctrl) {
    final text = ctrl.text;
    final sel = ctrl.selection;
    if (!sel.isValid) return;
    final cursor = sel.baseOffset.clamp(0, text.length);
    final lineStart = cursor == 0 ? 0 : text.lastIndexOf('\n', cursor - 1) + 1;
    final lineEndIdx = text.indexOf('\n', cursor);
    final lineEnd = lineEndIdx == -1 ? text.length : lineEndIdx;
    final line = text.substring(lineStart, lineEnd);
    final onBullet = line.startsWith('• ');
    if (onBullet != _bulletMode && mounted) {
      setState(() => _bulletMode = onBullet);
    }
  }

  void _handleTextChanged(
    RichScratchController ctrl,
    String newText,
    String prevText, {
    String? dayKey,
  }) {
    final sel = ctrl.selection;
    final cursor = sel.isValid ? sel.baseOffset.clamp(0, newText.length) : newText.length;

    // Auto-continue bullet on Enter
    if (newText.length == prevText.length + 1 &&
        cursor > 0 &&
        newText[cursor - 1] == '\n') {
      final prevLineEnd = cursor - 1;
      final prevLineStart =
          prevLineEnd == 0 ? 0 : newText.lastIndexOf('\n', prevLineEnd - 1) + 1;
      final prevLine = newText.substring(prevLineStart, prevLineEnd);
      if (prevLine.startsWith('• ')) {
        final contentAfterBullet = prevLine.substring(2).trim();
        if (contentAfterBullet.isEmpty) {
          // Pressed Enter on empty bullet -> exit bullet mode and clear empty bullet
          final updated = newText.replaceRange(prevLineStart, cursor, '');
          ctrl.value = TextEditingValue(
            text: updated,
            selection: TextSelection.collapsed(offset: prevLineStart),
          );
          if (_bulletMode && mounted) setState(() => _bulletMode = false);
        } else {
          final updated = newText.replaceRange(cursor, cursor, '• ');
          ctrl.value = TextEditingValue(
            text: updated,
            selection: TextSelection.collapsed(offset: cursor + 2),
          );
          if (!_bulletMode && mounted) setState(() => _bulletMode = true);
        }
      }
    } else if (newText.length < prevText.length) {
      // Backspace / remove pressed: if bullet prefix was deleted, exit bullet mode
      final lineStart = cursor == 0 ? 0 : newText.lastIndexOf('\n', cursor - 1) + 1;
      final lineEndIdx = newText.indexOf('\n', cursor);
      final lineEnd = lineEndIdx == -1 ? newText.length : lineEndIdx;
      final line = newText.substring(lineStart, lineEnd);
      if (!line.startsWith('• ') && _bulletMode) {
        setState(() => _bulletMode = false);
      }
    }

    if (dayKey != null) {
      _lastTexts[dayKey] = ctrl.text;
      _scheduleSaveDay(dayKey);
    } else {
      _lastCombinedText = ctrl.text;
      _persistCombinedDebounced();
    }
  }

  void _scheduleSaveDay(String dateKey) {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 350), () async {
      final text = _dayControllers[dateKey]?.text ?? '';
      await _db.upsertScratchNote(dateKey, text);
      await WidgetSyncService.instance.sync(widget.controller);
    });
  }

  void _persistCombinedDebounced() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 400), () {
      _splitCombinedBack();
    });
  }

  String _formatHeaderForKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return key;
    final dt = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    final todayKey = ScratchNote.keyForDate(DateTime.now());
    final label = DateFormat('EEE, MMM d, yyyy').format(dt);
    return key == todayKey ? 'Today · $label' : label;
  }

  String _buildCombinedText() {
    final buf = StringBuffer();
    for (var i = 0; i < _dateKeys.length; i++) {
      final key = _dateKeys[i];
      final content = _dayControllers[key]?.text ?? '';
      if (i > 0) buf.write('\n\n');
      buf.writeln('=== $key · ${_formatHeaderForKey(key)} ===');
      buf.write(content);
    }
    return buf.toString();
  }

  Future<void> _splitCombinedBack() async {
    final text = _combinedController.text;
    final headerRegex = RegExp(
      r'^=== (\d{4}-\d{2}-\d{2})[^\n]*===\s*$',
      multiLine: true,
    );
    final matches = headerRegex.allMatches(text).toList();

    if (matches.isEmpty) {
      final todayKey = ScratchNote.keyForDate(DateTime.now());
      _ensureDayController(todayKey, text).text = text;
      _lastTexts[todayKey] = text;
      await _db.upsertScratchNote(todayKey, text);
      return;
    }

    for (var i = 0; i < matches.length; i++) {
      final key = matches[i].group(1)!;
      final start = matches[i].end;
      final end = (i + 1 < matches.length) ? matches[i + 1].start : text.length;
      final body = text
          .substring(start, end)
          .replaceFirst(RegExp(r'^\r?\n'), '')
          .replaceFirst(RegExp(r'\s+$'), '');
      if (!_dateKeys.contains(key)) {
        _dateKeys.add(key);
      }
      _ensureDayController(key, body).text = body;
      _lastTexts[key] = body;
      await _db.upsertScratchNote(key, body);
    }
    _dateKeys.sort((a, b) => b.compareTo(a));
  }

  Future<void> _toggleCombine() async {
    widget.controller.hapticSelection();
    if (!_combined) {
      final combined = _buildCombinedText();
      _combinedController.text = combined;
      _lastCombinedText = combined;
      setState(() => _combined = true);
    } else {
      await _splitCombinedBack();
      if (mounted) setState(() => _combined = false);
    }
  }

  Future<void> _addDayBox() async {
    widget.controller.hapticLight();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 2, 1, 1),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    final key = ScratchNote.keyForDate(picked);
    if (_combined) {
      await _splitCombinedBack();
      _combined = false;
    }
    setState(() {
      if (!_dateKeys.contains(key)) {
        _dateKeys.add(key);
        _dateKeys.sort((a, b) => b.compareTo(a));
      }
      _ensureDayController(key, '');
      _activeDateKey = key;
    });
    _dayFocusNodes[key]?.requestFocus();
  }

  RichScratchController? get _focusedController {
    if (_combined) return _combinedController;
    if (_activeDateKey != null && _dayControllers.containsKey(_activeDateKey)) {
      return _dayControllers[_activeDateKey];
    }
    if (_dateKeys.isNotEmpty) return _dayControllers[_dateKeys.first];
    return null;
  }

  void _applyHeading(String prefix) {
    final ctrl = _focusedController;
    if (ctrl == null) return;
    widget.controller.hapticLight();

    final text = ctrl.text;
    final sel = ctrl.selection;
    final cursor = sel.isValid ? sel.baseOffset.clamp(0, text.length) : text.length;
    final lineStart = cursor == 0 ? 0 : text.lastIndexOf('\n', cursor - 1) + 1;
    final lineEndIdx = text.indexOf('\n', cursor);
    final lineEnd = lineEndIdx == -1 ? text.length : lineEndIdx;
    final line = text.substring(lineStart, lineEnd);

    String newLine;
    int delta;
    if (line.startsWith(prefix)) {
      newLine = line.substring(prefix.length);
      delta = -prefix.length;
    } else if (prefix == '# ' && line.startsWith('## ')) {
      newLine = '# ${line.substring(3)}';
      delta = -1;
    } else if (prefix == '## ' && line.startsWith('# ')) {
      newLine = '## ${line.substring(2)}';
      delta = 1;
    } else {
      newLine = '$prefix$line';
      delta = prefix.length;
    }

    final updated = text.replaceRange(lineStart, lineEnd, newLine);
    ctrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(
        offset: (cursor + delta).clamp(0, updated.length),
      ),
    );
    _persistFocused();
  }

  void _toggleBullet() {
    final ctrl = _focusedController;
    if (ctrl == null) return;
    widget.controller.hapticLight();

    final text = ctrl.text;
    final sel = ctrl.selection;
    final cursor = sel.isValid ? sel.baseOffset.clamp(0, text.length) : text.length;
    final lineStart = cursor == 0 ? 0 : text.lastIndexOf('\n', cursor - 1) + 1;
    final lineEndIdx = text.indexOf('\n', cursor);
    final lineEnd = lineEndIdx == -1 ? text.length : lineEndIdx;
    final line = text.substring(lineStart, lineEnd);

    String newLine;
    int delta;
    bool nowBullet;
    if (line.startsWith('• ')) {
      newLine = line.substring(2);
      delta = -2;
      nowBullet = false;
    } else {
      newLine = '• $line';
      delta = 2;
      nowBullet = true;
    }

    final updated = text.replaceRange(lineStart, lineEnd, newLine);
    ctrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(
        offset: (cursor + delta).clamp(0, updated.length),
      ),
    );
    setState(() => _bulletMode = nowBullet);
    _persistFocused();
  }

  void _insertDivider() {
    final ctrl = _focusedController;
    if (ctrl == null) return;
    widget.controller.hapticLight();

    final text = ctrl.text;
    final pos = ctrl.selection.isValid
        ? ctrl.selection.baseOffset.clamp(0, text.length)
        : text.length;
    const div = '\n────────\n';
    final updated = text.replaceRange(pos, pos, div);
    ctrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: pos + div.length),
    );
    _persistFocused();
  }

  void _persistFocused() {
    if (_combined) {
      _lastCombinedText = _combinedController.text;
      _persistCombinedDebounced();
    } else if (_activeDateKey != null) {
      _lastTexts[_activeDateKey!] = _dayControllers[_activeDateKey!]!.text;
      _scheduleSaveDay(_activeDateKey!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    final content = RegisterPatternBackground(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Compact Scratch Book action bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: rc.cardBg,
                    border: Border(
                      bottom: BorderSide(
                        color: rc.ruledLine,
                        width: spec.borderWidth,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.edit_note_rounded, color: rc.accentBlue, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Scratch Book',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: rc.inkPrimary,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        key: widget.controller.keyScratchCombine,
                        onPressed: _toggleCombine,
                        icon: Icon(
                          _combined
                              ? Icons.view_agenda_outlined
                              : Icons.view_stream_rounded,
                          size: 17,
                          color: rc.accentBlue,
                        ),
                        label: Text(
                          _combined ? 'Separate' : 'Combine',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: rc.accentBlue,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _addDayBox,
                        tooltip: 'Add Day',
                        icon: Icon(
                          Icons.calendar_today_rounded,
                          size: 18,
                          color: rc.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _combined
                      ? Padding(
                          padding: const EdgeInsets.all(14),
                          child: TactileLedgerCard(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: TextField(
                                controller: _combinedController,
                                focusNode: _combinedFocusNode,
                                maxLines: null,
                                expands: true,
                                textAlignVertical: TextAlignVertical.top,
                                onChanged: (val) => _handleTextChanged(
                                  _combinedController,
                                  val,
                                  _lastCombinedText,
                                ),
                                style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.5,
                                  color: rc.inkPrimary,
                                ),
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  hintText: 'Write your notes...',
                                  hintStyle: TextStyle(
                                    color: rc.inkSecondary.withValues(alpha: 0.5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: _dateKeys.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (context, idx) {
                            final key = _dateKeys[idx];
                            final ctrl = _dayControllers[key]!;
                            final node = _dayFocusNodes[key]!;
                            return TactileLedgerCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: rc.tabBarBg,
                                      border: Border(
                                        bottom: BorderSide(
                                          color: rc.ruledLine,
                                          width: spec.borderWidth,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      _formatHeaderForKey(key),
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: rc.accentBlue,
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        14, 10, 14, 12),
                                    child: TextField(
                                      controller: ctrl,
                                      focusNode: node,
                                      minLines: 4,
                                      maxLines: null,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      onChanged: (val) => _handleTextChanged(
                                        ctrl,
                                        val,
                                        _lastTexts[key] ?? '',
                                        dayKey: key,
                                      ),
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        height: 1.5,
                                        color: rc.inkPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        border: InputBorder.none,
                                        isDense: true,
                                        hintText:
                                            'Jot down quick notes, headings, or lists...',
                                        hintStyle: TextStyle(
                                          color: rc.inkSecondary
                                              .withValues(alpha: 0.5),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                // Clean Formatting Bar: H1, H2, Bullet (active highlight), Line
                Container(
                  key: widget.controller.keyScratchToolbar,
                  padding: EdgeInsets.fromLTRB(
                    12,
                    8,
                    12,
                    MediaQuery.of(context).padding.bottom + 8,
                  ),
                  decoration: BoxDecoration(
                    color: rc.tabBarBg,
                    border: Border(
                      top: BorderSide(
                        color: spec.borderColor,
                        width: spec.borderWidth,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      _FormatBtn(
                        label: 'H1',
                        onTap: () => _applyHeading('# '),
                      ),
                      _FormatBtn(
                        label: 'H2',
                        onTap: () => _applyHeading('## '),
                      ),
                      _FormatBtn(
                        label: '• Bullet',
                        active: _bulletMode,
                        onTap: _toggleBullet,
                      ),
                      _FormatBtn(
                        label: '— Line',
                        onTap: _insertDivider,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );

    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: rc.paperBg,
      appBar: AppBar(
        backgroundColor: rc.tabBarBg,
        foregroundColor: rc.inkPrimary,
        elevation: 0,
        title: const Text(
          'Scratch Book',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: content,
    );
  }
}

class _FormatBtn extends StatelessWidget {
  const _FormatBtn({
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(spec.buttonRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: active ? rc.accentBlue : rc.cardBg,
            borderRadius: BorderRadius.circular(spec.buttonRadius),
            border: Border.all(
              color: active ? rc.accentBlue : rc.ruledLine,
              width: spec.borderWidth,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: active ? Colors.white : rc.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
