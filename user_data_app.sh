#!/bin/bash
yum update -y
yum install -y python3
echo "Application Server - Instance ID: $(curl -s http://169.254.169.254/latest/meta-data/instance-id)" > /tmp/app.html
python3 -m http.server 8080 --directory /tmp &