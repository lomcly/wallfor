cmake_minimum_required(VERSION 3.24)
project(Wallfor VERSION 0.1.0 LANGUAGES CXX)

find_package(Qt6 6.8 REQUIRED COMPONENTS Quick QuickControls2 WebEngineQuick WebEngineCore Concurrent Network)
find_program(CARGO_EXECUTABLE cargo REQUIRED)
find_package(Threads REQUIRED)
find_package(PkgConfig REQUIRED)
pkg_check_modules(XCB REQUIRED IMPORTED_TARGET xcb)
qt_standard_project_setup()

set(CARGO_TARGET_DIR "${CMAKE_CURRENT_BINARY_DIR}/cargo")
set(CORE_LIBRARY "${CARGO_TARGET_DIR}/release/libwallfor.a")
file(GLOB_RECURSE CORE_SOURCES CONFIGURE_DEPENDS src/*.rs config/*.toml)
add_custom_command(
    OUTPUT "${CORE_LIBRARY}"
    COMMAND "${CMAKE_COMMAND}" -E env "CARGO_TARGET_DIR=${CARGO_TARGET_DIR}"
            "${CARGO_EXECUTABLE}" build --lib --release --locked
    DEPENDS Cargo.toml Cargo.lock ${CORE_SOURCES}
    WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
    VERBATIM
)
add_custom_target(wallfor-core-build DEPENDS "${CORE_LIBRARY}")

qt_add_executable(wallfor src/ui/bridge/main.cpp src/ui/bridge/bridge.cpp src/ui/bridge/bridge.h
    src/ui/bridge/sitecookies.cpp src/ui/bridge/sitecookies.h
    src/ui/bridge/traffic.cpp src/ui/bridge/traffic.h
    src/ui/bridge/desktopwindows.cpp src/ui/bridge/desktopwindows.h)
add_dependencies(wallfor wallfor-core-build)
target_compile_features(wallfor PRIVATE cxx_std_17)
target_link_libraries(wallfor PRIVATE Qt6::Quick Qt6::QuickControls2 Qt6::WebEngineQuick
    Qt6::Concurrent Qt6::Network Qt6::WebEngineCore "${CORE_LIBRARY}" Threads::Threads PkgConfig::XCB ${CMAKE_DL_LIBS} m)
file(GLOB_RECURSE QML_FILES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/src/ui/qml/*.qml"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/ui/qml/*.js" "${CMAKE_CURRENT_SOURCE_DIR}/src/ui/qml/qmldir")
qt_add_resources(wallfor wallfor-ui PREFIX "/" BASE src/ui/qml FILES ${QML_FILES})

qt_add_resources(wallfor wallfor-brand PREFIX "/brand" BASE assets/logos FILES assets/logos/wallfor.png)

install(TARGETS wallfor RUNTIME DESTINATION libexec)
install(PROGRAMS assets/wallfor-launcher DESTINATION bin RENAME wallfor)
install(FILES assets/wallfor.desktop DESTINATION share/applications)
install(FILES assets/logos/wallfor.png DESTINATION share/icons/hicolor/128x128/apps)
