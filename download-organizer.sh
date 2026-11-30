#!/usr/bin/env bash

usage() {
    cat <<'EOF'
Usage: download-organizer.sh [--apply] [--interactive] <folder>
       download-organizer.sh --undo <folder>
       download-organizer.sh --help

Sort files in <folder> into extension-based categories.
By default, preview planned moves without changing files.
Interactive terminals can edit the default extension mappings.

Options:
  --apply        Move files instead of previewing
  --interactive  Prompt for category mappings, including when input is piped
  --undo         Undo the latest recorded apply run
  --help         Show this help text

Move history is appended to .download-organizer.log inside <folder>.
EOF
}

error() {
    printf 'Error: %s\n' "$1" >&2
    printf 'Try --help for usage.\n' >&2
    exit 2
}

folder=
apply=false
undo=false
interactive=false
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
            --undo)
                if $undo; then
                    error "--undo may only be specified once"
                fi
                undo=true
                ;;
            --interactive)
                if $interactive; then
                    error "--interactive may only be specified once"
                fi
                interactive=true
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
    if [[ -n "$folder" ]] || $apply || $undo || $interactive || $end_options; then
        error "--help cannot be combined with other arguments"
    fi
    usage
    exit 0
fi

if $apply && $undo; then
    error "--apply and --undo cannot be combined"
fi
if $undo && $interactive; then
    error "--undo and --interactive cannot be combined"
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
folder=$(cd -- "$folder" && pwd -P) || error "could not resolve folder path"

log_file=$folder/.download-organizer.log

