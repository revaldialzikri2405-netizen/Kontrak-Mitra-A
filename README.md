# Kontrak Mitra J&T Cargo

Static GitHub Pages app for the shared Kontrak Mitra J&T Cargo workspace.

## Supabase setup

1. Review and run `supabase/migrations/202612040001_initial_contract_workspace.sql` in the intended Supabase project. It creates the three tables used by the existing app, seeds the singleton settings row, makes the template bucket private, and applies authenticated-team RLS. It does not modify any DOCX file.
2. In GitHub, create an Actions environment named `github-pages` and add environment secrets `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`. Use the confirmed HTTPS project root URL and an `sb_publishable_` key. Never add a secret/service-role key.
3. Set the repository's Pages build source to **GitHub Actions**. The current branch-based Pages source skips `scripts/build-pages.mjs` and leaves the Supabase configuration empty.
4. After the migration and secrets are ready, merge the configuration change. The workflow builds and deploys on pushes to `main`; it can also be run manually from Actions.

The current app has password-based Supabase Auth. Every authenticated team account shares read/write access to contract settings, templates, and contract history, matching the existing UI. The RLS policies deny anonymous access. User and role administration is managed through Supabase Auth; the app does not currently expose separate admin/member roles.

The contract form and DOCX generation remain in `index.html`. The build injects only the public Supabase URL and publishable key into the generated Pages artifact; neither credential is checked into source files.

