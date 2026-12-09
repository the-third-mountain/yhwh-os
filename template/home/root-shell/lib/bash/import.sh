# Shell modules are readable .sh files. Bare names search PATH in order.
builtin unalias import 2>/dev/null || :
import() {
    local _import_name=${1-} _import_dir _import_file
    local -a _import_paths
    if [[ -z $_import_name || $_import_name == .sh ]]; then
        printf 'Usage: import NAME[.sh] [ARG ...]\n' >&2
        return 2
    fi
    shift

    if [[ $_import_name == */* ]]; then
        if [[ $_import_name == *.sh && -f $_import_name && -r $_import_name ]]; then
            builtin source "$_import_name" "$@"
            return
        fi
    else
        IFS=: read -r -a _import_paths <<< "${PATH-}:"
        for _import_dir in "${_import_paths[@]}"; do
            _import_file=${_import_dir:-.}/${_import_name%.sh}.sh
            if [[ -f $_import_file && -r $_import_file ]]; then
                builtin source "$_import_file" "$@"
                return
            fi
        done
    fi

    printf 'import: %s: no readable .sh module\n' "$_import_name" >&2
    return 1
}

_import_files() (
    unset GLOBIGNORE
    set +f
    shopt -s nullglob dotglob
    shopt -u failglob
    local directory file
    local -a paths
    IFS=: read -r -a paths <<< "${PATH-}:"
    for directory in "${paths[@]}"; do
        for file in "${directory:-.}/$1"*.sh; do
            [[ -f $file && -r $file && ${file##*/} != .sh ]] && printf '%s\0' "$file"
        done
    done
)

_import_complete() {
    local file name
    local -A seen=()
    COMPREPLY=()
    (( COMP_CWORD == 1 )) || return 0
    while IFS= read -r -d '' file; do
        name=${file##*/}
        name=${name%.sh}
        [[ ${seen[$name]+x} ]] && continue
        seen[$name]=1
        COMPREPLY+=("$name")
    done < <(_import_files "$2")
}

complete -o filenames -F _import_complete import
