// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  stopWatchClassName,
  onExpire,
}: CountDownTimerProps) {
  const t = useTranslations('sharing');
  const [timeRemaining, setTimeRemaining] = React.useState(Math.max(leftTimeInSeconds, 0));

  // keep the latest onExpire callback without re-triggering the effects below

  return (
    <div
      data-testid="countdown-timer"
      role="timer"
      aria-label={`${t('countdown-timer-label')}: ${formatDuration(timeRemaining)}`}
      className={cn(
        'flex gap-2 items-center min-w-36 px-4 py-2 rounded-xl justify-center',
        className,
      )}
    >
      <StopWatchIcon className={stopWatchClassName} aria-hidden="true" />
      <span aria-hidden="true">{formatDuration(timeRemaining)}</span>
    </div>
  );
}
