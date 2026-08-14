# Kernel tuning — a field guide to GPU limiters

A single-page reference on GPU kernel performance: SIMD/wave structure, VGPR and
SGPR budgets, LDS, occupancy and its four competing limits, the common hazards
(divergence, bank conflicts, uncoalesced access, spilling), and where each
technique pays off on the roofline. Includes an interactive occupancy
calculator.

Everything is one self-contained `index.html` — no build step, no dependencies,
no JavaScript beyond what runs in the page.

## Deploy

```bash
# 1. self-host the fonts (one time)
./fetch-fonts.sh

# 2. push
git init
git add .
git commit -m "kernel tuning field guide"
git branch -M main
gh repo create kernel-guide --public --source=. --push

# 3. tell Pages to build from Actions
gh api -X POST repos/:owner/kernel-guide/pages -f build_type=workflow
```

The workflow in `.github/workflows/pages.yml` runs on every push to `main` and
publishes the repo root. First deploy takes a minute or two; after that
`gh run watch` will follow it.

If Pages is already enabled on the repo from an earlier attempt, switch the
source instead of creating it:

```bash
gh api -X PUT repos/:owner/kernel-guide/pages -f build_type=workflow
```

Result: `https://<user>.github.io/kernel-guide/`

## Custom domain

Add a `CNAME` file containing the hostname and nothing else:

```bash
echo kernels.syndatis.pl > CNAME
git add CNAME && git commit -m "custom domain" && git push
```

Then point DNS at Pages — for a subdomain, a `CNAME` record to
`<user>.github.io.`; for an apex domain, the four A records GitHub publishes
for Pages. Certificate provisioning takes a few minutes after DNS propagates;
enforce HTTPS once it's issued:

```bash
gh api -X PUT repos/:owner/kernel-guide/pages -F https_enforced=true
```

## Fonts

`fetch-fonts.sh` downloads Archivo and IBM Plex Sans/Mono as woff2 and rewrites
`fonts/fonts.css` to reference local copies. This is deliberate: hotlinking
`fonts.googleapis.com` sends every visitor's IP to Google, which German courts
have found to be a GDPR violation for embedded fonts. Self-hosting also removes
a render-blocking round trip.

Commit `fonts/` after running the script. If you skip it the page still works
and falls back to system faces.

## Editing

Colour and type tokens are CSS custom properties in the `:root` block at the top
of `index.html`. The occupancy calculator's hardware constants are near the
bottom of the script block:

```js
var VGPR_BUDGET   = 1536;  // per SIMD32, wave32
var WAVE_SLOTS    = 16;    // per SIMD
var LDS_PER_WGP   = 128;   // KB
var WG_SLOTS_WGP  = 16;
```

These are gfx11-shaped defaults. Check `rocminfo` and the ISA guide for your
target before treating them as authoritative — the register file in particular
varies by die within a generation.
