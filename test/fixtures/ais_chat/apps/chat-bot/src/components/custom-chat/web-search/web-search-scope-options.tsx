// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  scopeValue: WebSearchScope;
  onScopeChange: (value: WebSearchScope) => void;
}) {
  const t = useTranslations('custom-chat.web-search');
  const allWebId = 'web-search-scope-all-web';
  const includedDomainsId = 'web-search-scope-included-domains';

      onValueChange={(value) => {
        onScopeChange(value as WebSearchScope);
      }}
      aria-label={t('scope-aria-label')}
    >
      <div className="flex items-center gap-2">
        <RadioGroupItem value="all-web" id={allWebId} />
        <FieldLabel htmlFor={allWebId} size="normal">
          {t('scope-all-web')}
        </FieldLabel>
      </div>
      <div className="flex items-center gap-2">
        <RadioGroupItem value="included-domains" id={includedDomainsId} />
        <FieldLabel htmlFor={includedDomainsId} size="normal">
          {t('scope-included-domains')}
        </FieldLabel>
      </div>
    </RadioGroup>
