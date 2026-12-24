// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  const [additionalFiles, setAdditionalFiles] = React.useState(new Map<string, LocalFileState>());
  const [currentFiles, setCurrentFiles] = React.useState<FileModel[]>(initialFiles);
  const toast = useToast();
  const t = useTranslations('custom-chat.files-and-links');

  const handleDeleteFile = async (localFileId: string) => {
    if (!onDeleteFile) return;
      );
      setCurrentFiles((prev) => prev.filter((f) => f.id !== fileId));
    } else {
      toast.error(t('file-delete-error'));
    }
  };
