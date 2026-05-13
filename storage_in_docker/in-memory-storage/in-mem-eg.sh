#!/bin/bash

# this creates a container, execute the "mount" command in the container and grep just the /tmp file path on the container's file tree
docker run --rm --mount type=tmpfs,dst=/tmp --entrypoint mount alpine:latest -v | grep /tmp
