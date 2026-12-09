# A simple set of shell environment variables that work exactly like $PATH.
_path_has() {
    [[ :${!1-}: == *:"$2":* ]]
}

# Add it to the end, keeping things syntactically correct if the path is unset.
_path_add() {
    local var=$1 entry=$2
    _path_has "$var" "$entry" && return 0
    if [[ $var == MANPATH && ( -z ${!var-} || ${!var} == *: ) ]]; then
        export "$var=${!var-}$entry:"
    elif [[ -z ${!var-} && $var != PATH ]]; then
        export "$var=$entry"
    else
        export "$var=${!var+${!var}:}$entry"
    fi
}

# Repo commands and shell modules use the same search path.
add_to_path() {
    _path_add PATH "$1"
}

# Put an entry first while preserving the default MANPATH search.
_path_prepend() {
    local var=$1 entry=$2
    _path_del "$var" "$entry"
    if [[ $var == MANPATH ]]; then
        export "$var=$entry:${!var-}"
    else
        export "$var=$entry${!var:+:${!var}}"
    fi
}

# We're not overwriting all values in PATH or MANPATH or whatever.
_path_del() {
    local var=$1 entry=$2 value=:${!1-}:
    _path_has "$var" "$entry" || return 0
    if [[ ${!var} == "$entry" ]]; then
        unset "$var"
        return
    fi
    while [[ $value == *:"$entry":* ]]; do
        value=${value/":$entry:"/:}
    done
    value=${value#:}
    export "$var=${value%:}"
}

# We get to impose structure on our system without imposing it on Unix paths.
_path_project() {
    local operation=$1 var=$2 entry=$3 owned=_ROOT_ADDED_$2
    if [[ $operation == add ]]; then
        _path_has "$var" "$entry" && return 0
        _path_add "$var" "$entry"
        _path_add "$owned" "$entry"
    elif _path_has "$owned" "$entry"; then
        _path_del "$var" "$entry"
        _path_del "$owned" "$entry"
    fi
}

# A place is a directory, and paths work like $PATH.
_path_absolute() {
    [[ -n ${1-} && $1 != *:* && $1 != *$'\n'* && $1 != *$'\r'* ]] || return 2
    local input=$1 part result=
    local -a parts
    [[ $input == /* ]] || input=$PWD/$input
    IFS=/ read -r -a parts <<< "$input"
    for part in "${parts[@]}"; do
        case $part in
            ''|.) ;;
            ..) result=${result%/*} ;;
            *) result+=/$part ;;
        esac
    done
    printf '%s\n' "${result:-/}"
}
