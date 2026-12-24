// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  usageTimeValuesInMinutes,
  isAdditionalTime = false,
}: TimeLimitSelectProps) {
  const t = useTranslations('custom-chat.share-with-learners');

  return (
    <div className="whitespace-nowrap flex-1">
          onValueChange={(value) => onChange?.(Number(value))}
          disabled={disabled}
        >
          <SelectTrigger aria-label={ariaLabel} data-testid="usage-time-select">
            <SelectValue />
          </SelectTrigger>
          <SelectContent>
            <SelectGroup>
              {usageTimeValuesInMinutes.map((value) => {
                let displayLabel = `${isAdditionalTime ? '+ ' : ''}${t('minutes-count', {
                  count: value,
                })}`;
                if (value >= 24 * 60) {
                  const days = value / (24 * 60);
                  displayLabel = `${isAdditionalTime ? '+ ' : ''}${t('days-count', {
                    count: days,
                  })}`;
                }
                  <SelectItem
                    key={value}
                    value={String(value)}
                    data-testid={`usage-time-option-${value}`}
                  >
                    {displayLabel}
                  </SelectItem>
