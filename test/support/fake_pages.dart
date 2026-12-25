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
    this.hasLinkAccess = false,
    this.isCommunityShared = false,
    this.webSearch = false,
    this.webSearchScope = 'all-web',
    this.webSearchDomains = const [],
    this.speech = false,
    this.voice = 'Anna',
    this.speechOnly = false,
  }) : filters = filters ?? {};

  final String id;
  String name;
  final DateTime updatedAt;
  final bool mine;
  String author;
  String description;
  String instructions;
  String studentExercise;
  String didacticCommentary;
  String licenseInformation;
  String model;

  /// Selected labels by testid of the filter, e.g. `filter-subject-select`.
  final Map<String, List<String>> filters;
  bool isSchoolShared;
  bool hasPicture;
  List<String> files;
  List<String> links;

  /// Null: never shared. In the past: expired, still extendable for two hours.
  DateTime? shareExpires;
  final String inviteCode;

  /// Percent of the running share; 100 is "Maximum".
  int tokenLimit = 10;

  bool hasLinkAccess;
  bool isCommunityShared;
  bool webSearch;
  String webSearchScope;
  List<String> webSearchDomains;
  bool speech;
  String voice;
  bool speechOnly;

  /// The last picture uploaded, as `<file name> <bytes>`.
  String? picture;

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

