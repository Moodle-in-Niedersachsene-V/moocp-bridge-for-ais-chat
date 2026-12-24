// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  defaultIcons = true,
}: CopyToClipboardButtonProps) {
  const toast = useToast();
  const t = useTranslations('common');
  const [isCopied, setIsCopied] = React.useState(false);

  React.useEffect(() => {
        await clipboard.writeText(text);
      }
      setIsCopied(true);
      toast.success(t('copy-clipboard-success'));
    } catch {
      setIsCopied(false);
      toast.error(t('copy-clipboard-error'));
    }
  };

      type="button"
      variant={variant}
      size={size}
      aria-label={ariaLabel ?? t('copy-clipboard')}
      title={title}
      data-testid="copy-to-clipboard"
      onClick={handleCopy}
      className="text-primary"
    >
