// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
import { useTranslations } from 'next-intl';

export function CustomChatActionUse({ onClick }: { onClick: () => void }) {
  const t = useTranslations('custom-chat');

  return (
    <Button variant="outline" onClick={onClick}>
      <ChatTextIcon className="size-5" />
      {t('chat')}
    </Button>
  );
}
