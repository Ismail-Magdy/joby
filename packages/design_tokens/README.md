# Design tokens

`tokens.json` records the mobile app's visual values. After editing it:

```bash
node packages/design_tokens/generate.mjs
node packages/design_tokens/generate.mjs --check   # CI / verify.sh
```

Commit the generated files. The mobile app does not import them yet.
