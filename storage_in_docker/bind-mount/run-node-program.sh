#!/bin/bash

docker run --rm -v ./hello.js:/app/hello.js node:latest node /app/hello.js
