// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
export const SUPPORTED_DOCUMENTS_EXTENSIONS = [
  'csv',
  'docx',
  'htm',
  'html',
  'md',
  'odp',
  'ods',
  'odt',
  'pdf',
  'pptx',
  'tex',
  'txt',
  'xlsx',
] as const;

export const SUPPORTED_IMAGE_EXTENSIONS = ['jpeg', 'jpg', 'png', 'svg', 'webp'] as const;

export const SUPPORTED_FILE_EXTENSIONS = [
  ...SUPPORTED_DOCUMENTS_EXTENSIONS,
  ...SUPPORTED_IMAGE_EXTENSIONS,
] as const;

export type SupportedDocumentExtension = (typeof SUPPORTED_DOCUMENTS_EXTENSIONS)[number];
export type SupportedImageExtension = (typeof SUPPORTED_IMAGE_EXTENSIONS)[number];
export type SupportedFileExtension = (typeof SUPPORTED_FILE_EXTENSIONS)[number];

export function isSupportedDocumentExtension(
  extension: string,
): extension is SupportedDocumentExtension {
  return SUPPORTED_DOCUMENTS_EXTENSIONS.includes(extension as SupportedDocumentExtension);
}

export function isSupportedImageExtension(extension: string): extension is SupportedImageExtension {
  return SUPPORTED_IMAGE_EXTENSIONS.includes(extension as SupportedImageExtension);
}

export function isSupportedFileExtension(extension: string): extension is SupportedFileExtension {
  return SUPPORTED_FILE_EXTENSIONS.includes(extension as SupportedFileExtension);
}
export const MAX_FILE_SIZE = 20_000_000; // 20MB
