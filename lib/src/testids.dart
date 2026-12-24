// Every place of AIS.chat's pages the plugin relies on, and no other. The
// early warning (ticket #7) checks FWU-DE/ais-chat against exactly this list,
// so this file imports nothing.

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
  startShare('start-share-button'),
  addShareTime('add-additional-time-button'),
  // Share page /learning-scenarios/editor/<id>/share
  joinCode('join-code');

  const TestId(this.id);
  final String id;
}

/// The places without a testid: elements found by an `aria-label`, so by a
/// text of apps/chat-bot/messages/de.json.
enum Label {
  linkInput('custom-chat.links.aria-input', 'URL eingeben'),
  deleteFile('file-interaction.delete.button', 'Datei löschen');

  const Label(this.messageKey, this.text);
  final String messageKey;
  final String text;
}

// Without testid and text: the two `input[type=file]` of the editor (the one
// for the picture accepts `image/…`, the one for material is `multiple`).
