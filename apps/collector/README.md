# JOBY Collector

Reads job openings from sources you configured and sends them to the review
queue. **It cannot publish.** An administrator reads, edits and approves every
suggestion. It runs on your own computer, costs nothing and uses no paid API.

The website and dashboard keep working when this computer is off. The next run
continues: known openings are skipped and waiting translations are finished.

## Set up

```bash
npm ci
cp .env.example .env    # set API_URL and INGEST_SECRET
npm run collect
```

`INGEST_SECRET` must equal the API's secret of the same name. Never commit `.env`.

## Sources

Add them in the dashboard under **Job sources**. Only https addresses are read,
redirects are not followed, and nothing is scraped from web pages.

| Kind | Address |
|---|---|
| greenhouse | `https://boards-api.greenhouse.io/v1/boards/<company>/jobs` |
| lever | `https://api.lever.co/v0/postings/<company>` |
| ashby | `https://api.ashbyhq.com/posting-api/job-board/<company>` |
| rss | Any RSS 2.0 or Atom feed |

Before adding a source, read its terms and record in the dashboard why reuse is
permitted. A public address is not permission by itself.

## Translation with Ollama (optional)

1. Install Ollama from ollama.com (free).
2. Pull a model that handles Arabic and fits your memory, for example
   `ollama pull qwen2.5:7b` (needs about 8 GB of free memory) or
   `ollama pull qwen2.5:3b` for smaller machines.
3. Set `OLLAMA_MODEL` in `.env` to the model name.

Translation quality varies with the model. Read the Arabic text before
publishing. Without a model, suggestions arrive marked as needing translation.

Classification (category, level, type, work mode) uses keyword rules, not the
model, so it behaves the same on every machine. Correct it during review.

## Import a PDF of jobs with Gemini (optional)

For a PDF of job advertisements in any layout, Arabic or English:

```bash
npm run import-pdf -- ~/Downloads/jobs-today.pdf
```

Gemini reads the PDF and returns each job in Arabic and English. They arrive in
the review queue like any other suggestion: **nothing is published**. Open
Review in the dashboard, check each one and approve it as a draft.

Set up once, in `.env`:

1. In Google AI Studio create a **new** API key on a free project. Never reuse
   a key that was ever committed or pasted anywhere.
2. `GEMINI_API_KEY=` the new key. `GEMINI_MODEL=` a current model name that
   Google AI Studio lists for free use (the default may be out of date).

Things to know:

- **The PDF is sent to Google.** Only import PDFs you may share and publish.
- **Free limits change.** The script stops with a message when the quota ends
  (exit code 3). It never enables billing; keep billing off in Google Cloud.
- Up to 12 MB and 100 jobs per run. Importing the same PDF twice adds nothing,
  and a job already known from another PDF or feed is skipped.
- The source link of these suggestions is not a real page; the source name is
  `PDF: <file name>`.
- AI makes mistakes: read the Arabic and the details before approving.

## Run every day

See `com.joby.collector.plist.example`.

## Check

```bash
npm run typecheck
npm test    # also runs one test against the real API; needs `npm ci` in ../api
```

## Importing from the dashboard

The same import is available in the admin dashboard: **Review → Import jobs
from a file**. The file, a PDF (up to 3 MB) or a text file `.txt`/`.md` (up to 200 KB), with at most 25 jobs, is read by the API using
the `GEMINI_API_KEY` Worker secret; the jobs arrive in the review queue in the
order of the PDF and nothing is published. This script remains useful for
large files and for checking a PDF with `--describe`.
