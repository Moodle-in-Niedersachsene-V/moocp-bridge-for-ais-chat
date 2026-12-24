// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.

export function CustomChatPromptSuggestions(props: CustomChatPromptSuggestionsProps) {
  const { control, onBlur } = props;
  const t = useTranslations('assistants');
  const promptSuggestions = useWatch({
    control,
    name: 'promptSuggestions',
        size="icon-round"
        className="text-primary"
        disabled={isAddPromptSuggestionDisabled}
        aria-label={t('prompt-suggestions-add-button')}
        data-testid={`add-prompt-suggestion-${index + 1}-button`}
        aria-disabled={isAddPromptSuggestionDisabled}
        onClick={() => appendPromptSuggestion({ value: '' })}
      >
        key={index}
        name={`promptSuggestions.${index}.value`}
        control={control}
        label={`${t('prompt-suggestion')} ${index + 1}`}
        testId={`prompt-suggestion-${index + 1}-input`}
        onBlur={onBlur}
        type="text"
        wrapperClassName="w-full"
        maxLength={EXAMPLE_PROMPT_LENGTH_LIMIT}
        maxLengthErrorMessage={t('prompt-suggestions-max-length', {
          maxLength: EXAMPLE_PROMPT_LENGTH_LIMIT,
        })}
        placeholder={t('prompt-suggestion-placeholder')}
      >
        {(input) => (
          <div className="flex items-center gap-3">
                    <TooltipContent>
                      <p>
                        {hasReachedPromptSuggestionsLimit
                          ? t('prompt-suggestions-max-count', {
                              maxCount: NUMBER_OF_EXAMPLE_PROMPTS_LIMIT,
                            })
                          : t('prompt-suggestions-empty-tooltip')}
                      </p>
                    </TooltipContent>
                  </Tooltip>
                  variant="ghost"
                  size="icon-round"
                  className="text-primary"
                  aria-label={t('prompt-suggestions-delete-button', { index: index + 1 })}
                  data-testid={`delete-prompt-suggestion-${index + 1}-button`}
                  onClick={() => removePromptSuggestion(index)}
                >
                  <TrashSimpleIcon className="size-5 " />
