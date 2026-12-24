// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  onAddPreset,
}: WebSearchUrlPresetItemProps) {
  const [isExpanded, setIsExpanded] = useState(false);
  const t = useTranslations('custom-chat.web-search');
  const isFullyAdded = preset.urls.every((url) => selectedWebsites.includes(url));

  const isLimitReached = selectedWebsites.length >= MAX_WEB_SEARCH_INCLUDED_DOMAINS;
        <div className="flex gap-2 items-center flex-wrap grow min-w-0">
          <span className="text-sm grow">{preset.name}</span>
          <span className="text-sm whitespace-nowrap">
            {t('presets-domain-count', { count: preset.urls.length })}
          </span>

          <CollapsibleTrigger asChild>
          disabled={isFullyAdded || isLimitReached}
        >
          <PlusIcon />
          {t('presets-add-preset-button')}
        </Button>
      </div>

        <ul className="flex flex-wrap gap-2 my-4">
          {preset.urls.toSorted().map((url) => (
            <li className="" key={`${preset.id}-${url}`}>
              <Chip href={`https://${url}`} label={url} />
            </li>
          ))}
        </ul>
