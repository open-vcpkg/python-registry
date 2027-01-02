include_guard(GLOBAL)

include("${CMAKE_CURRENT_LIST_DIR}/../python3/vcpkg-port-config.cmake")

set(PYTHON3_BASEDIR "${CURRENT_INSTALLED_DIR}/tools/python3")
find_program(PYTHON3 NAMES python${PYTHON3_VERSION_MAJOR}.${PYTHON3_VERSION_MINOR} python${PYTHON3_VERSION_MAJOR} python PATHS "${PYTHON3_BASEDIR}" NO_DEFAULT_PATH)
set(PYTHON3_SITEPACKAGES "${CURRENT_PACKAGES_DIR}/${PYTHON3_SITE}")

# This port is always a host dependency, so this is the architecture of the host python3.
set(Z_VCPKG_PYTHON_HOST_ARCHITECTURE "@VCPKG_TARGET_ARCHITECTURE@")

# Cross building for another Windows architecture (e.g. arm64 on an x64 build machine): the target interpreter
# cannot be assumed to run. PYTHON3 then is the host interpreter, set up to build extensions for the target
# (see z_vcpkg_python_setup_windows_cross_python).
set(VCPKG_PYTHON3_WINDOWS_CROSS OFF)
if(VCPKG_TARGET_IS_WINDOWS AND CMAKE_HOST_WIN32 AND NOT VCPKG_TARGET_ARCHITECTURE STREQUAL Z_VCPKG_PYTHON_HOST_ARCHITECTURE)
    set(VCPKG_PYTHON3_WINDOWS_CROSS ON)
elseif(VCPKG_CROSSCOMPILING AND NOT CURRENT_HOST_INSTALLED_DIR STREQUAL CURRENT_INSTALLED_DIR)
    # The build tools (gpep517, installer, setuptools, wheel, ...) are host dependencies, but PYTHON3 is the
    # target interpreter. They are pure Python, so let the target interpreter import them from the host tree.
    # Only works if the target interpreter can run on the build machine (e.g. x64 under Rosetta).
    # The host tree goes after the target's own packages: a binary module which is both a host and a target
    # dependency (e.g. numpy for gdal) must come from the target tree, which this interpreter can load.
    set(z_vcpkg_python_host_site_dir "${CURRENT_BUILDTREES_DIR}/python-host-site-${TARGET_TRIPLET}")
    file(WRITE "${z_vcpkg_python_host_site_dir}/sitecustomize.py"
        "# vcpkg: build tools are host dependencies, imported after the target interpreter's own packages.\n"
        "import site\n"
        "site.addsitedir(r'${CURRENT_HOST_INSTALLED_DIR}/${PYTHON3_SITE}')\n"
    )
    vcpkg_host_path_list(PREPEND ENV{PYTHONPATH} "${z_vcpkg_python_host_site_dir}")
endif()

include("${CMAKE_CURRENT_LIST_DIR}/vcpkg_python_functions.cmake")

if(VCPKG_PYTHON3_WINDOWS_CROSS)
    z_vcpkg_python_setup_windows_cross_python(PYTHON3)
    set(z_vcpkg_python_func_python "${PYTHON3}")
endif()
