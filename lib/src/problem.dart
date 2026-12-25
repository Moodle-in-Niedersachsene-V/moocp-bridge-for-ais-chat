// The report for "AIS.chat has changed": for the AI to hand to the teacher,
// and for moocp to show the teacher directly.
import 'page.dart';
import 'version.dart';

const _newIssue =
    'https://github.com/Moodle-in-Niedersachsene-V/moocp-bridge-for-ais-chat/issues/new';

String _issueTitle(PageChanged change) =>
    'AIS.chat geändert: „${change.missing}“ fehlt';

String _issueText(PageChanged change) =>
    'Schritt: ${change.step}\n'
    'Testid: ${change.missing}\n'
    'Plugin-Version: $pluginVersion';

/// The answer of the tool: message, ready issue text and the link.
String problemAnswer(PageChanged change) {
  final link = Uri.parse(_newIssue).replace(
    queryParameters: {'title': _issueTitle(change), 'body': _issueText(change)},
  );
  return '${change.message}\n'
      'Bitte der Lehrkraft diesen fertigen Text für ein Issue geben:\n\n'
      '${_issueTitle(change)}\n${_issueText(change)}\n\n'
      'Neues Issue: $link';
}

/// The report moocp shows with "Kopieren" and a link to the issue tracker.
/// At most 500 characters.
String problemState(PageChanged change) =>
    '${change.message}\n${_issueTitle(change)}\n${_issueText(change)}';
