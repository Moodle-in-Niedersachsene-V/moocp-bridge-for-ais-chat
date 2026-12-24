// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  const fileInputRef = useRef<HTMLInputElement>(null);
  const toast = useToast();

  const t = useTranslations('file-interaction');

  async function handleFileChange(event: React.ChangeEvent<HTMLInputElement>) {
    await handleFiles(event.target.files);

    if (totalFileCount > NUMBER_OF_FILES_LIMIT_FOR_SHARED_CHAT) {
      toast.error(
        t('toasts.file-limit-exceeded', {
          max_files: NUMBER_OF_FILES_LIMIT_FOR_SHARED_CHAT,
        }),
      );
      >
        <input
          ref={fileInputRef}
          type="file"
          className="hidden"
          onChange={handleFileChange}
          accept={SUPPORTED_DOCUMENTS_EXTENSIONS.map((e) => `.${e}`).join(', ')}
          multiple
          aria-label={t('upload.upload-input-aria-label')}
        />
        <div className="flex flex-col text-sm gap-4 items-center">
          <span className="text-base">
              }
            </RichText>
          </span>
          <span className="text-gray-600">{t('upload.choice-word')}</span>
          <Button disabled={disabled} onClick={handleButtonClick} type="button">
            <FileUploadIcon className="size-4" />
            {t('upload.upload-file-button')}
          </Button>
        </div>
      </div>
