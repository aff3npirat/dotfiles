#!/bin/bash

declare -a names blocks headings csvLine
declare -a -i headingIdxs
declare -i csvIdx blockIdx xPos yPos cursorOffset renderBegin renderLength lineOffset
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
	case "$line" in
	    '!['*']') {
		headings+=("${line:2:-1}")
		if [[ ${#headings[*]} == '1' && ! "$block" ]]; then  #special case first section
		    headingIdxs+=(0)
		    continue
		else
		    (( headingIdxs+=(${#blocks[*]} + 1) ))
		fi
	    };&
	    '---') {
	        blocks+=("$block")
		block=""
		continue
	    };;
	esac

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
	xPos=0
	yPos=0
	lineOffset=0
	get_render_offset
	note_handler ''
	return
    elif [[ "$1" != *$'\e'* ]]; then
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

function get_render_offset {
    renderBegin=0
    renderLength=0
    i=0
    while IFS= read -sr line; do
	for (( len=${#line} + 1; len > 0; len-=X )); do
	    min=$len
	    (( min > X )) && min=$X
	    if (( i < lineOffset )); then
		(( renderBegin+=min ))
	    else
		(( renderLength+=min ))
	    fi
	    (( i+=1 ))
	    (( i - lineOffset == Y - 1 )) && return 
	done
    done <<< "${blocks[blockIdx]}"
}

# scroll down (increase offset)
function inc_render_offset {
    IFS= read -sr line <<< "${blocks[blockIdx]:renderBegin+renderLength}"
    (( renderLength+=${#line} ))
    IFS= read -sr line <<< "${blocks[blockIdx]:renderBegin}"
    (( renderLength-=${#line} ))
    (( renderBegin+=${#line} + 1 ))
}

# scroll up (decrease offset)
function dec_render_offset {
    IFS=$'\n' blockLines=(${| REPLY="${blocks[blockIdx]:renderBegin:renderLength}"; })
    line="${blockLines[@]: -1:1}"
    (( renderLength-=${#line} ))
    IFS=$'\n' blockLines=(${| REPLY="${blocks[blockIdx]::renderBegin}"; })
    line="${blockLines[@]: -1:1}"
    (( renderLength+=${#line} ))
    (( renderBegin-=${#line} + 1 ))
}

function char_pos {
    #IFS='[;' read -sp $'\e[6n' -d 'R' _ xPos yPos > /dev/tty
    #(( yPos-=2 ))  # subtract heading + index offset  

    (( numChar=yPos*X + xPos ))
    cursorOffset=0
    while IFS= read -sr line; do
	len=${#line}
	(( cursorOffset+=len ))
	(( len < X )) && len="$X"
	(( numChar-=len ))
	(( numChar <= 0 )) && {
	    (( cursorOffset-=X - xPos ))
	    break
	}
    done <<< "${blocks[blockIdx]:renderBegin:renderLength}"
}

function note_nav_input {
    case "$1" in
	$'\e[1;5C') (( blockIdx < ${#blocks[*]} - 1 )) && {
	    (( blockIdx+=1 ))
	    lineOffset=0
	    get_render_offset 
	};;
	$'\e[1;5D') (( blockIdx > 0 )) && {
	    (( blockIdx-=1 ))
	    lineOffset=0
	    get_render_offset 
	};;
	$'\e[1;5A') (( lineOffset > 0 )) && {
	    (( lineOffset-=1 ))
	    dec_render_offset 
	};;
	$'\e[1;5B') (( renderBegin+renderLength < ${#blocks[blockIdx]} )) && {
	    (( lineOffset+=1 ))
	    inc_render_offset
	};;
	$'\e[C') (( xPos < X - 1 )) && (( xPos+=1 ));;	
	$'\e[D') (( xPos > 0 )) && (( xPos-=1 ));;
	$'\e[B') (( yPos < Y - 2 )) && (( yPos+=1 ));;
	$'\e[A') (( yPos > 0 )) && (( yPos-=1 ));;
	[a-zA-Z]) blocks[blockIdx]="${blocks[blockIdx]:0:cursorOffset}$1${blocks[blockIdx]:cursorOffset}";;
    esac
}

function note_insert_input {
    :;
}

function note_handler {	
    note_nav_input "$1"
    char_pos
    headerLine="offset: $renderBegin | length: $renderLength"
    printf '\e[2J\e[H%s' "$headerLine"
    printf '\e[2;0H%s' "${blocks[blockIdx]:renderBegin:renderLength-1}"

    for (( i=2; i <= Y; i+=1 )); do
	heading="${headings[i-2]}         "
	printf '\e[%s;0H\e[12@%s' "$i" "${heading:0:9}|  "
    done
    printf '\e[%s;%sH' "$(( yPos + 1 ))" "$(( xPos + 1 ))"
}

get_names
printf '\e[2J'
home_handler ''
while IFS= read -r -s -N 1 c; do
    is_invalid "$c" && continue
    [[ "$c" == $'\e' ]] && { read -rs -N 5 -t 0.001; c="$c$REPLY"; }
    printf '\e[2J'
    if [[ "$state" == 'home' ]]; then
	home_handler "$c"
    elif [[ "$state" == 'note' ]]; then
	note_handler "$c"
    fi
done
