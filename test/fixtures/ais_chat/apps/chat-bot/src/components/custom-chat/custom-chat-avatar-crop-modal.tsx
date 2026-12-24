// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  const imageRef = React.useRef<HTMLImageElement | null>(null);
  const cropViewportRef = React.useRef<HTMLDivElement | null>(null);
  const toast = useToast();
  const t = useTranslations('custom-chat.image');
  const tCommon = useTranslations('common');

  function centerAspectCrop(mediaWidth: number, mediaHeight: number, aspect: number): Crop {
    return centerCrop(

  async function handleCropConfirm() {
    if (!completedCrop || !imageRef.current) {
      toast.error(t('toasts.image-toast-error'));
      return;
    }
    setIsUploading(true);
      );
      await onCropComplete(croppedBlob);
    } catch {
      toast.error(t('toasts.image-toast-error'));
    } finally {
      setIsUploading(false);
    }
    <div
      role="dialog"
      aria-modal="true"
      aria-label={t('crop-image')}
      className="fixed inset-0 z-50 flex items-center justify-center overflow-y-auto bg-black/50 p-4"
    >
      <Card className="w-full max-w-xl max-h-[90vh] gap-4 py-4 sm:py-6">
        <CardHeader className="shrink-0 pl-8">
          <CardTitle>{t('crop-image')}</CardTitle>
        </CardHeader>
        <CardContent className="flex min-h-0 flex-1 flex-col">
          <div
              keepSelection
            >
              <Image
                alt={t('crop-image')}
                src={imageSrc}
                width={500}
                height={500}
          </div>
          <div className="mt-4 flex shrink-0 justify-end gap-2">
            <Button onClick={onClose} type="button" variant="outline" disabled={isUploading}>
              {tCommon('cancel')}
            </Button>
            <Button onClick={handleCropConfirm} type="button" disabled={isUploading}>
              {t('upload-image')}
            </Button>
          </div>
        </CardContent>
