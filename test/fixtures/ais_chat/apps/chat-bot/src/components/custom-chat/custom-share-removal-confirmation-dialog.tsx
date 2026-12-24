// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  onOpenChange,
  onConfirm,
}: CustomShareRemovalConfirmationDialogProps) {
  const t = useTranslations('sharing');

  return (
    <AlertDialog open={open} onOpenChange={onOpenChange}>
      <AlertDialogContent>
        <AlertDialogHeader>
          <AlertDialogTitle>{t('community-removal-confirmation.title')}</AlertDialogTitle>
          <AlertDialogDescription>
            {t('community-removal-confirmation.description')}
          </AlertDialogDescription>
        </AlertDialogHeader>
        <AlertDialogFooter>
          <AlertDialogCancel onClick={() => onOpenChange(false)}>
            {t('community-removal-confirmation.cancel')}
          </AlertDialogCancel>
          <AlertDialogAction
            onClick={() => {
              onOpenChange(false);
            }}
          >
            {t('community-removal-confirmation.accept')}
          </AlertDialogAction>
        </AlertDialogFooter>
      </AlertDialogContent>
