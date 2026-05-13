#!/bin/bash

# Get the containers running

LIST_OF_CONTAINERS=("db" "cache" "webapp")
IMAGES=("postgres:15" "redis:7" "nginx:latest")

for idx in ${!LIST_OF_CONTAINERS[@]}
do
	name=${LIST_OF_CONTAINERS[$idx]}
	image=${IMAGES[$idx]}
	echo "======== [$idx] $name ========"
	echo -e "[$idx] $name -> image: $image"
	docker logs $name &> /dev/null
	if [ $? -ne 0 ]
	then
		echo -e "Container '$name' does not exist.\n\tCreating container...."
		echo -en "\tContainer '$name' id: "
		if [ $name = "db" ]
		then
			echo "$(docker run -d --name $name -e POSTGRES_PASSWORD=secret $image)"
		else
			echo "$(docker run -d --name $name $image)"
		fi
	elif [ "$(docker inspect $name --format '{{.State.Status}}')" = "exited" ]
	then
		echo -e "\tContainer exist but is not running"
		echo -e "\tStarting container '$name' ............"
		docker restart $name > /dev/null
	fi
done
echo

# IP address of three containers
echo -e "\n======== Container Info ========"
docker inspect db cache webapp -f "{{.Name}} -> IP Address: {{range .NetworkSettings.Networks}}{{.IPAddress}} ||  Gateway: {{.Gateway}} {{end}}"

echo -e "\n======== Network Info ========"
docker network inspect bridge --format "docker0 -> {{range .IPAM.Config}} Subnet: {{.Subnet}} {{end}}"
