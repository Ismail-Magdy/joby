function parse(value: string): URL | null {
  try {
    const url = new URL(value);
    // `https://trusted.example@evil.example` reads as one host and opens another.
    return url.username || url.password ? null : url;
  } catch {
    return null;
  }
}

/** Where "Apply now" may send a visitor: a web page or an email address. */
export function safeApplyUrl(value: string | null | undefined): string | null {
  const url = value ? parse(value.trim()) : null;
  return url && (url.protocol === "https:" || url.protocol === "mailto:") ? url.href : null;
}

export function safeImageUrl(value: string | null | undefined): string | null {
  const url = value ? parse(value.trim()) : null;
  return url?.protocol === "https:" ? url.href : null;
}
