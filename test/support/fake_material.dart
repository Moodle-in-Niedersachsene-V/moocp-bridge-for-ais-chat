// Files and links of the played editor, structured as AIS.chat builds them
// (components/custom-chat/files-and-links): a card for each, the link chips
// outside the row of the input.
part of 'fake_ais.dart';

const _material = '''
<div data-slot="card-content"><div><div><input type="file" multiple style="display:none"></div></div>
<div id="files"></div></div>
<div data-slot="card-content"><div>
<div><div><div><input type="url" aria-label="URL eingeben"></div></div>
<button type="button" aria-label="Webseite hinzufügen">+</button></div>
<div id="links"></div></div></div>''';

const _materialScript = r"""
function material() {
  const post = (field, value) => fetch('/fake/save', {
    method: 'POST', body: JSON.stringify({id: data.id, field, value}),
  });
  const fileRow = (name, uploading) => {
    const row = element('<div><div><div><span></span></div></div><div></div></div>');
    const title = $('span', row);
    title.title = name;
    title.textContent = name.replace(/\.[^.]*$/, '');
    const processed = () => {
      const button = element('<button type="button" data-testid="custom-chat-delete-button" aria-label="Datei löschen">×</button>');
      button.addEventListener('click', () => {
        const dialog = element('<div role="alertdialog" style="position:fixed;top:40%;left:40%;background:#fff">' +
          '<button type="button">Abbrechen</button><button type="button" data-testid="custom-chat-confirm-button">Datei löschen</button></div>');
        dialog.lastElementChild.addEventListener('click', async () => {
          dialog.remove();
          if ((await post('remove-file', name)).ok) row.remove();
        });
        document.body.append(dialog);
      });
      row.lastElementChild.append(button);
    };
    $('#files').append(row);
    if (!uploading) processed();
    return {row, processed};
  };
  data.files.forEach((name) => fileRow(name, false));
  const input = $('input[type=file][multiple]');
  input.addEventListener('change', () => {
    for (const file of input.files) {
      const {row, processed} = fileRow(file.name, true);
      // Uploading takes a while; a refused file disappears again.
      setTimeout(async () => {
        if ((await post('add-file', file.name)).ok) processed();
        else row.remove();
      }, 600);
    }
    input.value = '';
  });
  let links = [...data.links];
  const render = (processing) => {
    $('#links').replaceChildren(...links.map((link) => {
      const shown = link.replace(/^https?:\/\/(www\.)?/i, '').toLowerCase();
      const chip = element('<span><a></a><button type="button">×</button></span>');
      chip.firstElementChild.setAttribute('href', link);
      chip.firstElementChild.textContent = shown;
      const button = chip.lastElementChild;
      button.setAttribute('aria-label', 'Webseite ' + shown + ' entfernen');
      button.disabled = link === processing;
      button.addEventListener('click', async () => {
        const before = links;
        links = links.filter((other) => other !== link);
        render();
        if (!(await post('links', links)).ok) { links = before; render(); }
      });
      return chip;
    }));
  };
  render();
  const url = $('input[aria-label="URL eingeben"]');
  url.addEventListener('keydown', (event) => {
    if (event.key !== 'Enter') return;
    event.preventDefault();
    const link = url.value.trim();
    if (!link || links.includes(link)) return;
    url.value = '';
    links = [...links, link];
    render(link);
    // The website is loaded before the link is saved.
    setTimeout(async () => {
      if (!(await post('links', links)).ok) links = links.filter((other) => other !== link);
      render();
    }, 600);
  });
}
""";
