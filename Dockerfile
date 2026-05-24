FROM node:18-alpine

# Install pnpm
RUN corepack enable && corepack prepare pnpm@10.14.0 --activate

WORKDIR /app

# Install dependencies first (layer caching)
COPY package.json .npmrc ./
RUN pnpm install --prod --ignore-scripts

# Copy app config
COPY datahub.config.js ./

# Declare the data directory as a volume so it persists across container restarts.
# Mount your local datahub-data folder here at runtime (see docker-compose.yml).
VOLUME ["/app/datahub-data"]

EXPOSE 5678

CMD ["node", "datahub.config.js"]
