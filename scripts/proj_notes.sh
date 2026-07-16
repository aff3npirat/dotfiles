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
    (( left=$1*$X + $2 ))
    (( right=$left + ${#3} ))
    screen="${screen:0:$left}$3${screen:$right}"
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

    fill_screen ' '
    set_screen 0 0 "search: $cmd"
    set_screen 1 0 "-------"
    i=2
    while IFS= read -s -r -d ',' p && (( $i < Y )); do
	(( $selected == i-2 )) && p=">$p"
	set_screen i pad "$p"
	(( i+=1 ))
    done <<< "$(get_projects)"
}

function note_handler {
    :;
}

home_handler ''
clear
print_screen
while IFS= read -r -s -n 1 c; do
    is_invalid "$c" && continue
    [[ "$c" == $'\e' ]] && read -r -s -n 2 cc && c="$c$cc"
    if [[ "$state" == 'home' ]]; then
	home_handler "$c"
    elif [[ "$state" == 'note' ]]; then
	note_handler "$c"
    fi
    clear
    print_screen
done
