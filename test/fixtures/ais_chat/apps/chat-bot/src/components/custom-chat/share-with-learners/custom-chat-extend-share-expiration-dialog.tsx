// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
}: CustomChatExtendShareExpirationDialogProps) {
  const toast = useToast();

  const t = useTranslations('custom-chat.share-with-learners');
  const tToast = useTranslations('custom-chat.toasts');
  const tCommon = useTranslations('common');

  const [open, setOpen] = React.useState(false);
  const [additionalTimeInMinutes, setAdditionalTimeInMinutes] = React.useState(45);
    try {
      const result = await onAddTime({ additionalTimeInMinutes });
      if (result.success && result.expiredAt) {
        toast.success(tToast('add-time-toast-success'));
        setOpen(false);
        onAddTimeSuccess(result.expiredAt);
      }
    } catch {
      toast.error(tToast('add-time-toast-error'));
    } finally {
      setIsSubmitting(false);
    }
      </DialogTrigger>
      <DialogContent>
        <DialogHeader className="space-y-2">
          <DialogTitle>{t('additional-time-modal-title')}</DialogTitle>
          <DialogDescription>{t('additional-time-modal-description')}</DialogDescription>
        </DialogHeader>
        <div>
          <TimeLimitSelect
            key={selectVersion}
            ariaLabel={t('additional-time-modal-aria')}
            defaultValue={preselectedUsageTimeLimit}
            onChange={setAdditionalTimeInMinutes}
            disabled={isSubmitting}
        <DialogFooter>
          <DialogClose asChild>
            <Button variant="outline" disabled={isSubmitting}>
              {tCommon('cancel')}
            </Button>
          </DialogClose>
          <Button
            variant="default"
            disabled={isSubmitting}
            data-testid="add-additional-time-confirm-button"
            onClick={() => {
              void handleAddTime();
            }}
          >
            {t('button-additional-time')}
          </Button>
        </DialogFooter>
      </DialogContent>
