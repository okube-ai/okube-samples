# okube-samples

Sample code for okube's frameworks, mostly [Laktory](https://github.com/okube-ai/laktory)
(DataOps / lakehouse-as-code on Databricks). Each sample backs a blog post, LinkedIn
post or video: it is written, deployed to a Databricks workspace, demoed, and then
torn down. The code is public, so it must stay readable and self-contained.

## Layout

One folder per sample, numbered in publication order: `NNN-short-slug/`
(e.g. `007-lac-job`, `009-airflow`). The next sample takes the next free number.
`008/` is an unnumbered scratch copy of `008-lac-dlt`, not a published sample.

Typical sample folder:

| Path | Purpose |
|------|---------|
| `stack.yaml` | Laktory stack: resources, provider config, `environments` (dev / prd) |
| `resources/*.yaml` | One file per resource or pipeline, pulled in by `stack.yaml` (`!use` in recent laktory, `${include.…}` in old samples) |
| `notebooks/`, `sql/`, `data/` | Files deployed with the stack (notebooks, SQL transformations, sample data) |
| `scripts/` | Local helpers (debugging a pipeline locally, checks) - not deployed |
| `requirements.txt` | Pinned laktory version the sample was written against (`laktory==X.Y.Z`, with extras when needed) |
| `secrets/<env>.env` | `DATABRICKS_HOST` / `DATABRICKS_TOKEN` per env - git-ignored, never commit or print |
| `read_env.sh` | Exports a `secrets/<env>.env` file into the shell |
| `.gitignore` | Per-sample ignores (secrets, `stack.tf.json`, `*terraform*`, `tmp-*`, `Pulumi.yaml`) |

Samples are frozen at their pinned laktory version: don't upgrade an old sample's
syntax or version unless asked. A new sample pins the latest released laktory.

## Related repos

- `../laktory/` - the Laktory source. Use it to check the current model/YAML syntax
  (`laktory/models/`, `docs/`) for the pinned version. To demo an unreleased feature,
  install it from the sibling checkout (`uv pip install -e ../laktory`) and say so in
  the sample's README; switch back to a pinned release before publishing.
- `../okube-growth/` - marketing strategy and content calendar. A new sample is
  usually a content piece: it is fine to read `.md` files there for context.

## Working on a sample

Run everything from the sample folder, with its secrets loaded:

```sh
cd NNN-slug
set -a && source secrets/dev.env && set +a      # or: source read_env.sh secrets/dev.env
laktory validate --env dev
laktory preview --env dev
laktory deploy --env dev
laktory run --env dev --databricks-job <job-name>  # or --databricks-pipeline; older laktory: --job / --dlt, see `laktory run --help`
laktory destroy --env dev
```

Use the laktory version from the sample's `requirements.txt` (e.g. a per-sample
`uv venv && uv pip install -r requirements.txt`), not whatever is installed globally.

The full scaffold → deploy → teardown flow is in the `sample` skill
(`.claude/skills/sample/SKILL.md`).

## Rules

- **Deploy and destroy touch a real workspace**: confirm with the user before
  `laktory deploy`, `laktory run` and `laktory destroy` (and any `terraform` /
  `pulumi` / `databricks` command that changes state), and say which env.
- **Never read out, print or commit secrets.** `secrets/*.env` may be sourced, not
  displayed. Terraform state (`terraform.tfstate*`) and `stack.tf.json` contain
  secrets too and are git-ignored - keep it that way.
- A `terraform.tfstate` with resources in a sample folder means that sample may still
  be deployed. Don't delete state files: destroy first, then clean up.
- Samples are public teaching material: keep them minimal, commented where the
  Laktory concept is not obvious, no customer names, hosts or internal ids.
- **Git**: never run `git commit`, `git push` or other git write operations unless the
  user asks in the moment - edit files and let the user commit.
