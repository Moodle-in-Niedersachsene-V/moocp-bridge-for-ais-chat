// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  control: Control<TFieldValues & WebSearchFields>;
  onChange?: () => void;
}) {
  const t = useTranslations('custom-chat.web-search');
  const toast = useToast();
  const [currentWebsite, setCurrentWebsite] = useState('');
  const { data: availablePresets, isError } = useUrlPresets();

  useEffect(() => {
    if (isError) {
      toast.error(t('websites-presets-load-error'));
    }
  }, [isError, toast, t]);

    const trimmed = currentWebsite.trim();

    if (trimmed === '') {
      toast.error(t('websites-empty-error'));
      return;
    }

    const normalizedDomain = utils.url.normalizeDomain(trimmed);
    if (normalizedDomain === null) {
      toast.error(t('websites-invalid-error'));
      return;
    }

    if (websites.includes(normalizedDomain)) {
      toast.error(t('websites-duplicate-error'));
      setCurrentWebsite('');
      return;
    }
