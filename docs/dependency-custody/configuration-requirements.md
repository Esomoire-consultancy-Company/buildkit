# Configuration requirements (BK-INC-002)

`.github/workflows/docker-cloud-check.yml` requires, in this repository (owner action; not created or rotated by this change):

| Name | Kind | Purpose |
|------|------|---------|
| `DOCKER_ACCOUNT` | Actions variable | Docker Hub user/org; also the cloud builder namespace |
| `DOCKER_ACCESS_TOKEN` | Actions secret | Docker Hub access token with access to the cloud builder |
| `CLOUD_BUILDER_NAME` | Actions variable | Docker Build Cloud builder name (endpoint `<account>/<name>`) |

At the time of investigation `gh variable list` returned no variables, so `DOCKER_ACCOUNT` and `CLOUD_BUILDER_NAME` appear unset; secrets could not be listed (HTTP 403 for the investigating token). The workflow now runs `hack/ci/preflight-config.sh` before login and fails with a named, value-free error if any are empty. A Docker Build Cloud subscription/builder is a paid resource and was not provisioned.
