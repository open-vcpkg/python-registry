set(VCPKG_BUILD_TYPE release)

vcpkg_from_pythonhosted(
    OUT_SOURCE_PATH SOURCE_PATH
    PACKAGE_NAME    soupsieve
    VERSION         ${VERSION}
    SHA512          ee1d10d5193a2e81d2a234430e16347763e54f33b751c4dd43f116d334e473d6a04cff2f81767e5a5168a82ea5f896f25f110732574379d124ae2ee872bd0ccd
)

vcpkg_python_build_and_install_wheel(SOURCE_PATH "${SOURCE_PATH}")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")

# No import test: soupsieve imports bs4, which depends on this port. py-beautifulsoup4 tests it.

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)
