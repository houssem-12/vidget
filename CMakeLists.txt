cmake_minimum_required(VERSION 3.16)
project(vidget NONE)


set(APP_ID vidget.houssem12)
set(PROJECT_NAME vidget)

# Click packaging layout
if(NOT DEFINED CLICK_ARCH)
  set(CLICK_ARCH "arm64")
endif()
if(NOT DEFINED CLICK_FRAMEWORK)
  set(CLICK_FRAMEWORK "ubuntu-sdk-20.04")
endif()

configure_file(manifest.json.in ${CMAKE_CURRENT_BINARY_DIR}/manifest.json)
configure_file(vidget.desktop.in ${CMAKE_CURRENT_BINARY_DIR}/vidget.desktop)

install(FILES ${CMAKE_CURRENT_BINARY_DIR}/manifest.json DESTINATION ${CMAKE_INSTALL_PREFIX})
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/vidget.desktop DESTINATION ${CMAKE_INSTALL_PREFIX})
install(FILES vidget.apparmor DESTINATION ${CMAKE_INSTALL_PREFIX})
install(DIRECTORY qml DESTINATION ${CMAKE_INSTALL_PREFIX})
install(DIRECTORY src DESTINATION ${CMAKE_INSTALL_PREFIX})
install(DIRECTORY assets DESTINATION ${CMAKE_INSTALL_PREFIX})
