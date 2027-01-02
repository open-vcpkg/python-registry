vcpkg_from_pythonhosted(
    OUT_SOURCE_PATH SOURCE_PATH
    PACKAGE_NAME    platformdirs
    VERSION         ${VERSION}
    SHA512          3bf28bdd40bdcc5c00836525013bb30d39808b41d15388502f3e0c6ed1ff77bcf0364c68572d2ae7d81fd025108450a39dfeb16f6157af2ade1aec6c20947afc
    FILENAME        platformdirs
)

# The python-sbom hatch plugin embeds an SBOM into the wheel, which isn't needed here
vcpkg_replace_string("${SOURCE_PATH}/pyproject.toml" "build.hooks.python-sbom = {}" "")

vcpkg_python_build_and_install_wheel(SOURCE_PATH "${SOURCE_PATH}")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
vcpkg_python_test_import(MODULE "platformdirs")

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)