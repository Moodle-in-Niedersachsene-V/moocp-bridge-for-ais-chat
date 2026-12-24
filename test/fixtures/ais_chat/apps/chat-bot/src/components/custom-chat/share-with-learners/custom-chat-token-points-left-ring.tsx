// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  return isSpent ? (
    <span className="flex flex-col items-center font-medium text-dark-red">{spentLabel}</span>
  ) : (
    <div className="flex flex-col items-center gap-1" data-testid="token-points-left-ring">
      <div
        className={cn('relative size-24 shrink-0', className)}
        role="progressbar"
