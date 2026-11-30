vcpkg_from_pythonhosted(
    OUT_SOURCE_PATH SOURCE_PATH
    PACKAGE_NAME    fonttools
    VERSION         ${VERSION}
    SHA512          b469cde6279f4f9575fd4f9a3eb4f793143988a51deb2c6568cd504a0aa7ff42539268e20e170e093e93df530cf088ed3f987feb9eb9a49ec2a08e6248c9b478
)

# Otherwise setup.py builds the optional Cython extensions only if another port happened to install Cython first
set(ENV{FONTTOOLS_WITH_CYTHON} 1)

vcpkg_python_build_and_install_wheel(SOURCE_PATH "${SOURCE_PATH}")

vcpkg_install_copyright(FILE_LIST "${CURRENT_PORT_DIR}/copyright")

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)
