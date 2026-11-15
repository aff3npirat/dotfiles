cmake_minimum_required(VERSION 3.20)

project(TEMPNAME Languages CXX)

# set compile options
if ("${CMAKE_CXX_COMPILER_ID}" STREQUAL "Clan")
    set(TEMPNAME-compile-options
	-Weverything
    )
elseif ("${CMAKE_CXX_COMPILER_ID}" STREQUAL "GNU")
    set(TEMPNAME-compile-options
	-Wall
    )
endif ()

# dependecies
add_subdirectory(deps EXCLUDE_FROM_ALL)

# collect source files
file(GLOB_RECURSIVE TEMPNAME-lib-files src/*.cc)

# add library target
add_library(TEMPNAME-lib ${TEMPNAME-lib-files})
target_include_directories(TEMPNAME-lib PUBLIC include)
target_compile_options(TEMPNAME-lib PRIVATE ${TEMPNAME-compile-options})

# add executables
file(GLOB_RECURSIVE TEMPNAME-files exe/*.cc)
add_executable(TEMPNAME ${TEMPNAME-files})
target_compile_options(TEMPNAME PRIVATE ${TEMPNAME-compile-options})
target_link_libraries(TEMPNAME
    TEMPNAME-lib
)

# add test
file(GLOB_RECURSIVE TEMPNAME-test-files test/*.cc)
add_executable(TEMPNAME-test ${TEMPNAME-test-files})
target_compile_options(TEMPNAME-test PRIVATE ${TEMPNAME-compile-options})
target_link_libraries(TEMPNAME-test
    TEMPNAME-lib
    testsuite
)
