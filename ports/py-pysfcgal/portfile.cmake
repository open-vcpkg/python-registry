set(VCPKG_BUILD_TYPE release)

vcpkg_from_pythonhosted(
    OUT_SOURCE_PATH SOURCE_PATH
    PACKAGE_NAME    PySFCGAL
    VERSION         ${VERSION}
    SHA512          7d389a6fb3e94d26dc82f26d894bb426a1e8751cfe23bc00380b065f4077a1834c17848b7e2c2faffa7a1b7497c9e7d04a809fc3fb27de401ae9b148fa4a9599
    FILENAME        pysfcgal
)

set(ENV{INCLUDE_PATH} "${CURRENT_INSTALLED_DIR}/include")
set(ENV{LIBPATH}      "${CURRENT_INSTALLED_DIR}/lib")

vcpkg_python_build_and_install_wheel(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")

vcpkg_python_test_import(MODULE "pysfcgal")

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)
