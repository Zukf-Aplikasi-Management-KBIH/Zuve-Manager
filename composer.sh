#!/bin/sh

# Define environment directories
ENVIRONMENTS="development production"

# Function to preprocess config.yml and create .env before running release
preprocess_config() {
    CONFIG_FILE=$1
    ENV_FILE=$2

    echo "Processing ${CONFIG_FILE} to create ${ENV_FILE}"

    # Convert config.yml to .env format
    sed 's/: /=/' ${CONFIG_FILE} | sed 's/^[ \t]*//' | sed 's/^[ \t]*//; s/[ \t]*$//' > ${ENV_FILE}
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

    # Iterate through the directories and preprocess config.yml and create .env
    for DIR in $DIRECTORIES; do
        CONFIG_FILE="${ENV}/${DIR}/config.yml"
        ENV_FILE="${ENV}/${DIR}/.env"

        preprocess_config "${CONFIG_FILE}" "${ENV_FILE}"
    done

    # Iterate through the directories and run release if there are changes
    for DIR in $DIRECTORIES; do
        if echo "${CHANGED_FILES}" | grep -q "^${DIR}/release.yml$"; then
          echo "Changes detected in ${DIR}/release.yml, running Docker Compose..."

          if [ -f "${ENV}/${DIR}/release.yml" ]; then
            docker-compose -f "${ENV}/${DIR}/release.yml" up -d
          fi
        else
            echo "No changes detected in ${DIR}/release.yml"
        fi
    done
}


# Function to process a specific environment
#process_environment() {
#    ENV=$1
#
#    echo "Processing environment: ${ENV}"
#
#    BASE_DIR="${ENV}/"
#    # Get the list of service directories in the environment
#    DIRECTORIES=$(find ${BASE_DIR} -maxdepth 1 -mindepth 1 -type d -exec basename {} \;)
#    echo "DIRECTORIES:"
#    echo "${CHANGED_FILES}"
#
#    echo "GITDIFF:"
#    echo $(git diff --name-only HEAD~1 HEAD)
#
#    # Get the list of changed release.yml files from the previous commit
#    CHANGED_FILES=$(git diff --name-only HEAD~1 HEAD | grep "^${BASE_DIR}.*release.yml$" | sed "s|^${BASE_DIR}||" | sort -u)
#    echo "CHANGED_FILES:"
#    echo "${CHANGED_FILES}"
#
#    # Iterate through the directories and preprocess config.yml and create .env
#    for DIR in $DIRECTORIES; do
#        CONFIG_FILE="${ENV}/${DIR}/config.yml"
#        ENV_FILE="${ENV}/${DIR}/.env"
#
#        if [ -f "${CONFIG_FILE}" ]; then
#            preprocess_config "${CONFIG_FILE}" "${ENV_FILE}"
#        fi
#    done
#
#    # Iterate through the directories and run release if there are changes
#    for DIR in $DIRECTORIES; do
#        if echo "${CHANGED_FILES}" | grep -q "^${DIR}/release.yml$"; then
#            echo "Changes detected in ${DIR}/release.yml, running Docker Compose..."
#        else
#            echo "No changes detected in ${DIR}/release.yml"
#        fi
#    done
#}

# Process each environment
for ENV in $ENVIRONMENTS; do
    process_environment "${ENV}"
done
