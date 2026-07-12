#!/bin/bash

root="$1"
metaFile="$root/questions.csv"
[[ -f "$metaFile" ]] || touch "$metaFile"
[[ -w "$metaFile" ]] || return 1

function add {
    uuid="$(uuidgen)"
    vim "$root/$uuid"
    [[ -f "$root/$uuid" ]] || return 1
    # uuid, createdAt, asnwered 
    echo "$uuid,$(date '+%s'),false" >> "$metaFile"
}

function get_sorted {
    now="$(date '+%s')"
    (( now += 1 ))
    min=0
    prev=0
    nextId="0"
    result=""
    i=0
    while (( $i < $1 )); do
	min="$now"
	nextId=""
        while IFS=, read -r uuid createdAt answered; do
            [[ $answered == "true" ]] && continue
	    (( diff=$now - createdAt ))
            if (( $diff < $min && $diff > $prev)); then
		min="$diff"
                nextId="$uuid"
            fi
        done < "$metaFile"
        [[ "$nextId" ]] || break
	prev="$min"

	q="$(cat "$root/$nextId")"
	if [[ ${#q} -gt 80 ]]; then
            q="${q:0:77}..."
	fi
        result="$result$q\n"
	(( i+= 1 ))
    done
    printf "$result"
}

#add
get_sorted 2
