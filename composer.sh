#!/bin/sh

# Define environment directories
ENVIRONMENTS="development production"

AES_KEY="0123456789123456"

decrypt_secret() {
  local iv=$1
  local encrypted_value=$2

  # Decode the base64-encoded encrypted value
  echo "Decrypting secret..."

  # Decrypt using OpenSSL with AES-128-CBC (adjust if using AES-256 or another cipher)
  decrypted_value=$(echo "${encrypted_value}" | base64 -d | openssl enc -aes-128-cbc -d -K "${AES_KEY}" -iv "${iv}")

  echo "Decrypted value: ${decrypted_value}"
}
process_secrets_from_file() {
  local secrets_file=$1
  local env_file=$2

  echo "Processing secrets from ${secrets_file}"

  # Read each line in secret.yml
  while IFS= read -r line; do
    # Match lines that contain encrypted secrets (pattern: SECRET_NAME.X=ENC[IV:...;V:...])
    if [[ "$line" =~ ^([A-Za-z_]+)\.([A-Za-z_]+)=ENC\[IV:([^;]+);V:([^\]]+)\]$ ]]; then
      secret_name="${BASH_REMATCH[1]}_${BASH_REMATCH[2]}"   # Form key as SECRET_NAME_X
      iv="${BASH_REMATCH[3]}"                               # IV part
      encrypted_value="${BASH_REMATCH[4]}"                  # Encrypted value part

      # Decrypt the secret
      decrypted_value=$(decrypt_secret "${iv}" "${encrypted_value}")

      # Append decrypted value to the .env file
      echo "${secret_name}=${decrypted_value}" >> "${env_file}"
      echo "Appended ${secret_name} to ${env_file}"
    fi
  done < "${secrets_file}"
}


# Function to process a specific environment
process_environment() {
    ENV=$1
    echo "Processing environment: ${ENV}"

    BASE_DIR="${ENV}/"
    # Get the list of service directories in the environment
    DIRECTORIES=$(find ${BASE_DIR} -maxdepth 1 -mindepth 1 -type d -exec basename {} \;)

    # Get the list of changed release.yml files from the previous commit
    CHANGED_FILES=$(git diff --name-only HEAD~1 HEAD | grep "^${BASE_DIR}.*release.yml$" | sed "s|^${BASE_DIR}||" | sort -u)
    echo "CHANGED_FILES:"
    echo "${CHANGED_FILES}"

    # Iterate through the directories and run release if there are changes
    for DIR in $DIRECTORIES; do
        if echo "${CHANGED_FILES}" | grep -qE "^${DIR}/(release.yml|config.yml|secret.yml)$"; then
          echo "Changes detected in ${DIR}/release.yml, running Docker Compose..."

          CONFIG_FILE="${ENV}/${DIR}/config.yml"
          ENV_FILE="${ENV}/${DIR}/.env"
          SECRETS_FILE="${ENV}/${DIR}/secret.yml"

          echo "Processing ${CONFIG_FILE} to create ${ENV_FILE}"

          # Convert config.yml to .env format
          cp "./${CONFIG_FILE}" "./${ENV_FILE}"

          if [ ! -f "${ENV_FILE}" ]; then
            echo ".env is not a file. Please create a valid .env file."
            exit 1
          fi

          if [ -f "${SECRETS_FILE}" ]; then
            echo "Found ${SECRETS_FILE}, decrypting and appending secrets..."
            process_secrets_from_file "${SECRETS_FILE}" "${ENV_FILE}"
          else
            echo "No ${SECRETS_FILE} found. Skipping secret processing."
          fi

          echo "List of Files before running"
          ls -la "${ENV}/${DIR}"

          mkdir -p "/deploy/env/${ENV}/${DIR}"
          cp "${ENV_FILE}" "/deploy/env/${ENV_FILE}"

          docker-compose -f "${ENV}/${DIR}/release.yml" down
          docker-compose -f "${ENV}/${DIR}/release.yml" up --build -d
        else
            echo "No changes detected in ${DIR}/release.yml or ${DIR}/config.yml"
        fi
    done

    echo "*"
    echo "*"
}

# Process each environment
for ENV in $ENVIRONMENTS; do
    process_environment "${ENV}"
done
