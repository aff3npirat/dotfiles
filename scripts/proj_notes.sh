#!/bin/bash

X=80
Y=10

state='home'
cmd=""
screen=""

function is_invalid {
    [[ "$1" == "" ]] && return  # special case 'Enter'
    #[[ "$1" =~ [c] ]]
}

function fill_screen {
    for (( i=0; i < X*Y; i+=1 )); do
	screen="$screen$1"
    done
}

# Usage: set_screen IDX_Y IDX_X STR
function set_screen {
    printf "\e[$1;$2H$3"
}

function print_screen {
    for (( i=0; i < Y; i+=1 )); do
	(( idx=i * X ))
	echo "${screen:$idx:$X}"
    done
}

function get_projects {
    echo "ProjA,ProjB,ProjC,ProjD"
}

selected=0
function home_handler {
    (( pad=X/5 ))
    (( length=X - pad*2 ))

    if [[ $1 == $'\e[A' ]]; then
	(( selected > 0 )) && (( selected-=1 ))
    elif [[ $1 == $'\e[B' ]]; then
	(( selected <= Y-2 )) && (( selected+=1 ))
    elif (( ${#cmd} < $X - 8 )); then
	cmd="$cmd$c"
    fi

    printf '\e[Hsearch: %s\n%s' "$cmd" "------"
    i=2
    while IFS= read -s -r -d ',' p && (( $i < Y )); do
	(( $selected == i-2 )) && p=">$p"
	printf '\e[%s;%sH%s' "$i" "$pad" "$p"
	(( i+=1 ))
    done <<< "$(get_projects)"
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
