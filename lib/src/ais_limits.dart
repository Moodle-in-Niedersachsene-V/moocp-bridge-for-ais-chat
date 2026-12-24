// What AIS.chat accepts, as the plugin assumes it. The early warning compares
// these values with the source of AIS.chat, so this file imports nothing.

/// Durations a share can be started with, in minutes.
const shareStartMinutes = [30, 45, 60, 90, 1440, 4320, 10080, 43200];

/// Durations a running share can be extended by, in minutes.
const shareExtendMinutes = [5, 10, 30, 45, 60, 90, 1440, 4320, 10080, 43200];

/// A share never runs longer than this from now on.
const maxShareMinutes = 130 * 24 * 60;

/// From this much time left on, a share cannot be extended.
const extendableBelowMinutes = 100 * 24 * 60;

/// Token limits of a share, in percent.
const tokenLimitPercentages = [1, 5, 10, 25, 50, 100];
const defaultTokenLimitPercentage = 10;

/// Extensions of material files.
const documentExtensions = [
  'csv', 'docx', 'htm', 'html', 'md', 'odp', 'ods', 'odt', 'pdf', 'pptx', //
  'tex', 'txt', 'xlsx',
];
const imageExtensions = ['jpeg', 'jpg', 'png', 'svg', 'webp'];

/// Types of the picture of a scenario (as in `image/<type>`).
const avatarImageTypes = ['jpeg', 'png', 'webp'];

/// Material per learning scenario, and the longest link.
const maxMaterialFiles = 5;
const maxLinks = 5;
const maxLinkLength = 500;

/// Largest file AIS.chat takes.
const maxFileBytes = 20000000;
