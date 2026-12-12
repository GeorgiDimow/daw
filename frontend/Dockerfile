# syntax=docker/dockerfile:1
FROM node:26-slim AS deps
WORKDIR /app
RUN chown node:node /app
USER node
COPY --chown=node:node package.json package-lock.json ./
RUN npm ci

# Development server with hot reload, used by docker-compose.yml.
FROM deps AS dev
COPY --chown=node:node . .
EXPOSE 5173
CMD ["npm", "run", "dev", "--", "--host", "0.0.0.0"]

FROM deps AS build
COPY --chown=node:node . .
RUN npm run build

# Production, the default target: static files served by nginx as a non-root user (uid 101).
# The official image, since it is rebuilt sooner after nginx security releases than the
# unprivileged variant. The sed and chown below are what it takes to run it without root.
FROM nginx:1.30-alpine-slim
# The base image can lag behind Alpine's security fixes, so apply them here.
RUN apk upgrade --no-cache \
    && sed -i -e '/^user /d' -e 's#^pid .*#pid /tmp/nginx.pid;#' /etc/nginx/nginx.conf \
    && chown -R 101:101 /var/cache/nginx
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html
USER 101
EXPOSE 8080