const _models = ['GPT-Testmodell', 'Testmodell Groß', 'Testmodell Klein'];
const _voices = ['Anna', 'Ben'];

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
  /// What the editor's scripts send: one saved field, or "duplicate".
  Future<void> _api(HttpRequest request) async {
    final data = jsonDecode(await utf8.decoder.bind(request).join()) as Map;
    final response = request.response;
    final s = scenarios.firstWhere((s) => s.id == data['id']);
    if (request.uri.path == '/fake/duplicate') {
      final id = '99999999-dddd-4ddd-8ddd-${'${++_copies}'.padLeft(12, '0')}';
      writes.add('duplicate ${s.id}');
      scenarios.add(
        Scenario(
          id: id,
          name: 'Duplikat von ${s.name}',
          updatedAt: DateTime.now(),
          author: s.author,
          description: s.description,
          instructions: s.instructions,
          studentExercise: s.studentExercise,
          didacticCommentary: s.didacticCommentary,
          licenseInformation: s.licenseInformation,
          model: s.model,
          filters: {
            for (final e in s.filters.entries) e.key: [...e.value],
          },
          hasPicture: s.hasPicture,
          files: [...s.files],
          links: [...s.links],
          webSearch: s.webSearch,
          webSearchScope: s.webSearchScope,
          webSearchDomains: [...s.webSearchDomains],
          speech: s.speech,
          voice: s.voice,
          speechOnly: s.speechOnly,
        ),
      );
      response.write(id);
      return response.close();
    }
    final action = request.uri.pathSegments.last;
    if (const ['share', 'extend', 'adjust', 'unshare'].contains(action)) {
      if (!_changeShare(s, action, data)) {
        response.statusCode = HttpStatus.internalServerError;
      } else if (action == 'extend') {
        response.write(
          jsonEncode({
            'label': 'Verbleibende Freigabezeit: ${_duration(s.secondsLeft)}',
            'locked': s.secondsLeft >= 100 * _day * 60,
          }),
        );
      }
      return response.close();
    }
    final field = '${data['field']}';
    final value = data['value'];
    if (failingFields.contains(field)) {
      response.statusCode = HttpStatus.internalServerError;
      return response.close();
    }
    writes.add('${s.id} $field');
    switch (field) {
      case 'name':
        s.name = '$value'.trim();
      case 'author':
        s.author = '$value';
      case 'description':
        s.description = '$value';
      case 'instructions':
        s.instructions = '$value';
      case 'student-exercise':
        s.studentExercise = '$value';
      case 'didactic-commentary':
        s.didacticCommentary = '$value';
      case 'license-information':
        s.licenseInformation = '$value';
      case 'model':
        s.model = '$value';
      case 'voice':
        s.voice = '$value';
      case 'school':
        s.isSchoolShared = value as bool;
      case 'link':
        s.hasLinkAccess = value as bool;
      case 'web-search':
        s.webSearch = value as bool;
      case 'web-scope':
        s.webSearchScope = '$value';
      case 'web-domains':
        s.webSearchDomains = (value as List).cast<String>();
      case 'speech':
        s.speech = value as bool;
      case 'speech-only':
        s.speechOnly = value as bool;
      case 'picture':
        s.picture = '$value';
        s.hasPicture = true;
      case 'add-file':
        s.files = [...s.files, '$value'];
      case 'remove-file':
        s.files = [...s.files]..remove('$value');
      case 'links':
        s.links = (value as List).cast<String>();
      default:
        s.filters[field] = (value as List).cast<String>();
    }
    return response.close();
  }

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
    final data = jsonEncode({
      'id': s.id,
      'name': s.name,
      'author': s.author,
      'description': s.description,
      'instructions': s.instructions,
      'student-exercise': s.studentExercise,
      'didactic-commentary': s.didacticCommentary,
      'license-information': s.licenseInformation,
      'model': s.model,
      'voice': s.voice,
      'school': s.isSchoolShared,
      'link': s.hasLinkAccess,
      'community': s.isCommunityShared,
      'web-search': s.webSearch,
      'web-scope': s.webSearchScope,
      'web-domains': s.webSearchDomains,
      'speech': s.speech,
      'speech-only': s.speechOnly,
      'hasPicture': s.hasPicture,
      'models': _models,
      'voices': _voices,
      'filters': {
        for (final MapEntry(key: id, value: options) in _filterOptions.entries)
          id: {'options': options, 'selected': s.filters[id] ?? []},
      },
      'webSearchAvailable': webSearchAvailable,
      'speechAvailable': speechAvailable,
      'files': s.files,
      'links': s.links,
      'hydration': _hydration,
      ..._shareData(s),
    }).replaceAll('<', r'\u003c');
    final area = [
      for (final (field, value) in [
        ('description', s.description),
        ('instructions', s.instructions),
        ('student-exercise', s.studentExercise),
      ])
        '<textarea data-testid="learning-scenario-$field-input" '
            'data-field="$field">\n${_escape(value)}</textarea>',
    ].join();
    // Collapsed and empty: the textarea does not exist.
    String collapsible(String name, String value) =>
        '<div><button type="button" data-testid="$name-toggle" '
        'aria-expanded="${value.isNotEmpty}">⌄</button>'
        '${value.isEmpty ? '' : '<textarea data-testid="$name-input" data-field="$name">\n${_escape(value)}</textarea>'}</div>';
    final filters = [
      for (final id in _filterOptions.keys)
        '<button type="button" data-testid="$id" aria-expanded="false">'
            '<span>Bitte auswählen</span></button>',
    ].join();
    final title = _escape(s.name);
    return '''
<div id="status"><span data-testid="autosave-saved">Gespeichert</span></div>
<button type="button" data-testid="custom-chat-duplicate-button">Duplizieren</button>
${_shareSection(s)}
<div data-slot="card-content"><div>${s.hasPicture ? '<img alt="Profilbild" src="data:,alt">' : ''}</div>
<div><input type="file" accept="image/jpeg, image/png, image/webp" style="display:none"></div></div>
<form onsubmit="return false">
<input data-testid="learning-scenario-name-input" data-field="name" value="$title">
$area
<button type="button" role="combobox" data-testid="model-select"><span></span></button>
$_material
<div id="web"></div>
<div id="speech"></div>
<div id="share-settings" aria-busy="true">
<button type="button" role="checkbox" data-testid="school-sharing-checkbox" aria-checked="${s.isSchoolShared}" disabled>✓</button>
<button type="button" role="checkbox" data-testid="community-sharing-checkbox" aria-checked="${s.isCommunityShared}" disabled>✓</button>
<button type="button" role="checkbox" aria-label="Via Link" aria-checked="${s.hasLinkAccess}" disabled>✓</button>
</div>
<div id="author">${s.isSchoolShared || s.hasLinkAccess ? '<input data-testid="learning-scenario-author-input" data-field="author" value="${_escape(s.author)}">' : ''}</div>
$filters
${collapsible('didactic-commentary', s.didacticCommentary)}
${collapsible('license-information', s.licenseInformation)}
</form>
<script>const data = $data;</script>
<script>$_editorScript$_materialScript$_shareScript</script>''';
  }

  String _sharePage(Scenario s) {
    final code = '${s.inviteCode.substring(0, 4)} ${s.inviteCode.substring(4)}';
    return s.secondsLeft == 0
        ? '<p>Teilen ist nicht möglich.</p>'
        : '${_countdown(s)}<p data-testid="join-code">$code</p>'
              '<a href="$address/ua/learning-scenarios/${s.id}/dialog?inviteCode=${s.inviteCode}">Chat öffnen</a>';
  }
}

