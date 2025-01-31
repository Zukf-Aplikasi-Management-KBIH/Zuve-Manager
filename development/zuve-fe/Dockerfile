ARG IMG_VER
ARG NODE_VERSION=18.17.1-buster

# Stage 1: prereq
FROM docker-reg.c1.zukff.com/zuve/zuve-fe:$IMG_VER as prereq

COPY .env .env
RUN ls -a .

RUN npm install --legacy-peer-deps

# COPY --from=prereq . ./

RUN npm run build

# Stage 2: Builder
# FROM node:${NODE_VERSION} as builder

# WORKDIR /app

# COPY --from=prereq package*.json ./

# RUN ls -a /app  # Verify the correct files are copied

# RUN npm install --legacy-peer-deps

# COPY --from=prereq . ./

# RUN npm run build

# Stage 3: Production (Nginx)
# FROM nginx:stable-alpine-perl AS production

# ENV TZ=Asia/Jakarta

# RUN rm -rf /usr/share/nginx/html/*

# COPY --from=builder /app/build /usr/share/nginx/html

# # Ensure nginx.conf exists in /app or correct path
# COPY --from=builder /app/nginx.conf /etc/nginx/nginx.conf

# CMD ["nginx", "-g", "daemon off;"]