encode_log_path() {
    local value=$1
    # Escape record delimiters so unusual filenames stay on one log line.
    value=${value//%/%25}
    value=${value//$'\t'/%09}
    value=${value//$'\n'/%0A}
    value=${value//$'\r'/%0D}
    encoded_log_path=$value
}

decode_log_path() {
    local value=$1
    value=${value//%0D/$'\r'}
    value=${value//%0A/$'\n'}
    value=${value//%09/$'\t'}
    value=${value//%25/%}
    decoded_log_path=$value
}

append_move_event() {
    local event=$1
    local run_id=$2
    local source=$3
    local destination=$4

    encode_log_path "$source"
    local encoded_source=$encoded_log_path
    encode_log_path "$destination"
    local encoded_destination=$encoded_log_path
    printf '%s\t%s\t%s\t%s\n' "$event" "$run_id" "$encoded_source" "$encoded_destination" >> "$log_file"
}

load_move_history() {
    local event run_id encoded_source encoded_destination source destination run_index i
    if [[ -L "$log_file" || ! -f "$log_file" || ! -r "$log_file" ]]; then
        error "no readable move log found at $log_file"
    fi

    # Replay the append-only log to reconstruct runs and completed restores.
    while IFS=$'\t' read -r event run_id encoded_source encoded_destination; do
        [[ -z "$event" ]] && continue
        case "$event" in
            M|V)
                if [[ -z "$run_id" || -z "$encoded_source" || -z "$encoded_destination" ]]; then
                    error "move log contains an incomplete record: $log_file"
                fi
                decode_log_path "$encoded_source"
                source=$decoded_log_path
                decode_log_path "$encoded_destination"
                destination=$decoded_log_path
                if [[ "$event" == M ]]; then
                    record_logged_move "$run_id" "$source" "$destination"
                else
                    mark_logged_move_restored "$run_id" "$source" "$destination"
                fi
                ;;
            U)
                mark_logged_run_done "$run_id"
                ;;
            *)
                error "unrecognized event in move log: $log_file"
                ;;
        esac
    done < "$log_file"
}

record_logged_move() {
    local run_id=$1 source=$2 destination=$3 i found=false
    for ((i=0; i<${#run_ids[@]}; i++)); do
        if [[ "${run_ids[i]}" == "$run_id" ]]; then
            found=true
            break
        fi
    done
    if ! $found; then
        run_ids+=("$run_id")
        run_done+=(false)
    fi
    move_run_ids+=("$run_id")
    all_sources+=("$source")
    all_destinations+=("$destination")
    all_restored+=(false)
}

mark_logged_move_restored() {
    local run_id=$1 source=$2 destination=$3 i
    for ((i=${#all_sources[@]} - 1; i >= 0; i--)); do
        if [[ "${move_run_ids[i]}" == "$run_id" &&
              "${all_sources[i]}" == "$source" &&
              "${all_destinations[i]}" == "$destination" ]]; then
            all_restored[i]=true
            break
        fi
    done
}

mark_logged_run_done() {
    local run_id=$1 i
    for ((i=0; i<${#run_ids[@]}; i++)); do
        if [[ "${run_ids[i]}" == "$run_id" ]]; then
            run_done[i]=true
            break
        fi
    done
}

select_latest_undo_run() {
    local i
    if ((${#run_ids[@]} == 0)); then
        error "no recorded moves to undo in $log_file"
    fi

    for ((i=${#run_ids[@]} - 1; i >= 0; i--)); do
        if ! ${run_done[i]}; then
            latest_run=${run_ids[i]}
            break
        fi
    done
    if [[ -z "$latest_run" ]]; then
        return 1
    fi
    for ((i=0; i<${#all_sources[@]}; i++)); do
        if [[ "${move_run_ids[i]}" == "$latest_run" ]]; then
            sources+=("${all_sources[i]}")
            destinations+=("${all_destinations[i]}")
            restored+=("${all_restored[i]}")
        fi
    done
    return 0
}

restore_logged_move() {
    local source=$1 destination=$2 was_restored=$3

    if $was_restored; then
        printf 'Skipped: already restored %s\n' "$source"
        ((skipped++))
    elif [[ -e "$source" || -L "$source" ]]; then
        if [[ -e "$destination" || -L "$destination" ]]; then
            printf 'Skipped: cannot restore %s; source path already exists\n' "$source" >&2
            ((skipped++))
            ((failed++))
        elif ! append_move_event V "$latest_run" "$source" "$destination"; then
            printf 'Failed: could not record restored file %s\n' "$source" >&2
            ((failed++))
        else
            printf 'Skipped: already restored %s\n' "$source"
            ((skipped++))
        fi
    elif [[ ! -e "$destination" && ! -L "$destination" ]]; then
        printf 'Failed: neither moved file nor original exists: %s\n' "$source" >&2
        ((failed++))
    elif mv -n -- "$destination" "$source" && [[ ! -e "$destination" ]]; then
        if append_move_event V "$latest_run" "$source" "$destination"; then
            printf 'Restored: %s\n' "$source"
            ((undone++))
        else
            printf 'Failed: restored %s but could not update the move log\n' "$source" >&2
            ((failed++))
        fi
    elif [[ -e "$source" || -L "$source" ]]; then
        printf 'Skipped: cannot restore %s; source path appeared during undo\n' "$source" >&2
        ((skipped++))
        ((failed++))
    else
        printf 'Failed: could not restore %s from %s\n' "$source" "$destination" >&2
        ((failed++))
    fi
}

finish_undo_run() {
    if ((failed == 0)); then
        if ! printf 'U\t%s\n' "$latest_run" >> "$log_file"; then
            printf 'Failed: could not mark run %s as undone in the move log\n' "$latest_run" >&2
            ((failed++))
        fi
    fi
    printf 'Summary: undone=%d skipped=%d failed=%d\n' "$undone" "$skipped" "$failed"
    if ((failed > 0)); then
        return 1
    fi
}

undo_latest_run() {
    local i
    local latest_run= undone=0 skipped=0 failed=0
    local -a run_ids=() run_done=() move_run_ids=() all_sources=() all_destinations=() all_restored=()
    local -a sources=() destinations=() restored=()

    load_move_history
    if ! select_latest_undo_run; then
        printf 'All recorded runs have already been undone.\n'
        return 0
    fi

    printf 'Undoing run %s in %s\n' "$latest_run" "$folder"
    # Restore in reverse order, matching the order in which files were moved.
    for ((i=${#sources[@]} - 1; i >= 0; i--)); do
        restore_logged_move "${sources[i]}" "${destinations[i]}" "${restored[i]}"
    done

    finish_undo_run
}

if $undo; then
    if [[ -L "$log_file" ]]; then
        error "move log must not be a symbolic link: $log_file"
    fi
    undo_latest_run
    exit $?
fi

if [[ -L "$log_file" || -d "$log_file" ]]; then
    error "move log path must be a regular file, not a symbolic link or directory: $log_file"
fi

categories=(Documents Images Archives Other)
extensions=(
    "pdf txt doc docx ppt pptx"
    "png jpg jpeg gif"
    "zip tar gz"
    ""
)

normalize_extensions() {
    local raw=$1 part normalized=
    local -a parts=()

    if [[ "$raw" == "-" ]]; then
        # A cleared mapping sends those extensions to Other.
        normalized_extensions=
        return 0
    fi
    if [[ -z "$raw" || "$raw" == ,* || "$raw" == *, || "$raw" == *,,* ]]; then
        return 1
    fi
    IFS=, read -r -a parts <<< "$raw"
    for part in "${parts[@]}"; do
        part=${part#"${part%%[![:space:]]*}"}
        part=${part%"${part##*[![:space:]]}"}
        part=${part#.}
        part=$(printf '%s' "$part" | tr '[:upper:]' '[:lower:]')
        if [[ -z "$part" || ! "$part" =~ ^[[:alnum:]][[:alnum:]_-]*$ ]]; then
            return 1
        fi
        case " $normalized " in
            *" $part "*) ;;
            *) normalized="${normalized:+$normalized }$part" ;;
        esac
    done
    normalized_extensions=$normalized
}

if $interactive || [[ -t 0 ]]; then
    for i in 0 1 2; do
        printf -v default_list '%s' "${extensions[i]}"
        IFS=' ' read -r -a default_parts <<< "$default_list"
        default_display=$(IFS=,; printf '%s' "${default_parts[*]}")
        printf '%s extensions [%s] (blank keeps defaults, - clears): ' \
            "${categories[i]}" "$default_display" >&2
        if ! IFS= read -r response; then
            error "could not read category mapping"
        fi
        if [[ -n "$response" ]]; then
            if ! normalize_extensions "$response"; then
                error "invalid extension list for ${categories[i]}"
            fi
            extensions[i]=$normalized_extensions
        fi
    done

    while true; do
        printf 'Additional category name (blank to finish): ' >&2
        if ! IFS= read -r category; then
            error "could not read additional category name"
        fi
        [[ -z "$category" ]] && break
        if [[ "$category" == .* || "$category" == "." || "$category" == ".." ||
              "$category" == */* || "$category" == "Other" ]]; then
            error "invalid or reserved category name: $category"
        fi
        for existing in "${categories[@]}"; do
            if [[ "$category" == "$existing" ]]; then
                error "category already exists: $category"
            fi
        done
        printf 'Extensions for %s (comma-separated): ' "$category" >&2
        if ! IFS= read -r response; then
            error "could not read extensions for $category"
        fi
        if ! normalize_extensions "$response" || [[ -z "$normalized_extensions" ]]; then
            error "a valid, non-empty extension list is required for $category"
        fi
        categories=("${categories[@]}" "$category")
        extensions=("${extensions[@]}" "$normalized_extensions")
    done
fi

for ((i=0; i<${#categories[@]}; i++)); do
    for extension in ${extensions[i]}; do
        for ((j=i+1; j<${#categories[@]}; j++)); do
            case " ${extensions[j]} " in
                *" $extension "*)
                    error "extension .$extension is assigned to multiple categories"
                    ;;
            esac
        done
    done
done

category_for_file() {
    local filename=$1 basename=${1##*/} extension=
    local i candidate

    if [[ "$basename" == *.* && "$basename" != .* ]]; then
        extension=${basename##*.}
    fi
    extension=$(printf '%s' "$extension" | tr '[:upper:]' '[:lower:]')
    for ((i=0; i<${#categories[@]}; i++)); do
        for candidate in ${extensions[i]}; do
            if [[ "$extension" == "$candidate" ]]; then
                selected_category=${categories[i]}
                return
            fi
        done
    done
    # Other is the fallback for both missing and unrecognized extensions.
    selected_category=Other
}

mode=preview
$apply && mode=apply
printf 'Folder: %s\nMode: %s\n' "$folder" "$mode"

planned=0
moved=0
skipped=0
failed=0
run_id="$(date +%s).$$.$RANDOM"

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

while IFS= read -r -d '' source; do
    name=${source##*/}
    [[ "$name" == .* ]] && continue

    category_for_file "$name"
    destination=$folder/$selected_category/$name
    if [[ -e "$destination" || -L "$destination" ]]; then
        if $apply; then
            printf 'Skipped: %s (destination already exists)\n' "$name"
        else
            printf 'Skipped (destination exists): %s -> %s\n' "$name" "$destination"
        fi
        ((skipped++))
        continue
    fi

    if $apply; then
        if ! mkdir -p -- "$folder/$selected_category"; then
            printf 'Failed: %s (could not create %s)\n' "$name" "$folder/$selected_category" >&2
            ((failed++))
            continue
        fi
        if ! append_move_event M "$run_id" "$source" "$destination"; then
            printf 'Failed: could not record move of %s in %s\n' "$name" "$log_file" >&2
            ((failed++))
            continue
        fi
        # Record intent before moving so an interrupted run remains recoverable.
        if mv -n -- "$source" "$destination"; then
            if [[ -e "$source" ]]; then
                if [[ -e "$destination" || -L "$destination" ]]; then
                    if append_move_event V "$run_id" "$source" "$destination"; then
                        printf 'Skipped: %s (destination appeared before move)\n' "$name"
                        ((skipped++))
                    else
                        printf 'Failed: could not update move log for %s\n' "$name" >&2
                        ((failed++))
                    fi
                else
                    printf 'Failed: could not move %s to %s\n' "$source" "$destination" >&2
                    if ! append_move_event V "$run_id" "$source" "$destination"; then
                        printf 'Failed: could not update move log for %s\n' "$name" >&2
                    fi
                    ((failed++))
                fi
            else
                printf 'Moved: %s -> %s\n' "$name" "$destination"
                ((moved++))
            fi
        else
            printf 'Failed: could not move %s to %s\n' "$source" "$destination" >&2
            if [[ -e "$source" ]] && ! append_move_event V "$run_id" "$source" "$destination"; then
                printf 'Failed: could not update move log for %s\n' "$name" >&2
            fi
            ((failed++))
        fi
    else
        printf 'Preview: %s -> %s/%s\n' "$name" "$selected_category" "$name"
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
