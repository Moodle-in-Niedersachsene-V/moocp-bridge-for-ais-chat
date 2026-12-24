// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
    name: {
      required: true,
      maxLength: SMALL_TEXT_INPUT_FIELDS_LIMIT,
      maxLengthErrorMessage: t('name-max-length', {
        maxLength: SMALL_TEXT_INPUT_FIELDS_LIMIT,
      }),
    },
    description: {
      maxLength: TEXT_INPUT_FIELDS_LENGTH_LIMIT,
      maxLengthErrorMessage: t('description-max-length', {
        maxLength: TEXT_INPUT_FIELDS_LENGTH_LIMIT,
      }),
    },
    additionalInstructions: {
      maxLength: TEXT_INPUT_FIELDS_LENGTH_LIMIT_FOR_DETAILED_SETTINGS,
      maxLengthErrorMessage: t('instructions-max-length', {
        maxLength: TEXT_INPUT_FIELDS_LENGTH_LIMIT_FOR_DETAILED_SETTINGS,
      }),
    },
    studentExercise: {
      maxLength: STUDENT_EXERCISE_LENGTH_LIMIT,
      maxLengthErrorMessage: t('student-exercise-max-length', {
        maxLength: STUDENT_EXERCISE_LENGTH_LIMIT,
      }),
    },

function createLearningScenarioFormValuesSchema(t: LearningScenarioTranslator) {
  return z.object({
    name: z.string().trim().min(1, t('name-required')),
    author: z.string(),
    description: z.string(),
    additionalInstructions: z.string(),
    studentExercise: z.string(),
    didacticCommentary: z.string().max(DIDACTIC_COMMENTARY_LENGTH_LIMIT),
    licenseInformation: z.string().max(LICENSE_INFORMATION_LENGTH_LIMIT),
    modelId: z.string(),
    schoolTypes: z.array(schoolTypesSchema),
    gradeRanges: z.array(gradeRangesSchema),
    subjects: z.array(subjectsSchema),
    categories: z.array(categoriesSchema),
    federalStates: z.array(federalStatesSchema),
    languages: z.array(languagesSchema),
    isSchoolShared: z.boolean(),
    isCommunityShared: z.boolean(),
    hasLinkAccess: z.boolean(),
    isWebSearchEnabled: z.boolean(),
    webSearchScope: webSearchScopeSchema,
    webSearchIncludedDomains: z.array(z.string()),
    isSpeechEnabled: z.boolean(),
    voice: z.string(),
    speechOnly: z.boolean(),
  });
}

