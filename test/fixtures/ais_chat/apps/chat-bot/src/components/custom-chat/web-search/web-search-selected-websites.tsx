// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  onDeleteWebsite,
  onClearWebsites,
}: WebSearchSelectedWebsitesProps) {
  const t = useTranslations('custom-chat.web-search');

  if (selectedWebsites.length === 0) {
    return null;
              <div key={presetName} className="mt-6">
                <div className="text-xs uppercase text-muted-foreground tracking-wide">
                  {presetName === UNASSIGNED_PRESET_NAME
                    ? t('presets-title-unassigned')
                    : presetName}
                </div>
                <ul className="flex flex-wrap gap-2 mt-3">
                  {websites.map((website) => (
                    <li key={website}>
                      <Chip
                        href={`https://${website}`}
                        label={website}
                        ariaDeleteLabel={t('websites-aria-delete', { website })}
                        onDelete={() => onDeleteWebsite(website)}
                      />
                    </li>
