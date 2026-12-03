# misty-moose — The deploy waits for CI to end, and root_moved reads against the last published commit · 2026-12-02

Two defects of the deploy workflow's neighbors, from the review of pull request 1816 and the
orchestrating session's own reading of `tools/release-tags.py`. Both are fixed in
`.github/workflows/deploy.yml` and `tools/release-tags.py`.

## The wait for CI

**Defect.** `verify` polled the pushed commit's `test` check and failed at 1500 s counted from its own
start. CI's whole run takes 12 to 18.5 minutes, and when it sat queued for runners the cap passed
before it had started: deploy run 46222107843 (2026-11-29) failed that way. The next deploy (run
46223045364) succeeded, so the site was only late.

**Chosen: the wait ends on CI's own completion.** The 1500 s cap is gone. A `test` check that exists
and is not completed is waited for, queued or running alike, and a failing one stops the deploy the
moment it shows. The rest of the loop is the same.

**Why not "bound it by CI's start".** On a push the `test` check does not exist until CI's last job
is ready, since `test` needs every other job, so while CI runs the check list is empty and "CI has
started" cannot be read from it. What exists from the push is the `ci.yml` workflow run (queued, then
in progress, then completed), so while the check is `none` on a branch the loop asks that run:
not completed means wait, completed with no `test` check means fail, and no run at all means fail
after 300 s (a push that started none). The run is read before the check list, so a run that ends
between the two reads is not mistaken for one that never made a check, and a completed run with no
check is refused on its second read, 30 s after the first, in case the check list lags the run's end. On a tag, `none` still fails
at once, as before, and the `ci` read is skipped (a tag can sit on a commit with a pull-request run
only).

**What bounds a wait that never ends.** The job's `timeout-minutes`, raised from 30 to 120: more than
the chain of CI's job timeouts (classify, then the longest of the shards and the 60-minute browser
check, then `test`) and more than a queue for runners normally lasts. A queue longer than that
fails the deploy, which a later push or a re-run repeats. Tried and rejected: a cap counted from the
check's own start (no check exists to start it, above) and no bound at all (a run lost by GitHub
would hold the `pages` concurrency group until the job's own six-hour limit).

`verify` gained `actions: read` to list the `ci` runs of the commit.

## The root's move

**Does the case occur with the present deploy?** Yes. `root_moved=` was read against the built commit's
first parent, which is the previous commit of main and not the last commit a deploy published. A
deploy publishes nothing when its `verify` fails, when a failed build of main on a push that did not
move the root makes `assemble` refuse, and when the next push's run replaces it: the workflow's
concurrency group (`cancel-in-progress: false`) keeps one pending run, so a third push in a row
cancels the second's (deploy run 46817725601 of commit 7c67ad3fc is one that ended `cancelled`). So
when P moves `tools/root-release.txt` and its deploy publishes nothing, the next push C reads P as
its parent, sees the same release, says no move, and a failed build of main at C leaves the old root
live although the file names another, where the contract is that the root is published alone.

**Chosen: the last successful Pages deployment.** `plan` reads the `github-pages` environment's
deployments (`gh api repos/<repo>/deployments?environment=github-pages`, which carry the commit each
was made from), takes the newest whose latest status is `success`, and hands its commit to
`tools/release-tags.py site --since COMMIT`, which compares the release the file names there with
the one it names at the built commit. Without `--since` the tool compares against the first parent
as before; a `--since` that names no commit with the file, or `none` (no success among the last 30
deployments), counts as nothing published and the root as moved, which is the safe side since
publishing the root alone is what a moved root asks for. `plan` gained `deployments: read`.
Tests in `tools/test_release_tags.py`: the first parent says no move while `--since` the published
commit says move, `--since HEAD` says none, and an unknown `--since` says moved.

**Tried and rejected.** A tag or a branch the deploy would move after publishing (a write the
workflow does not otherwise make, and a state to keep in step with Pages), and the runs of
`deploy.yml` (a run can be green and publish nothing new, since `deploy` is skipped or `assemble`
refuses on some pushes, and a run does not name the commit its Pages artifact came from). The
deployments are Pages' own record.

## What shows what

A workflow change cannot be run locally. Both new reads were run against the real repository from
a shell with the workflow's own scripts extracted from the YAML: the `ci` run read answers
`running` for a commit still in CI and `completed` for one that is done, the loop exits 0 on a
commit whose `test` check is green, and the deployments read names the commit of the newest
successful deployment. The pull request's own CI shows the YAML parses, the Python gate and the new
tests; the `verify` and `plan` jobs run only on a push to main, so the next deploy of main shows
that `verify` waits through a queued or running CI and that `plan` prints `last published commit:`
with a hash; a queue for runners past the 120-minute job limit and a root moved by an undeployed push show only
when they happen.
