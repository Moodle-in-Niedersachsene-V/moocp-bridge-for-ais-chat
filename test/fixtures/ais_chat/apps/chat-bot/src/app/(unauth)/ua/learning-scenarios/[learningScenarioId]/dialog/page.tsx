// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export async function generateMetadata(): Promise<Metadata> {
  const t = await getTranslations('learning-scenarios.page-titles');
  return {
    title: t('chat-shared'),
  };
}

const searchParamsSchema = z.object({ inviteCode: z.string() });

export default async function Page(
  props: PageProps<'/ua/learning-scenarios/[learningScenarioId]/dialog'>,
) {
  const { learningScenarioId } = await props.params;
  const searchParams = parseSearchParams(searchParamsSchema, await props.searchParams);

  const learningScenario = await dbGetLearningScenarioByIdAndInviteCode({
    learningScenarioId,
    inviteCode: searchParams.inviteCode,
  });

  if (!learningScenario) {
    notFound();
  }

  const model = await dbGetLlmModelById({ modelId: learningScenario.modelId });

  if (!model) {
    notFound();
  }
