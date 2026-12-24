// The pages of the played AIS.chat, after the source of FWU-DE/ais-chat
// (apps/chat-bot): the server renders the values, everything interactive works
// only after "hydration", menus open on pointerdown as Radix does.
part of 'fake_ais.dart';

/// Hydration delay of the pages.
const _hydration = 250;

/// A learning scenario in the played AIS.chat. All data is invented.
class Scenario {
  Scenario({
    required this.id,
    required this.name,
    required this.updatedAt,
    this.mine = true,
    this.author = '',
    this.description = '',
    this.instructions = '',
    this.studentExercise = '',
    this.didacticCommentary = '',
    this.licenseInformation = '',
    this.model = 'GPT-Testmodell',
    Map<String, List<String>>? filters,
    this.isSchoolShared = false,
    this.hasPicture = false,
    this.files = const [],
    this.links = const [],
    this.shareExpires,
    this.inviteCode = 'ABCD2345',
  }) : filters = filters ?? {};

  final String id;
  final String name;
  final DateTime updatedAt;
  final bool mine;
  final String author;
  final String description;
  final String instructions;
  final String studentExercise;
  final String didacticCommentary;
  final String licenseInformation;
  final String model;

  /// Selected labels by testid of the filter, e.g. `filter-subject-select`.
  final Map<String, List<String>> filters;
  final bool isSchoolShared;
  final bool hasPicture;
  final List<String> files;
  final List<String> links;

  /// Null: never shared. In the past: expired, still extendable for two hours.
  final DateTime? shareExpires;
  final String inviteCode;

  int get secondsLeft =>
      shareExpires?.difference(DateTime.now()).inSeconds.clamp(0, 1 << 30) ?? 0;
}

/// Options of the filters, a few of each.
const _filterOptions = {
  'filter-school-type-select': ['Gymnasium', 'Gesamtschule', 'Berufsschule'],
  'filter-grade-range-select': ['5-7', '8-10', '11-13'],
  'filter-subject-select': ['Mathematik', 'Informatik', 'Deutsch'],
  'filter-category-select': ['Lernbegleitung', 'Historische Figuren'],
  'filter-federal-state-select': ['Niedersachsen', 'Bremen'],
  'filter-language-select': ['Deutsch', 'Englisch'],
};

String _escape(String text) => const HtmlEscape().convert(text);

/// As `formatDuration` of AIS.chat.
String _duration(int total) {
  final days = total ~/ 86400;
  final hours = total % 86400 ~/ 3600;
  final minutes = total % 3600 ~/ 60;
  final seconds = total % 60;
  String two(int n) => '$n'.padLeft(2, '0');
  if (days > 0) return '${days}d ${hours}h ${minutes}m';
  if (hours > 0) return '${hours}h ${minutes}m ${seconds}s';
  return '${two(minutes)} : ${two(seconds)}';
}

String _countdown(Scenario s) =>
    '<div data-testid="countdown-timer" role="timer" '
    'aria-label="Verbleibende Freigabezeit: ${_duration(s.secondsLeft)}">'
    '<span aria-hidden="true">${_duration(s.secondsLeft)}</span></div>';

extension _Pages on FakeAis {
  void _page(HttpRequest request) {
    final segments = request.uri.pathSegments;
    final response = request.response;
    if (segments.firstOrNull != 'learning-scenarios') {
      response.statusCode = HttpStatus.notFound;
      return;
    }
    if (logsOutInEditor && segments.length > 1) sessions.clear();
    if (!_signedIn(request)) return FakeAis._redirect(response, '/login');
    if (segments.length == 1) return _html(response, _overview());
    final scenario = scenarios
        .where((s) => s.mine && segments.length > 2 && s.id == segments[2])
        .firstOrNull;
    if (scenario == null || segments[1] != 'editor') {
      response.statusCode = HttpStatus.notFound;
    } else if (segments.length == 3) {
      _html(response, _editor(scenario));
    } else if (segments[3] == 'share' && scenario.shareExpires != null) {
      _html(response, _sharePage(scenario));
    } else {
      response.statusCode = HttpStatus.notFound;
    }
  }

