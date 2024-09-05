#!/bin/sh

# Define environment directories
ENVIRONMENTS="development production"

AES_KEY="0123456789123456"

decrypt_secret() {
  local iv=$1
  local encrypted_value=$2

  echo "Decrypting secret with IV: ${iv}"

  # Create temporary files
  temp_base64_decoded=$(mktemp)
  temp_decrypted_value=$(mktemp)

  # Base64 decode the encrypted value and store it in a temporary file
  echo "${encrypted_value}" | base64 -d > "${temp_base64_decoded}"

  # Print base64-decoded content for debugging
  echo "Base64 decoded content:"
  cat "${temp_base64_decoded}"

  # Decrypt using OpenSSL with AES-128-CBC and the provided IV and AES key
  openssl enc -aes-128-cbc -d -K "${AES_KEY}" -iv "${iv}" -in "${temp_base64_decoded}" -out "${temp_decrypted_value}" 2>/tmp/openssl_error.log

  if [ $? -ne 0 ]; then
    echo "Error: Failed to decrypt the secret. Check /tmp/openssl_error.log for details."
    rm -f "${temp_base64_decoded}" "${temp_decrypted_value}"
    return 1
  fi

  # Print decrypted content for debugging
  echo "Decrypted content:"
  cat "${temp_decrypted_value}"

  # Read the decrypted value and ensure proper formatting
  decrypted_value=$(cat "${temp_decrypted_value}" | tr -d '\n')

  # Clean up temporary files
  rm -f "${temp_base64_decoded}" "${temp_decrypted_value}"

  echo "${decrypted_value}"
}

process_secrets_from_file() {
  local secrets_file=$1
  local env_file=$2

  echo "Processing secrets from ${secrets_file}"

  # Read each line in secret.yml and process it using sed
  while IFS= read -r line; do
    if [ -z "$line" ]; then
      continue
    fi

    # Use sed to match lines that contain encrypted secrets (pattern: SECRET_NAME.X=ENC[IV:...;V:...])
    if echo "$line" | grep -q 'ENC\[IV:'; then
      secret_name=$(echo "$line" | sed -n 's/^\([A-Za-z_]*\)\.\([A-Za-z_]*\)=ENC\[IV:\(.*\);V:\(.*\)\]$/\1_\2/p')
      iv=$(echo "$line" | sed -n 's/.*IV:\(.*\);V:.*$/\1/p')
      encrypted_value=$(echo "$line" | sed -n 's/.*V:\(.*\)\]$/\1/p')

      # Debugging output
      echo "Secret name: ${secret_name}"
      echo "IV: ${iv}"
      echo "Encrypted value: ${encrypted_value}"

      # Decrypt the secret
      decrypted_value=$(decrypt_secret "${iv}" "${encrypted_value}")

      if [ $? -eq 0 ]; then
        # Append decrypted value to the .env file
        echo "${secret_name}=${decrypted_value}" >> "${env_file}"
        echo "Appended ${secret_name} to ${env_file}"
      else
        echo "Failed to append ${secret_name} to ${env_file}"
      fi
    fi
  done < "${secrets_file}"
}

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
          cp "${CONFIG_FILE}" "${ENV_FILE}"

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

          sleep 1

          echo "List of Files before running"
          ls -la "${ENV}/${DIR}"

          mkdir -p "/deploy/env/${ENV}/${DIR}"
          cp "${ENV_FILE}" "/deploy/env/${ENV}/${DIR}/.env"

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
