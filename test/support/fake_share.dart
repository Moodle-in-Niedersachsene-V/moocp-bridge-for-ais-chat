// Sharing in the played AIS.chat: start, extend and stop, with the testids,
// values and limits of the real one.
part of 'fake_ais.dart';

const _day = 24 * 60;

extension _Sharing on FakeAis {
  /// The share section of the editor. A running share shows the two selects
  /// disabled, with the same testids the start form and the dialog use.
  String _shareSection(Scenario s) {
    String select(String id, String text, {bool disabled = false}) =>
        '<button type="button" role="combobox" data-testid="$id" '
        '${disabled ? 'disabled' : ''}><span>$text</span></button>';
    if (s.shareExpires == null) {
      final used = usedBudgetPercent >= 100;
      return '<div id="share">'
          '${select('token-points-select', '10 %', disabled: used)}'
          '${select('usage-time-select', '45 Minuten')}'
          '<button type="button" data-testid="start-share-button" '
          '${used || sharingLocked ? 'disabled' : ''}>Starten</button></div>';
    }
    return '<div id="share">'
        '${select('token-points-select', _tokenLabel(s), disabled: true)}'
        '<button type="button" data-testid="adjust-token-limit-button" '
        '${_higherTokenValues(s).isEmpty && !_higherMaximum(s) ? 'disabled' : ''}>'
        'Limit anpassen</button>'
        '${select('usage-time-select', '45 Minuten', disabled: true)}'
        '${_countdown(s)}'
        '<button type="button" data-testid="add-additional-time-button" '
        '${s.secondsLeft >= 100 * _day * 60 ? 'disabled' : ''}>Verlängern</button>'
        '<button type="button" data-testid="open-share-page-button" '
        '${s.secondsLeft == 0 ? 'disabled' : ''}>Teilen-Seite</button>'
        '<button type="button" data-testid="stop-share-button">Beenden</button>'
        '</div>';
  }

  List<int> get _tokenValues => [
    for (final value in [1, 5, 10, 25, 50, 100])
      if (value < 100 - usedBudgetPercent) value,
  ];

  /// A limit that is no longer selectable shows as "Maximum".
  String _tokenLabel(Scenario s) => _tokenValues.contains(s.tokenLimit)
      ? '${s.tokenLimit} %'
      : '${100 - usedBudgetPercent} % (Maximum)';

  List<int> _higherTokenValues(Scenario s) => [
    for (final value in _tokenValues)
      if (value > s.tokenLimit) value,
  ];

  bool _higherMaximum(Scenario s) =>
      _tokenValues.contains(s.tokenLimit) &&
      100 - usedBudgetPercent > s.tokenLimit;

  Map<String, Object> _shareData(Scenario s) => {
    'tokenValues': _tokenValues,
    'higherTokenValues': _higherTokenValues(s),
    'maxPercent': 100 - usedBudgetPercent,
  };

  /// `share`, `extend`, `adjust` or `unshare`; false refuses, as a failed
  /// action does.
  bool _changeShare(Scenario s, String action, Map<dynamic, dynamic> data) {
    if (failingFields.contains(action)) return false;
    final minutes = data['minutes'] as int? ?? 0;
    switch (action) {
      case 'share':
        if (![30, 45, 60, 90, 1440, 4320, 10080, 43200].contains(minutes)) {
          return false;
        }
        s.shareExpires = DateTime.now().add(Duration(minutes: minutes));
        s.tokenLimit = data['token'] == -1 ? 100 : data['token'] as int;
        writes.add('${s.id} share $minutes ${data['token']}');
      case 'adjust':
        final token = data['token'] == -1 ? 100 : data['token'] as int;
        if (token <= s.tokenLimit) return false;
        s.tokenLimit = token;
        writes.add('${s.id} adjust ${data['token']}');
      case 'extend':
        if (extensionsBeforeFailure == 0) return false;
        if (extensionsBeforeFailure != null) {
          extensionsBeforeFailure = extensionsBeforeFailure! - 1;
        }
        final expires = s.shareExpires!;
        final now = DateTime.now();
        if ((s.secondsLeft / 60).ceil() + minutes > 130 * _day) return false;
        s.shareExpires = (expires.isAfter(now) ? expires : now).add(
          Duration(minutes: minutes),
        );
        writes.add('${s.id} extend $minutes');
      case 'unshare':
        s.shareExpires = null;
        writes.add('${s.id} unshare');
    }
    return true;
  }
}

