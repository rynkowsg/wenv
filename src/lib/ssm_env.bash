#!/usr/bin/env bash

AWS_CMD="${AWS_CMD:-"aws"}"
DEBUG=${DEBUG:-false}

# -----------------------------------------------------------------------------
# get_ssm_params_by_prefix <ssm-prefix>
#
# Fetches all SSM parameters under a given prefix (recursively, with decryption).
# Returns a JSON object mapping the *full SSM parameter name* to its value:
#   { "/myapp/dev/MY_KEY": "secret123", "/myapp/dev/DB_PASS": "hunter2" }
#
# Arguments:
#   <ssm-prefix>  The SSM path prefix, e.g. "/myapp/dev"
#
# Example:
#   get_ssm_params_by_prefix "/chargedup/dev"
#   => {"/chargedup/dev/API_KEY":"secret123","/chargedup/dev/DB_PASS":"hunter2"}
# -----------------------------------------------------------------------------
function get_ssm_params_by_prefix() {
  # Validate input
  local prefix="$1"
  if [ -z "${prefix}" ]; then
    echo "Usage: get_ssm_params_by_prefix <ssm-prefix>" >&2
    return 2
  fi
  # Fetch parameters by path
  if ! resp="$(${AWS_CMD} ssm get-parameters-by-path \
                 --path "${prefix}" \
                 --recursive \
                 --with-decryption \
                 --output json 2>&2)"; then
    echo "Error: aws ssm get-parameters-by-path failed." >&2
    return 1
  fi
  # Build map: { "/chargedup/dev/CHARGEDUP_OS_API_KEY_CU_BATT_API": "secret-value", ... }
  local map
  map="$(jq '.Parameters
             | map({(.Name): .Value})
             | add // {}' <<<"${resp}")"
  ${DEBUG} && jq <<< "${map}" >&2
  echo "${map}"
}

# -----------------------------------------------------------------------------
# get_ssm_params_by_names <param1> [param2 ...]
#
# Fetches specific SSM parameters by name (with decryption).
# Returns a JSON object mapping the *full SSM parameter name* to its value:
#   { "/myapp/dev/MY_KEY": "secret123", "/myapp/dev/DB_PASS": "hunter2" }
#
# Arguments:
#   <paramN>  One or more full SSM parameter names, e.g. "/myapp/dev/DB_PASS"
#
# Example:
#   get_ssm_params_by_names /chargedup/dev/API_KEY /chargedup/dev/DB_PASS
#   => {"/chargedup/dev/API_KEY":"secret123","/chargedup/dev/DB_PASS":"hunter2"}
# -----------------------------------------------------------------------------
function get_ssm_params_by_names() {
  # Validate input
  if [ "$#" -eq 0 ]; then
    echo "Usage: get_ssm_params_by_names <param1> [param2 ...]" >&2
    return 2
  fi
  # Fetch parameters by names
  if ! resp="$(${AWS_CMD} ssm get-parameters \
                 --names "$@" \
                 --with-decryption \
                 --output json 2>&2)"; then
    echo "Error: aws ssm get-parameters failed." >&2
    return 1
  fi
  # Warn on missing parameters
  jq -r '.InvalidParameters[]? | "Missing SSM parameters: " + .' <<<"${resp}" >&2
  # Build map: { "/chargedup/dev/NAME": "value", ... }
  local map
  map="$(jq '.Parameters
             | map({(.Name): .Value})
             | add // {}' <<<"${resp}")"
  ${DEBUG} && jq <<< "${map}" >&2
  echo "${map}"
}

# -----------------------------------------------------------------------------
# export_envs_from_ssm_params <json> <source-for-log>
# Exports environment variables from a JSON object mapping SSM parameter names to values.
# The environment variable name is derived from the basename of the SSM parameter.
#
# Arguments:
#   <json>  JSON object string produced by get_ssm_params_by_prefix/names.
#
# Example:
#   map=$(get_ssm_params_by_prefix "/chargedup/dev")
#   export_envs_from_ssm_params "${map}" "query by path"
#   echo "${API_KEY}"   # => secret123 (where API_KEY is the basename of /chargedup/dev/API_KEY)
#
# Note: Uses eval to build exports. Handle input carefully.
# -----------------------------------------------------------------------------
export_envs_from_ssm_params() {
  local envs="$1"
  local source="$2"
  # Build export lines, extracting basename from SSM parameter name for env var name
  local export_lines
  export_lines="$(echo "${envs}" | jq -r 'to_entries
   | .[]
   | "export " + ((.key | split("/")[-1]) | @sh) + "=" + (.value | @sh)')"
  ${DEBUG} && echo "${export_lines}" >&2
  # Apply exports
  eval "${export_lines}"
  # Log variable names
  echo "Environment variables applied from SSM (${source}):" >&2
  jq -r 'to_entries | .[].key' <<< "${envs}" | sed 's/^/- /' >&2
  echo >&2
}

# -----------------------------------------------------------------------------
# export_envs_from_ssm_named_map <named-map> <fetched> <source-for-log>
# Exports environment variables using explicit names from a {env_var: ssm_path} mapping.
#
# Arguments:
#   <named-map>  JSON object mapping env var names to SSM paths: {"MY_VAR": "/ssm/path"}
#   <fetched>    JSON object mapping SSM paths to values: {"/ssm/path": "value"}
#   <source>     Label for log output.
#
# Example:
#   named_map='{"API_KEY": "/myapp/dev/api-key"}'
#   fetched=$(get_ssm_params_by_names "/myapp/dev/api-key")
#   export_envs_from_ssm_named_map "${named_map}" "${fetched}" "wenv.yaml"
#   echo "${API_KEY}"   # => the value of /myapp/dev/api-key
#
# Note: Uses eval to build exports. Handle input carefully.
# -----------------------------------------------------------------------------
export_envs_from_ssm_named_map() {
  local named_map="$1"
  local fetched="$2"
  local source="$3"
  # Build export lines using explicit env var names as keys
  local export_lines
  export_lines="$(jq -r --argjson fetched "${fetched}" '
    to_entries
    | .[]
    | "export " + (.key | @sh) + "=" + ($fetched[.value] | @sh)
  ' <<<"${named_map}")"
  ${DEBUG} && echo "${export_lines}" >&2
  # Apply exports
  eval "${export_lines}"
  # Log variable names
  echo "Environment variables applied from SSM (${source}):" >&2
  jq -r 'keys[]' <<<"${named_map}" | sed 's/^/- /' >&2
  echo >&2
}
