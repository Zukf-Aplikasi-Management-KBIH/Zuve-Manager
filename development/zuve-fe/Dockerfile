ARG IMG_VER
ARG NODE_VERSION=18.17.1-buster

# Stage 1: prereq
FROM docker-reg.c1.zukff.com/zuve/zuve-fe:$IMG_VER as builder
COPY .env .env
RUN npm install --legacy-peer-deps
RUN npm run build
RUN pwd
RUN ls -a

# Stage 2
FROM nginx:stable-alpine-perl AS production

ENV TZ=Asia/Jakarta

RUN rm -rf /usr/share/nginx/html/*

COPY --from=builder /app/build /usr/share/nginx/html

COPY --from=builder /app/nginx.conf /etc/nginx/nginx.conf

CMD ["nginx", "-g", "daemon off;"]
