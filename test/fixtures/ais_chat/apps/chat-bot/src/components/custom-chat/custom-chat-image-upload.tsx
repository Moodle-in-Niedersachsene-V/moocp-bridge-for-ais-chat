// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  );

  const toast = useToast();
  const t = useTranslations('custom-chat.image');
  const tCommon = useTranslations('common');
  const tFileInteraction = useTranslations('file-interaction');

  const fileInputRef = React.useRef<HTMLInputElement>(null);

      }
      setShowCropModal(false);
    } else {
      toast.error(tFileInteraction('toasts.upload-error'));
      setShowCropModal(false);
    }
    setFile(null);
                src={displayedAvatarUrl}
                fill
                unoptimized
                alt={tCommon('profile-picture')}
                className="rounded-full"
                priority
              />
        </AiBadge>
        <div className="flex flex-col gap-2">
          <Input
            type="file"
            accept="image/jpeg, image/png, image/webp"
            className="hidden"
            onChange={handleImageUpload}
            ref={fileInputRef}
            aria-label={t('upload-image')}
          />
          <Button type="button" onClick={handleButtonClick}>
            <UploadIcon weight="regular" />
            {t('upload-image')}
          </Button>
        </div>
      </CardContent>
