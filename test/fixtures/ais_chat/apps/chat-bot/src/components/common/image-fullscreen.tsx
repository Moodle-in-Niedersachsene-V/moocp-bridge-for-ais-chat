// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  className,
  ...image
}: FullscreenImageProps & { children: ReactNode; className?: string }) {
  const t = useTranslations('common');
  const [open, setOpen] = useState(false);

  return (
          'relative block max-w-full cursor-pointer rounded-enterprise-md focus-visible:ring-3 focus-visible:ring-ring',
          className,
        )}
        aria-label={`${t('open-image-fullscreen')} (${image.alt})`}
      >
        {children}
        {image.badgeSwitch && (
          if (event.key === 'Escape' && !event.nativeEvent.isComposing) setOpen(false);
        }}
      >
        <DialogTitle className="sr-only">{t('image-fullscreen')}</DialogTitle>
        <DialogClose asChild>
          <Button
            variant="ghost"
            size="icon-round"
            className="absolute top-1 right-1"
            aria-label={t('close')}
          >
            <XIcon className="size-6" />
          </Button>
function FullscreenImageContent({ src, alt, fileId, badgeSwitch }: FullscreenImageProps) {
  const imageRef = useRef<HTMLImageElement>(null);
  const [loaded, setLoaded] = useState<{ src: string; ratio: number | null }>();
  const t = useTranslations('common');
  const isCurrentSource = loaded?.src === src;
  // Toggling the AI label changes the URL but keeps the dimensions. Hold the layout while it loads.
  const ratio = loaded?.ratio;
  return (
    <>
      {isCurrentSource && ratio === null ? (
        <p role="alert">{t('image-load-error')}</p>
      ) : (
        <Image
          ref={imageRef}
