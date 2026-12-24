// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  entityRef: EntityRef;
  initialData: OfficialSharingEditorData | null;
}) {
  const t = useTranslations('sharing');
  const tFederalStates = useTranslations('federal-states');
  const toast = useToast();
  const [isGlobal, setIsGlobal] = useState(initialData?.isGlobal ?? false);
  const [federalStateIds, setFederalStateIds] = useState(initialData?.federalStateIds ?? []);
        savedFederalStateIds.current = result.value.federalStateIds;
      } else {
        setIsGlobal(!checked);
        toast.error(t('official-error'));
      }
    } catch {
      setIsGlobal(!checked);
      toast.error(t('official-error'));
    } finally {
      setIsPending(false);
    }
        savedFederalStateIds.current = result.value.federalStateIds;
      } else {
        setFederalStateIds(saved);
        toast.error(t('official-error'));
      }
    } catch {
      setFederalStateIds(saved);
      toast.error(t('official-error'));
    } finally {
      setIsPending(false);
    }
  officialSharing: OfficialSharing;
  disabled?: boolean;
}) {
  const t = useTranslations('sharing');

  return (
    <div className="flex items-center gap-2">
      <Checkbox
        id="official-sharing-checkbox"
        aria-label={t('official')}
        data-testid="official-sharing-checkbox"
        checked={officialSharing.isGlobal}
        disabled={disabled || officialSharing.isPending}
        onCheckedChange={(checked) => void officialSharing.handleOfficialChange(checked === true)}
      />
      <FieldLabel htmlFor="official-sharing-checkbox" size="normal" tooltip={t('official-tooltip')}>
        {t('official')}
      </FieldLabel>
    </div>
  );
}: {
  officialSharing: OfficialSharing;
}) {
  const t = useTranslations('sharing');
  const tFilter = useTranslations('filter');

  return (
    <MultipleSelectDropdown
      label={t('official-federal-states-label')}
      tooltip={t('official-federal-states-tooltip')}
      value={officialSharing.federalStateIds}
      onValueChange={officialSharing.setFederalStateIds}
      onOpenChange={(open) => {
        if (!open) void officialSharing.saveFederalStates();
      }}
      optionGroups={officialSharing.optionGroups}
      placeholder={t('official-federal-states-placeholder')}
      selectedCountLabel={(count) => tFilter('selected-count', { count })}
      selectAllLabel={t('official-federal-states-select-all')}
      testId="official-federal-states-select"
      size="sm"
      disabled={officialSharing.isPending}
    />
