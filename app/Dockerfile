# Build stage
FROM node:18-alpine AS builder

WORKDIR /app

# Копіюємо package.json і package-lock.json, потім встановлюємо залежності
COPY package*.json ./
RUN npm ci --only=dev

# Копіюємо код та будуємо
COPY tsconfig.json ./
COPY src ./src
RUN npm run build

# Production stage
FROM node:18-alpine

WORKDIR /app

# Встановлюємо лише production залежності
COPY package*.json ./
RUN npm ci --only=production

# Копіюємо білд з попередньої стадії
COPY --from=builder /app/dist ./dist

# Порт, на якому слухає застосунок
EXPOSE 3000

# Health check для AppRunner
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
  CMD node -e "require('http').get('http://localhost:3000/health', (r) => {if (r.statusCode !== 200) throw new Error(r.statusCode)})"

# Запускаємо застосунок
CMD ["node", "dist/main.js"]
