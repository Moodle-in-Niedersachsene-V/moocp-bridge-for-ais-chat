// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  disabled = false,
  className,
}: FavoriteButtonProps) {
  const t = useTranslations('common');
  const [isPending, setIsPending] = useState(false);

  async function handleClick() {
          variant="ghost"
          size="icon-round"
          className={cn(className)}
          // Constant name: with aria-pressed the state is announced separately.
          aria-label={t('favorite-add')}
          aria-pressed={isFavorite}
          disabled={isPending || disabled}
          onClick={handleClick}
          data-testid="favorite-button"
        >
          <HeartStraightIcon
            aria-hidden="true"
