// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  selectedWebsites,
  onAddPreset,
}: WebSearchUrlPresetsProps) {
  const t = useTranslations('custom-chat.web-search');

  return (
    <div>
      <div className="text-base font-medium">{t('presets-title')}</div>
      <ul className="mt-2 [&>li:last-child_[data-slot=separator]]:hidden">
        {availablePresets.map((preset) => (
          <li key={preset.id}>
