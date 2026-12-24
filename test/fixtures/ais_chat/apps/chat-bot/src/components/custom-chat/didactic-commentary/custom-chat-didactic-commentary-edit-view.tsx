// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export function CustomChatDidacticCommentaryEditView<
  TFieldValues extends FieldValues = FieldValues,
>({ control, onBlur, tooltip }: CustomChatDidacticCommentaryEditViewProps<TFieldValues>) {
  const t = useTranslations('custom-chat.didactic-commentary');

  return (
    <CustomChatCollapsibleTextareaField
      control={control}
      name={'didacticCommentary' as FieldPath<TFieldValues & DidacticCommentaryFields>}
      label={t('heading')}
      tooltip={tooltip}
      toggleAriaLabel={t('toggle-aria-label')}
      maxLength={DIDACTIC_COMMENTARY_LENGTH_LIMIT}
      maxLengthErrorMessage={t('max-length', {
        maxLength: DIDACTIC_COMMENTARY_LENGTH_LIMIT,
      })}
      toggleTestId="didactic-commentary-toggle"
      inputTestId="didactic-commentary-input"
      onBlur={onBlur}
    />
  );
