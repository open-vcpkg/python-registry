vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO scikit-build/scikit-build
    REF ${VERSION}
    SHA512 8aa95b56dfbab356a1dbcd793755fa51ad6760e8ab1c581fe75da5d921556cf6dcadda5c221ef4174a9763d613fc0580897209459d1d6aca63f5afa9173f485b
    HEAD_REF main
)

vcpkg_python_build_and_install_wheel(SOURCE_PATH "${SOURCE_PATH}")

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")

vcpkg_python_test_import(MODULE "skbuild")
