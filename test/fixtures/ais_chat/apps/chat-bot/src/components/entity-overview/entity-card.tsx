// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
    ? calculateShareSessionState(shareInfo)
    : { timeLeftInSeconds: -1, isExtendable: false };

  const t = useTranslations('entity-overview');
  const tCommon = useTranslations('common');

  const descriptionId = useId();
  const aiLabelId = useId();
  return (
    <div
      className="rounded-enterprise-md border flex items-center w-full hover:border-primary bg-card has-[[data-card-link]:focus-visible]:ring-2 has-[[data-card-link]:focus-visible]:ring-ring"
      data-testid="entity-card"
    >
      <Link
        href={href}
        prefetch={false}
        aria-label={name}
        aria-describedby={describedBy}
        data-card-link
        className="flex items-center gap-4 grow min-w-0 p-4 outline-none"
        data-testid="entity-link"
      >
        <figure className="w-15 h-15 bg-primary/7 rounded-full flex justify-center items-center shrink-0">
          {avatarUrl ? (
            <AiBadge isAiSimulated={isAiSimulated} labelId={aiLabelId}>
              <AvatarPicture
                src={avatarUrl}
                alt={tCommon('profile-picture')}
                variant="smallCircle"
              />
            </AiBadge>
            {isOwned && (
              <Chip
                size="xs"
                label={t('badge-mine')}
                className="text-[11px] font-semibold uppercase tracking-wider"
              />
            )}
          <TooltipTrigger asChild disableKeyboardToggle>
            <Button
              asChild
              data-testid="chat-button"
              variant="ghost"
              size="icon-round"
              className="mr-4 ml-0"
            >
              <Link href={chatHref} prefetch={false} aria-label={tCommon('new-chat')}>
                <ChatTextIcon aria-hidden="true" className="size-6 text-primary" />
              </Link>
            </Button>
          </TooltipTrigger>
          <TooltipContent>{t('chat')}</TooltipContent>
        </Tooltip>
      )}
    </div>
