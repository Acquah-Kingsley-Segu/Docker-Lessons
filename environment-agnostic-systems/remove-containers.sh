#!/bin/bash

LIST_OF_CONTAINERS=("wpdb" "wpmailer" "wp" "wpagent")

for name in "${LIST_OF_CONTAINERS[@]}"
do
	if [ "$(docker inspect -f "{{.State.Status}}" $name 2>/dev/null)" == "running" ]
	then
		docker stop $name

	fi
	docker rm $name
done



