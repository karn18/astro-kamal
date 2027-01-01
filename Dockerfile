FROM node:26-alpine AS base
RUN apk add --no-cache curl \
  && npm install --global pnpm@12.31.0
WORKDIR /app

# Copy only the package files, so that the `-deps` stages don't depend on the source code.
# Docker then skips them when only the source code changes.
COPY package.json pnpm-lock.yaml .npmrc pnpm-workspace.yaml ./

FROM base AS prod-deps
RUN pnpm install --frozen-lockfile --prod

FROM base AS build-deps
RUN pnpm install --frozen-lockfile

FROM build-deps AS build
COPY . .
RUN pnpm run build

FROM base AS runtime
COPY --from=prod-deps /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist

ENV HOST=0.0.0.0
ENV PORT=3000
EXPOSE 3000
CMD ["node", "./dist/server/entry.mjs"]