/// The editor after "hydration": autosave as `useFormAutosave` shows it (the
/// indicator is gone while something is unsaved or being saved), menus and
/// selects open as Radix does.
const _editorScript = r"""
const $ = (selector, root = document) => root.querySelector(selector);
const element = (html) => {
  const holder = document.createElement('div');
  holder.innerHTML = html;
  const el = holder.firstElementChild;
  // React attaches circular fiber pointers to DOM nodes; CDP
  // Runtime.evaluate(returnByValue: true) fails if a script returns the node.
  el.__reactFiber = {stateNode: el};
  return el;
};
const dirty = new Set();
let saving = 0, failed = false;
function status() {
  const saved = !dirty.size && !saving && !failed;
  setTimeout(() => {
    $('#status').innerHTML = saved && !dirty.size && !saving
      ? '<span data-testid="autosave-saved">Gespeichert</span>' : '';
  }, 0);
}
function save(field, value) {
  saving++;
  status();
  setTimeout(async () => {
    const response = await fetch('/fake/save', {
      method: 'POST', body: JSON.stringify({id: data.id, field, value}),
    });
    saving--;
    if (!response.ok) failed = true;
    status();
  }, 300);
}
function text(area) {
  const field = area.dataset.field;
  area.addEventListener('input', () => { dirty.add(field); status(); });
  area.addEventListener('blur', () => {
    if (!dirty.delete(field)) return;
    save(field, area.value);
  });
}
function toggle(button, attribute, changed) {
  button.disabled = false;
  button.addEventListener('click', () => {
    const on = button.getAttribute(attribute) !== 'true';
    button.setAttribute(attribute, String(on));
    changed(on);
  });
}
function select(trigger, field, options) {
  trigger.firstElementChild.textContent = data[field];
  trigger.addEventListener('pointerdown', (event) => {
    event.preventDefault();
    if ($('[role=listbox]')) return;
    const list = element('<div role="listbox" style="position:fixed;top:10px;right:10px;background:#fff"></div>');
    for (const option of options) {
      const item = element('<div role="option"></div>');
      item.textContent = option;
      item.addEventListener('click', () => {
        list.remove();
        if (data[field] === option) return;
        data[field] = trigger.firstElementChild.textContent = option;
        save(field, option);
      });
      list.append(item);
    }
    document.body.append(list);
  });
}
function filters() {
  let open = null;
  const close = () => {
    if (!open) return;
    open.menu.remove();
    open.trigger.setAttribute('aria-expanded', 'false');
    open.trigger.removeAttribute('aria-controls');
    open = null;
  };
  document.addEventListener('keydown', (event) => {
    if (event.key !== 'Escape') return;
    close();
    $('[role=listbox]')?.remove();
  });
  for (const [testid, filter] of Object.entries(data.filters)) {
    const trigger = $('[data-testid="' + testid + '"]');
    const label = () => trigger.firstElementChild.textContent =
      filter.selected.length > 1 ? filter.selected.length + ' ausgewählt'
        : filter.selected[0] ?? 'Bitte auswählen';
    label();
    trigger.addEventListener('pointerdown', (event) => {
      event.preventDefault();
      const wasOpen = open && open.trigger === trigger;
      close();
      if (wasOpen) return;
      const all = filter.selected.length === filter.options.length;
      const menu = element('<div id="menu-' + testid + '" role="menu" style="position:fixed;top:10px;right:10px;background:#fff">' +
        '<div role="menuitemcheckbox" aria-checked="' + all + '">Alle auswählen</div><ul></ul></div>');
      for (const option of filter.options) {
        const item = element('<li><div role="menuitemcheckbox"><span aria-hidden="true"></span><span></span></div></li>');
        const box = item.firstElementChild;
        box.setAttribute('aria-checked', filter.selected.includes(option));
        box.lastElementChild.textContent = option;
        box.addEventListener('click', () => {
          const on = !filter.selected.includes(option);
          box.setAttribute('aria-checked', on);
          filter.selected = on ? [...filter.selected, option]
            : filter.selected.filter((value) => value !== option);
          label();
          save(testid, filter.selected);
        });
        $('ul', menu).append(item);
      }
      document.body.append(menu);
      trigger.setAttribute('aria-expanded', 'true');
      trigger.setAttribute('aria-controls', menu.id);
      open = {trigger, menu};
    });
  }
}
function webSearch() {
  if (!data.webSearchAvailable) return;
  const root = $('#web');
  const render = () => {
    root.innerHTML = '<button type="button" role="switch" aria-label="Websuche für Aktuelles" aria-checked="' + data['web-search'] + '">o</button>';
    toggle($('button', root), 'aria-checked', (on) => {
      data['web-search'] = on;
      save('web-search', on);
      render();
    });
    if (!data['web-search']) return;
    for (const scope of ['all-web', 'included-domains']) {
      const radio = element('<button type="button" role="radio" value="' + scope + '" aria-checked="' + (data['web-scope'] === scope) + '">' + scope + '</button>');
      radio.addEventListener('click', () => {
        data['web-scope'] = scope;
        save('web-scope', scope);
        render();
      });
      root.append(radio);
    }
    if (data['web-scope'] !== 'included-domains') return;
    const changed = (domains) => {
      data['web-domains'] = domains;
      save('web-domains', domains);
      render();
    };
    for (const domain of data['web-domains']) {
      const chip = element('<span><a></a><button type="button">×</button></span>');
      chip.firstElementChild.textContent = domain;
      chip.firstElementChild.href = 'https://' + domain;
      chip.lastElementChild.setAttribute('aria-label', 'Webseite ' + domain + ' entfernen');
      chip.lastElementChild.addEventListener('click', () =>
        changed(data['web-domains'].filter((value) => value !== domain)));
      root.append(chip);
    }
    const input = element('<input type="text" aria-label="Webseite eingeben">');
    input.addEventListener('keydown', (event) => {
      if (event.key !== 'Enter') return;
      event.preventDefault();
      const domain = input.value.trim();
      if (domain && !data['web-domains'].includes(domain)) changed([...data['web-domains'], domain]);
    });
    root.append(input);
  };
  render();
}
function speech() {
  if (!data.speechAvailable) return;
  const root = $('#speech');
  const render = () => {
    root.innerHTML = '<button type="button" role="switch" aria-label="Sprachausgabe" aria-checked="' + data.speech + '">o</button>';
    toggle($('button', root), 'aria-checked', (on) => {
      data.speech = on;
      save('speech', on);
      render();
    });
    if (!data.speech) return;
    const voice = element('<button type="button" data-testid="speech-voice-select"><span></span></button>');
    const only = element('<button type="button" role="switch" data-testid="speech-only-switch" aria-checked="' + data['speech-only'] + '">o</button>');
    root.append(voice, only);
    select(voice, 'voice', data.voices);
    toggle(only, 'aria-checked', (on) => {
      data['speech-only'] = on;
      save('speech-only', on);
    });
  };
  render();
}
function sharing() {
  const author = () => {
    const shown = data.school || data.link;
    const root = $('#author');
    if (!shown) return root.replaceChildren();
    if (root.firstElementChild) return;
    const input = element('<input data-testid="learning-scenario-author-input" data-field="author">');
    input.value = data.author;
    text(input);
    root.append(input);
  };
  for (const [selector, field] of [['[data-testid=school-sharing-checkbox]', 'school'], ['[aria-label="Via Link"]', 'link']]) {
    if (data.community) continue;
    toggle($(selector), 'aria-checked', (on) => {
      data[field] = on;
      author();
      if (field === 'school') return saveSchool($(selector), on);
      save(field, on);
    });
  }
  $('#share-settings').setAttribute('aria-busy', 'false');
}
// An action of its own after the autosave; the indicator does not show it.
function saveSchool(box, on) {
  const section = $('#share-settings');
  section.setAttribute('aria-busy', 'true');
  setTimeout(async () => {
    const response = await fetch('/fake/save', {
      method: 'POST', body: JSON.stringify({id: data.id, field: 'school', value: on}),
    });
    if (!response.ok) box.setAttribute('aria-checked', String(!on));
    section.setAttribute('aria-busy', 'false');
  }, 2500);
}
function duplicate() {
  $('[data-testid=custom-chat-duplicate-button]').addEventListener('click', () => {
    if ($('[role=alertdialog]')) return;
    const dialog = element('<div role="alertdialog" style="position:fixed;top:40%;left:40%;background:#fff">' +
      '<button type="button">Abbrechen</button><button type="button" data-testid="custom-chat-confirm-button">Duplikat erstellen</button></div>');
    dialog.lastElementChild.addEventListener('click', async () => {
      dialog.remove();
      const response = await fetch('/fake/duplicate', {method: 'POST', body: JSON.stringify({id: data.id})});
      history.pushState(null, '', '/learning-scenarios/editor/' + await response.text());
    });
    document.body.append(dialog);
  });
}
function picture() {
  const input = $('input[type=file][accept^="image"]');
  input.addEventListener('change', () => {
    const file = input.files[0];
    const dialog = element('<div role="dialog" aria-label="Bild ausschneiden" style="position:fixed;top:30%;left:30%;background:#fff">' +
      '<button type="button">Abbrechen</button><button type="button">Bild hochladen</button></div>');
    dialog.lastElementChild.addEventListener('click', () => {
      setTimeout(async () => {
        await fetch('/fake/save', {method: 'POST', body: JSON.stringify({id: data.id, field: 'picture', value: file.name + ' ' + file.size})});
        input.parentElement.parentElement.firstElementChild.innerHTML = '<img alt="Profilbild" src="data:,neu">';
        dialog.remove();
      }, 300);
    });
    document.body.append(dialog);
  });
}
setTimeout(() => {
  document.querySelectorAll('[data-field]').forEach(text);
  select($('[data-testid=model-select]'), 'model', data.models);
  filters();
  webSearch();
  speech();
  sharing();
  duplicate();
  picture();
  material();
  shareSection();
  for (const name of ['didactic-commentary', 'license-information']) {
    const button = $('[data-testid=' + name + '-toggle]');
    button.addEventListener('click', () => {
      if (button.parentElement.querySelector('textarea')) return;
      button.setAttribute('aria-expanded', 'true');
      const area = element('<textarea data-testid="' + name + '-input" data-field="' + name + '"></textarea>');
      button.parentElement.append(area);
      text(area);
    });
  }
}, data.hydration);
""";
