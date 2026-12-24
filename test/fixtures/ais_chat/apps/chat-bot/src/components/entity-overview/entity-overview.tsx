// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
}: EntityOverviewProps<T>) {
  const [isFilterPanelOpen, setIsFilterPanelOpen] = React.useState(false);
  const [searchInput, setSearchInput] = React.useState('');
  const tCommon = useTranslations();
  const {
    activeFilter,
    setActiveFilter,
    DEFAULT_SORT_OPTION,
  );
  const federalState = useFederalState();
  const t = useTranslations('entity-overview');
  const scrollContainerRef = React.useRef<HTMLDivElement>(null);
  const inputRef = React.useRef<HTMLInputElement>(null);
  const filterPanelId = React.useId();
                  variant="ghost"
                  size="icon-round"
                  className="text-primary"
                  aria-label={t('info-tooltip-label')}
                >
                  <InfoIcon className="size-8" aria-hidden="true" />
                </Button>
        <div className="py-2 pb-4 sticky top-0 z-10 bg-background-2">
          <div
            className="flex items-end flex-wrap gap-y-2 gap-x-4"
            aria-label={t('filter-tabs-label')}
          >
            <FilterTabs tabs={visibleTabs} activeTab={activeFilter} onTabChange={setActiveFilter} />
            <div className="grow" />
                  size="sm"
                  onClick={() => setIsFilterPanelOpen((previous) => !previous)}
                  className={`${OVERVIEW_CONTROL_TRIGGER_CLASSNAME} relative aria-expanded:bg-transparent aria-expanded:text-primary`}
                  aria-label={t('filter-label')}
                  aria-expanded={isFilterPanelOpen}
                  aria-controls={filterPanelId}
                >
                  <span className="font-normal text-primary">{t('filter-label')}</span>
                  <CaretDownIcon
                    className="size-4 transition-transform"
                    aria-hidden="true"
                  <SelectTrigger
                    size="sm"
                    className={OVERVIEW_CONTROL_TRIGGER_CLASSNAME}
                    aria-label={t('sort-label')}
                  >
                    <SelectValue />
                  </SelectTrigger>
                  <SelectContent align="end" position="popper">
                    <SelectItem value="date-desc">{t('sort-date-desc')}</SelectItem>
                    <SelectItem value="date-asc">{t('sort-date-asc')}</SelectItem>
                    <SelectItem value="name-asc">{t('sort-name-asc')}</SelectItem>
                    <SelectItem value="name-desc">{t('sort-name-desc')}</SelectItem>
                    <SelectItem value="popularity">{t('sort-popularity')}</SelectItem>
                  </SelectContent>
                </Select>
              </div>
          {activeFilterPills.length > 0 ? (
            <div className="mt-4 flex flex-wrap items-center gap-2">
              <span className="text-sm text-foreground">
                {t('hits-for', { count: visibleEntities.length })}
              </span>
              {activeFilterPills.map((pill) => (
                <Chip
                  size="sm"
                  label={pill.label}
                  onDelete={() => handleRemoveFilter(pill.group, pill.value)}
                  ariaDeleteLabel={t('filter-aria-delete', { filter_name: pill.label })}
                />
              ))}
            </div>
          {/* Until the tab's list is loaded, the previous tab's list is shown and must not be edited. */}
          <div
            className="flex flex-col gap-2 w-full py-1"
            aria-busy={isPending || isFetching}
            inert={isPlaceholderData}
            data-testid="entity-list"
          >
            {visibleEntities.map((entity) =>
              renderItem(entity, (isFavorite) => handleToggleFavorite(entity.id, isFavorite)),
