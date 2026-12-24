// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.

export default function DownloadFileButton({ fileId, onDownloadFile }: DownloadFileButtonProps) {
  const [isDownloading, setIsDownloading] = React.useState(false);
  const t = useTranslations('file-interaction');
  const toast = useToast();

  const handleDownload = async () => {
      if (result.success && result.value) {
        openInNewTab(result.value);
      } else {
        toast.error(t('toasts.download-error'));
      }
    } finally {
      setIsDownloading(false);
      variant="ghost"
      size="icon-round"
      className="text-primary"
      aria-label={t('download.aria-label')}
      onClick={handleDownload}
      disabled={isDownloading}
    >
