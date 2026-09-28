#!/bin/bash

root="$1"
name="$2"
template="$3/templates/cpp"

cd "$root"
mkdir -p "./include/$name"
mkdir "./src"
mkdir "./test"
mkdir "./exe"

cp -t "./" "$template/CMakeLists.txt"
sed -i 's/TEMPNAME/'"$name"'/g' "./CMakeLists.txt"
cp -t "exe" "$template/exe/main.cc"
cp -t "test" "$template/test/main.cc"
