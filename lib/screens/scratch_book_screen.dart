import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database_helper.dart';
import '../models/scratch_note.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import '../widgets/register_decorations.dart';

/// Daily notebook screen with Separate (daily boxes) and Combine (continuous) modes
/// plus a quick formatting toolbar.
class ScratchBookScreen extends StatefulWidget {
  const ScratchBookScreen({super.key, required this.controller});
  final RegisterController controller;

  @override
  State<ScratchBookScreen> createState() => _ScratchBookScreenState();
}

class _ScratchBookScreenState extends State<ScratchBookScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;

  bool _loading = true;
  bool _combined = false;

  /// Ordered newest-first list of dateKeys currently shown in Separate mode.
  List<String> _dateKeys = [];
  final Map<String, TextEditingController> _dayControllers = {};
  final Map<String, FocusNode> _dayFocusNodes = {};
  String? _activeDateKey;

  final TextEditingController _combinedController = TextEditingController();
  final FocusNode _combinedFocusNode = FocusNode();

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
    final notes = await _db.getScratchNotes();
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

  TextEditingController _ensureDayController(String key, String initial) {
    if (_dayControllers.containsKey(key)) return _dayControllers[key]!;
    final ctrl = TextEditingController(text: initial);
    final node = FocusNode();
    node.addListener(() {
      if (node.hasFocus) {
        _activeDateKey = key;
      }
    });
    _dayControllers[key] = ctrl;
    _dayFocusNodes[key] = node;
    return ctrl;
  }

  void _scheduleSaveDay(String dateKey) {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 350), () {
      final text = _dayControllers[dateKey]?.text ?? '';
      _db.upsertScratchNote(dateKey, text);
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

  /// Combines all daily boxes into one continuous document with parseable headers.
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

  /// Splits combined text back into per-day controllers and persists them.
  Future<void> _splitCombinedBack() async {
    final text = _combinedController.text;
    final headerRegex = RegExp(r'^=== (\d{4}-\d{2}-\d{2})[^\n]*===\s*$',
        multiLine: true);
    final matches = headerRegex.allMatches(text).toList();

    if (matches.isEmpty) {
      final todayKey = ScratchNote.keyForDate(DateTime.now());
      _ensureDayController(todayKey, text).text = text;
      await _db.upsertScratchNote(todayKey, text);
      return;
    }

    for (var i = 0; i < matches.length; i++) {
      final key = matches[i].group(1)!;
      final start = matches[i].end;
      final end =
          (i + 1 < matches.length) ? matches[i + 1].start : text.length;
      final body = text
          .substring(start, end)
          .replaceFirst(RegExp(r'^\r?\n'), '')
          .replaceFirst(RegExp(r'\s+$'), '');
      if (!_dateKeys.contains(key)) {
        _dateKeys.add(key);
      }
      _ensureDayController(key, body).text = body;
      await _db.upsertScratchNote(key, body);
    }
    _dateKeys.sort((a, b) => b.compareTo(a));
  }

  Future<void> _toggleCombine() async {
    widget.controller.hapticSelection();
    if (!_combined) {
      _combinedController.text = _buildCombinedText();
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

  TextEditingController? get _focusedController {
    if (_combined) return _combinedController;
    if (_activeDateKey != null && _dayControllers.containsKey(_activeDateKey)) {
      return _dayControllers[_activeDateKey];
    }
    if (_dateKeys.isNotEmpty) return _dayControllers[_dateKeys.first];
    return null;
  }

  void _applyLinePrefix(String prefix) {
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
    } else if (prefix == '☐ ' && line.startsWith('☑ ')) {
      newLine = '☐ ${line.substring(2)}';
      delta = 0;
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

  void _toggleCheckboxOnLine() {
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
    if (line.startsWith('☐ ')) {
      newLine = '☑ ${line.substring(2)}';
    } else if (line.startsWith('☑ ')) {
      newLine = '☐ ${line.substring(2)}';
    } else {
      newLine = '☐ $line';
    }

    final updated = text.replaceRange(lineStart, lineEnd, newLine);
    ctrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(
        offset: (lineStart + newLine.length).clamp(0, updated.length),
      ),
    );
    _persistFocused();
  }

  void _wrapBold() {
    final ctrl = _focusedController;
    if (ctrl == null) return;
    widget.controller.hapticLight();

    final text = ctrl.text;
    final sel = ctrl.selection;
    if (!sel.isValid) {
      ctrl.text = '$text**bold**';
      ctrl.selection = TextSelection.collapsed(offset: ctrl.text.length - 2);
    } else if (sel.isCollapsed) {
      final pos = sel.baseOffset;
      final updated = text.replaceRange(pos, pos, '****');
      ctrl.value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(offset: pos + 2),
      );
    } else {
      final selected = text.substring(sel.start, sel.end);
      final updated = text.replaceRange(sel.start, sel.end, '**$selected**');
      ctrl.value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(offset: sel.end + 4),
      );
    }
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
      _saveDebounce?.cancel();
      _saveDebounce = Timer(const Duration(milliseconds: 400), () {
        _splitCombinedBack();
      });
    } else if (_activeDateKey != null) {
      _scheduleSaveDay(_activeDateKey!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return WillPopScope(
      onWillPop: () async {
        if (_combined) {
          await _splitCombinedBack();
        } else {
          for (final key in _dateKeys) {
            await _db.upsertScratchNote(key, _dayControllers[key]?.text ?? '');
          }
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: rc.paperBg,
        appBar: AppBar(
          backgroundColor: rc.tabBarBg,
          foregroundColor: rc.inkPrimary,
          elevation: 0,
          title: const Text(
            'Scratch Book',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          actions: [
            TextButton.icon(
              onPressed: _toggleCombine,
              icon: Icon(
                _combined
                    ? Icons.view_agenda_outlined
                    : Icons.view_stream_rounded,
                size: 18,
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
              icon: const Icon(Icons.calendar_today_rounded, size: 19),
            ),
          ],
        ),
        body: RegisterPatternBackground(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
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
                                    onChanged: (_) => _persistFocused(),
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      height: 1.5,
                                      color: rc.inkPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      border: InputBorder.none,
                                      hintText: 'Write your notes...',
                                      hintStyle: TextStyle(
                                        color: rc.inkSecondary
                                            .withValues(alpha: 0.5),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(14),
                              itemCount: _dateKeys.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, idx) {
                                final key = _dateKeys[idx];
                                final ctrl = _dayControllers[key]!;
                                final node = _dayFocusNodes[key]!;
                                return TactileLedgerCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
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
                                          onChanged: (_) =>
                                              _scheduleSaveDay(key),
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            height: 1.5,
                                            color: rc.inkPrimary,
                                          ),
                                          decoration: InputDecoration(
                                            border: InputBorder.none,
                                            isDense: true,
                                            hintText:
                                                'Jot down quick notes, reminders, or lists...',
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
                    // Formatting bar
                    Container(
                      padding: EdgeInsets.fromLTRB(
                        10,
                        8,
                        10,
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
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FormatBtn(
                              label: 'H1',
                              onTap: () => _applyLinePrefix('# '),
                            ),
                            _FormatBtn(
                              label: 'H2',
                              onTap: () => _applyLinePrefix('## '),
                            ),
                            _FormatBtn(
                              label: '• Bullet',
                              onTap: () => _applyLinePrefix('• '),
                            ),
                            _FormatBtn(
                              label: '☐ Task',
                              onTap: () => _applyLinePrefix('☐ '),
                            ),
                            _FormatBtn(
                              label: '☑ Toggle',
                              onTap: _toggleCheckboxOnLine,
                            ),
                            _FormatBtn(
                              label: 'Bold',
                              onTap: _wrapBold,
                            ),
                            _FormatBtn(
                              label: '— Line',
                              onTap: _insertDivider,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _FormatBtn extends StatelessWidget {
  const _FormatBtn({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(spec.buttonRadius),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: rc.cardBg,
            borderRadius: BorderRadius.circular(spec.buttonRadius),
            border: Border.all(color: rc.ruledLine, width: spec.borderWidth),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: rc.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
