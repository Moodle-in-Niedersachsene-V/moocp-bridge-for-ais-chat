// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.

export function InfoDialog({ trigger, title, description, content, closeLabel }: InfoDialogProps) {
  const [open, setOpen] = React.useState(false);
  const t = useTranslations('common');

  return (
    <Dialog open={open} onOpenChange={setOpen}>
        {content && <div className="overflow-y-auto">{content}</div>}
        <DialogFooter>
          <DialogClose asChild>
            <Button>{closeLabel ?? t('close')}</Button>
          </DialogClose>
        </DialogFooter>
      </DialogContent>
