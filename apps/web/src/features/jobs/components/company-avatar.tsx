/** The company logo, or its initial as in the mobile seeker card. */
export function CompanyAvatar({ name, logoUrl }: { name: string; logoUrl: string | null }) {
  return (
    <span className="avatar" aria-hidden="true">
      {/* Logos come from arbitrary hosts, so next/image cannot optimize them. */}
      {/* eslint-disable-next-line @next/next/no-img-element */}
      {logoUrl ? <img src={logoUrl} alt="" /> : name.charAt(0).toUpperCase()}
    </span>
  );
}
