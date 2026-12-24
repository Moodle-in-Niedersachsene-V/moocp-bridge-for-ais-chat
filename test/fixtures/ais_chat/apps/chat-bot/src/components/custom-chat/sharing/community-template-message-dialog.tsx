// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  trigger,
  onSendMessage,
}: CommunityTemplateMessageDialogProps) {
  const t = useTranslations('community-sharing');
  const tCommon = useTranslations('common');
  const toast = useToast();
  const [open, setOpen] = useState(false);
  const [message, setMessage] = useState('');
    setIsSending(false);

    if (!result.success) {
      toast.error(t('toasts.send-message-toast-error'));
      return;
    }
    handleOpenChange(false);
      <DialogTrigger asChild>{trigger}</DialogTrigger>
      <DialogContent aria-describedby={undefined}>
        <DialogHeader>
          <DialogTitle>{t('message-dialog.title')}</DialogTitle>
        </DialogHeader>
        <Textarea
          value={message}
          onChange={(event) => setMessage(event.target.value)}
          aria-label={t('message-dialog.message-label')}
          placeholder={t('message-dialog.message-placeholder')}
          required
          aria-required
          disabled={isSending}
          className="min-h-32 max-h-[50vh] overflow-y-auto"
          data-testid="community-template-message-input"
        />
        <DialogFooter>
          <DialogClose asChild>
            <Button
              variant="outline"
              disabled={isSending}
              data-testid="community-template-message-cancel"
            >
              {tCommon('cancel')}
            </Button>
          </DialogClose>
          <Button
            disabled={isSending || isMessageEmpty}
            onClick={() => void handleSend()}
            data-testid="community-template-message-send"
          >
            {t('message-dialog.send')}
          </Button>
        </DialogFooter>
      </DialogContent>
