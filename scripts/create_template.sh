#!/bin/bash

temp_source="$HOME/dotfiles/templates/"
target="$temp_source/$1.sh"
name="$2"

if [[ -f "$target" ]]; then
    mkdir "./$name"
    . "$target" "./$name" "$name" "$temp_source"
else
    echo "Could not find template $target"
    exit 1
fi

exit 0
