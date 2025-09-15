FROM nginx:1.23.3-alpine

EXPOSE 81
RUN apk update && apk upgrade \
    && rm -r /var/cache/apk/*

RUN rm /etc/nginx/conf.d/default.conf
COPY nginx/conf.d/default.conf /etc/nginx/conf.d/default.conf

# # nginx/Dockerfile
# FROM nginx:latest

# # Remove the default Nginx configuration file
# RUN rm /etc/nginx/conf.d/default.conf

# # Copy custom nginx.conf
# COPY conf.d/default.conf /etc/nginx/nginx.conf

# WORKDIR /var/www/html

# CMD ["nginx", "-g", "daemon off;"]
