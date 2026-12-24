// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  expiredAt,
  shareSessionState,
}: CustomChatGraceWindowNoteProps) {
  const t = useTranslations('custom-chat.share-with-learners');

  const [gracePeriodTimeLeftInSeconds, setGracePeriodTimeLeftInSeconds] = useState(() =>
    calculateGracePeriodTimeLeftInSeconds(expiredAt),
  if (shareSessionState !== ShareSessionState.EXPIRED_RECENTLY) return null;

  return (
    <p className="text-sm text-gray-600 text-center" data-testid="grace-window-note">
      {t('session-will-be-closed', {
        time: formatDurationAsClock(gracePeriodTimeLeftInSeconds),
      })}
    </p>
