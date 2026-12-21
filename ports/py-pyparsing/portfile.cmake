vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO pyparsing/pyparsing
    REF ${VERSION}
    SHA512 ec8db153d5f782c7616b35a150b8b30c8ad93c2f8daf12ef584b73e43d0c7e819979290840b04e711e22b937f5860da37742e24e81291d6f55c4bbeca09f228c
    HEAD_REF master
)

vcpkg_python_build_and_install_wheel(SOURCE_PATH "${SOURCE_PATH}")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)