  String _card(Scenario s) =>
      '<div data-testid="entity-card">'
      '<a data-testid="entity-link" aria-label="${_escape(s.name)}" '
      'href="/learning-scenarios/${s.mine ? 'editor/' : ''}${s.id}">'
      '<h2>${_escape(s.name)}</h2></a>'
      '${s.shareExpires == null ? '' : _countdown(s)}</div>';

  String _overview() {
    final sorted = [...scenarios]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final lists = jsonEncode({
      'mine': [
        for (final s in sorted)
          if (s.mine) _renamed(_card(s)),
      ].join(),
      'all': [for (final s in sorted) _renamed(_card(s))].join(),
    }).replaceAll('<', r'\u003c');
    return '''
${[
      for (final tab in ['mine', 'all']) '<button data-testid="filter-tab-$tab" aria-pressed="${tab == rememberedTab}">$tab</button>',
    ].join()}
<div data-testid="entity-list" aria-busy="true"></div>
<script>
const lists = $lists;
setTimeout(() => {
  const list = document.querySelector('[aria-busy]');
  let request = 0;
  const show = (tab) => {
    // The previous tab's list stays, but inert, until the new one is loaded.
    list.setAttribute('aria-busy', 'true');
    list.inert = true;
    const mine = ++request;
    setTimeout(() => {
      if (mine !== request) return;
      list.innerHTML = lists[tab];
      list.inert = false;
      list.setAttribute('aria-busy', 'false');
    }, $_hydration);
  };
  for (const button of document.querySelectorAll('button[aria-pressed]')) {
    button.addEventListener('click', () => {
      for (const other of document.querySelectorAll('button[aria-pressed]')) {
        other.setAttribute('aria-pressed', String(other === button));
      }
      show(button.textContent);
    });
  }
  show('$rememberedTab');
}, $_hydration);
</script>''';
  }

  /// [_html] renames in the page, not in the JSON a script holds.
  String _renamed(String html) {
    for (final id in renamedTestIds) {
      html = html.replaceAll('data-testid="$id"', 'data-testid="$id-neu"');
    }
    return html;
  }

