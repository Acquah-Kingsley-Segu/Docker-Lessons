#!/bin/bash

# Create a volume with a nfs storage type
echo "Creating volume: "
docker volume create --driver local --opt type=nfs --opt o=addr=192.168.122.101,vers=4,rw --opt device=:/srv/nfs/shared nfs-volume

#########################################
#              Container 1              #
#########################################

# start container 1
docker run -d --name myapp --restart unless-stopped -v nfs-volume:/data ubuntu sleep infinity

sleep 2

docker exec myapp cat /data/test.txt

docker exec myapp sh -c 'echo "From container 1" >> /data/container1.txt'

#########################################
#              Container 2              #
#########################################

docker run -d --name myapp2 --restart unless-stopped -v nfs-volume:/data ubuntu sleep infinity

sleep 2

docker exec myapp2 cat /data/test.txt

docker exec myapp2 cat /data/container1.txt

docker exec myapp2 sh -c 'echo "From container 2" >> /data/container2.txt'


docker stop myapp myapp2
docker rm myapp myapp2
docker volume rm nfs-volume