const _shareScript = r"""
function shareSection() {
  const root = $('#share');
  const post = (action, body) => fetch('/fake/' + action, {
    method: 'POST', body: JSON.stringify({id: data.id, ...body}),
  });
  const dialogBox = (html) => {
    const dialog = element('<div role="dialog" style="position:fixed;top:30%;left:30%;background:#fff;padding:20px">' + html + '</div>');
    document.body.append(dialog);
    return dialog;
  };
  // Radix: opens on pointerdown, the options live outside the trigger.
  const choice = (trigger, options, chosen) => {
    trigger.addEventListener('pointerdown', (event) => {
      event.preventDefault();
      if ($('[role=listbox]')) return;
      const list = element('<div role="listbox" style="position:fixed;top:10px;right:10px;background:#fff;z-index:9"></div>');
      for (const [testid, label, value] of options) {
        const item = element('<div role="option" data-testid="' + testid + '"></div>');
        item.textContent = label;
        item.addEventListener('click', () => {
          list.remove();
          trigger.firstElementChild.textContent = label;
          chosen(value);
        });
        list.append(item);
      }
      document.body.append(list);
    });
  };
  const minutes = (values) => values.map((v) => ['usage-time-option-' + v, v + ' Minuten', v]);
  const start = $('[data-testid=start-share-button]', root);
  if (start) {
    let time = 45, token = 10;
    choice($('[data-testid=usage-time-select]', root),
      minutes([30, 45, 60, 90, 1440, 4320, 10080, 43200]), (v) => time = v);
    const tokens = data.tokenValues.map((v) => ['token-points-option-' + v, v + ' %', v]);
    tokens.push(['token-points-option-max', data.maxPercent + ' % (Maximum)', -1]);
    choice($('[data-testid=token-points-select]', root), tokens, (v) => token = v);
    start.addEventListener('click', async () => {
      const response = await post('share', {minutes: time, token});
      if (response.ok) location.href = location.pathname + '/share';
    });
    return;
  }
  $('[data-testid=adjust-token-limit-button]', root).addEventListener('click', () => {
    if ($('[role=dialog]')) return;
    let token = data.higherTokenValues[0] ?? -1;
    const dialog = dialogBox('<button type="button" role="combobox" data-testid="token-points-select"><span></span></button>' +
      '<button type="button">Abbrechen</button><button type="button">Speichern</button>');
    const options = data.higherTokenValues.map((v) => ['token-points-option-' + v, v + ' %', v]);
    options.push(['token-points-option-max', data.maxPercent + ' % (Maximum)', -1]);
    choice($('[data-testid=token-points-select]', dialog), options, (v) => token = v);
    dialog.lastElementChild.addEventListener('click', async () => {
      const response = await post('adjust', {token});
      if (response.ok) dialog.remove();
    });
  });
  $('[data-testid=add-additional-time-button]', root).addEventListener('click', () => {
    if ($('[role=dialog]')) return;
    let time = 45;
    const dialog = dialogBox('<button type="button" role="combobox" data-testid="usage-time-select"><span>+ 45 Minuten</span></button>' +
      '<button type="button">Abbrechen</button><button type="button" data-testid="add-additional-time-confirm-button">Verlängern</button>');
    choice($('[data-testid=usage-time-select]', dialog),
      minutes([5, 10, 30, 45, 60, 90, 1440, 4320, 10080, 43200]), (v) => time = v);
    dialog.lastElementChild.addEventListener('click', async () => {
      const response = await post('extend', {minutes: time});
      if (!response.ok) return;
      dialog.remove();
      const {label, locked} = await response.json();
      // The real page polls the share data after the dialog has closed.
      setTimeout(() => {
        $('[data-testid=countdown-timer]', root).setAttribute('aria-label', label);
        $('[data-testid=add-additional-time-button]', root).disabled = locked;
      }, data.hydration);
    });
  });
  $('[data-testid=stop-share-button]', root).addEventListener('click', () => {
    if ($('[role=dialog]')) return;
    const dialog = dialogBox('<button type="button" data-testid="stop-share-cancel-button">Abbrechen</button>' +
      '<button type="button" data-testid="stop-share-confirm-button">Beenden</button>');
    dialog.lastElementChild.addEventListener('click', async () => {
      const response = await post('unshare', {});
      if (!response.ok) return;
      dialog.remove();
      root.innerHTML = '<button type="button" data-testid="start-share-button">Starten</button>';
    });
  });
}
""";