  String _editor(Scenario s) {
    String input(String field, String value) =>
        '<input data-testid="learning-scenario-$field-input" '
        'value="${_escape(value)}">';
    String area(String field, String value) =>
        '<textarea data-testid="learning-scenario-$field-input">\n'
        '${_escape(value)}</textarea>';
    // Collapsed and empty: the textarea does not exist.
    String collapsible(String name, String value) =>
        '<button type="button" data-testid="$name-toggle" '
        'aria-expanded="${value.isNotEmpty}">⌄</button>'
        '${value.isEmpty ? '' : '<textarea data-testid="$name-input">\n${_escape(value)}</textarea>'}';
    final shared = s.shareExpires != null;
    final expired = shared && s.secondsLeft == 0;
    final sharing = shared
        ? '<div><select><option>10 %</option></select>${_countdown(s)}'
              '<button type="button" data-testid="add-additional-time-button">'
              'Verlängern</button>'
              '<button type="button" data-testid="open-share-page-button" '
              '${expired ? 'disabled' : ''}>Teilen-Seite</button></div>'
        : '<div><button type="button" data-testid="start-share-button">'
              'Starten</button></div>';
    final picker = [
      for (final MapEntry(key: id, value: options) in _filterOptions.entries)
        '<button type="button" data-testid="$id" aria-expanded="false" '
            'data-options="${_escape(jsonEncode(options))}" '
            'data-selected="${_escape(jsonEncode(s.filters[id] ?? []))}">'
            '<span>${(s.filters[id]?.length ?? 0) > 1 ? '${s.filters[id]!.length} ausgewählt' : s.filters[id]?.firstOrNull ?? 'Bitte auswählen'}</span></button>',
    ].join();
    return '''
$sharing
<div data-slot="card-content"><div>${s.hasPicture ? '<img alt="Profilbild" src="data:,">' : ''}</div>
<div><input type="file" accept="image/jpeg, image/png, image/webp" style="display:none"></div></div>
<form>
${input('name', s.name)}
${area('description', s.description)}
<button type="button" role="combobox" data-testid="model-select"><span></span></button>
${area('instructions', s.instructions)}
${area('student-exercise', s.studentExercise)}
<div><div><div><input type="file" multiple style="display:none"></div></div>
<div>${[for (final file in s.files) '<div><div><span title="${_escape(file)}">${_escape(file.split('.').first)}</span></div>'
          '<div><button type="button" aria-label="Datei löschen">×</button></div></div>'].join()}</div></div>
<div><div><input type="url" aria-label="URL eingeben"><button type="button" aria-label="Webseite hinzufügen">+</button></div>
<div>${[for (final link in s.links) '<span><a href="${_escape(link)}">${_escape(Uri.parse(link).host)}</a>'
          '<button type="button" aria-label="Webseite entfernen">×</button></span>'].join()}</div></div>
<button type="button" role="checkbox" data-testid="school-sharing-checkbox" aria-checked="${s.isSchoolShared}">✓</button>
${s.isSchoolShared ? input('author', s.author) : ''}
$picker
${collapsible('didactic-commentary', s.didacticCommentary)}
${collapsible('license-information', s.licenseInformation)}
</form>
<script>
setTimeout(() => {
  document.querySelector('[role=combobox] span').textContent = ${jsonEncode(s.model).replaceAll('<', r'\u003c')};
  let open = null;
  const close = () => {
    if (!open) return;
    open.menu.remove();
    open.trigger.setAttribute('aria-expanded', 'false');
    open.trigger.removeAttribute('aria-controls');
    open = null;
  };
  document.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') close();
  });
  let id = 0;
  for (const trigger of document.querySelectorAll('[data-options]')) {
    trigger.addEventListener('pointerdown', (event) => {
      event.preventDefault();
      const wasOpen = open && open.trigger === trigger;
      close();
      if (wasOpen) return;
      const options = JSON.parse(trigger.dataset.options);
      const selected = JSON.parse(trigger.dataset.selected);
      const all = selected.length === options.length;
      const menu = document.createElement('div');
      menu.id = 'menu-' + ++id;
      menu.setAttribute('role', 'menu');
      menu.style.cssText = 'position:fixed;top:10px;right:10px;background:#fff';
      menu.innerHTML = '<div role="menuitemcheckbox" aria-checked="' + all +
        '">Alle auswählen</div><ul></ul>';
      for (const option of options) {
        const item = document.createElement('li');
        item.innerHTML = '<div role="menuitemcheckbox"><span aria-hidden="true"></span><span></span></div>';
        item.firstChild.setAttribute('aria-checked', selected.includes(option));
        item.firstChild.lastChild.textContent = option;
        menu.querySelector('ul').append(item);
      }
      document.body.append(menu);
      trigger.setAttribute('aria-expanded', 'true');
      trigger.setAttribute('aria-controls', menu.id);
      open = {trigger, menu};
    });
  }
}, $_hydration);
</script>''';
  }

  String _sharePage(Scenario s) {
    final code = '${s.inviteCode.substring(0, 4)} ${s.inviteCode.substring(4)}';
    return s.secondsLeft == 0
        ? '<p>Teilen ist nicht möglich.</p>'
        : '${_countdown(s)}<p data-testid="join-code">$code</p>'
              '<a href="$address/ua/learning-scenarios/${s.id}/dialog?inviteCode=${s.inviteCode}">Chat öffnen</a>';
  }
}
