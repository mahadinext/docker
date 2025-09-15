# # Dockerfile for OpenLiteSpeed with PHP
# FROM litespeedtech/openlitespeed:latest

# # # Install PHP and required extensions
# # RUN apt-get update && apt-get install -y \
# #     lsphp74 \
# #     lsphp74-mysql \
# #     lsphp74-curl \
# #     lsphp74-json \
# #     lsphp74-mbstring \
# #     lsphp74-xml \
# #     lsphp74-zip \
# #     && rm -rf /var/lib/apt/lists/*

# # Create document root
# WORKDIR /var/www

# # Expose ports
# EXPOSE 81 443

# # Copy OpenLiteSpeed configuration file
# COPY openlitespeed/ols.conf /usr/local/lsws/conf/httpd_config.conf

# # Copy project files
# # COPY ./src /var/www/

# Use OpenLiteSpeed base image
FROM litespeedtech/openlitespeed:latest

# Set environment variables (Optional: adjust as per your requirements)
# ENV LITESPEED_PHP=lsphp74
ENV LITESPEED_PHP=lsphp82

# Copy your custom configuration if needed (optional)
# COPY openlitespeed/ols.conf/ /usr/local/lsws/conf/

# Expose the web server port (port 8088 is the default in OpenLiteSpeed)
EXPOSE 8088

# Set the default command to start OpenLiteSpeed
CMD ["/usr/local/lsws/bin/lswsctrl", "start"]

