import type { Metadata } from "next";

import { FeedbackForm } from "@/features/feedback/feedback-form";
import { getDictionary, resolveLocale } from "@/shared/i18n/get-dictionary";

type Props = { params: Promise<{ locale: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { feedback } = getDictionary(await resolveLocale(params));
  return { title: feedback.title, description: feedback.subtitle };
}

export default async function FeedbackPage({ params }: Props) {
  const locale = await resolveLocale(params);
  const { feedback } = getDictionary(locale);

  return (
    <section className="page-narrow">
      <h1>{feedback.title}</h1>
      <p className="page-lead">{feedback.subtitle}</p>
      <FeedbackForm locale={locale} labels={feedback} />
    </section>
  );
}
