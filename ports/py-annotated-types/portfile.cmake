vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO annotated-types/annotated-types
    REF v${VERSION}
    SHA512 174c8d5e1c73086b51fcf5afcbbe774eed7ae596fcb0dd04a32c97cf24b1e380a183206bd81f93064a48a48e31f3dd675b74652d04e2a890a4ff3c213407754e
    HEAD_REF main
)

vcpkg_python_build_and_install_wheel(SOURCE_PATH "${SOURCE_PATH}")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)

vcpkg_python_test_import(MODULE "annotated_types")
