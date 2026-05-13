#!/bin/bash

## Start container
docker run -d --name myubuntu -v ./myproject:/app/myproject ubuntu sleep infinity

## List content in bind-mount before any action
echo -e "\n***** Listing of bind-mount point from host and container *****"
echo -e "\tList from host: "
ls ./myproject

echo -e "\tList from container: "
docker exec myubuntu ls app/myproject

## Create file from the host in the bind mount location
echo -e "\n***** Host system creating a file in bind-mount point *****\n\t"
echo -e "\tHello from host" >> ./myproject/host.txt

## Validate host file creation is visible from container
echo -n -e "\n***** Validation from the container *****\n\t"
docker exec myubuntu cat app/myproject/host.txt

## Creating a file from the container
echo -e "\n***** Container creating a file in the bind-mount point *****"
docker exec myubuntu sh -c 'echo "Hello from the container." >> app/myproject/container.txt'

## Validate container file is visible from the container
echo -e "\n***** Validation from the host *****\n\t"
cat ./myproject/container.txt

## List content in bind-mount point for host and container after actions
echo -e "\n***** List of bind-mount after operations *****"
echo -e "\tFrom the host: "
ls ./myproject

echo -e "\tFrom the container: "
docker exec myubuntu ls app/myproject

docker stop myubuntu
docker rm myubuntu
