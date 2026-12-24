// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  didacticCommentary: string;
  tooltip: string;
}) {
  const t = useTranslations('custom-chat.didactic-commentary');

  if (didacticCommentary.trim() === '') {
    return null;
  }

  return <CustomChatFieldInfo label={t('heading')} value={didacticCommentary} tooltip={tooltip} />;
}
