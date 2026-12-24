// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export const overviewFilterSchema = z.enum([
  'mine',
  'official',
  'school',
  'community',
  'all',
  'favorites',
]);
export type OverviewFilter = z.infer<typeof overviewFilterSchema>;
