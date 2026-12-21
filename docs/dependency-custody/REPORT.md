# GEN-INF-BK-001 R0.3 — Engineering report

Release gate: **G01 HOLD retained.** No merge, deploy, release, credential or paid-infrastructure action was taken. Baseline `42fba70d9` equals master HEAD at investigation time.

## Root-cause analysis
- **BK-INC-001** — `minio/minio` and `minio/mc` are no longer retrievable from Docker Hub (API: 404 / "object not found"; pulls: `insufficient_scope`). quay.io mirrors require authentication. This breaks the `buildkit`, `test-os` and `validate` workflows (and `frontend` historically) at Dockerfile stage resolution. Upstream repos are archived but the pinned tags remain.
- **BK-INC-002** — `docker/login-action` received empty inputs; `DOCKER_ACCOUNT`/`CLOUD_BUILDER_NAME` variables are not set and the token could not be confirmed.
- **BK-INC-003** — `gotestsum` is pinned (v1.9.0, its own go.mod bounds x/tools) but `gocovmerge@latest` has no go.mod, so Go resolved `golang.org/x/tools@latest` (v0.54.0, needs Go 1.26) while the repo uses Go 1.23.
- Repeated scheduled failures: `buildkit` and `test-os` run on `cron '0 10 * * *'` and have failed every day since at least 2026-12-16 (12 consecutive runs sampled), each consuming runner minutes on a failure that cannot self-heal.

## Changes
| Area | Before | After |
|------|--------|-------|
| minio / mc | Docker Hub images by mutable tag (unavailable) | Built from pinned commits with digest-pinned Go 1.18 builder (Go ≥1.23 cannot link this minio) |
| gocovmerge | `@latest` | pinned pseudo-version + `x/tools v0.29.0` |
| docker-cloud-check | action tags, no config check | action SHAs, `preflight-config.sh` before login |
| Custody | none | `register.json` |

Upstream comparison: moby/buildkit master was not diffed in this session for a minio replacement; this is registered as unresolved rather than claimed.

## Regression evidence (actual)
- `docker buildx build --target gotestsum` (Go 1.23 / alpine3.21): **passed**; `gotestsum` and `gocovmerge` produced.
- Dockerfile targets `minio` and `minio-mc` (`-o type=cacheonly`): **built successfully**; standalone binaries from the same pins: minio `/minio/health/live` = 200, `mc alias set` succeeded.
- `preflight-config.sh`: exit 1 with missing name only; exit 0 when set.
- **Not run:** full S3 integration suite, `buildkit`/`test-os`/`frontend`/`validate` workflows (need CI runners), Docker Cloud workflow (needs owner config).

## Rollback
Revert the branch commit(s) (`git revert <sha>`), or restore the previous `Dockerfile`, `docker-cloud-check.yml`; delete `hack/ci/` and `docs/dependency-custody/`. Note the reverted state fails again for BK-INC-001/003.

## Unresolved requirements
1. Owner to set `DOCKER_ACCOUNT`, `CLOUD_BUILDER_NAME`, `DOCKER_ACCESS_TOKEN` (BK-INC-002).
2. Run full S3 integration tests and `buildkit`/`test-os`/`validate` in CI on this branch; confirm results.
3. `frontend` failure `YAMLException: expected a document, but the input is empty` (run 43385794340, "prepare") not investigated/fixed.
4. Original minio image digests unobtainable; byte equivalence unproven. Consider mirroring to an owned registry (owner decision; cost/licence AGPL review).
5. Other workflows still use mutable action tags and `# syntax=docker/dockerfile-upstream:master`, `FROM` tags without digests; not pinned here.
6. arm64 and full-CI verification of the minio stages not done (only linux/amd64 locally).
7. Sentinel qualification, Genesis, Chief Warden, RiverOS integration: not started; register schema is ready for them.
8. CI expenditure: recommend gating scheduled runs (`if: github.repository == 'moby/buildkit'`) or pausing schedules for this fork until green, adding `concurrency` cancel-in-progress, and a preflight job that fails fast before the matrix. Not applied (changes trigger behaviour; owner decision).
