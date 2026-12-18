#Stage 1: Automated Testing
FROM node:22-alpine AS test

WORKDIR /app

COPY package.json ./
COPY src ./src 
COPY test ./test   

RUN npm test

#Stage 2: Production Runtime
FROM nginx:1.27-alpine AS production  

COPY --from=test /app/src/index.html /usr/share/nginx/html/index.html  

EXPOSE 80

HEALTHCHECK --interval=10s \
    --timeout=3s \ 
    --start-period=5s \
    --retries=3 \
    CMD wget -qO- http://127.0.0.1/ >/dev/null || exit 1

CMD ["nginx", "-g", "daemon off;"]