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

## Releases

Each merge to `main` reruns CI and then publishes both images, tagged with the commit hash:
`ghcr.io/georgidimow/daw-backend` and `ghcr.io/georgidimow/daw-frontend`.

## Frontend checks

No local Node needed:

```sh
docker compose run --rm --build --no-deps frontend sh -c "npm run lint && npm run format:check && npm test && npm run build"
```

See [backend/README.md](backend/README.md) for the API and its tests.
