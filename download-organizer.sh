#!/usr/bin/env bash

usage() {
    cat <<'EOF'
Usage: download-organizer.sh [--apply] <folder>
       download-organizer.sh --help

Sort files in <folder> into Documents, Images, Archives, and Other.
By default, preview the planned moves without changing files.

Options:
  --apply  Move files instead of previewing
  --help   Show this help text
EOF
}

error() {
    printf 'Error: %s\n' "$1" >&2
    printf 'Try --help for usage.\n' >&2
    exit 2
}

folder=
apply=false
help=false
end_options=false

while (($# > 0)); do
    if $end_options; then
        if [[ -n "$folder" ]]; then
            error "unexpected argument: $1"
        fi
        folder=$1
    else
        case "$1" in
            --)
                end_options=true
                ;;
            --apply)
                if $apply; then
                    error "--apply may only be specified once"
                fi
                apply=true
                ;;
            --help)
                help=true
                ;;
            -*)
                error "unknown option: $1"
                ;;
            *)
                if [[ -n "$folder" ]]; then
                    error "unexpected argument: $1"
                fi
                folder=$1
                ;;
        esac
    fi
    shift
done

if $help; then
    if [[ -n "$folder" ]] || $apply || $end_options; then
        error "--help cannot be combined with other arguments"
    fi
    usage
    exit 0
fi

if [[ -z "$folder" ]]; then
    error "a folder path is required"
fi

if [[ ! -d "$folder" ]]; then
    error "not a directory: $folder"
fi

if [[ ! -r "$folder" || ! -x "$folder" ]]; then
    error "folder is not accessible (read/search permission required): $folder"
fi

if $apply; then
    mode=apply
else
    mode=preview
fi

printf 'Folder: %s\nMode: %s\n' "$folder" "$mode"