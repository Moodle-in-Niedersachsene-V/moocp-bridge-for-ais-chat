// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
type CustomChatFilesAndLinksProps = CustomChatFilesProps & CustomChatLinksProps;

export function CustomChatFilesAndLinks(props: CustomChatFilesAndLinksProps) {
  const t = useTranslations('custom-chat.files-and-links');
  const filesVisible = props.initialFiles.length > 0 || !!props.onFileUploaded;
  const linksVisible = props.initialLinks.length > 0 || !!props.onLinksChange;

      {(filesVisible || linksVisible) && (
        <div className="flex flex-col gap-3 mt-10">
          <CustomChatHeading2
            text={t('heading')}
            tooltip={t('heading-tooltip', {
              supported_formats: SUPPORTED_DOCUMENTS_EXTENSIONS.join(', '),
            })}
          />
          {filesVisible && (
            <Card>
              <CardHeader>
                <CardTitle>{t('files')}</CardTitle>
              </CardHeader>
              <CardContent>
                <CustomChatFiles
          {linksVisible && (
            <Card>
              <CardHeader>
                <CardTitle tooltipAriaLabel={t('links')} tooltipContent={t('links-tooltip')}>
                  {t('links')}
                </CardTitle>
              </CardHeader>
              <CardContent>
                <CustomChatLinks
                  initialLinks={props.initialLinks}
