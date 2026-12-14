---
name: sample
description: This skill should be used when the user wants to create, deploy, run or tear down a sample in okube-samples - "new sample for X", "write a laktory sample showing Y", "deploy sample 009", "tear down the airflow sample", "what samples are still deployed?". Covers scaffolding a numbered sample folder, validating it against its pinned laktory version, deploying to dev, running it, and destroying it afterwards.
---

Lifecycle of a sample: scaffold → validate → deploy → run → teardown.
Run inline: deploy and teardown wait for the user's go-ahead.

## 1 - Scaffold (new sample)

1. Pick the next free number: `ls -d [0-9][0-9][0-9]-*`. Folder: `NNN-<slug>`.
2. Agree with the user, before writing files, on: what Laktory concept the sample
   shows, the resources it deploys, and the backend (terraform unless told otherwise).
   If it backs a content piece, check `../okube-growth/strategy/content_calendar.md`.
3. Copy the structure of the most recent sample (currently `009-airflow/`):
   `stack.yaml`, `resources/`, `requirements.txt`, `read_env.sh`, `.gitignore`,
   `secrets/` (create `dev.env` with empty `DATABRICKS_HOST=` / `DATABRICKS_TOKEN=`
   lines and ask the user to fill them - never write real values).
4. Pin the latest laktory release in `requirements.txt` (check PyPI or
   `../laktory/laktory/_version.py` + `../laktory/CHANGELOG.md` for what is released).
   Write the YAML for that version: check field names in `../laktory/laktory/models/`
   and examples in `../laktory/docs/`, don't rely on older samples' syntax.
5. Keep it minimal and public-safe: fewest resources that show the concept,
   serverless compute where possible, comments on the non-obvious Laktory bits,
   no hosts/ids/customer names. Add a short `README.md` in the folder: what it shows,
   how to run it, laktory version.

## 2 - Validate (no workspace changes)

From the sample folder, in the sample's own environment:

```sh
uv venv && uv pip install -r requirements.txt
set -a && source secrets/dev.env && set +a
uv run laktory validate --env dev
uv run laktory preview --env dev
```

Read the preview: resource names and workspace paths should be what the user expects.

## 3 - Deploy and run (ask first)

Tell the user what will be created and in which env, and wait for a yes. Then:

```sh
uv run laktory deploy --env dev
uv run laktory run --env dev --databricks-job <name>    # or --databricks-pipeline; older laktory: --job, see `laktory run --help`
```

On failure, fix the sample. If it's a Laktory bug, say so: it may belong in
`../laktory` as an issue rather than a workaround in the sample.

## 4 - Teardown (ask first)

The user usually keeps a sample up until the demo/recording is done: ask before
destroying.

```sh
uv run laktory destroy --env dev
```

Then check for leftovers the stack doesn't own (tables written by pipelines, files
uploaded at runtime, `/.laktory/` workspace files) with the `databricks` CLI, and
list them for the user before deleting anything. Once clean, `.terraform/`,
`terraform.tfstate*` and `stack.tf.json` can be removed from the folder.

## What's still deployed?

A sample folder with a non-empty `terraform.tfstate` (or a Pulumi stack) may still
have live resources. To check without reading state contents (they hold secrets):

```sh
for d in */; do [ -f "$d/terraform.tfstate" ] && (cd "$d" && echo "$d: $(terraform state list 2>/dev/null | wc -l) resources"); done
```

Report the list; destroying any of them follows step 4.
