// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  isSubmitting,
  hasSaveError,
}: CustomChatFormStateProps) {
  const t = useTranslations('custom-chat.form');

  const targetStatus: FormStateStatus = isSubmitting
    ? 'saving'
        {displayedStatus === 'saving' && (
          <span className="flex gap-1 leading-tight">
            <SpinnerIcon className="size-5 shrink-0 animate-spin" />
            <span className="whitespace-break-spaces text-right">{t('saving')}</span>
          </span>
        )}
        {displayedStatus === 'save-error' && (
          <span className="flex gap-1 leading-tight">
            <WarningCircleIcon className="size-5 shrink-0 text-warning" />
            <span className="whitespace-break-spaces text-right">{t('save-error')}</span>
          </span>
        )}
        {displayedStatus === 'unsaved-changes' && (
          <span className="flex gap-1 leading-tight">
            <WarningCircleIcon className="size-5 shrink-0 text-icon" />
            <span className="whitespace-break-spaces text-right">{t('unsaved-changes')}</span>
          </span>
        )}
        {displayedStatus === 'saved' && (
          <span className="flex gap-1 leading-tight" data-testid="autosave-saved">
            <CheckCircleIcon className="size-5 shrink-0 text-success" />
            <span className="whitespace-break-spaces text-right">{t('saved')}</span>
          </span>
        )}
      </TooltipTrigger>
      <TooltipContent>{t('tooltip')}</TooltipContent>
    </Tooltip>
  );
}
