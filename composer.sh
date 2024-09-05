#!/bin/sh

# Define environment directories
ENVIRONMENTS="development production"

# Function to preprocess config.yml and create .env before running release
preprocess_config() {
    CONFIG_FILE=$1
    ENV_FILE=$2

    echo "Processing ${CONFIG_FILE} to create ${ENV_FILE}"

    # Convert config.yml to .env format
    touch "${ENV_FILE}"
    cat "${CONFIG_FILE}" > "${ENV_FILE}"
    sleep 1
    echo "cat ${ENV_FILE}"
}

# Function to process a specific environment
process_environment() {
    ENV=$1
    echo "Processing environment: ${ENV}"

    BASE_DIR="${ENV}/"
    # Get the list of service directories in the environment
    DIRECTORIES=$(find ${BASE_DIR} -maxdepth 1 -mindepth 1 -type d -exec basename {} \;)

    # gitdif composer.sh development/zuve-be/release.yml production/zuve-be/release.yml

    # Get the list of changed release.yml files from the previous commit
    CHANGED_FILES=$(git diff --name-only HEAD~1 HEAD | grep "^${BASE_DIR}.*release.yml$" | sed "s|^${BASE_DIR}||" | sort -u)
    echo "CHANGED_FILES:"
    echo "${CHANGED_FILES}"

    # Iterate through the directories and run release if there are changes
    for DIR in $DIRECTORIES; do
        if echo "${CHANGED_FILES}" | grep -qE "^${DIR}/(release.yml|config.yml)$"; then
          echo "Changes detected in ${DIR}/release.yml, running Docker Compose..."

          CONFIG_FILE="${ENV}/${DIR}/config.yml"
          ENV_FILE="${ENV}/${DIR}/.env"

#          preprocess_config "${CONFIG_FILE}" "${ENV_FILE}"

          echo "Processing ${CONFIG_FILE} to create ${ENV_FILE}"

          # Convert config.yml to .env format
          touch "${ENV_FILE}"
          cat "${CONFIG_FILE}" > "${ENV_FILE}"
          sleep 1
          echo "File content:"
          cat "${ENV_FILE}"

          if [ ! -f "${ENV_FILE}" ]; then
            echo ".env is not a file. Please create a valid .env file."
            exit 1
          fi

          echo "List of Files before running"
          ls -la "${ENV}/${DIR}"


          docker-compose -f "${ENV}/${DIR}/release.yml" up --build -d
        else
            echo "No changes detected in ${DIR}/release.yml or ${DIR}/config.yml"
        fi
    done
}

# Process each environment
for ENV in $ENVIRONMENTS; do
    process_environment "${ENV}"
done
