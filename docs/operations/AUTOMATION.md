# Automation and local AI

```mermaid
flowchart LR
  S[Sources added<br/>in the dashboard] --> C[Collector on your Mac]
  C --> K[Classify by rules] --> Q[Candidate queue]
  Q --> O[Ollama translates] --> Q
  Q --> R[Administrator reviews] --> P[Published]
```

- Set up and source types: `apps/collector/README.md`.
- Only feeds published for reuse (Greenhouse, Lever, Ashby boards, RSS/Atom).
  **Record why each source permits it.** No page scraping.
- We know of no official free feed of general Egyptian job boards. Manual entry
  remains the main path until companies you follow offer feeds.
- Duplicates are skipped by source link, and by title, company and location.
  A deleted suggestion does not come back.
- Nothing is published without a person.
- Feeds rarely give a closing date: set one during review.
- When the Mac is off or Ollama is not running, nothing is lost: the next run
  collects and translates what is waiting.

## Models

| Memory | Example | Note |
|---|---|---|
| 8 GB | `qwen2.5:3b` | Arabic is rough; read carefully |
| 16 GB or more | `qwen2.5:7b` or `gemma3:4b` | Better |

Check each model's licence. Model names change: see ollama.com/library.
