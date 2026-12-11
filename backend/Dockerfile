FROM node:24-bookworm-slim AS build
WORKDIR /app/backend
COPY backend/package*.json ./
RUN npm ci
COPY backend/tsconfig.json ./
COPY backend/src ./src
RUN npm run build && npm prune --omit=dev

FROM python:3.12-slim-bookworm AS runtime
ENV NODE_ENV=production PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
WORKDIR /app/backend
RUN apt-get update && apt-get install -y --no-install-recommends ffmpeg libstdc++6 && rm -rf /var/lib/apt/lists/*
COPY --from=build /usr/local/bin/node /usr/local/bin/node
COPY backend/requirements-worker.txt ./
RUN pip install --no-cache-dir -r requirements-worker.txt
COPY --from=build /app/backend/node_modules ./node_modules
COPY --from=build /app/backend/dist ./dist
COPY backend/workers ./workers
COPY backend/app/__init__.py backend/app/config.py backend/app/schemas.py ./app/
COPY backend/app/services ./app/services
COPY backend/app/assets ./app/assets
COPY schemas /app/schemas
COPY prompts /app/prompts
EXPOSE 8000
CMD ["node", "dist/main.js"]
