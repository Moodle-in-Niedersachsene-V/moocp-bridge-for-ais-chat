// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.

export function CommunityTemplateRequestEvent({ event }: CommunityTemplateRequestEventProps) {
  const { createdAt, createdByRole, eventType, message } = event;
  const t = useTranslations('community-sharing');

  return (
    <div className="flex flex-col gap-2">
