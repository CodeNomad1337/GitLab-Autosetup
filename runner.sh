#!/bin/bash

###
### runner.sh
###
### Configure GitLab-Runner
###

apk add jq

mkdir -p /etc/docker
echo '{"insecure-registries":["gitlab.local:5050"]}' > /etc/docker/daemon.json

echo "Connecting to GitLab."
while true; do
    curl --insecure --fail --silent https://gitlab.local/ && break
    sleep 30
done

password=$(cat /run/secrets/gitlab_root_password)
api_token=$(curl --insecure --data "grant_type=password&username=root&password=$password" \
    --request POST "https://gitlab.local/oauth/token" | jq -r '.access_token')

runner_token=$(curl --insecure --request POST "https://gitlab.local/api/v4/user/runners" \
 --header "Authorization: Bearer $api_token" \
 --header "Content-Type: application/json" \
 --data '{"runner_type":"instance_type","description":"Runner"}' | jq -r '.token')

gitlab-runner register \
    --non-interactive \
    --url https://gitlab.local/ \
    --token "$runner_token" \
    --docker-image "alpine:latest" \
    --executor "docker" \
    --docker-volumes /var/run/docker.sock:/var/run/docker.sock \
    --docker-network-mode 'host'

/usr/bin/dumb-init /entrypoint run --user=gitlab-runner --working-directory=/home/gitlab-runner

tail -f /dev/null
