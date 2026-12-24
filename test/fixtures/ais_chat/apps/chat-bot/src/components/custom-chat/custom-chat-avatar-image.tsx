// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  pictureUrl: string | undefined;
  isAiSimulated: boolean;
}) {
  const t = useTranslations('custom-chat.image');

  return (
    <AiBadge isAiSimulated={isAiSimulated && Boolean(pictureUrl)} size="lg">
            src={pictureUrl}
            fill
            unoptimized
            alt={t('profile-picture')}
            className="rounded-full"
            priority
          />
