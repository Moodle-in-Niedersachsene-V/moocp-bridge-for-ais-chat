// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  onAddWebsite,
  isLimitReached,
}: WebSearchWebsiteInputProps) {
  const t = useTranslations('custom-chat.web-search');

  return (
    <div className="flex flex-col sm:flex-row gap-4">
        wrapperClassName="flex-1"
        type="text"
        inputMode="url"
        placeholder={t('websites-placeholder')}
        maxLength={TEXT_INPUT_FIELDS_LENGTH_LIMIT}
        showCharacterCount={false}
        value={currentWebsite}
        disabled={isLimitReached}
        aria-label={t('websites-aria-input')}
        onChange={(e) => onCurrentWebsiteChange(e.target.value)}
        onKeyDown={(e) => {
          if (e.key === 'Enter') {
        className="self-center"
        onClick={onAddWebsite}
        disabled={isLimitReached}
        aria-label={t('websites-add')}
      >
        <PlusIcon />
        {t('websites-add')}
      </Button>
    </div>
  );
