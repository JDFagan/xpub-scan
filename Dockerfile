# ---------- Builder ----------
FROM node:lts-alpine AS builder
RUN apk add --update --no-cache python3 make g++ && ln -sf python3 /usr/bin/python
WORKDIR /app

COPY package.json npm-shrinkwrap.json ./
RUN npm ci

COPY . .
ENV CI=true
RUN npm run ci
RUN npm run build   # emits to /app/lib per your test

# ---------- Runtime ----------
FROM node:lts-alpine
WORKDIR /app
ENV NODE_ENV=production

# install only prod deps
COPY package.json npm-shrinkwrap.json ./
RUN npm ci --omit=dev

# bring built artifacts (lib is your build output)
COPY --from=builder /app/lib ./lib

# if the CLI entry is lib/scan.js (looks like it):
ENTRYPOINT ["node", "lib/scan.js"]
CMD ["--help"]
