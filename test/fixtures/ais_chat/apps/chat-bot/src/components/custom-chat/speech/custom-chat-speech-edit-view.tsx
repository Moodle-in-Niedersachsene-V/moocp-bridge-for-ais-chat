// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export function CustomChatSpeechEditView<TFieldValues extends FieldValues = FieldValues>(
  props: CustomChatSpeechEditViewProps<TFieldValues>,
) {
  const t = useTranslations('custom-chat.speech');

  return (
    <div className="flex flex-col gap-3 mt-10">
      <CustomChatHeading2 text={t('heading')} tooltip={t('heading-tooltip')} />
      <Card>
        <CardContent>
          <SpeechEditView {...props} />
