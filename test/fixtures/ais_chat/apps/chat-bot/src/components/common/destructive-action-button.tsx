// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  ...buttonProps
}: DestructiveActionButtonProps) {
  const queryClient = useQueryClient();
  const t = useTranslations('common');

  function refetchConversations() {
    void queryClient.invalidateQueries({ queryKey: ['conversations'] });
            onClick?.(event);
          }}
          type="button"
          data-testid="custom-chat-delete-button"
          {...buttonProps}
        >
          {children}
      }
      title={modalTitle}
      description={modalDescription}
      confirmLabel={confirmText ?? t('delete')}
      confirmVariant="destructive"
      cancelLabel={t('cancel')}
      confirmTestId="custom-chat-confirm-button"
      onConfirm={() => {
        actionFn();
        refetchConversations();
