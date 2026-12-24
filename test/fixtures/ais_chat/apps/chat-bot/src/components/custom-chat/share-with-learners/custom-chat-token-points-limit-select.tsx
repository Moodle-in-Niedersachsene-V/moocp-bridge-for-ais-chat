// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  defaultTokenPointsPercentageLimit = DefaultTokenPointsPercentageLimit,
  maxAvailablePercentage,
  lowerBoundary,
}: TokenPointsLimitSelectProps) {
  const t = useTranslations('custom-chat.share-with-learners');
  const selectableTokenPointsPercentageValues = getSelectableTokenPointsPercentageValues({
    pointsPercentageValues,
    maxAvailablePercentage,
          onValueChange={(value) => onValueChange?.(Number(value))}
          disabled={disabled}
        >
          <SelectTrigger aria-label={ariaLabel} data-testid="token-points-select">
            <SelectValue />
          </SelectTrigger>
          <SelectContent>
                <SelectItem
                  key={value}
                  value={String(value)}
                  data-testid={`token-points-option-${value}`}
                >
                  {value} %
                </SelectItem>
                <SelectItem
                  key="max"
                  value={String(MaxTokenPointsPercentageLimit)}
                  data-testid="token-points-option-max"
                >
                  {Math.floor(maxAvailablePercentage)} % ({t('maximum')})
                </SelectItem>
              )}
            </SelectGroup>
