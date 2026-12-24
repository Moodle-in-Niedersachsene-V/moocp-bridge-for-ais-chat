// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
const shareFormSchema = z.object({
  tokenPointsPercentageLimit: z.number(),
  usageTimeLimit: z.number(),
});

type ShareFormValues = z.infer<typeof shareFormSchema>;

interface CustomChatShareWithLearnersProps {
  expiredAt: Date | null;
  manuallyStoppedAt: Date | null;
  maxUsageTimeLimit: number | null;
  tokenPointsLimit: number | null;
  usedBudget: number;
  budgetUsedBySharedChat: number;
  maxBudget: number;
  onShare: (data: ShareFormValues) => Promise<{ success: boolean }>;
  onUnshare: () => Promise<{ success: boolean }>;
  onAddTime: (data: { additionalTimeInMinutes: number }) => Promise<{
    success: boolean;
    expiredAt?: Date;
  }>;
  onAdjustTokenLimit: (data: { tokenPointsPercentageLimit: number }) => Promise<{
  const toast = useToast();
  const router = useRouter();

  const t = useTranslations('custom-chat.share-with-learners');
  const tToast = useTranslations('custom-chat.toasts');

  const { isExtendable: sharedChatActiveInitial } = calculateShareSessionState({
    expiredAt,
  const preselectedTokenPointsPercentageLimit = resolveTokenPointsPercentageLimit({
  const currentTokenPointsPercentageLimit = preselectedTokenPointsPercentageLimit;
    const data = getValuesShare();
    const parseResult = shareFormSchema.safeParse(data);
    if (!parseResult.success) {
      toast.error(tToast('share-toast-error'));
      return;
    }
    const result = await onShare(parseResult.data);

    if (result.success) {
      toast.success(tToast('share-toast-success'));
      router.push(shareUILink);
    } else {
      toast.error(tToast('share-toast-error'));
    }
  }

  return (
    <div className="flex flex-col gap-3 mb-5">
      <CustomChatHeading2 text={t('title')} />
      <Card>
        <CardContent>
          <p className="mb-4">
          </p>
          {isShareWarningVisible && (
            <div className="mb-6 w-full">
              <CustomChatShareWarning info={t('share-not-possible')} />
            </div>
          )}
          {isExtendable ? (
                  <Card className="bg-background-2 min-w-0 flex-1 py-4">
                    <CardContent className="px-2 h-full flex flex-col">
                      <div className="space-y-2">
                        <p className="text-sm">{t('max-token-points')}</p>
                        <div className="pr-6">
                          <TokenPointsLimitSelect
                            ariaLabel={t('max-token-points')}
                            defaultValue={currentTokenPointsPercentageLimit}
                            value={currentTokenPointsPercentageLimit}
                            disabled
                        </div>
                      </div>
                      <div className="mt-4 flex-1 space-y-2">
                        <p className="text-sm">{t('token-points-left')}</p>
                        <TokenPointsLeftRing
                          tokenLimit={(maxBudget * currentTokenPointsPercentageLimit) / 100}
                          spentTokens={currentBudgetUsedBySharedChat}
                          spentLabel={t('token-points-spent')}
                          ariaLabel={t('token-points-left')}
                          className="w-6 h-6"
                        />
                      </div>
                      <div className="mt-4 flex justify-center">
                        <CustomChatAdjustTokenLimitDialog
                          trigger={
                            <Button type="button" data-testid="adjust-token-limit-button">
                              {t('button-adjust-token-limit')}
                            </Button>
                          }
                          sharedChatActive={isExtendable}
                  <Card className="bg-background-2 min-w-0 flex-1 py-4">
                    <CardContent className="px-2 h-full flex flex-col">
                      <div className="space-y-2">
                        <p className="text-sm">{t('max-usage-time')}</p>
                        <div className="pr-6">
                          <TimeLimitSelect
                            ariaLabel={t('max-usage-time')}
                            defaultValue={getValuesShare('usageTimeLimit')}
                            disabled
                            usageTimeValuesInMinutes={[preselectedUsageTimeLimit]}
                        </div>
                      </div>
                      <div className="mt-4 flex-1 space-y-2">
                        <p className="text-sm">{t('usage-time-left')}</p>
                        <CountDownTimer
                          leftTimeInSeconds={sharedChatTimeLeft}
                          totalTimeInSeconds={(maxUsageTimeLimit ?? 0) * 60}
                      <div className="mt-4 flex justify-center">
                        <CustomChatExtendShareExpirationDialog
                          trigger={
                            <Button type="button" data-testid="add-additional-time-button">
                              {t('button-additional-time')}
                            </Button>
                          }
                          preselectedUsageTimeLimit={preselectedUsageTimeLimit}
                      <Button
                        type="button"
                        onClick={() => router.push(shareUILink)}
                        aria-label={t('share')}
                        data-testid="open-share-page-button"
                        disabled={shareSessionState === ShareSessionState.EXPIRED_RECENTLY}
                        className="w-full"
                      >
                        <ShareFatIcon className="size-5" /> {t('button-to-share-page')}
                      </Button>
                      <CustomChatStopShareButton
                        onUnshare={onUnshare}
          ) : (
            <div className="flex flex-wrap gap-4 items-end">
              <TokenPointsLimitSelect
                label={t('token-points')}
                ariaLabel={t('token-points')}
                defaultValue={getValuesShare('tokenPointsPercentageLimit')}
                onValueChange={(value) => setShareValue('tokenPointsPercentageLimit', value)}
                disabled={isExtendable || maxAvailablePercentage <= 0}
                maxAvailablePercentage={maxAvailablePercentage}
              />
              <TimeLimitSelect
                label={t('max-usage-time')}
                ariaLabel={t('max-usage-time')}
                defaultValue={getValuesShare('usageTimeLimit')}
                onChange={(value) => setShareValue('usageTimeLimit', value)}
                disabled={isExtendable}
                type="button"
                onClick={handleStartSharing}
                disabled={isShareButtonDisabled}
                data-testid="start-share-button"
              >
                <ShareFatIcon className="size-5" />
                {t('button-start')}
              </Button>
            </div>
          )}
