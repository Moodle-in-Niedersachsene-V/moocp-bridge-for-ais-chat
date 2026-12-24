// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  hasActiveValues = false,
  className,
}: FilterSelectSectionProps) {
  const t = useTranslations();

  const selectPlaceholder = t('common.please-select');

  const schoolTypeOptions = SCHOOL_TYPE_KEYS.map((key) => ({
    value: key,
    label: t(`category.${key}`),
    description:
      key === 'historical-figures'
        ? t('filter.category-historical-figures-description')
        : undefined,
  }));

    >
      {isEditView && !hideHeading ? (
        <CustomChatHeading2
          text={t('filter.filter-attributes')}
          tooltip={t('filter.filter-edit-tooltip')}
        />
      ) : null}
      {!isEditView ? (
        <div className="flex items-center justify-between gap-2">
          <h2 className="text-base font-medium">{t('filter.filter-label')}</h2>
          {onReset && hasActiveValues ? (
            <Button type="button" variant="ghost" size="sm" className="h-7 px-2" onClick={onReset}>
              <ArrowCounterClockwiseIcon className="mr-1 size-3.5" aria-hidden="true" />
              {t('entity-overview.filter-reset')}
            </Button>
          ) : null}
        </div>
          )}
        >
          <MultipleSelectDropdown
            label={t('filter.school-filter')}
            value={values.schoolTypes}
            onValueChange={onSchoolTypesChange}
            optionGroups={[{ options: schoolTypeOptions }]}
            placeholder={selectPlaceholder}
            testId="filter-school-type-select"
            selectedCountLabel={(count) => t('filter.selected-count', { count })}
            showSelectAll={isEditView}
            size="sm"
          />
          <MultipleSelectDropdown
            label={t('filter.grade-filter')}
            value={values.gradeRanges}
            onValueChange={onGradeRangesChange}
            optionGroups={[{ options: gradeRangeOptions }]}
            placeholder={selectPlaceholder}
            testId="filter-grade-range-select"
            selectedCountLabel={(count) => t('filter.selected-count', { count })}
            showSelectAll={isEditView}
            size="sm"
          />
          <MultipleSelectDropdown
            label={t('filter.subject-filter')}
            value={values.subjects}
            onValueChange={onSubjectsChange}
            optionGroups={subjectOptions}
            placeholder={selectPlaceholder}
            testId="filter-subject-select"
            selectedCountLabel={(count) => t('filter.selected-count', { count })}
            showSelectAll={isEditView}
            size="sm"
          />
          <MultipleSelectDropdown
            label={t('filter.category-filter')}
            value={values.categories}
            onValueChange={onCategoriesChange}
            optionGroups={[{ options: categoryOptions }]}
            placeholder={selectPlaceholder}
            testId="filter-category-select"
            selectedCountLabel={(count) => t('filter.selected-count', { count })}
            showSelectAll={isEditView}
            size="sm"
          />
          <MultipleSelectDropdown
            label={t('filter.federal-state-filter')}
            value={values.federalStates}
            onValueChange={onFederalStatesChange}
            optionGroups={[{ options: federalStateOptions }]}
            placeholder={selectPlaceholder}
            testId="filter-federal-state-select"
            selectedCountLabel={(count) => t('filter.selected-count', { count })}
            showSelectAll={isEditView}
            size="sm"
          />
          <MultipleSelectDropdown
            label={t('filter.language-filter')}
            value={values.languages}
            tooltip={t('filter.language-tooltip')}
            onValueChange={onLanguagesChange}
            optionGroups={[{ options: languageOptions }]}
            placeholder={selectPlaceholder}
            testId="filter-language-select"
            selectedCountLabel={(count) => t('filter.selected-count', { count })}
            showSelectAll={isEditView}
            size="sm"
          />
