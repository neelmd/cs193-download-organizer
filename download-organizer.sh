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

planned=0
moved=0
skipped=0
failed=0

if $apply; then
    for category in Documents Images Archives Other; do
        if ! mkdir -p -- "$folder/$category"; then
            printf 'Failed: could not create category folder: %s\n' "$folder/$category" >&2
            ((failed++))
        fi
    done
    if ((failed > 0)); then
        printf 'Summary: moved=0 skipped=0 failed=%d\n' "$failed"
        exit 1
    fi
fi

choose_category() {
    local filename=$1
    local basename=${filename##*/}
    local extension=

    if [[ "$basename" == *.* && "$basename" != .* ]]; then
        extension=${basename##*.}
    fi
    extension=$(printf '%s' "$extension" | tr '[:upper:]' '[:lower:]')

    case "$extension" in
        pdf|txt|doc|docx|ppt|pptx)
            printf 'Documents'
            ;;
        png|jpg|jpeg|gif)
            printf 'Images'
            ;;
        zip|tar|gz)
            printf 'Archives'
            ;;
        *)
            printf 'Other'
            ;;
    esac
}

while IFS= read -r -d '' source; do
    name=${source##*/}

    if [[ "$name" == .* ]]; then
        continue
    fi

    category=$(choose_category "$name")
    destination=$folder/$category/$name

    if [[ -e "$destination" || -L "$destination" ]]; then
        if $apply; then
            printf 'Skipped: %s (destination already exists)\n' "$name"
        else
            printf 'Skipped (destination exists): %s -> %s\n' "$name" "$folder/$category/$name"
        fi
        ((skipped++))
        continue
    fi

    if $apply; then
        if ! mkdir -p -- "$folder/$category"; then
            printf 'Failed: %s (could not create %s)\n' "$name" "$folder/$category" >&2
            ((failed++))
            continue
        fi

        if mv -n -- "$source" "$destination"; then
            if [[ -e "$source" ]]; then
                if [[ -e "$destination" || -L "$destination" ]]; then
                    printf 'Skipped: %s (destination appeared before move)\n' "$name"
                    ((skipped++))
                else
                    printf 'Failed: could not move %s to %s\n' "$source" "$destination" >&2
                    ((failed++))
                fi
            else
                printf 'Moved: %s -> %s\n' "$name" "$destination"
                ((moved++))
            fi
        else
            printf 'Failed: could not move %s to %s\n' "$source" "$destination" >&2
            ((failed++))
        fi
    else
        printf 'Preview: %s -> %s/%s\n' "$name" "$category" "$name"
        ((planned++))
    fi
done < <(find "$folder" -mindepth 1 -maxdepth 1 -type f -print0)

if $apply; then
    printf 'Summary: moved=%d skipped=%d failed=%d\n' "$moved" "$skipped" "$failed"
    if ((failed > 0)); then
        exit 1
    fi
else
    printf 'Summary: planned=%d skipped=%d\n' "$planned" "$skipped"
fi