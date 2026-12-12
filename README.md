# DAW

A browser DAW, built as a DevOps portfolio project. So far it has user accounts.

## Run locally

Needs Docker.

```sh
docker compose up --build
```

Open http://localhost:5173 and create an account. API docs are at http://localhost:8000/docs.

Changes in `backend/app` and `frontend/src` reload as you save. After changing dependencies,
config files or migrations, run the command again. `docker compose down` stops everything;
add `-v` to delete the database too.

## Run on minikube

Needs minikube, kubectl and helm.

```sh
make cluster-up   # creates the "daw" cluster and installs Traefik
make deploy       # dev environment; add ENV=prod for prod
make open         # then browse to http://daw-dev.localhost:8080
make cluster-stop
```

`deploy/helm/` has two charts: `postgres`, and `daw` (backend, frontend, migration job and
ingress). Settings for each environment, including the image tag, are in `deploy/envs/`.

Passwords are generated into the `daw-secrets` Secret on the first deploy and are not in Git.
Postgres only reads its password when the database volume is created, so if you delete the
Secret, delete that volume too.

## Releases

Each merge to `main` reruns CI and then publishes both images, tagged with the commit hash:
`ghcr.io/georgidimow/daw-backend` and `ghcr.io/georgidimow/daw-frontend`.

## Frontend checks

No local Node needed:

```sh
docker compose run --rm --build --no-deps frontend sh -c "npm run lint && npm run format:check && npm test && npm run build"
```

See [backend/README.md](backend/README.md) for the API and its tests.
