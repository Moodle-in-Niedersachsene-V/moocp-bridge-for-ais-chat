// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
}: ConfirmationDialogProps) {
  const [open, setOpen] = React.useState(false);
  const [isConfirming, setIsConfirming] = React.useState(false);
  const t = useTranslations('common');

  const handleOpenChange = React.useCallback((nextOpen: boolean) => {
    if (nextOpen) {
        {content && <div className="overflow-y-auto">{content}</div>}
        <AlertDialogFooter>
          <AlertDialogCancel
            data-testid={cancelTestId}
            disabled={isConfirming}
            onClick={handleCancel}
          >
            {cancelLabel ?? t('cancel')}
          </AlertDialogCancel>
          <AlertDialogAction
            variant={confirmVariant}
            data-testid={confirmTestId}
            disabled={isConfirming}
            onClick={() => {
              void handleConfirm();
