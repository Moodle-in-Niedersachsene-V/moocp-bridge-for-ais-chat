// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
import { useTranslations } from 'next-intl';

export function NewBadge() {
  const t = useTranslations('common');

  return (
    <Chip
      size="xs"
      variant="secondary"
      label={t('new-badge')}
      className="bg-secondary font-semibold uppercase"
    />
  );
