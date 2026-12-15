# Next.js web image. Build from the repository root:
#   docker build -f infra/docker/web.Dockerfile -t readmely/web:dev .

FROM node:24.23.0-alpine@sha256:c20202e30389495313c0525dea9595a486ff2b09dda6bdf40bf95706e2498a54 AS build
# pnpm is pinned to the version in package.json; the release-age and
# install-script policies in pnpm-workspace.yaml apply here too.
RUN npm install --global --ignore-scripts pnpm@12.10.1
ENV NEXT_TELEMETRY_DISABLED=1
WORKDIR /app
# Dependencies first, so code changes don't invalidate this layer.
# --frozen-lockfile fails if pnpm-lock.yaml is out of date.
COPY apps/web/package.json apps/web/pnpm-lock.yaml apps/web/pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile
COPY apps/web/ ./
RUN pnpm run build

# Runtime: distroless Node. No shell, no npm, no package manager; non-root (65532).
FROM gcr.io/distroless/nodejs24-debian13:nonroot@sha256:5fdb66b60fd1637afb585b529db7d4a3c58df77d6deecae93e6fb918844497fe
WORKDIR /app
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    HOSTNAME=0.0.0.0 \
    PORT=3000
COPY --from=build --chown=root:root /app/.next/standalone ./
COPY --from=build --chown=root:root /app/.next/static ./.next/static
# Files served as they are, such as the logo the emails show.
COPY --from=build --chown=root:root /app/public ./public
USER 65532:65532
EXPOSE 3000
# Distroless has no shell; this is the Node entrypoint with the script as argument.
CMD ["server.js"]
