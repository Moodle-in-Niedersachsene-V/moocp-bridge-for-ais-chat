// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
const searchParamsSchema = z.object({ model: z.string().optional() });

export async function generateMetadata(): Promise<Metadata> {
  const t = await getTranslations('learning-scenarios.page-titles');
  return {
    title: t('chat'),
  };
}

export default async function Page(
  props: PageProps<'/learning-scenarios/d/[learningScenarioId]/[conversationId]'>,
) {
  const params = await props.params;
  const searchParams = parseSearchParams(searchParamsSchema, await props.searchParams);
  const { user, federalState } = await requireAuth();
  const userAndContext = {
    ...user,
    federalState,
  };

  const [chat, rawChatMessages, learningScenario] = await Promise.all([
    getConversation({
