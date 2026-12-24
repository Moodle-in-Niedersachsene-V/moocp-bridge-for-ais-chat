// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
import Spinner from '@/components/icons/spinner';

export function SpeechVoicePreviewButton({ voice }: { voice: string }) {
  const t = useTranslations('custom-chat.speech');
  const tCommon = useTranslations('common');
  const toast = useToast();
  const [isLoading, setIsLoading] = React.useState(false);
  const [isPlaying, setIsPlaying] = React.useState(false);
      const audio = new Audio(url);
      audio.onended = () => setIsPlaying(false);
      audio.onerror = () => {
        toast.error(tCommon('read-aloud-error'));
        setIsPlaying(false);
      };
      audioRef.current = audio;
      await audio.play();
      setIsPlaying(true);
    } catch {
      toast.error(tCommon('read-aloud-error'));
    } finally {
      setIsLoading(false);
    }
  }

  const label = t('voice-preview-label');

  return (
    <Button
