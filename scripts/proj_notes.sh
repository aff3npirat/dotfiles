#!/bin/bash

mapfile names
exec 3>&1
exec </dev/tty >/dev/tty

X=80
Y=20

state='home'
cmd=""

function is_invalid {
    [[ "$1" == "" ]] && return  # special case 'Enter'
    [[ "$1" =~ ['*'] ]]
}

function print_screen {
    for (( i=0; i < Y; i+=1 )); do
	(( idx=i * X ))
	echo "${screen:$idx:$X}"
    done
}

declare prev selected next
function home_handler {
    (( pad=X/5 ))

    if [[ "$1" == $'\e[A' ]]; then
	selected=$prev
    elif [[ "$1" == $'\e[B' ]]; then
	selected=$next
    else
	selected=0
	if [[ "$1" == $'\177' ]]; then
	    cmd="${cmd:0:-1}"
	elif (( ${#cmd} < $X - 8 )); then
	    cmd="$cmd$c"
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

	(( j < selected )) && {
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

function note_handler {
    :;
}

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
