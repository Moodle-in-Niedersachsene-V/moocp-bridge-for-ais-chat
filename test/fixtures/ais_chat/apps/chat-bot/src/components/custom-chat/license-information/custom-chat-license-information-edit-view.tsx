// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export function CustomChatLicenseInformationEditView<
  TFieldValues extends FieldValues = FieldValues,
>({ control, onBlur }: CustomChatLicenseInformationEditViewProps<TFieldValues>) {
  const t = useTranslations('custom-chat.license-information');

  return (
    <CustomChatCollapsibleTextareaField
      control={control}
      name={'licenseInformation' as FieldPath<TFieldValues & LicenseInformationFields>}
      label={t('heading')}
      tooltip={t('heading-tooltip')}
      toggleAriaLabel={t('toggle-aria-label')}
      maxLength={LICENSE_INFORMATION_LENGTH_LIMIT}
      maxLengthErrorMessage={t('max-length', {
        maxLength: LICENSE_INFORMATION_LENGTH_LIMIT,
      })}
      toggleTestId="license-information-toggle"
      inputTestId="license-information-input"
      onBlur={onBlur}
    >
      <Link
        href={COPYRIGHT_OVERVIEW_URL}
        prefetch={false}
        target="_blank"
        rel="noopener noreferrer"
        className="inline-flex w-fit items-center gap-1 text-sm font-medium text-primary hover:underline"
      >
        {t('copyright-link')}
        <CaretRightIcon aria-hidden="true" />
      </Link>
    </CustomChatCollapsibleTextareaField>
