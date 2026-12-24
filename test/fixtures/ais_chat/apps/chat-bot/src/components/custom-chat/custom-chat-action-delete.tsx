// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  modalTitle,
  modalDescription,
}: CustomChatActionDeleteProps) {
  const t = useTranslations();

  return (
    <DestructiveActionButton
      modalTitle={modalTitle}
      modalDescription={modalDescription}
      confirmText={t('common.delete')}
      actionFn={onClick}
    >
      <TrashSimpleIcon className="size-5" />
      {t('common.delete')}
    </DestructiveActionButton>
  );
}
