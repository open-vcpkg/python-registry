vcpkg_from_pythonhosted(
    OUT_SOURCE_PATH SOURCE_PATH
    PACKAGE_NAME    pip
    VERSION         ${VERSION}
    SHA512          1e87b250567ed978b6c44de4908c8ad2e7672bd9c3dc3ecaf98f222b44631e8dc3c88c4546d49cbfee9b368cedd7bd2eae3098a7c523f0f8ab4b164085098b71
)

vcpkg_python_build_and_install_wheel(SOURCE_PATH "${SOURCE_PATH}")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)
