// What every write to AIS.chat shares: the approval before it, the line in
// moocp's protocol after it, and the rule that a failed write is never
// repeated. Used for learning scenarios; material and sharing use it as well.
import 'app.dart';
import 'errors.dart';

/// moocp cuts a summary after 2000 and a protocol line after 500 characters.
const _summaryLimit = 2000;
const _lineLimit = 500;

/// [text] on one line, so that a value cannot pose as another entry.
String oneLine(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

/// The first [length] characters of [text] on one line.
String shortened(String text, int length) {
  final flat = oneLine(text);
  if (flat.length <= length) return flat;
  return '${String.fromCharCodes(flat.runes.take(length))}…';
}

/// Invite codes never appear in an approval or in the protocol.
String _withoutInviteCodes(String text) =>
    text.replaceAll(RegExp(r'inviteCode=[^\s&"]+'), 'inviteCode=…');

/// Asks for the approval. [facts] are the lines the plugin itself determined,
/// one entry each; [aiSummary] follows them, marked as the AI's, and only gets
/// the room they leave.
///
/// moocp asks from the level „mittel“ on, so the teacher's setting decides.
/// [destroys] asks on every level: only for what is lost for good. Throws if
/// refused.
Future<void> requireApproval(
  App app, {
  required String? call,
  required String title,
  required List<String> facts,
  String? aiSummary,
  bool destroys = false,
  Future<void>? cancelled,
}) async {
  var summary = _withoutInviteCodes(facts.map(oneLine).join('\n'));
  final ai = _withoutInviteCodes(oneLine(aiSummary ?? ''));
  const mark = '\n\nVon der KI: ';
  final room = _summaryLimit - summary.length - mark.length - 1;
  if (ai.isNotEmpty && room > 20) summary += '$mark${shortened(ai, room)}';
  final approved = await app.approve(
    call: call,
    title: title,
    summary: summary,
    from: destroys ? 'keine' : 'mittel',
    cancelled: cancelled,
  );
  if (!approved) {
    throw const AisException(
      'Nicht freigegeben: In AIS.chat wurde nichts geändert.',
    );
  }
}

/// What a write has done so far.
class WriteRecord {
  WriteRecord(this.tool);

  final String tool;
  String? scenarioId;

  /// The names of the fields written, or of what else was done.
  final done = <String>[];

  String? prompt;

  /// "bis …" or "beendet", once sharing changes.
  String? shareEnd;

  /// Whether AIS.chat may already have changed something.
  bool started = false;

  String _line({required bool failed}) {
    final line = [
      tool,
      if (scenarioId != null) 'Szenario $scenarioId',
      'geändert: ${done.isEmpty ? '–' : done.join(', ')}',
      if (prompt case final text?) 'Prompt: „${shortened(text, 200)}“',
      if (shareEnd case final end?) 'Teilen: $end',
    ].join(', ');
    return shortened(
      _withoutInviteCodes(failed ? 'ABGEBROCHEN: $line' : line),
      _lineLimit - 1,
    );
  }
}

/// A write failed after it had begun; [note] tells what is left.
class WriteFailed implements Exception {
  const WriteFailed(this.cause, this.note);
  final Object cause;
  final String note;
}

/// Runs [write] and logs one line for it, also if it fails half way. Nothing
/// is ever run a second time.
Future<T> logged<T>(
  App app,
  String? call,
  WriteRecord record,
  Future<T> Function() write,
) async {
  try {
    final result = await write();
    await app.log(record._line(failed: false), call: call);
    return result;
  } on Object catch (error) {
    if (!record.started) rethrow;
    await app.log(record._line(failed: true), call: call);
    throw WriteFailed(
      error,
      'Der Vorgang ist nicht vollständig. '
      '${record.done.isEmpty ? 'Als gespeichert bestätigt ist nichts' : 'Schon gespeichert: ${record.done.join(', ')}'}'
      '${record.scenarioId == null ? '' : ' (Kennung ${record.scenarioId})'}. '
      'Bitte nicht einfach wiederholen, sondern zuerst mit ais_lernszenarien '
      'und ais_lernszenario_lesen nachsehen.',
    );
  }
}
