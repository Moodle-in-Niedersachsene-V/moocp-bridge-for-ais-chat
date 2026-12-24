// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export function WebSearchEditView<TFieldValues extends FieldValues = FieldValues>(
  props: WebSearchEditViewProps<TFieldValues>,
) {
  const t = useTranslations('custom-chat.web-search');
  const { field, fieldState } = useController({
    name: 'isWebSearchEnabled' as FieldPath<TFieldValues & WebSearchFields>,
    control: props.control,
          props.onCheckedChange?.(checked);
          props.onChange?.();
        }}
      <Switch
        checked={field.value === true}
        aria-label={t('heading')}
        aria-invalid={fieldState.invalid}
      />
      {field.value === true && (
