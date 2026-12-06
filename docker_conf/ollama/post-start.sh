#!/bin/bash
# Run by docker-manager after `docker compose up` (cwd: this directory)

docker exec ollama ollama list | grep -q 'qwen3' || docker exec ollama ollama pull qwen3:8b
