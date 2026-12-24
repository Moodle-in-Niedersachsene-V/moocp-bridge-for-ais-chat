// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
}: {
  licenseInformation: string;
}) {
  const t = useTranslations('custom-chat.license-information');

  if (licenseInformation.trim() === '') {
    return null;
  }

  return <CustomChatFieldInfo label={t('heading')} value={licenseInformation} />;
}
