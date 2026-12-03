message(STATUS "Checking for LLVM and Clang...")

# If user provided a path to llvm-config executable use it to detect
# LLVM Version and appropriate CMake module path
if(NOT "${LLVM_CONFIG_PATH}" STREQUAL "")
    # Get LLVM prefix
    message(STATUS "Using llvm-config from ${LLVM_CONFIG_PATH}")
    set(LIBCLANG_LLVM_CONFIG_EXECUTABLE ${LLVM_CONFIG_PATH})
    set(LLVM_CONFIG_BINARY ${LLVM_CONFIG_PATH})
    execute_process(COMMAND ${LLVM_CONFIG_PATH} --prefix
            OUTPUT_VARIABLE LLVM_PREFIX OUTPUT_STRIP_TRAILING_WHITESPACE)
    set(LLVM_CMAKE_DIR "${LLVM_PREFIX}/lib/cmake/llvm")

    list(APPEND CMAKE_MODULE_PATH ${LLVM_DIR})

    # Get LLVM version
    execute_process(COMMAND ${LLVM_CONFIG_PATH} --version
            OUTPUT_VARIABLE LLVM_VERSION_STR OUTPUT_STRIP_TRAILING_WHITESPACE)

    string(REGEX MATCH "^([0-9]+)\\.([0-9]+)\\.(.+)"
            LLVM_VERSION_MATCH ${LLVM_VERSION_STR})
    set(LLVM_VERSION ${CMAKE_MATCH_1})
    set(LLVM_VERSION_MAJOR ${CMAKE_MATCH_1})
    set(LLVM_VERSION_MINOR ${CMAKE_MATCH_2})
endif()

if("${LLVM_VERSION_MINOR}" STREQUAL "")
    if("${LLVM_VERSION}" STRGREATER_EQUAL "18")
        set(LLVM_VERSION_MINOR "1")
    else()
        set(LLVM_VERSION_MINOR "0")
    endif()
endif()

if(NOT "${LLVM_VERSION}" STREQUAL "" AND NOT "${LLVM_VERSION_MINOR}" STREQUAL "")
    set(LLVM_VERSION "${LLVM_VERSION}.${LLVM_VERSION_MINOR}")
endif()

find_package(LLVM ${LLVM_VERSION} CONFIG REQUIRED)

list(APPEND CMAKE_MODULE_PATH ${LLVM_CMAKE_DIR})
include(AddLLVM)

message(STATUS "Found LLVM ${LLVM_PACKAGE_VERSION}")
message(STATUS "Using LLVMConfig.cmake from: ${LLVM_CMAKE_DIR}")
message(STATUS "LLVM library dir: ${LLVM_LIBRARY_DIR}")

if(NOT LLVM IN_LIST LLVM_AVAILABLE_LIBS)
    set(LINK_LLVM_SHARED NO)
endif()

if(MSVC)
    # Match the static LLVM and Clang component libraries used by this build.
    set(LINK_LLVM_SHARED NO)
    add_compile_definitions(CLANG_BUILD_STATIC LLVM_BUILD_STATIC)
endif(MSVC)

if(MSVC AND LLVM_VERSION_MAJOR GREATER_EQUAL 23)
    # Use Clang's exported dependency graph for the static LibTooling link.
    find_package(Clang ${LLVM_VERSION_MAJOR}.${LLVM_VERSION_MINOR}.${LLVM_VERSION_PATCH}
                 EXACT REQUIRED CONFIG HINTS "${LLVM_CMAKE_DIR}/../clang")
    set(LIBTOOLING_LIBS clangTooling)
elseif(LINK_LLVM_SHARED)
    set(LIBTOOLING_LIBS clang-cpp LLVM)
else()
    set(LIBTOOLING_LIBS
            clangLex
            clangFrontend
            clangSerialization
            clangDriver
            clangParse
            clangSema
            clangSupport
            clangAnalysis
            clangAST
            clangBasic
            clangEdit
            clangLex
            clangTooling
            LLVMipo
            LLVMScalarOpts
            LLVMInstCombine
            LLVMTransformUtils
            LLVMAnalysis
            LLVMTarget
            LLVMOption
            LLVMMCParser
            LLVMMC
            LLVMObject
            LLVMBitReader
            LLVMCore
            LLVMSupport)
    if(${LLVM_PACKAGE_VERSION} VERSION_LESS "15.0")
        list(REMOVE_ITEM LIBTOOLING_LIBS clangSupport)
    else()
        list(APPEND LIBTOOLING_LIBS
                LLVMWindowsDriver
                LLVMWindowsManifest)
    endif()
    if(${LLVM_PACKAGE_VERSION} VERSION_GREATER_EQUAL "16.0")
        list(APPEND LIBTOOLING_LIBS clangASTMatchers)
    endif()
    if(MSVC)
        if(${LLVM_PACKAGE_VERSION} VERSION_GREATER_EQUAL "18.1")
            list(APPEND LIBTOOLING_LIBS clangAPINotes)
        endif()
        if(${LLVM_PACKAGE_VERSION} VERSION_GREATER_EQUAL "22.1")
            list(APPEND LIBTOOLING_LIBS clangOptions
                                        clangAnalysisLifetimeSafety
                                        LLVMPlugins)
        endif()        
    endif(MSVC)
endif()

if("${LIBTOOLING_LIBS}" STREQUAL "")
    message(FATAL_ERROR "Failed to find LibTooling libraries!")
else()
    message(STATUS "Found LibTooling libraries: ${LIBTOOLING_LIBS}")
endif()

if(APPLE OR (LLVM_VERSION_MAJOR GREATER_EQUAL 16))
    set(CMAKE_CXX_STANDARD_INCLUDE_DIRECTORIES
            ${CMAKE_CXX_IMPLICIT_INCLUDE_DIRECTORIES})
endif()
