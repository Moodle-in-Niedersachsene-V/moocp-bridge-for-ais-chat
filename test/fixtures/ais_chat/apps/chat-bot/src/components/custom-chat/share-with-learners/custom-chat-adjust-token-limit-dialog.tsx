// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
}: CustomChatAdjustTokenLimitDialogProps) {
  const toast = useToast();

  const t = useTranslations('custom-chat.share-with-learners');
  const tToast = useTranslations('custom-chat.toasts');
  const tCommon = useTranslations('common');

  const higherFixedValues = tokenPointsPercentageValues.filter(
    (value) => value > currentTokenPointsPercentageLimit && value < maxAvailablePercentage,
    try {
      const result = await onAdjustTokenLimit({ tokenPointsPercentageLimit });
      if (result.success && result.tokenPointsLimit !== undefined) {
        toast.success(tToast('adjust-token-limit-toast-success'));
        setOpen(false);
        onAdjustTokenLimitSuccess(result.tokenPointsLimit);
      }
    } catch {
      toast.error(tToast('adjust-token-limit-toast-error'));
    } finally {
      setIsSubmitting(false);
    }
      </DialogTrigger>
      <DialogContent>
        <DialogHeader className="space-y-2">
          <DialogTitle>{t('adjust-token-limit-modal-title')}</DialogTitle>
          <DialogDescription>{t('adjust-token-limit-modal-description')}</DialogDescription>
        </DialogHeader>
        <div>
          <TokenPointsLimitSelect
            label={t('token-points')}
            ariaLabel={t('adjust-token-limit-modal-aria')}
            defaultValue={nextHigherOption}
            value={tokenPointsPercentageLimit}
            onValueChange={setTokenPointsPercentageLimit}
        <DialogFooter>
          <DialogClose asChild>
            <Button variant="outline" disabled={isSubmitting}>
              {tCommon('cancel')}
            </Button>
          </DialogClose>
          <Button
              void handleAdjustTokenLimit();
            }}
          >
            {t('button-save')}
          </Button>
        </DialogFooter>
      </DialogContent>
