ARG IMG_VER
FROM docker-reg.c1.zukff.com/zuve/zuve-fe:$IMG_VER
COPY ./app/.env ./.env
RUN ls -a


# Dist
# FROM nginx:stable-alpine-perl AS production
# # RUN npm run build
# ENV TZ=Asia/Jakarta

# RUN rm -rf /usr/share/nginx/html/*

# COPY --from=builder /app/build /usr/share/nginx/html

# COPY nginx.conf /etc/nginx/nginx.conf

# CMD ["nginx", "-g", "daemon off;"]
