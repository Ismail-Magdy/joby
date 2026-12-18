/**
 * Turns a Google Drive share link into its direct download address.
 * Only https links to drive.google.com with a file id are accepted: anything
 * else returns null, so a mistyped setting can never send visitors elsewhere.
 */
export function apkDownloadUrl(link: string | null): string | null {
  if (!link) return null;
  let url: URL;
  try {
    url = new URL(link);
  } catch {
    return null;
  }
  if (url.protocol !== "https:" || (url.hostname !== "drive.google.com" && url.hostname !== "docs.google.com")) return null;
  const id = url.pathname.match(/^\/file\/d\/([\w-]{10,})/)?.[1] ?? url.searchParams.get("id");
  if (!id || !/^[\w-]{10,}$/.test(id)) return null;
  return `https://drive.google.com/uc?export=download&id=${id}`;
}
