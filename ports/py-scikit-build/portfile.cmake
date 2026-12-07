vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO scikit-build/scikit-build
    REF ${VERSION}
    SHA512 53fe4fe3b03a57f156a4d1c2a0c828ea1c189a4e8a3ef1e48ba31182d5b28301c56ad692835bb657466ec6bd7fd4cabe2712cf1629e09d995deae7d1ceea2cc9
    HEAD_REF main
)

vcpkg_python_build_and_install_wheel(SOURCE_PATH "${SOURCE_PATH}")

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")

vcpkg_python_test_import(MODULE "skbuild")