export type LearningScenarioFormValues = z.infer<
  ReturnType<typeof createLearningScenarioFormValuesSchema>
  useForceReloadOnBrowserBackButton();
  const router = useRouter();
  const toast = useToast();
  const t = useTranslations('learning-scenarios');
  const tCommon = useTranslations('common');
  const tToast = useTranslations('learning-scenarios.toasts');
  const tChat = useTranslations('custom-chat');
  const learningScenarioFormValuesSchema = useMemo(
    () => createLearningScenarioFormValuesSchema(t),
    [t],
          isSchoolShared,
        }),
    },
    onError: () => toast.error(tToast('edit-toast-error')),
    flushAutoSave,
  });


    const isSaved = await flushAutoSave();
    if (!isSaved) {
      toast.error(tToast('edit-toast-error'));
    }
    return isSaved;
  }, [flushAutoSave, isDirty, toast, tToast]);
  const handleDuplicateLearningScenario = async () => {
    const createResult = await createNewLearningScenarioFromTemplateAction({
      templateId: learningScenario.id,
      duplicateLearningScenarioName: t('duplicate-name-format-string', {
        sourceName: name,
      }),
    });
        router.push(`/learning-scenarios/editor/${createResult.value.id}`);
      });
    } else {
      toast.error(tToast('create-toast-error'));
    }
  };

  const handleDeleteLearningScenario = async () => {
    const deleteResult = await deleteLearningScenarioAction({ id: learningScenario.id });
    if (deleteResult.success) {
      toast.success(tToast('delete-toast-success'));
    } else {
      toast.error(tToast('delete-toast-error'));
    }
    guardNavigation(
      () => {
    });

    if (!linkResult.success) {
      toast.error(tToast('file-link-error'));
    }
  };

    });

    if (result.success) {
      toast.success(tToast('image-toast-success'));
    }

    return result;
      )}
      <CustomChatActionDelete
        onClick={handleDeleteLearningScenario}
        modalTitle={t('delete-modal-title')}
        modalDescription={t('delete-modal-description')}
      />
      <CustomChatActionFavorite
        entityRef={{ entityType: 'learningScenario', entityId: learningScenario.id }}
      <CustomChatLayoutContainer>
        <BackButton
          href="/learning-scenarios"
          text={t('back-button')}
          aria-label={t('back-button-aria-label')}
          onClick={() => {
            guardNavigation(() => {
              router.push('/learning-scenarios');
        {showShareInfo && (
          <CustomChatShareInfo
            href="#share-settings"
            info={t('sharing-info')}
            linkText={t('sharing-settings')}
          />
        )}
        {learningScenario.suspended && <CustomChatSuspensionError info={t('suspension-error')} />}
        <CustomChatShareWithLearners
          expiredAt={learningScenario.expiredAt}
          manuallyStoppedAt={learningScenario.manuallyStoppedAt}
        />

        <div className="flex flex-col gap-3">
          <CustomChatHeading2 text={t('configuration-heading')} />

          <CustomChatImageUpload
            avatarPictureUrl={avatarPictureUrl}
                    name="name"
                    control={control}
                    {...createLearningScenarioFieldValidationConfig(t).name}
                    label={t('name-label')}
                    placeholder={t('name-placeholder')}
                    autoFocusWhenEmpty
                    testId="learning-scenario-name-input"
                    onBlur={handleAutoSave}
                  />
                  <FormField
                    name="description"
                    control={control}
                    {...createLearningScenarioFieldValidationConfig(t).description}
                    label={t('description-label')}
                    placeholder={t('description-placeholder')}
                    testId="learning-scenario-description-input"
                    onBlur={handleAutoSave}
                    type="textArea"
                    className="h-27 resize-none"
                    name="additionalInstructions"
                    control={control}
                    {...createLearningScenarioFieldValidationConfig(t).additionalInstructions}
                    label={t('instructions-label')}
                    labelAction={
                      <CustomChatInstructionsExampleDialog
                        descriptionContent={
                      />
                    }
                    placeholder={stripRichTextTags(t.raw('instructions-placeholder'))}
                    testId="learning-scenario-instructions-input"
                    onBlur={handleAutoSave}
                    type="textArea"
                    className="h-125"
                    name="studentExercise"
                    control={control}
                    {...createLearningScenarioFieldValidationConfig(t).studentExercise}
                    label={t('student-exercise-label')}
                    tooltip={t('student-exercise-tooltip')}
                    placeholder={t('student-exercise-placeholder')}
                    testId="learning-scenario-student-exercise-input"
                    onBlur={handleAutoSave}
                    type="textArea"
                    className="h-27"
                  <FormField
                    name="author"
                    control={control}
                    label={tCommon('author-form-label')}
                    placeholder={tCommon('author-form-placeholder')}
                    tooltip={tCommon('author-form-tooltip')}
                    testId="learning-scenario-author-input"
                    onBlur={handleAutoSave}
                  />
                  {official.isGlobal && <OfficialFederalStatesSelect officialSharing={official} />}
            <CustomChatDidacticCommentaryEditView
              control={control}
              onBlur={handleAutoSave}
              tooltip={tChat('didactic-commentary.heading-tooltip-learning-scenario')}
            />
            <CustomChatLicenseInformationEditView control={control} onBlur={handleAutoSave} />
          </form>
