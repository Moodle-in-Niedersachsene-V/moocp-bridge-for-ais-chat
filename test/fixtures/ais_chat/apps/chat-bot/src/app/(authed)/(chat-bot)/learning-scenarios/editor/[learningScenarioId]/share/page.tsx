// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export async function generateMetadata(): Promise<Metadata> {
  const t = await getTranslations('learning-scenarios.page-titles');
  return {
    title: t('share'),
  };
}
