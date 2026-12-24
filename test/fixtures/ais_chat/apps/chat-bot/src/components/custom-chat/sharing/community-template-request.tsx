// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  onResubmit,
  onSendMessage,
}: CommunityTemplateRequestProps) {
  const t = useTranslations('community-sharing');
  const toast = useToast();
  const [isResubmitting, setIsResubmitting] = useState(false);
  const showRequestDetails = requestWithEvents.state === 'rejected';
    setIsResubmitting(false);

    if (!result.success) {
      toast.error(t('toasts.resubmit-toast-error'));
    }
  }

  return requestWithEvents.state === 'approved' ? null : (
    <Collapsible open={isOpen} onOpenChange={setIsOpen}>
      <Card className="mt-3" data-testid="community-template-request">
        <CardRow className="flex flex-col gap-4">
          <CollapsibleTrigger>
            <div className="flex flex-wrap sm:flex-nowrap gap-2 items-center">
              <span className="text-base font-medium">{t('title')}</span>
              <div className="order-2 basis-full sm:contents">
                <Chip
                  data-testid="community-template-request-status"
                  className={
                    requestWithEvents.state === 'rejected'
                      ? 'bg-warning/30 text-warning-foreground'
              </div>
              <span
                className="order-1 sm:order-0 ml-auto"
                data-testid="community-template-request-toggle"
              >
                {isOpen ? <CaretUpIcon /> : <CaretDownIcon />}
              </span>
                  type="button"
                  onClick={handleResubmit}
                  disabled={isResubmitting}
                  data-testid="community-template-request-resubmit"
                >
                  <PaperPlaneRightIcon />
                  {t('actions.resubmit')}
                </Button>
              )}
              <CommunityTemplateMessageDialog
                onSendMessage={onSendMessage}
                trigger={
                  <Button type="button" data-testid="community-template-request-message-editor">
                    <ChatTextIcon />
                    {t('actions.message-editor')}
                  </Button>
                }
              />
