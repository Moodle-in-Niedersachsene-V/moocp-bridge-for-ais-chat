// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  expiredAt,
  manuallyStoppedAt,
}: CustomChatSharePageContentProps) {
  const t = useTranslations('custom-chat.share-with-learners');
  const formattedInviteCode = `${inviteCode.substring(0, 4)} ${inviteCode.substring(4, 8)}`;
  const shareUILink =
    customChatVariant === 'character'
  const content = showShareWarning ? (
    <div className="flex flex-col items-center gap-6">
      <div className="w-full max-w-2xl">
        <CustomChatShareWarning info={t('share-not-possible')} />
      </div>
      <Button asChild>
        <Link href={shareUILink}>{t('button-to-share-settings')}</Link>
      </Button>
    </div>
  ) : (
        <section className="flex flex-col justify-between gap-4 items-center">
          <div className="flex flex-col items-center gap-4">
            <p className="text-2xl sm:text-3xl">{tGoTo}</p>
            <Link href={baseUrl} target="_blank" rel="noopener noreferrer">
              <p className="text-3xl sm:text-5xl text-primary font-bold">{host}</p>
            </Link>
          </div>
          <div className="flex flex-col items-center gap-4">
            <p className="text-2xl sm:text-3xl">{tEnterCode}</p>
            <div className="flex items-center gap-2">
              <p data-testid="join-code" className="text-3xl sm:text-5xl text-primary font-bold">
                {formattedInviteCode}
              </p>
              <CopyToClipboardButton text={formattedInviteCode} className="size-6 sm:size-7" />
          </div>
          <div className="flex flex-col items-center gap-4 sm:mt-auto">
            <Button asChild>
              <Link href={absoluteShareUrl} target="_blank" rel="noopener noreferrer">
                {tOpenChat}
              </Link>
            </Button>
        <section className="flex flex-col justify-between items-center gap-8">
          <h2 className="text-2xl sm:text-3xl text-center">{tUseQr}</h2>
          <QRCodeSVG
            data-testid="qr-code"
            className="w-full h-full max-w-64 sm:max-w-80 md:max-w-96 max-h-64 sm:max-h-80 md:max-h-96"
            value={absoluteShareUrl}
            aria-hidden="true"
    <div className="w-full px-4 sm:px-8 overflow-auto flex flex-col h-full">
      <CollapseSidebar />
      <CustomChatHeader />
      <Link href={backHref} className="flex gap-2 items-center text-primary w-full">
        <SidebarCloseIcon className="w-4 h-4" />
        <span className="text-base font-normal hover:underline">{tBackButton}</span>
      </Link>
