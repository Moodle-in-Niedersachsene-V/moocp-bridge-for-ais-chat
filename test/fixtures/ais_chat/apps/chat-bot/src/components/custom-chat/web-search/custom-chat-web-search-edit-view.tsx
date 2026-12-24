// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export function CustomChatWebSearchEditView<TFieldValues extends FieldValues = FieldValues>(
  props: CustomChatWebSearchEditViewProps<TFieldValues>,
) {
  const t = useTranslations('custom-chat.web-search');

  return (
    <div className="flex flex-col gap-3 mt-10">
      <CustomChatHeading2 text={t('heading')} tooltip={t('heading-tooltip')} />
      <Card>
        <CardContent>
          <WebSearchEditView {...props} />
