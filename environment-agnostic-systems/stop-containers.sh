#!/bin/bash

LIST_OF_CONTAINERS=("wpdb" "wpmailer" "wp" "wpagent")

for name in "${LIST_OF_CONTAINERS[@]}"
do
	if [ "$(docker inspect -f "{{.State.Running}}" $name 2>/dev/null)" == "true" ]
	then
		docker stop $name
	fi
done
