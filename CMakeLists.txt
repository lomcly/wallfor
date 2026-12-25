cmake_minimum_required(VERSION 3.24)
project(Wallfor VERSION 0.1.0 LANGUAGES CXX)

find_package(Qt6 6.8 REQUIRED COMPONENTS Quick QuickControls2 WebEngineQuick WebEngineCore Concurrent Network)
find_program(CARGO_EXECUTABLE cargo REQUIRED)
find_package(Threads REQUIRED)
option(WALLFOR_X11 "Enable optional X11 window embedding" ON)
set(DESKTOP_SOURCE src/ui/bridge/desktopwindows_portable.cpp)
if(CMAKE_SYSTEM_NAME STREQUAL "Linux" AND WALLFOR_X11 AND QT_FEATURE_xcb)
    find_package(PkgConfig QUIET)
    if(PkgConfig_FOUND)
        pkg_check_modules(XCB QUIET IMPORTED_TARGET xcb)
        if(TARGET PkgConfig::XCB)
            set(DESKTOP_SOURCE src/ui/bridge/desktopwindows.cpp)
        endif()
    endif()
endif()
qt_standard_project_setup()

set(CARGO_TARGET_DIR "${CMAKE_CURRENT_BINARY_DIR}/cargo")
set(CORE_LIBRARY "${CARGO_TARGET_DIR}/release/${CMAKE_STATIC_LIBRARY_PREFIX}wallfor${CMAKE_STATIC_LIBRARY_SUFFIX}")
file(GLOB_RECURSE CORE_SOURCES CONFIGURE_DEPENDS src/*.rs src/*.ps1 config/*.toml)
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
    ${DESKTOP_SOURCE} src/ui/bridge/desktopwindows.h)
add_dependencies(wallfor wallfor-core-build)
target_compile_features(wallfor PRIVATE cxx_std_17)
target_link_libraries(wallfor PRIVATE Qt6::Quick Qt6::QuickControls2 Qt6::WebEngineQuick
    Qt6::Concurrent Qt6::Network Qt6::WebEngineCore "${CORE_LIBRARY}" Threads::Threads ${CMAKE_DL_LIBS})
if(TARGET PkgConfig::XCB)
    target_compile_definitions(wallfor PRIVATE WALLFOR_HAS_X11)
    target_link_libraries(wallfor PRIVATE PkgConfig::XCB)
endif()
if(WIN32)
    enable_language(RC)
    file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/wallfor-icon.rc"
        "IDI_ICON1 ICON DISCARDABLE \"${CMAKE_CURRENT_SOURCE_DIR}/assets/logos/wallfor.ico\"\n")
    target_sources(wallfor PRIVATE "${CMAKE_CURRENT_BINARY_DIR}/wallfor-icon.rc")
    target_link_libraries(wallfor PRIVATE ws2_32 userenv bcrypt advapi32 ntdll shell32 ole32 windowsapp)
    if(MSVC)
        target_compile_options(wallfor PRIVATE /utf-8)
    endif()
elseif(APPLE)
    target_sources(wallfor PRIVATE assets/logos/wallfor.icns)
    set_source_files_properties(assets/logos/wallfor.icns PROPERTIES MACOSX_PACKAGE_LOCATION Resources)
    set_target_properties(wallfor PROPERTIES MACOSX_BUNDLE_ICON_FILE wallfor.icns MACOSX_BUNDLE TRUE MACOSX_BUNDLE_GUI_IDENTIFIER "org.wallfor.browser")
    target_link_libraries(wallfor PRIVATE "-framework Security" "-framework CoreFoundation")
else()
    target_link_libraries(wallfor PRIVATE m)
endif()
file(GLOB_RECURSE QML_FILES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/src/ui/qml/*.qml"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/ui/qml/*.js" "${CMAKE_CURRENT_SOURCE_DIR}/src/ui/qml/qmldir")
qt_add_resources(wallfor wallfor-ui PREFIX "/" BASE src/ui/qml FILES ${QML_FILES})

qt_add_resources(wallfor wallfor-brand PREFIX "/brand" BASE assets/logos FILES assets/logos/wallfor.png)

if(WIN32 OR APPLE)
    install(TARGETS wallfor BUNDLE DESTINATION . RUNTIME DESTINATION bin)
else()
install(TARGETS wallfor RUNTIME DESTINATION libexec)
install(PROGRAMS assets/wallfor-launcher DESTINATION bin RENAME wallfor)
install(FILES assets/wallfor.desktop DESTINATION share/applications)
install(FILES assets/logos/wallfor.png DESTINATION share/icons/hicolor/128x128/apps)
install(FILES assets/logos/wallfor.svg DESTINATION share/icons/hicolor/scalable/apps)
endif()
