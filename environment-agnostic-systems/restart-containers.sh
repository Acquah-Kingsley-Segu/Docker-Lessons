#!/bin/bash

### List of all containers to start
LIST_OF_CONTAINERS=("wpdb" "wpmailer" "wp" "wpagent")

### Loop over container list and check its run status
for name in "${LIST_OF_CONTAINERS[@]}"
	
do
	if [ "$(docker inspect -f "{{.State.Running}}" $name 2>/dev/null)" != "true" ]
	then
		docker start $name
	fi
done
