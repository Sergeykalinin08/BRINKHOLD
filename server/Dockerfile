FROM node:20-alpine
WORKDIR /app
ENV NODE_ENV=production
COPY server/src ./src
COPY server/migrations ./migrations
RUN mkdir -p /data && chown node:node /data
EXPOSE 3000
USER node
HEALTHCHECK --interval=10s --timeout=3s --retries=5 \
  CMD wget -q -O /dev/null http://127.0.0.1:3000/health || exit 1
CMD ["node", "src/index.js"]
