// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export function CreateNewLearningScenarioButton() {
  const router = useRouter();
  const toast = useToast();
  const t = useTranslations('learning-scenarios');

  const { defaultModel } = useLlmModels();

    if (scenario.success) {
      router.push(`/learning-scenarios/editor/${scenario.value.id}?create=true`);
    } else {
      toast.error(t('toasts.create-toast-error'));
    }
  }

    <Button
      type="button"
      onClick={handleNewLearningScenario}
      data-testid="learning-scenario-create-button"
    >
      <PlusIcon className="size-5" />
      {t('form.button-create')}
    </Button>
  );
}
