// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  officialSharing,
  children,
}: CustomShareSectionProps<T>) {
  const t = useTranslations('sharing');
  const toast = useToast();
  const [isClientMounted, setIsClientMounted] = useState(false);
  const [isCommunityConfirmOpen, setIsCommunityConfirmOpen] = useState(false);
    const url = new URL(linkToShare, window.location.origin);
    try {
      await navigator.clipboard.writeText(url.href);
      toast.success(t('link-copied'));
    } catch {
      toast.error(t('link-copied-error'));
    }
  }

  return (
    <div className="flex flex-col gap-3 mt-10" id="share-settings" aria-busy={isBusy}>
      <CustomChatHeading2 text={t('label')} />
      <Card>
        <CardRow className="justify-center sm:justify-start">
          {federalState?.featureToggles?.isShareTemplateWithSchoolEnabled && schoolSharingName && (
            <CheckboxWithInfo
              name={schoolSharingName}
              control={control}
              label={t('school')}
              tooltip={t('school-tooltip')}
              testId="school-sharing-checkbox"
              disabled={suspended || isBusy || isCommunityShared}
              onCheckedChange={(checked) => {
                onShareChange?.({ name: schoolSharingName, checked });
              <div className="flex items-center gap-2">
                <Checkbox
                  id={communityField.name + '-checkbox'}
                  aria-label={t('community')}
                  data-testid="community-sharing-checkbox"
                  checked={communityField.value}
                  disabled={suspended || isBusy}
                  onCheckedChange={(checked) => {
                <FieldLabel
                  htmlFor={communityField.name + '-checkbox'}
                  size="normal"
                  tooltip={t('community-tooltip')}
                >
                  {t('community')}
                </FieldLabel>
              </div>
            </div>
          <CheckboxWithInfo
            name={linkSharingName}
            control={control}
            label={t('link')}
            tooltip={t('link-tooltip')}
            disabled={suspended || isBusy || isCommunityShared}
            onCheckedChange={(checked) => {
              onShareChange?.({ name: linkSharingName, checked });
            className="shrink-0"
            disabled={(!isLinkSharingEnabled && !isCommunityShared) || suspended || isBusy}
            onClick={handleCopyLink}
            aria-label={t('copy-link')}
            type="button"
          >
            <LinkIcon className="size-4" />
            {t('copy-link')}
          </Button>
        </CardRow>
        {children && (
