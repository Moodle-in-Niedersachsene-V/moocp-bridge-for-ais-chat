// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export function SpeechEditView<TFieldValues extends FieldValues = FieldValues>(
  props: SpeechEditViewProps<TFieldValues>,
) {
  const t = useTranslations('custom-chat.speech');
  const { field, fieldState } = useController({
    name: 'isSpeechEnabled' as FieldPath<TFieldValues & SpeechFields>,
    control: props.control,
          field.onChange(checked);
          props.onCheckedChange?.(checked);
        }}
      <Switch
        checked={isEnabled}
        aria-label={t('heading')}
        aria-invalid={fieldState.invalid}
      />

      {isEnabled && props.voices.length > 0 && (
        <div className="flex flex-col gap-2">
          <span className="leading-none font-medium">{t('voice-label')}</span>
          <div className="flex flex-wrap items-center gap-10">
            <div className="flex items-center gap-2">
              <Select
                }}
              >
                <SelectTrigger
                  aria-label={t('voice-label')}
                  data-testid="speech-voice-select"
                  className="text-base"
                >
                  <SelectValue placeholder={t('voice-placeholder')} />
                </SelectTrigger>
                <SelectContent align="start">
                  <SelectGroup>
                    {props.voices.map((voice) => (
                      <SelectItem key={voice.name} value={voice.name} className="text-base">
                  speechOnlyField.onChange(checked);
                  props.onSpeechOnlyChange?.(checked);
                }}
                aria-label={t('speech-only-label')}
                data-testid="speech-only-switch"
              />
              <span className="leading-none">{t('speech-only-label')}</span>
              <InfoTooltip tooltip={t('speech-only-tooltip')} ariaLabel={t('speech-only-label')} />
            </div>
          </div>
        </div>
