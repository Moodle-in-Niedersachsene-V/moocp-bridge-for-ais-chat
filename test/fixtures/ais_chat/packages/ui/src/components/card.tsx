// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
function CardContent({ className, ...props }: React.ComponentProps<'div'>) {
  return <div data-slot="card-content" className={cn('px-6', className)} {...props} />;
