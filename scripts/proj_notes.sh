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
    #[[ "$1" =~ [c] ]]
}

function print_screen {
    for (( i=0; i < Y; i+=1 )); do
	(( idx=i * X ))
	echo "${screen:$idx:$X}"
    done
}

prev=0
selected=0
next=1
[[ ${#names[@]} == 1 ]] && next=0
function home_handler {
    (( pad=X/5 ))

    if [[ $1 == $'\e[A' ]]; then
	selected=$prev
    elif [[ $1 == $'\e[B' ]]; then
	selected=$next
    elif (( ${#cmd} < $X - 8 )); then
	cmd="$cmd$c"
    fi

    printf '\e[Hsearch: %s\n%s' "$cmd" "------"
    j=0
    i=3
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

    printf '\e[H'
}

function note_handler {
    :;
}

printf '\e[2J'
home_handler ''
while IFS= read -r -s -N 1 c; do
    [[ "$c" == $'\e' ]] && read -r -s -N 2 && c="$c$REPLY"
    printf '\e[2J'
    if [[ "$state" == 'home' ]]; then
	home_handler "$c"
    elif [[ "$state" == 'note' ]]; then
	note_handler "$c"
    fi
done
