#!/bin/bash

# About: 
# Use official Cassandra image to:
#     1. create a "single-node" Cassandra cluster
#     2. create a keyspace
#     3. delete the container
# Once that is that we recover the keyspace and use it on a new
# node in another container

# creating volume to store the Cassandra database files
VOL_NAME=docker volume create --driver local --label example=cassandra cass-shared

# Cassandra container one
docker run -d --volume ${VOL_NAME}:/var/lib/cassandra/data --name cass1 cassandra:2.2

# Cassandra client tool CQLSH
docker run -it --rm --link cass1:cass casssandra:2.2 cqlsh cass

## Non-script: The above command enters an interactive mode and the following needs to be run
#    1. select * from system.schema_keyspaces where keyspace_name = 'docker_hello_world';
#       ==> this shows an empty list because the database has not been modified yet
#    2. create keyspace docker_hello_world
#	with replication = {
#		'class' : 'SimpleStrategy',
#		'replication_factor': 1
#	};
#	==> this creates a keyspace in the Cassandra
#    3. Now run point 1 again and now you see a non-empty list
#    4. use "quit" to exit from the interactive cassandra shell
#

# stop and remove the cassandra container one
docker stop cass1
docker rm -vf cass1

# create cassandra container two
docker run -d --volume ${VOL_NAME}:/var/lib/cassandra/data --name cass2 cassandra:2.2

# a cassandra shell to connect with the cassandra container two
docker run -it --link cass2:cass cassandra:2.2 cqlsh cass

# Now just run point 1 in the above Non-script instruction above



