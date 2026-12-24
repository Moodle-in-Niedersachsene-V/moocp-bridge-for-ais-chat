// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export function CustomChatInstructionsExampleDialog({
  descriptionContent,
}: CustomChatInstructionsExampleDialogProps) {
  const t = useTranslations('custom-chat.instructions-example');

  return (
    <InfoDialog
          variant="link"
          type="button"
          className="text-sm font-medium h-auto p-0 leading-none gap-0 flex items-center"
          aria-label={t('button')}
        >
          {t('button')}
          <CaretRightIcon className="size-3.5 text-primary ml-1" />
        </Button>
      }
      title={t('title')}
      content={descriptionContent}
    />
  );
