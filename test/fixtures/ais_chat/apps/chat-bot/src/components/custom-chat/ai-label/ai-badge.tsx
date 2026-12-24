// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
/**
 * Always wraps an avatar; overlays an "AI" badge at its bottom-right corner only if the chat is AI-simulated.
 * Pass `labelId` when an ancestor overrides its content's accessible name (e.g. a link with
 * `aria-label`), so the ancestor can reference the badge text via `aria-describedby`.
 */
export function AiBadge({
  isAiSimulated,
  labelId?: string;
  className?: string;
}) {
  const t = useTranslations('custom-chat.ai-label');

  return (
    <div className={cn('relative inline-flex', className)}>
      {children}
      {isAiSimulated && (
        <span
          data-testid="ai-badge"
          className={cn(
            'absolute flex',
            size === 'sm' ? '-right-1 -bottom-1 size-5' : 'right-1 bottom-1 size-9',
        >
          <AiBadgeIcon aria-hidden="true" className="size-full" />
          <span id={labelId} className="sr-only">
            {t('ai-simulated')}
          </span>
        </span>
      )}
