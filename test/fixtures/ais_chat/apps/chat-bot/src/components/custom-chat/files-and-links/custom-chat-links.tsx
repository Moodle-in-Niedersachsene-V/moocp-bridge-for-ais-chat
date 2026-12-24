// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  const [currentLink, setCurrentLink] = React.useState('');
  const [processingLinks, setProcessingLinks] = React.useState<Set<string>>(new Set());
  const toast = useToast();
  const t = useTranslations('custom-chat.links');
  const isReadonly = onLinksChange === undefined;

  async function handleAddLink() {
    const normalizedLink = currentLink.trim();

    if (normalizedLink === '') {
      toast.error(t('empty-error'));
      return;
    }

    const linkExists = links.find((item) => item.link === normalizedLink);
    if (linkExists !== undefined) {
      toast.error(t('duplicate-error'));
      setCurrentLink('');
      return;
    }

    const parsedUrls = utils.url.parseHyperlinks(normalizedLink);
    if (!parsedUrls || parsedUrls[0] !== normalizedLink) {
      toast.error(t('invalid-error'));
      return;
    }

    const ingestResult = await ingestWebContentAction({ url: normalizedLink });
    if (!ingestResult.success || ingestResult.value.errorUrls.length > 0) {
      setLinks((current) => current.filter((item) => item.link !== normalizedLink));
      toast.error(t('loading-error'));
    } else {
      const saveResult = await onLinksChange(updatedLinks.map((l) => l.link));
      if (!saveResult.success) {
        setLinks((current) => current.filter((item) => item.link !== normalizedLink));
        toast.error(t('saving-error'));
      }
    }

    const result = await onLinksChange(updatedLinks.map((l) => l.link));
    if (!result.success) {
      setLinks((current) => [...current.slice(0, index), linkToDelete, ...current.slice(index)]);
      toast.error(t('delete-error'));
    }
  }

          <Input
            wrapperClassName="flex-1"
            type="url"
            placeholder={t('placeholder')}
            maxLength={TEXT_INPUT_FIELDS_LENGTH_LIMIT}
            showCharacterCount={false}
            value={currentLink}
            disabled={maxLinksReached}
            aria-label={t('aria-input')}
            onChange={(e) => setCurrentLink(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === 'Enter') {
            className="self-center"
            disabled={maxLinksReached}
            onClick={handleAddLink}
            aria-label={t('aria-add-link')}
          >
            <PlusIcon className="size-4" />
            {t('add-link')}
          </Button>
        </div>
      )}
            return (
              <Chip
                key={`${displayTitle}_${index}`}
                href={link.link}
                label={displayTitle}
                ariaDeleteLabel={t('aria-delete', { link: displayTitle })}
                onDelete={() => handleDeleteLink(index)}
                isProcessing={isProcessing}
                tooltip={link.link}
