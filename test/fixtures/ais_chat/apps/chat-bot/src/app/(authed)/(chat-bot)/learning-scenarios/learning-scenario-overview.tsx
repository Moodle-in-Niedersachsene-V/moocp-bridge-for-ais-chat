// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
};

export default function LearningScenarioOverview({ currentUserId }: LearningScenarioOverviewProps) {
  const t = useTranslations('learning-scenarios');

  const infoContent = (
    <div className="whitespace-pre-line">
  return (
    <EntityOverview<WithFavorite<LearningScenarioWithImage>>
      entityType="learningScenario"
      title={t('title')}
      infoTooltip={infoContent}
      searchPlaceholder={t('search-placeholder')}
      createButton={<CreateNewLearningScenarioButton />}
      fetchEntities={getLearningScenariosByFilterAction}
      renderItem={(scenario, onToggleFavorite) => {
            avatarUrl={scenario.maybeSignedPictureUrl}
            isAiSimulated={isAiSimulated(scenario.filterGroup?.categories)}
            isOwned={isOwned}
            href={
              isOwned
                ? `/learning-scenarios/editor/${scenario.id}`
                : `/learning-scenarios/${scenario.id}`
