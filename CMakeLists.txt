cmake_minimum_required(VERSION 3.30)
project(PurvanshOptimizer VERSION 1.4.7 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(PHANTOM_REVOCATION_URL "" CACHE STRING "HTTPS URL serving the signed licence revocation list")
if(PHANTOM_REVOCATION_URL AND NOT PHANTOM_REVOCATION_URL MATCHES "^https://[A-Za-z0-9./_:-]+$")
    message(FATAL_ERROR "PHANTOM_REVOCATION_URL must be a public HTTPS file URL")
endif()
configure_file(src/licence-revocation-config.h.in licence-revocation-config.h @ONLY)

find_package(Qt6 6.8 REQUIRED COMPONENTS Quick QuickControls2 Network Concurrent)
qt_standard_project_setup(REQUIRES 6.8)

qt_add_executable(PurvanshOptimizer WIN32
    src/main.cpp src/frame-stats.cpp src/hardware-monitor.cpp src/windows-tuning.cpp src/optimizer.cpp src/optimizer.h
    src/license.cpp src/license.h src/license_pubkey.h src/desktop-wallpaper.cpp
    src/phantom-manager.cpp src/phantom-manager.h)
target_include_directories(PurvanshOptimizer PRIVATE "${CMAKE_CURRENT_BINARY_DIR}")
set_target_properties(PurvanshOptimizer PROPERTIES OUTPUT_NAME "PhantomOptimiser")
set_source_files_properties(ui/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
qt_add_qml_module(PurvanshOptimizer
    URI Purvansh.Optimizer
    QML_FILES
        ui/Theme.qml ui/Main.qml
        ui/GlassBackdrop.qml ui/PerformanceGraphic.qml ui/GamePage.qml ui/HardwarePage.qml ui/PhantomPlaybookWizard.qml
        ui/UsageBar.qml ui/SessionStats.qml
        ui/Icon.qml ui/Glow.qml ui/Brand.qml
        ui/GlassPanel.qml ui/GlassButton.qml ui/NavButton.qml ui/Field.qml
        ui/Chip.qml ui/Toast.qml ui/Toggle.qml ui/LockBanner.qml
        ui/Sparkline.qml
        ui/LoginScreen.qml ui/OverviewPage.qml ui/PowerPage.qml
        ui/ToolsPage.qml ui/LicensePage.qml ui/DebloatPage.qml ui/SettingsPage.qml
    RESOURCES ui/shaders/liquid-lens.frag.qsb
)
qt_add_resources(PurvanshOptimizer "windows_tuning" PREFIX "/" FILES src/windows-tuning.ps1 src/windows-apps.ps1 src/windows-task-bootstrap.ps1 playbooks/phantom-maximum.json)
qt_add_resources(PurvanshOptimizer "wallpaper" PREFIX "/" FILES ui/wallpaper/phantom.jpg)
target_link_libraries(PurvanshOptimizer PRIVATE
    Qt6::Quick Qt6::QuickControls2 Qt6::Network Qt6::Concurrent
)
if(WIN32)
    enable_language(RC)
    target_sources(PurvanshOptimizer PRIVATE src/app.rc)
    target_include_directories(PurvanshOptimizer PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/src")
    target_compile_definitions(PurvanshOptimizer PRIVATE NOMINMAX WIN32_LEAN_AND_MEAN)
    target_link_libraries(PurvanshOptimizer PRIVATE PowrProf bcrypt pdh advapi32 user32)
    set(presentmon "${CMAKE_CURRENT_SOURCE_DIR}/third-party/presentmon/PresentMon.exe")
    file(SHA256 "${presentmon}" presentmon_sha256)
    if(NOT presentmon_sha256 STREQUAL "364e5d98d4d134bd54dd25c22ed2ca2f4883f8bc3ed6502bee0c151e3436d30c")
        message(FATAL_ERROR "PresentMon binary failed its checksum check")
    endif()
    add_custom_command(TARGET PurvanshOptimizer POST_BUILD
        COMMAND "${CMAKE_COMMAND}" -E copy_if_different "${presentmon}" "$<TARGET_FILE_DIR:PurvanshOptimizer>/PresentMon.exe"
        VERBATIM)
    if(NOT MSVC)
        target_compile_definitions(PurvanshOptimizer PRIVATE PVOP_RESOURCE_MANIFEST)
    endif()
endif()
if(MSVC)
    target_compile_options(PurvanshOptimizer PRIVATE /utf-8 /W4)
    target_link_options(PurvanshOptimizer PRIVATE "/MANIFESTUAC:level='requireAdministrator' uiAccess='false'")
endif()

include(GNUInstallDirs)
install(TARGETS PurvanshOptimizer RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES playbooks/phantom-maximum.json DESTINATION "${CMAKE_INSTALL_DATADIR}/PhantomOptimiser/playbooks")
if(WIN32)
    install(FILES "${presentmon}" DESTINATION "${CMAKE_INSTALL_BINDIR}")
    install(FILES third-party/presentmon/LICENSE.txt DESTINATION "${CMAKE_INSTALL_BINDIR}" RENAME PresentMon-LICENSE.txt)
    qt_generate_deploy_qml_app_script(
        TARGET PurvanshOptimizer OUTPUT_SCRIPT deploy_qt NO_TRANSLATIONS
    )
    install(SCRIPT "${deploy_qt}")
    set(CPACK_GENERATOR "NSIS;WIX")
    set(CPACK_PACKAGE_NAME "Phantom Optimiser")
    set(CPACK_PACKAGE_VENDOR "Purvansh Gaming")
    set(CPACK_PACKAGE_INSTALL_DIRECTORY "Phantom Optimiser")
    set(CPACK_PACKAGE_FILE_NAME "PhantomOptimiser-${PROJECT_VERSION}-win-x64")
    set(CPACK_PACKAGE_EXECUTABLES "PhantomOptimiser;Phantom Optimiser")
    set(CPACK_NSIS_INSTALL_ROOT "$PROGRAMFILES64")
    set(CPACK_NSIS_EXECUTABLES_DIRECTORY "${CMAKE_INSTALL_BINDIR}")
    set(CPACK_NSIS_MUI_ICON "${CMAKE_CURRENT_SOURCE_DIR}/src/app.ico")
    string(CONFIGURE [=[
        DetailPrint "Downloading Phantom Manager (Atlas Manager)"
        StrCpy $0 1
        ExecWait '"$INSTDIR\@CMAKE_INSTALL_BINDIR@\PhantomOptimiser.exe" --prepare-phantom-manager' $0
        StrCmp $0 "0" +2
        DetailPrint "Phantom Manager will be available to retry from Game Mode."
    ]=] CPACK_NSIS_EXTRA_INSTALL_COMMANDS @ONLY)
    string(CONFIGURE [=[
        Delete "$INSTDIR\@CMAKE_INSTALL_BINDIR@\AtlasManager.exe"
    ]=] CPACK_NSIS_EXTRA_UNINSTALL_COMMANDS @ONLY)
    configure_file(scripts/phantom-manager-wix.xml.in phantom-manager-wix.xml @ONLY)
    set(CPACK_WIX_PATCH_FILE "${CMAKE_CURRENT_BINARY_DIR}/phantom-manager-wix.xml")
    set(CPACK_WIX_VERSION 4)
    set(CPACK_WIX_UPGRADE_GUID "26197321-754E-472F-BDC0-75F12DD9AC4C")
    set(CPACK_WIX_PRODUCT_ICON "${CMAKE_CURRENT_SOURCE_DIR}/src/app.ico")
    set(CPACK_VERBATIM_VARIABLES YES)
    include(CPack)
endif()
