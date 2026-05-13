FROM alpine:latest

# Install curl and msmtp for sending emails
RUN apk add --no-cache curl msmtp

# Create msmtp configuration for MailHog
RUN cat > /etc/msmtprc << 'EOF'
defaults
auth off
tls off
logfile /var/log/msmtp.log

account mailhog
host mailer
port 1025
from monitor@localhost

account default : mailhog
EOF

# Create monitoring script
RUN cat > /monitor.sh << 'EOF'
#!/bin/sh

NGINX_URL="http://web:80"
EMAIL_TO="admin@work"

while true; do
    if curl -f -s -o /dev/null "$NGINX_URL"; then
        echo "System up"
    else
        echo "Sending email: To: $EMAIL_TO"
        echo "Message: The service is down!"
        # Send email via MailHog
        echo -e "Subject: Service Down Alert\nTo: $EMAIL_TO\n\nThe service is down!" | msmtp "$EMAIL_TO"
	break
    fi
    
    sleep 10
done
EOF

RUN chmod +x /monitor.sh

CMD ["/bin/sh", "/monitor.sh"]
