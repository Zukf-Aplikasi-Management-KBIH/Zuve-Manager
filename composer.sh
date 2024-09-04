#!/bin/bash

# Define environment directories
ENVIRONMENTS=("development")

# Function to preprocess config.yml and create .env before running docker-compose
preprocess_config() {
    local CONFIG_FILE=$1
    local ENV_FILE=$2

    echo "Processing ${CONFIG_FILE} to create ${ENV_FILE}"

    # Convert config.yml to .env format
    yq eval 'to_entries | .[] | "\(.key)=\(.value)"' ${CONFIG_FILE} > ${ENV_FILE}
}

# Function to process a specific environment
process_environment() {
    local ENV=$1

    echo "Processing environment: ${ENV}"

    BASE_DIR="${ENV}/"
    # Get the list of service directories in the environment
    DIRECTORIES=($(find ${BASE_DIR} -maxdepth 1 -mindepth 1 -type d -exec basename {} \;))

    # Get the list of changed docker-compose.yml files from the previous commit
    CHANGED_FILES=$(git diff --name-only HEAD~1 HEAD | grep "${BASE_DIR}docker-compose.yml" | sed "s|^${BASE_DIR}||" | sort -u)

    # Iterate through the directories and preprocess config.yml and create .env
    for DIR in "${DIRECTORIES[@]}"; do
        CONFIG_FILE="${ENV}/${DIR}/config.yml"
        ENV_FILE="${ENV}/${DIR}/.env"

        if [ -f "${CONFIG_FILE}" ]; then
            preprocess_config "${CONFIG_FILE}" "${ENV_FILE}"
        fi
    done

    # Iterate through the directories and run docker-compose if there are changes
    for DIR in "${DIRECTORIES[@]}"; do
        if echo "${CHANGED_FILES}" | grep -q "^${DIR}/docker-compose.yml$"; then
            echo "Changes detected in ${DIR}/docker-compose.yml, running Docker Compose..."
            (cd "${ENV}/${DIR}" && docker-compose up -d)
        else
            echo "No changes detected in ${DIR}/docker-compose.yml"
        fi
    done
}

# Process each environment
for ENV in "${ENVIRONMENTS[@]}"; do
    process_environment "${ENV}"
done
