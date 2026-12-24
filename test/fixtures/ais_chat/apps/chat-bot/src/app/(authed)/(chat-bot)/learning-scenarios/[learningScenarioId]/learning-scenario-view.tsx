// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
}) {
  const router = useRouter();
  const toast = useToast();
  const t = useTranslations('learning-scenarios');
  const tToast = useTranslations('learning-scenarios.toasts');
  const tChat = useTranslations('custom-chat');
  const { models } = useLlmModels();
  const filterValues = extractFilterValues(learningScenario);

  const handleDuplicateLearningScenario = async () => {
    const createResult = await createNewLearningScenarioFromTemplateAction({
      templateId: learningScenario.id,
      duplicateLearningScenarioName: t('duplicate-name-format-string', {
        sourceName: learningScenario.name,
      }),
    });
    if (createResult.success) {
      router.push(`/learning-scenarios/editor/${createResult.value.id}`);
    } else {
      toast.error(tToast('create-toast-error'));
    }
  };

    <CustomChatLayoutContainer>
      <BackButton
        href="/learning-scenarios"
        text={t('back-button')}
        aria-label={t('back-button-aria-label')}
      />
      <CustomChatTitle title={learningScenario.name} />
      <CustomChatActions>
      />

      <div className="flex flex-col gap-3">
        <CustomChatHeading2 text={t('configuration-heading')} />

        <Card>
          <CardContent className="flex justify-center items-center">

        {(learningScenario.isGlobal || learningScenario.author.trim() !== '') && (
          <CustomChatAuthorInfo
            authorLabel={t('author-label')}
            authorText={learningScenario.author !== '' ? learningScenario.author : t('author-text')}
          />
        )}

        <Card>
          <CardContent>
            <FieldGroup>
              <CustomChatFieldInfo label={t('name-label')} value={learningScenario.name} />
              <CustomChatFieldInfo
                label={t('description-label')}
                value={learningScenario.description}
              />
              <CustomChatDidacticCommentaryView
                didacticCommentary={learningScenario.didacticCommentary}
                tooltip={tChat('didactic-commentary.heading-tooltip-learning-scenario')}
              />
              {modelDisplayName && (
                <CustomChatFieldInfo label={t('form.model-label')} value={modelDisplayName} />
              )}
              <CustomChatFieldInfo
                label={t('instructions-label')}
                value={learningScenario.additionalInstructions}
              />
              <CustomChatFieldInfo
                label={t('student-exercise-label')}
                value={learningScenario.studentExercise}
              />
              <FilterDisplaySection values={filterValues} />
