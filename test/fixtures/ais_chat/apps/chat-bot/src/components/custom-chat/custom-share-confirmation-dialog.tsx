// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  onOpenChange,
  onAccept,
}: CustomShareConfirmationDialogProps) {
  const t = useTranslations('sharing');
  const [checklistState, setChecklistState] = useState<ChecklistState>(createInitialChecklistState);

  const allChecklistItemsChecked = CHECKLIST_SECTIONS.every((section) =>
        }}
      >
        <AlertDialogHeader>
          <AlertDialogTitle>{t('community-confirmation.title')}</AlertDialogTitle>
        </AlertDialogHeader>

        <div className="space-y-6">
          <AlertDialogDescription>{t('community-confirmation.description')}</AlertDialogDescription>
          {CHECKLIST_SECTIONS.map((section) => (
            <section key={section.titleKey} className="space-y-3">
              <div className="font-semibold">{t(section.titleKey)}</div>
                    <label key={item.key} htmlFor={checkboxId} className="flex items-start gap-3">
                      <Checkbox
                        id={checkboxId}
                        data-testid={checkboxId}
                        className="mt-1"
                        checked={checklistState[item.key]}
                        onCheckedChange={(checked) => updateChecklist(item.key, checked === true)}

        <AlertDialogFooter className="mt-4 sm:pt-0">
          <AlertDialogCancel
            data-testid="community-confirmation-cancel"
            onClick={() => {
              onOpenChange(false);
              resetChecklist();
            }}
          >
            {t('community-confirmation.cancel')}
          </AlertDialogCancel>
          <AlertDialogAction
            data-testid="community-confirmation-accept"
            disabled={!allChecklistItemsChecked}
            onClick={() => {
              onAccept();
              resetChecklist();
            }}
          >
            {t('community-confirmation.accept')}
          </AlertDialogAction>
        </AlertDialogFooter>
      </AlertDialogContent>
