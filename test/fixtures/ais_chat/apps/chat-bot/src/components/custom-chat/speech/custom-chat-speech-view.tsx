// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
type CustomChatSpeechViewProps = Pick<SpeechFields, 'isSpeechEnabled'>;

export function CustomChatSpeechView(props: CustomChatSpeechViewProps) {
  const t = useTranslations('custom-chat.speech');

  return (
    <div className="flex flex-col gap-3 mt-10">
      <CustomChatHeading2 text={t('heading')} tooltip={t('heading-tooltip')} />
      <Card>
        <CardContent>
          <div className="flex items-center gap-2">
            {props.isSpeechEnabled ? (
              <>
                <CheckCircleIcon className="size-6.5 shrink-0 text-success" />
                <span>{t('activated')}</span>
              </>
            ) : (
              <>
                <XCircleIcon className="size-6.5 shrink-0 text-muted-foreground" />
                <span>{t('deactivated')}</span>
              </>
            )}
          </div>
