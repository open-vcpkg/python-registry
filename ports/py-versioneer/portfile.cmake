set(VCPKG_BUILD_TYPE release)

vcpkg_from_pythonhosted(
    OUT_SOURCE_PATH SOURCE_PATH
    PACKAGE_NAME    versioneer
    VERSION         ${VERSION}
    SHA512          9f0fc630e4f8ac2bf67d8edeb39d4461b09af8cd477c81bcd202f5ef7a558ad406bf55cd9558eb7226b29cf63eabb6f6725028db12d612960462728be1937f65
    FILENAME        versioneer
)

vcpkg_python_build_and_install_wheel(SOURCE_PATH "${SOURCE_PATH}")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")

vcpkg_python_test_import(MODULE "versioneer")

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)
