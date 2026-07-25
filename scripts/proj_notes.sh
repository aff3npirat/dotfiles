#!/bin/bash

declare -a names blocks headings csvLine
declare -a -i headingIdxs
declare -i csvIdx blockIdx
state='home'
cmd=''

read metaFile 
exec 3>&1
exec </dev/tty >/dev/tty

shopt -s checkwinsize; (:;:)

X="$COLUMNS"
Y="$LINES"

function get_term_size {
    X="$COLUMNS"
    Y="$LINES"
}
trap 'get_term_size' WINCH

function is_invalid {
    [[ "$1" =~ ['*'] ]]
}

function get_names {
    i=0
    while IFS=',' read -s -r name _; do
	names[i]="$name"
	(( i+= 1 ))
    done
} < "$metaFile"

function read_selected {
    local i=0
    for (( ; i <= csvIdx; i+=1 )); do
	IFS=',' read -s -r -a csvLine;
    done < "$metaFile"

    blockIdx="${csvLine[3]}"
    local fpath="${csvLine[2]}"
    local block=""
    unset blocks[@]
    unset headings[@]
    unset headingIdxs[@]
    while IFS= read -s -r line; do
	[[ "$line" == "---" ]] && {
	    blocks+=("$block")
	    block=""
	    continue
	}
 
	[[ "$line" == '!['*']' ]] && {
	    [[ "$block" || "$headings" ]] && {
		headingIdxs+=(${#blocks[*]})
		blocks+=("$block")
		headingIdxs+=(${#blocks[*]})
		block=""
	    }
	    headings+=("${line:2:-1}")
	    headingIdxs+=(${#blocks[*]})
	    continue
	}

	[[ "$line" || "$block" ]] && block="$block$line"$'\n'
    done < "$fpath"
}

declare prev next
function home_handler {
    (( pad=X/5 ))

    if [[ "$1" == $'\e[A' ]]; then
	csvIdx=$prev
    elif [[ "$1" == $'\e[B' ]]; then
	csvIdx=$next
    elif [[ "$1" == $'\n' ]]; then
	state='note'
	read_selected
	note_handler ''
	return
    else
	csvIdx=0
	if [[ "$1" == $'\177' ]]; then
	    [[ "$cmd" ]] && cmd="${cmd:0:-1}"
	elif (( ${#cmd} < $X - 8 )); then
	    cmd="$cmd$1"
	fi
    fi
 
    j=0
    i=3
    prev=0
    next=0
    printf '\e[Hsearch: %s\n%s' "$cmd" "------"
    printf '\e[3;%sH>' "$(( pad-1 ))"
    while (( i < Y+1 && j < ${#names[*]} )); do
	p="${names[j]}"
	[[ "$p" =~ $cmd ]] || {
	    (( j+=1 ))
	    continue
	}

	(( j < csvIdx )) && {
	    prev=$j
	    (( j+=1 ))
	    continue
	}

	[[ $i == 4 ]] && next=$j
	printf '\e[%s;%sH%s' "$i" "$pad" "$p"
	(( j+=1 ))
	(( i+=1 ))
    done

    printf '\e[0;%sH' "$(( ${#cmd}+9 ))"
}

declare charIdx
declare xPos yPos
function charPos {
    IFS='[;' read -sp $'\e[6n' -d 'R' _ xPos yPos > /dev/tty
    (( yPos-=2 ))  # subtract heading + index offset

    (( numChar=yPos*X + xPos ))
    charIdx=0
    while IFS= read -s line; do
	len=${#line}
	(( charIdx+=len ))
	(( len < X )) && len="$X"
	(( numChar-=len ))
	(( numChar <= 0 )) && {
	    (( charIdx-=X - xPos ))
	    break
	}
    done <<< "${blocks[blockIdx]}"
}

function note_handler {	
    if [[ "$1" == $'\e[C' ]]; then
	(( blockIdx < ${#blocks[*]} - 1 )) && (( blockIdx+=1 ))
    elif [[ "$1" == $'\e[D' ]]; then
	(( blockIdx > 0 )) && (( blockIdx-=1 ))
    else 
	blocks[blockIdx]="${blocks[blockIdx]:0:charIdx}$1${blocks[blockIdx]:charIdx}"
    fi

    charPos
    headerLine="charIdx: $charIdx | col: $xPos / row: $yPos"
    printf '\e[2J\e[H%s' "$headerLine"
    printf '\e[2;0H%b' "${blocks[blockIdx]}"

    for (( i=2; i <= Y; i+=1 )); do
	heading="${headings[i-2]}         "
	printf '\e[%s;0H\e[12@%s' "$i" "${heading:0:9}|  "
    done
}

get_names
printf '\e[2J'
home_handler ''
while IFS= read -r -s -N 1 c; do
    is_invalid "$c" && continue
    [[ "$c" == $'\e' ]] && read -r -s -N 2 && c="$c$REPLY"
    printf '\e[2J'
    if [[ "$state" == 'home' ]]; then
	home_handler "$c"
    elif [[ "$state" == 'note' ]]; then
	note_handler "$c"
    fi
done
