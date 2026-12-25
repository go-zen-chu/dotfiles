#!/bin/bash
# Registers the MCP servers listed in ai-agents/mcp-servers.json to Claude Code at user scope.
# Missing servers are added and servers whose config differs from the list are re-added.
# Servers not in the list are left untouched, so servers added by hand are kept.
# The chezmoi script home/.chezmoiscripts/run_onchange_after_40-setup-mcp-servers.sh.tmpl runs it
# after the dotfiles are applied, and again when the list or this script changes.
# usage: ./scripts/setup-mcp-servers.sh [-f (server list file)] (run from the repository root)

set -eu

# shellcheck source=scripts/log.sh
source ./scripts/log.sh

server_list_file="./ai-agents/mcp-servers.json"
# TIPS: Claude Code keeps the user scope MCP servers in .claude.json under CLAUDE_CONFIG_DIR (default: $HOME)
claude_config_file="${CLAUDE_CONFIG_DIR:-${HOME}}/.claude.json"

# registered_server_config prints the registered config of the server, limited to the keys in the given config,
# so that defaults Claude Code adds on its own (e.g. "env": {}) are not treated as a difference.
# It prints nothing when the server is not registered.
# usage: registered_server_config <server name> <desired config json>
registered_server_config() {
    local name=$1
    local desired=$2
    if [ ! -f "${claude_config_file}" ]; then
        return
    fi
    jq -S -c --arg name "${name}" --argjson desired "${desired}" \
        '.mcpServers[$name] // empty | with_entries(select(.key as $key | $desired | has($key)))' \
        "${claude_config_file}"
}

# register_server makes the user scope config of the server match the desired config.
# usage: register_server <server name> <desired config json>
register_server() {
    local name=$1
    local desired=$2
    local registered
    registered=$(registered_server_config "${name}" "${desired}")

    if [ "${registered}" = "${desired}" ]; then
        log "$LOG_LEVEL_INFO" "[✓] MCP server ${name} is up to date"
        return
    fi
    if [ -n "${registered}" ]; then
        log "$LOG_LEVEL_INFO" "update MCP server ${name}"
        claude mcp remove --scope user "${name}" >/dev/null
    else
        log "$LOG_LEVEL_INFO" "add MCP server ${name}"
    fi
    claude mcp add-json --scope user "${name}" "${desired}" >/dev/null
}

# validate_server_list checks that the list is a JSON object of server configs with a valid type.
validate_server_list() {
    if ! jq -e 'type == "object" and all(.[]; type == "object" and (.type | IN("stdio", "http", "sse", "ws")))' \
        "${server_list_file}" >/dev/null; then
        log "$LOG_LEVEL_ERROR" "${server_list_file} must be an object of {\"<name>\": {\"type\": \"stdio|http|sse|ws\", ...}}"
        return 1
    fi
}

# startup parses the options of this script.
startup() {
    local OPTIND opt
    while getopts "f:" opt; do
        case $opt in
        "f") server_list_file="$OPTARG" ;;
        *)
            echo "Usage: $(basename "$0") [-f (server list file)]" 1>&2
            exit 1
            ;;
        esac
    done
    init_log "$LOG_LEVEL_INFO"
}

startup "$@"

echo_blue "Setup MCP servers of Claude Code..."
if ! hash claude 2>/dev/null; then
    log "$LOG_LEVEL_INFO" "skip MCP servers because claude is not installed"
    exit 0
fi
if ! hash jq 2>/dev/null; then
    log "$LOG_LEVEL_WARN" "skip MCP servers because jq is not installed"
    exit 0
fi
validate_server_list

while IFS= read -r name; do
    register_server "${name}" "$(jq -S -c --arg name "${name}" '.[$name]' "${server_list_file}")"
done < <(jq -r 'keys[]' "${server_list_file}")
