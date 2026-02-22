# Building environment-agnostic systems
Docker allows to build such systems by providing us with three features:
>    - read-only filesystems
>    - environment variable injections
>    - volumes

Project to practice the above two features:
> A WordPress application that uses MySQL to store its data

Description:
> Since WordPress stores all of its data in MySQL, there will be no need to write anything to its allocated filesystem.
> This is a good reason to provide a read-only filesystem to the container going to run the WordPress application.

## Read-only filesystems
Steps:
- create and start a container from **WordPress image** by using the *--read-only* docker flag.
> docker run -d --name {prefered-name} --read-only {wordpress-image}

**NB:**
- There are instances where changes to the filesystem need to happen at **container runtime**.
- If the --read-only flag is used, then such operations will fail, hence the container will fail to run.
- To prevent such a situation, an exception can be made to allow writing to such locations.
- This is solved using **volumes**, a mechanism that allow us to mount a container filesystem to host filesystem.

- providing exceptions to portions of a container's filesystem is done by providing a volume mount.
> docker run -d --name {preferred-name} --read-only -v {container-filepath-to-mount} {container-image}

- create a MySQL database container
> docker run -d --name {preferred-name} -e MYSQL_ROOT_PASSWORD={preferred-password} {preferred-mysql-image}

- link mysql database container to the wordpress container. This requires stopping and restarting of wordpress container
> docker run -d --name {preferred-name} --read-only --link {database_container_name}:{preferred-naem-for-link} -p {preferred-host-port}:80 -v {mount-point} {wordpress-image}

## Environment variable injection
1. The above works fine, but the issue is that WordPress provides default configuration, and these default is what is being used.
2. This is not a problem if that is what the software requires, which is very unlikely.
3. Most software used in production require custom configuration, by overriding the default provided by system developers
4. To override the defaults, we need to provide our custom configurations to the software, and Docker does this by allowing **environment variables** to be injected into the container.

**Definition:** are key-value pairs that are made available to programs through their *execution context*
**Purpose:** allows *changing program's configuration* without *modifying any files or changing the program's start command*.
