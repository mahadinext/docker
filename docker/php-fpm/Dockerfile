# FROM php:8.1.14-fpm
FROM php:8.2-fpm

# Arguments defined in docker-compose.yml
ARG user
ARG uid

# Install necessary extensions and packages
RUN apt-get update && apt-get install -y \
    git \
    curl \
    libpng-dev \
    libonig-dev \
    libxml2-dev \
    zip \
    unzip \
    libpq-dev \
    librdkafka-dev \
    pkg-config \
    && docker-php-ext-install pgsql pdo_pgsql

# Clear cache
RUN apt-get clean && rm -rf /var/lib/apt/lists/*

RUN docker-php-ext-install mbstring exif pcntl bcmath gd mysqli pdo pdo_mysql

# Install zip extension
RUN apt-get update && apt-get install -y \
    libzip-dev \
    && docker-php-ext-install zip

# Install ffi extension
RUN apt-get update && apt-get install -y \
    libffi-dev \
    && docker-php-ext-install ffi

# Enable ffi extension
RUN echo "extension=ffi.so" > /usr/local/etc/php/conf.d/docker-php-ext-ffi.ini

# Install librdkafka (C library, not PHP extension)
RUN apt-get update && apt-get install -y librdkafka-dev

# # Install rdkafka extension
# # RUN apt-get install -y librdkafka-dev
# RUN apt-get update && apt-get install -y librdkafka-dev
# RUN pecl install rdkafka-6.0.3
# RUN docker-php-ext-enable rdkafka

# # Create a simple rdkafka.ini file directly
# RUN echo "extension=rdkafka.so" > /usr/local/etc/php/conf.d/docker-php-ext-rdkafka.ini

# # Copy custom rdkafka configuration
# COPY php-fpm/rdkafka.ini /usr/local/etc/php/conf.d/docker-php-ext-rdkafka.ini

# Ensure PHP can find librdkafka.so
ENV LD_LIBRARY_PATH=/usr/local/lib

RUN docker-php-ext-install opcache
COPY php-fpm/opcache.ini /usr/local/etc/php/conf.d/opcache.ini

RUN docker-php-ext-install pgsql pdo_pgsql

# Install Xdebug
RUN yes | pecl install xdebug \
    && echo "zend_extension=xdebug" > /usr/local/etc/php/conf.d/xdebug.ini \
    && echo "xdebug.mode=develop,coverage,debug" >> /usr/local/etc/php/conf.d/xdebug.ini

#Increasing PHP memory limit
RUN echo 'memory_limit = 1024M' >> /usr/local/etc/php/conf.d/docker-php-memlimit.ini;
RUN echo 'upload_max_filesize = 128M' > /usr/local/etc/php/conf.d/docker-php-uploadsize.ini
RUN echo 'post_max_size = 20M' > /usr/local/etc/php/conf.d/docker-php-postsize.ini

# Get latest Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Create system user to run Composer and Artisan Commands
RUN useradd -G www-data,root -u $uid -d /home/$user $user
RUN mkdir -p /home/$user/.composer && \
    chown -R $user:$user /home/$user

USER $user

# # Copy the PHP configuration file
# COPY php-fpm/php.ini /usr/local/etc/php/

# Set working directory
WORKDIR /var/www

# USER www-data
