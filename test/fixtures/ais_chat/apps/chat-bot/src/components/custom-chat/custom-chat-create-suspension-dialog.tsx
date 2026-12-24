// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
const suspensionFormValuesSchema = z.object({
  reason: z.string().min(1),
  description: z.string().max(500),
});

type CustomChatCreateSuspensionDialogProps = {
  trigger: React.ReactElement;
  entityRef: EntityRef;
};

export function CustomChatCreateSuspensionDialog({
  trigger,
  entityRef,
}: CustomChatCreateSuspensionDialogProps) {
  const [open, setOpen] = React.useState(false);
  const toast = useToast();
  const tMessages = useMessages();
  const { entityType } = entityRef;
  const tEntityMessages = tMessages.suspension[entityType];
  const tReasons = tMessages.suspension['create-dialog-reasons'];

  const reasons = [
