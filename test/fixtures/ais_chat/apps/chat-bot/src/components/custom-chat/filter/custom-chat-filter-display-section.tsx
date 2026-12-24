// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
};

export function FilterDisplaySection({ values }: FilterDisplaySectionProps) {
  const t = useTranslations();

  const pills = getActiveFilterPills(values, t);


  return (
    <CustomChatFieldInfo
      label={t('filter.filter-attributes')}
      tooltip={t('filter.filter-detail-tooltip')}
      value={
        <div className="grid grid-cols-[minmax(7.5rem,max-content)_1fr] items-start gap-x-3 gap-y-3 pt-3">
          {rows.map((row) => (
