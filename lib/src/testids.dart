// Every place of AIS.chat's pages the plugin relies on, and no other. The
// early warning checks FWU-DE/ais-chat against exactly this list, so this file
// imports nothing.

/// The `data-testid`s in use.
enum TestId {
  // Overview /learning-scenarios
  filterTabMine('filter-tab-mine'),
  entityList('entity-list'),
  entityCard('entity-card'),
  entityLink('entity-link'),
  // Card in the overview and share section of the editor
  countdownTimer('countdown-timer'),
  // Editor /learning-scenarios/editor/<id>
  nameInput('learning-scenario-name-input'),
  authorInput('learning-scenario-author-input'),
  descriptionInput('learning-scenario-description-input'),
  instructionsInput('learning-scenario-instructions-input'),
  studentExerciseInput('learning-scenario-student-exercise-input'),
  modelSelect('model-select'),
  schoolSharing('school-sharing-checkbox'),
  schoolTypeFilter('filter-school-type-select'),
  gradeRangeFilter('filter-grade-range-select'),
  subjectFilter('filter-subject-select'),
  categoryFilter('filter-category-select'),
  federalStateFilter('filter-federal-state-select'),
  languageFilter('filter-language-select'),
  didacticCommentaryToggle('didactic-commentary-toggle'),
  didacticCommentaryInput('didactic-commentary-input'),
  licenseInformationToggle('license-information-toggle'),
  licenseInformationInput('license-information-input'),
  autosaveSaved('autosave-saved'),
  duplicate('custom-chat-duplicate-button'),
  duplicateConfirm('custom-chat-confirm-button'),
  // The delete button of a file; its confirmation is [duplicateConfirm].
  deleteButton('custom-chat-delete-button'),
  voiceSelect('speech-voice-select'),
  speechOnly('speech-only-switch'),
  startShare('start-share-button'),
  adjustTokenLimit('adjust-token-limit-button'),
  addShareTime('add-additional-time-button'),
  addShareTimeConfirm('add-additional-time-confirm-button'),
  stopShare('stop-share-button'),
  stopShareConfirm('stop-share-confirm-button'),
  usageTimeSelect('usage-time-select'),
  tokenPointsSelect('token-points-select'),
  tokenPointsMax('token-points-option-max'),
  // Share page /learning-scenarios/editor/<id>/share
  joinCode('join-code');

  const TestId(this.id);
  final String id;
}

/// Testids that end in a value: of the options of the two share selects.
enum TestIdPrefix {
  usageTimeOption('usage-time-option-'),
  tokenPointsOption('token-points-option-');

  const TestIdPrefix(this.prefix);
  final String prefix;
}

/// The places without a testid: elements found by an `aria-label`, so by a
/// text of apps/chat-bot/messages/de.json.
enum Label {
  linkInput('custom-chat.links.aria-input', 'URL eingeben'),
  deleteFile('file-interaction.delete.button', 'Datei löschen'),
  linkSharing('sharing.link', 'Via Link'),
  webSearch('custom-chat.web-search.heading', 'Websuche für Aktuelles'),
  websiteInput(
    'custom-chat.web-search.websites-aria-input',
    'Webseite eingeben',
  ),
  removeWebsite(
    'custom-chat.web-search.websites-aria-delete',
    'Webseite {website} entfernen',
  ),
  speech('custom-chat.speech.heading', 'Sprachausgabe'),
  cropDialog('custom-chat.image.crop-image', 'Bild ausschneiden');

  const Label(this.messageKey, this.text);
  final String messageKey;
  final String text;
}

// Structure relied on where there is neither testid nor text. The early
// warning has a pattern of its own for each.

/// The card the links of the material are in.
const cardContent = '[data-slot="card-content"]';

/// An option of a filter, below its menu; "select all" is not in a list.
const filterOption = 'li [role="menuitemcheckbox"]';

/// The section with the sharing checkboxes; `aria-busy` while AIS.chat saves.
const shareSettings = '#share-settings';

/// An open dialog. The one that changes the token limit has no testid: it is
/// the one holding `token-points-select`, and its last button saves.
const openDialog = '[role="dialog"]';

// Also without testid and text: the two `input[type=file]` of the editor (the one
// for the picture accepts `image/…`, the one for material is `multiple`).
// The scope of the web search is a radio with the value `all-web` or
// `included-domains`, menus of a select hold `role="option"`, and the last
// button of the crop dialog uploads the picture.
