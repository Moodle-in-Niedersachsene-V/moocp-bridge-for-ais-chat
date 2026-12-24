// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  onValueChange,
  disabled,
}: CustomChatModelSelectProps) {
  const t = useTranslations('custom-chat.model');

  if (!selectedModelId) {
    return <p>{t('no-models')}</p>;
  }

  return (
    <div className="flex flex-col gap-2">
      <div className="text-sm font-medium">{t('label')}</div>
      <div>
        <Select defaultValue={selectedModelId} onValueChange={onValueChange} disabled={disabled}>
          <SelectTrigger aria-label={t('label')} data-testid="model-select">
            <SelectValue />
          </SelectTrigger>
          <SelectContent align="start">
            {getTextModels(models).map((model) => (
              <SelectItem key={model.id} value={model.id}>
