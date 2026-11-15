#!/bin/bash

root="$1"
name="$2"
template="$3/templates/cpp"

cd "$root"
# root level
cp -t "./" "$template/CMakeLists.txt"
sed -i 's/TEMPNAME/'"$name"'/g' "./CMakeLists.txt"

mkdir -p "./include/$name"
mkdir "./src"

# tests
mkdir "./test"
cp -t "test" "$template/test/main.cc"

# executables (not tests)
mkdir "./exe"
cp -t "exe" "$template/exe/main.cc"

# dependencies
mkdir "./deps"
cp -t "./deps" "$template/deps/CMakeLists.txt"
(cd "./deps"; git clone '--origin=RO-origin' 'https://github.com/aff3npirat/UTS.git')
