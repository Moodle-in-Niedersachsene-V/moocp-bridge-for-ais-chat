// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  readOnly,
  onDownloadFile,
}: FilesTableProps) {
  const t = useTranslations('file-interaction');
  const toast = useToast();
  if (files.length < 1 && additionalFiles.size < 1) return null;

  async function handleDeleteFile(fileId: string) {
    await onDeleteFile(fileId);
    toast.success(t('toasts.delete-from-form'));
  }

  const mergedFiles = [
              )}
              {status === 'uploading' && <Spinner className="w-9 h-9 p-1.5 shrink-0" />}
              <div className="flex flex-col min-w-0">
                <span className="text-sm font-medium truncate" title={fileName}>
                  {fileStem}
                </span>
              </div>
            <div className="flex items-center gap-2 shrink-0">
              <span className="text-sm whitespace-nowrap">{formatBytes(size)}</span>
              {status === 'uploading' && (
                <span className="text-sm text-muted-foreground">{t('upload.uploading')}</span>
              )}
              {status === 'processed' && onDownloadFile && (
                <DownloadFileButton fileId={id} onDownloadFile={onDownloadFile} />
              )}
              {status === 'processed' && !readOnly && (
                <DestructiveActionButton
                  aria-label={t('delete.button')}
                  modalDescription={t('delete.modal-description')}
                  triggerButtonVariant="ghost"
                  triggerButtonSize="icon-round"
                  triggerButtonClassName="text-primary"
                  modalTitle={t('delete.modal-title')}
                  confirmText={t('delete.confirm')}
                  actionFn={() => handleDeleteFile(id)}
                >
                  <TrashSimpleIcon className="size-6 text-primary" />
                  <span className="sr-only">{t('delete.button')}</span>
                </DestructiveActionButton>
              )}
            </div>
