#################################################################################
# ESP32-C3 Minimal OS - Root CMakeLists.txt
#
# Ce fichier configure le build avec ESP-IDF tout en utilisant notre propre
# code de boot et linker script personnalisés.
#
# Usage:
#   1. Source ESP-IDF: source $IDF_PATH/export.sh
#   2. Configure: idf.py set-target esp32c3
#   3. Build: idf.py build
#   4. Flash: idf.py -p /dev/ttyUSB0 flash monitor
#################################################################################

cmake_minimum_required(VERSION 3.16)

# Définir le target avant d'inclure ESP-IDF
set(IDF_TARGET "esp32c3")

# Nom du projet
set(PROJECT_NAME "minimal_os")

#################################################################################
# Configuration pour utiliser notre propre startup et linker
#################################################################################

# Désactiver le bootloader standard ESP-IDF (optionnel - on peut le garder)
# set(BOOTLOADER_BUILD 1)

# Composants additionnels à inclure
set(EXTRA_COMPONENT_DIRS
    "${CMAKE_SOURCE_DIR}/kernel"
    "${CMAKE_SOURCE_DIR}/components"
)

#################################################################################
# Inclure le système de build ESP-IDF
#################################################################################
include($ENV{IDF_PATH}/tools/cmake/project.cmake)

# Déclarer le projet
project(${PROJECT_NAME})

#################################################################################
# Configuration post-projet
#################################################################################

# S'assurer que notre code ASM est compilé avec les bons flags
set(CMAKE_ASM_FLAGS "${CMAKE_ASM_FLAGS} -march=rv32imc -mabi=ilp32")

# Afficher la configuration
message(STATUS "")
message(STATUS "===========================================")
message(STATUS "  ESP32-C3 Minimal OS Build Configuration")
message(STATUS "===========================================")
message(STATUS "Target: ${IDF_TARGET}")
message(STATUS "Project: ${PROJECT_NAME}")
message(STATUS "Build type: ${CMAKE_BUILD_TYPE}")
message(STATUS "===========================================")
message(STATUS "")
