# syntax=docker/dockerfile:1.7

# -----------------------------------------------------------------------------
# Stage 1: Install production-only dependencies
# -----------------------------------------------------------------------------
FROM node:22-alpine3.23 AS deps

WORKDIR /app

# Copy manifest and lockfile first to maximize layer caching
COPY src/package.json src/package-lock.json ./

# Install production dependencies only using BuildKit cache mount
RUN --mount=type=cache,target=/root/.npm \
    npm ci --omit=dev --ignore-scripts

# -----------------------------------------------------------------------------
# Stage 2: Lightweight production runtime image (Node.js 22 LTS on Alpine)
# -----------------------------------------------------------------------------
FROM node:22-alpine3.23 AS runner

WORKDIR /app

ENV NODE_ENV=production \
    PORT=3000

# Copy production dependencies and runtime source (root-owned, read-only for node user)
COPY --from=deps /app/node_modules ./node_modules
COPY src/package.json src/index.js ./
COPY src/routes ./routes
COPY src/server ./server

USER node

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD node -e "fetch('http://127.0.0.1:' + (process.env.PORT || 3000)).then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"

CMD ["node", "index.js"]
