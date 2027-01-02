vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO matplotlib/matplotlib
    REF v${VERSION}
    SHA512 82a7801c98e0e5a13ca3eb60c2c5acf1602ee53c8602c53958e6fd7dd813bf35133b44601c22401ddebc87114a7e1fd23776b938104dcad97e866f13978a3281
    HEAD_REF main
)

set(VCPKG_PYTHON3_BASEDIR "${CURRENT_HOST_INSTALLED_DIR}/tools/python3")
find_program(VCPKG_PYTHON3 NAMES python${PYTHON3_VERSION_MAJOR}.${PYTHON3_VERSION_MINOR} python${PYTHON3_VERSION_MAJOR} python PATHS "${VCPKG_PYTHON3_BASEDIR}" NO_DEFAULT_PATH)
if(VCPKG_PYTHON3_WINDOWS_CROSS)
  # The host interpreter, set up to build for the target (vcpkg-python-scripts)
  set(VCPKG_PYTHON3 "${PYTHON3}")
endif()

set(ENV{PYTHON3} "${VCPKG_PYTHON3}")
set(PYTHON3 "${VCPKG_PYTHON3}")
set(z_vcpkg_python_func_python ${VCPKG_PYTHON3})

vcpkg_add_to_path(PREPEND "${VCPKG_PYTHON3_BASEDIR}")
if(VCPKG_TARGET_IS_WINDOWS)
  vcpkg_add_to_path(PREPEND "${VCPKG_PYTHON3_BASEDIR}/Scripts")
endif()

cmake_path(GET SCRIPT_MESON PARENT_PATH MESON_DIR)

if(VCPKG_TARGET_IS_OSX)
    # The macosx backend is Objective-C; a cross build only has the compilers listed in the cross file
    set(languages LANGUAGES C CXX OBJC)
endif()

vcpkg_mesonpy_prepare_build_options(
    OUTPUT meson_opts
    ${languages}
    ${opts}
)

z_vcpkg_setup_pkgconfig_path(CONFIG "RELEASE")

list(APPEND meson_opts
  "--python.platlibdir" 
  "${CURRENT_INSTALLED_DIR}/${PYTHON3_SITE}"
)

if(VCPKG_TARGET_IS_WINDOWS)
  # On Windows, statically link libraqm (+ its harfbuzz and sheenbidi deps)
  # into ft2font.pyd, matching upstream matplotlib wheels. This avoids a
  # fragile shared raqm-0.dll -> harfbuzz/fribidi runtime DLL chain that fails
  # to load. Allow meson to fetch the pinned (SHA-verified) wrap subprojects,
  # which vcpkg's default "nodownload" blocks.
  list(TRANSFORM meson_opts REPLACE "^nodownload$" "default")
  # Force the wrap subprojects to build as static libraries so they are linked
  # directly into ft2font.pyd. Otherwise meson builds them as shared DLLs and
  # meson-python refuses to bundle internal shared libs into a Windows wheel
  # ("allow-windows-internal-shared-libs").
  list(APPEND meson_opts "-Ddefault_library=static")
  set(raqm_setup_arg "")
  # The libraqm wrap ships a diff_files patch that meson applies during
  # subproject setup; it needs a `patch` (or `git`) tool, which is otherwise
  # absent from the build PATH. Provide patch.exe from msys2.
  vcpkg_acquire_msys(MSYS_ROOT PACKAGES patch)
  vcpkg_add_to_path("${MSYS_ROOT}/usr/bin")
else()
  # On macOS/Linux, link the system (shared) libraqm; it is resolved at import
  # time via (DY)LD_LIBRARY_PATH. Building the static subprojects here trips a
  # duplicate LC_RPATH in the meson-python wheel that breaks dlopen on macOS.
  set(raqm_setup_arg "\"-Dsystem-libraqm=true\", ")
endif()

list(JOIN meson_opts "\",\""  meson_opts)

vcpkg_python_build_and_install_wheel(
  SOURCE_PATH "${SOURCE_PATH}"
  OPTIONS 
    --config-json "{\"setup-args\" : [\"-Dsystem-freetype=true\", \"-Dsystem-qhull=true\", ${raqm_setup_arg}\"${meson_opts}\" ] }"
)

file(GLOB licenses "${SOURCE_PATH}/LICENSE/*")

vcpkg_install_copyright(FILE_LIST ${licenses})
string(REPLACE "." ";" version_list "${VERSION}")
list(GET version_list 0 version_major)
list(GET version_list 1 version_minor)
list(GET version_list 2 version_patch)
file(WRITE "${CURRENT_PACKAGES_DIR}/${PYTHON3_SITE}/matplotlib/_version.py"
"\n\
TYPE_CHECKING = False\n\
if TYPE_CHECKING:\n\
    from typing import Tuple, Union\n\
    VERSION_TUPLE = Tuple[Union[int, str], ...]\n\
else:\n\
    VERSION_TUPLE = object\n\
\n\
version: str\n\
__version__: str\n\
__version_tuple__: VERSION_TUPLE\n\
version_tuple: VERSION_TUPLE\n\
\n\
__version__ = version = '${VERSION}'\n\
__version_tuple__ = version_tuple = (${version_major}, ${version_minor}, ${version_patch})\n\
\n\
")

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)

vcpkg_python_test_import(MODULE "matplotlib")
