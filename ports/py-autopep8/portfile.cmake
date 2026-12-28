vcpkg_from_pythonhosted(
    OUT_SOURCE_PATH SOURCE_PATH
    PACKAGE_NAME    autopep8
    VERSION         ${VERSION}
    SHA512          857070fba5710fa6e183788ece7ee6857b6dd8717d8adb86d8dfeb6c8872d97fe171e1eeca32eaf911cdc4595abb8723046b207b5dbf26e5bd06b5a92aaeadc8
)

vcpkg_python_build_and_install_wheel(SOURCE_PATH "${SOURCE_PATH}")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
vcpkg_python_test_import(MODULE "autopep8")

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)
