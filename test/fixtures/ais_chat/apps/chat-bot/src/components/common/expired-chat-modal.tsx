// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  exercise,
  handleRetry,
}: ExpiredChatModalProps) {
  const t = useTranslations('sharing');
  const tCommon = useTranslations('common');
  const hasUserMessages = conversationMessages.some((message) => message.role === 'user');

  return (
            <StopWatchDoneIcon className="text-dark-red" />
          </AlertDialogTitle>
          <AlertDialogDescription className="text-3xl w-full text-center">
            {t('expired-modal-description')}
          </AlertDialogDescription>
        </AlertDialogHeader>
        <AlertDialogFooter className="items-center sm:justify-center">
            )}
            <Button onClick={handleRetry}>
              <ArrowClockwiseIcon className="size-5" />
              {tCommon('retry-button')}
            </Button>
          </div>
        </AlertDialogFooter>
