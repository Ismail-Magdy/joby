"use client";

import { useState, type FormEvent } from "react";

import { Icon } from "@/shared/components/icon";
import type { Locale } from "@/shared/i18n/config";
import type { Dictionary } from "@/shared/i18n/dictionaries/en";

import { kinds, limits, type Kind } from "./model";

type State = "idle" | "sending" | "sent";

/** The complaints and suggestions form. Nothing is stored in the browser. */
export function FeedbackForm({ locale, labels }: { locale: Locale; labels: Dictionary["feedback"] }) {
  const [kind, setKind] = useState<Kind>("suggestion");
  const [message, setMessage] = useState("");
  const [state, setState] = useState<State>("idle");
  const [error, setError] = useState("");

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    const text = message.trim();
    if (text.length < limits.minMessage) {
      setError(labels.tooShort);
      return;
    }
    setError("");
    setState("sending");
    try {
      const response = await fetch("/api/feedback", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          kind,
          message: text,
          name: String(form.get("name") ?? ""),
          contact: String(form.get("contact") ?? ""),
          website: String(form.get("website") ?? ""),
          locale,
        }),
      });
      if (response.status === 204) {
        setState("sent");
        setMessage("");
        return;
      }
      setError(response.status === 429 ? labels.tooMany : response.status === 400 ? labels.tooShort : labels.failed);
    } catch {
      setError(labels.failed);
    }
    setState("idle");
  }

  if (state === "sent") {
    return (
      <section className="status" role="status">
        <span className="status__icon"><Icon name="check" /></span>
        <h2>{labels.thanksTitle}</h2>
        <p>{labels.thanksBody}</p>
        <button className="button" type="button" onClick={() => setState("idle")}>{labels.another}</button>
      </section>
    );
  }

  const sending = state === "sending";
  return (
    <form className="form card" onSubmit={submit} noValidate>
      <fieldset className="form__group" disabled={sending}>
        <legend>{labels.kindLabel}</legend>
        <div className="segmented" role="radiogroup" aria-label={labels.kindLabel}>
          {kinds.map((item) => (
            <label key={item} className="segmented__option">
              <input type="radio" name="kind" value={item} checked={kind === item} onChange={() => setKind(item)} />
              <span>{labels.kinds[item]}</span>
            </label>
          ))}
        </div>
      </fieldset>

      <label className="field">
        {labels.messageLabel}
        <textarea
          className="input input--area"
          name="message"
          value={message}
          onChange={(event) => setMessage(event.target.value)}
          placeholder={labels.messagePlaceholder}
          maxLength={limits.message}
          rows={6}
          required
          disabled={sending}
          aria-invalid={error === labels.tooShort}
          aria-describedby="feedback-count"
        />
        <span id="feedback-count" className="field__hint">{message.length} / {limits.message} {labels.characters}</span>
      </label>

      <div className="form__row">
        <label className="field">
          {labels.nameLabel}
          <input className="input" name="name" maxLength={limits.name} autoComplete="name" disabled={sending} />
        </label>
        <label className="field">
          {labels.contactLabel}
          <input className="input" name="contact" maxLength={limits.contact} autoComplete="email" dir="ltr" disabled={sending} />
        </label>
      </div>

      {/* A trap for bots: people never see or reach this field. */}
      <div className="hp" aria-hidden="true">
        <label>Website<input name="website" tabIndex={-1} autoComplete="off" /></label>
      </div>

      <p className="form__privacy"><Icon name="info" />{labels.privacy}</p>
      {error && <p className="form__error" role="alert"><Icon name="error" />{error}</p>}

      <button className="button" type="submit" disabled={sending}>
        <Icon name="send" />
        {sending ? labels.sending : labels.submit}
      </button>
    </form>
  );
}
