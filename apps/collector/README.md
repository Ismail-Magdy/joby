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

## Run every day

See `com.joby.collector.plist.example`.

## Check

```bash
npm run typecheck
npm test    # also runs one test against the real API; needs `npm ci` in ../api
```
