# Milano Docs

User documentation for the [Milano](https://milano.uix.store/) WordPress theme by UIX Themes.

Live site (once launched): `https://docs.uix.store/milano/`

This is the contributor README. Writing standards live in [`CLAUDE.md`](./CLAUDE.md) and `.claude/skills/write-docs/`.

## Setup

Requirements: **Node 22 LTS** and **pnpm**.

```bash
nvm use            # picks up Node 22 from .nvmrc
pnpm install
pnpm dev           # http://localhost:4321/milano/
```

## Useful scripts

| Script         | What it does                          |
| -------------- | ------------------------------------- |
| `pnpm dev`     | Start the local dev server            |
| `pnpm build`   | Build the production site to `./dist` |
| `pnpm preview` | Preview the built site                |
| `pnpm check`   | Run Astro type-checking               |

## Writing a page

Every page lives in `src/content/docs/<section>/`. Filename becomes the URL slug.

Required frontmatter:

```yaml
---
title: Change your logo
description: Replace the default Milano logo, set a retina version, and adjust its size.
---
```

`description` is the meta description — keep it specific and under ~160 characters.

Voice and style rules are in [`CLAUDE.md`](./CLAUDE.md) and `.claude/skills/write-docs/SKILL.md`. The short version: concise, friendly, second person, present tense, no patronizing words.

## Quality gates

Pre-commit runs automatically and formats / lints staged files:

- **Prettier** — formats Markdown and config files.
- **Markdownlint** — catches broken Markdown.

To run any of these manually:

```bash
pnpm exec prettier --check .
pnpm exec markdownlint-cli2 "**/*.md"
```

## Deploying

`main` is production. The site is static: you build it locally and copy `./dist/` to the VPS with `rsync` over SSH.

### Deploy with `deploy.sh`

Create a gitignored `.env` in the repo root:

```bash
SSH_TARGET=user@host        # or a Host alias from ~/.ssh/config
SSH_PORT=22
DEPLOY_PATH=/absolute/path/to/milano/   # must end in /milano/
DEPLOY_OWNER=                           # optional, for example www-data:www-data
```

Then run:

```bash
./deploy.sh --dry-run   # show what would change
./deploy.sh             # build + deploy
```

The script warns if you're not on `main` or have uncommitted changes. It also stops if `rsync --delete` would remove more than 500 server files. `deploy.sh` doesn't purge Cloudflare, so purge `/milano/*` yourself if the old pages stay cached.

### Nginx

Inside the existing `docs.uix.store` server block:

```nginx
location /milano/ {
    alias /var/www/docs.uix.store/milano/;
    try_files $uri $uri/ $uri/index.html =404;
    index index.html;
}
```

Adjust the path to match your server. The site uses `trailingSlash: 'always'`, so keep URLs consistent to avoid redirect loops and duplicate URLs.

### GitHub Actions (manual)

`.github/workflows/deploy.yml` does the same job from CI, but only runs from the **Actions** tab (`workflow_dispatch`). The `push` trigger is commented out. To turn it on, add these repo secrets and uncomment the trigger:

- `VPS_SSH_HOST`, `VPS_SSH_USER`, `VPS_SSH_KEY`, `VPS_DEPLOY_PATH`
- `VPS_SSH_PORT` (optional, defaults to 22)
- `CLOUDFLARE_ZONE_ID`, `CLOUDFLARE_API_TOKEN` (scope the token to **Zone → Cache Purge** only)

## Project structure

```text
.
├── astro.config.mjs            # site, base, sidebar
├── src/
│   ├── content.config.ts       # Starlight content collection schema
│   ├── content/docs/           # all docs pages
│   ├── assets/                 # screenshots & images (mirror docs structure)
│   └── styles/custom.css       # brand overrides
├── public/                     # static files served as-is
├── .github/workflows/          # manual deploy workflow
└── deploy.sh                   # build + rsync deploy
```
