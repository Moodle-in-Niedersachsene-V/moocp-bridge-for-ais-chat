// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  const [inviteCode, setInviteCode] = React.useState('');
  const toast = useToast();
  const router = useRouter();
  const t = useTranslations('custom-chat.shared');

  async function getChatByInviteCode(formattedInviteCode: string) {
    const result = await getChatInfoByInviteCodeAction(formattedInviteCode);
      return;
    }

    toast.error(t('invalid-code-toast'));
  }

  return (
    <form className="flex flex-col gap-4 w-full">
      <h2 id="login-invite-code-label" className="text-3xl mb-2 font-medium text-center w-full">
        {t('join-code')}
      </h2>
      <input
        id="login-invite-code"
        className={cn(inputFieldClassName, 'focus:border-primary placeholder:text-gray-300')}
      />
      <Button type="button" size="xl" onClick={handleInviteCodeSubmit} className="mt-4">
        {t('enter-chat')}
      </Button>
    </form>
  );
