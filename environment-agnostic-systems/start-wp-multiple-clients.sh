#!/bin/sh

DB_CID=$(docker run --name wpdb -d -e MYSQL_ROOT_PASSWORD=ch2demo mysql:latest)

MAILER_CID=$(docker run --name wpmailer -d mailhog/mailhog)

WP_CID=$(docker run -d --name wp --link $DB_CID:wpdb -p 8000:80 \
--read-only -v /run/apache2/ --tmpfs /tmp \
wordpress:php8.5-apache)

docker build -t web-listener .
AGENT_CID=$(docker run --name wpagent -d --link $WP_CID:wp-app \
--link $MAILER_CID:mailer \
web-listener)
